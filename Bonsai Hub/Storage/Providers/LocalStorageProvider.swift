//
//  LocalStorageProvider.swift
//  Bonsai World
//
//  Phase 1 StorageProvider — local Bonsai World Library on disk.
//  Features must never reference this type; use StorageService instead.
//

import Darwin
import Foundation

/// Local filesystem implementation of `StorageProvider`.
final class LocalStorageProvider: StorageProvider, @unchecked Sendable {
    private let rootURL: URL
    private let fileManager: FileManager
    private(set) var libraryLocation: LibraryLocationConfiguration
    private var isAccessingSecurityScope = false

    /// Creates a provider rooted at `rootURL`. Does not create folders until
    /// `ensureLibraryFolderStructure()` — LibraryService owns create/open.
    init(
        rootURL: URL,
        libraryLocation: LibraryLocationConfiguration = .defaultLocal,
        fileManager: FileManager = .default
    ) {
        self.rootURL = rootURL
        self.libraryLocation = libraryLocation
        self.fileManager = fileManager
        if libraryLocation.bookmarkData != nil {
            isAccessingSecurityScope = rootURL.startAccessingSecurityScopedResource()
        }
    }

    deinit {
        if isAccessingSecurityScope {
            rootURL.stopAccessingSecurityScopedResource()
        }
    }

    /// Library package root (Features use ``StorageService/libraryPackageRootURL``).
    var packageRootURL: URL { rootURL }

    /// Default Internal SSD library under Application Support.
    static func makeDefault(fileManager: FileManager = .default) -> LocalStorageProvider {
        LocalStorageProvider(
            rootURL: defaultLibraryRootURL(fileManager: fileManager),
            libraryLocation: .defaultLocal,
            fileManager: fileManager
        )
    }

    /// Default library package path (Internal SSD). Not for Feature use.
    static func defaultLibraryRootURL(fileManager: FileManager = .default) -> URL {
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        return support.appendingPathComponent(Library.defaultName, isDirectory: true)
    }

    // MARK: - Library package

    func libraryPackageExists() -> Bool {
        var isDirectory: ObjCBool = false
        let exists = fileManager.fileExists(atPath: rootURL.path, isDirectory: &isDirectory)
        return exists && isDirectory.boolValue
    }

    func ensureLibraryFolderStructure() throws {
        if !libraryPackageExists() {
            try fileManager.createDirectory(at: rootURL, withIntermediateDirectories: true)
        }
        for relative in LibraryPackageLayout.requiredRelativeFolders {
            let url = rootURL.appendingPathComponent(relative, isDirectory: true)
            if !fileManager.fileExists(atPath: url.path) {
                try fileManager.createDirectory(at: url, withIntermediateDirectories: true)
            }
        }
    }

    func missingRequiredFolders() -> [String] {
        guard libraryPackageExists() else {
            return LibraryPackageLayout.requiredRelativeFolders
        }
        return LibraryPackageLayout.requiredRelativeFolders.filter { relative in
            let url = rootURL.appendingPathComponent(relative, isDirectory: true)
            var isDirectory: ObjCBool = false
            let exists = fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory)
            return !(exists && isDirectory.boolValue)
        }
    }

    func saveLibraryMetadata(_ data: Data) throws {
        try ensureLibraryFolderStructure()
        let url = rootURL.appendingPathComponent(LibraryPackageLayout.metadataFileName, isDirectory: false)
        try data.write(to: url, options: .atomic)
    }

    func loadLibraryMetadata() throws -> Data? {
        let url = rootURL.appendingPathComponent(LibraryPackageLayout.metadataFileName, isDirectory: false)
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        return try Data(contentsOf: url)
    }

    func savePackageFile(relativePath: String, data: Data) throws {
        try ensureLibraryFolderStructure()
        let url = rootURL.appendingPathComponent(relativePath, isDirectory: false)
        try fileManager.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: url, options: .atomic)
    }

    func loadPackageFile(relativePath: String) throws -> Data? {
        let url = rootURL.appendingPathComponent(relativePath, isDirectory: false)
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        if Self.isDatalessFile(url) {
            UbiquitousDownload.request(url)
            return nil
        }
        return try Self.readLocalBytes(from: url)
    }

    func deletePackageFile(relativePath: String) throws {
        try removeIfExists(rootURL.appendingPathComponent(relativePath, isDirectory: false))
    }

    // MARK: - StorageProvider — Images

    func saveImage(id: StorageAssetID, data: Data, fileExtension: String) async throws {
        try ensureLibraryFolderStructure()
        try write(data, to: imageURL(for: id, fileExtension: fileExtension))
    }

    func loadImage(id: StorageAssetID, fileExtension: String) async throws -> Data {
        try read(from: imageURL(for: id, fileExtension: fileExtension), id: id)
    }

    func deleteImage(id: StorageAssetID, fileExtension: String) async throws {
        try removeIfExists(imageURL(for: id, fileExtension: fileExtension))
    }

    // MARK: - StorageProvider — Documents

    func saveDocument(id: StorageAssetID, data: Data) async throws {
        try ensureLibraryFolderStructure()
        try write(data, to: documentURL(for: id))
    }

    func loadDocument(id: StorageAssetID) async throws -> Data {
        try read(from: documentURL(for: id), id: id)
    }

    func deleteDocument(id: StorageAssetID) async throws {
        try removeIfExists(documentURL(for: id))
    }

    // MARK: - Paths

    private func imageURL(for id: StorageAssetID, fileExtension: String) -> URL {
        let ext = fileExtension.trimmingCharacters(in: CharacterSet(charactersIn: ".")).lowercased()
        let safeExtension = ext.isEmpty ? "bin" : ext
        return rootURL
            .appendingPathComponent(LibraryPackageLayout.imagesOriginals, isDirectory: true)
            .appendingPathComponent(id.id.uuidString)
            .appendingPathExtension(safeExtension)
    }

    private func documentURL(for id: StorageAssetID) -> URL {
        rootURL
            .appendingPathComponent(LibraryPackageLayout.documents, isDirectory: true)
            .appendingPathComponent(id.id.uuidString)
            .appendingPathExtension("bin")
    }

    private func write(_ data: Data, to url: URL) throws {
        try fileManager.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: url, options: .atomic)
    }

    private func read(from url: URL, id: StorageAssetID) throws -> Data {
        guard fileManager.fileExists(atPath: url.path) else {
            throw StorageError.assetNotFound(id)
        }
        // Dataless placeholders: never call startDownloading or Data(contentsOf:) here —
        // both talk to bird/CloudDocs and can block this thread indefinitely (seen in sample).
        if Self.isDatalessFile(url) {
            UbiquitousDownload.request(url)
            throw StorageError.notDownloaded(id)
        }
        do {
            return try Self.readLocalBytes(from: url)
        } catch is ReadTimeoutError {
            UbiquitousDownload.request(url)
            throw StorageError.notDownloaded(id)
        }
    }

    private func removeIfExists(_ url: URL) throws {
        guard fileManager.fileExists(atPath: url.path) else { return }
        try fileManager.removeItem(at: url)
    }

    /// Hard cap so a non-dataless-but-stalling CloudDocs read cannot freeze the UI.
    /// Lists/Overview prefer Thumbnails/Previews; this path is mainly Original open + backfill.
    private static let localReadTimeout: TimeInterval = 5

    private struct ReadTimeoutError: Error {}

    private static func readLocalBytes(from url: URL) throws -> Data {
        final class Box: @unchecked Sendable {
            var data: Data?
            var error: Error?
        }
        let box = Box()
        let lock = NSLock()
        let group = DispatchGroup()
        group.enter()
        DispatchQueue.global(qos: .userInitiated).async {
            defer { group.leave() }
            do {
                // FileHandle avoids Data(contentsOf:)’s ubiquity coordinator wait on iCloud paths.
                let handle = try FileHandle(forReadingFrom: url)
                defer { try? handle.close() }
                let data = try handle.readToEnd() ?? Data()
                guard !data.isEmpty else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                lock.lock(); box.data = data; lock.unlock()
            } catch {
                lock.lock(); box.error = error; lock.unlock()
            }
        }
        if group.wait(timeout: .now() + localReadTimeout) == .timedOut {
            throw ReadTimeoutError()
        }
        lock.lock()
        defer { lock.unlock() }
        if let error = box.error { throw error }
        guard let data = box.data else { throw ReadTimeoutError() }
        return data
    }

    /// `SF_DATALESS` via getattrlist — local syscall, no CloudDocs XPC wait.
    private static func isDatalessFile(_ url: URL) -> Bool {
        let path = url.path
        if let cached = DatalessFileCache.value(for: path) { return cached }
        var attributeList = attrlist()
        attributeList.bitmapcount = u_short(ATTR_BIT_MAP_COUNT)
        attributeList.commonattr = attrgroup_t(ATTR_CMN_FLAGS)
        var buffer = (length: UInt32(0), flags: UInt32(0))
        let result = url.withUnsafeFileSystemRepresentation { pathPtr -> Int32 in
            guard let pathPtr else { return -1 }
            return getattrlist(pathPtr, &attributeList, &buffer, MemoryLayout.size(ofValue: buffer), 0)
        }
        let dataless = result == 0 && (buffer.flags & UInt32(SF_DATALESS) != 0)
        DatalessFileCache.set(dataless, for: path)
        return dataless
    }
}
