//
//  StorageService.swift
//  Bonsai World
//
//  Single entry point for library file operations.
//  Holds the active StorageProvider and routes all calls through it.
//  The rest of the app must never talk to LocalStorageProvider (or future providers) directly.
//

import Foundation
import Observation

/// App-wide storage facade. Inject via `.environment` and/or use `StorageService.shared`.
@Observable
@MainActor
final class StorageService {
    /// Shared instance for non-SwiftUI call sites. Prefer `@Environment(StorageService.self)` in views.
    static let shared = StorageService()

    private static let lastLibraryBookmarkKey = "bonsai.world.lastLibraryBookmark"
    private static let lastLibraryKindKey = "bonsai.world.lastLibraryKind"
    private static let recentLibrariesKey = "bonsai.world.recentLibraries"
    private static let maxRecentLibraries = 8

    /// Active provider. Always a `StorageProvider` existential — never expose concrete types to Features.
    private(set) var provider: any StorageProvider

    /// Current library location (for Settings). Changing this rebuilds the local provider in Phase 1.
    private(set) var libraryLocationConfiguration: LibraryLocationConfiguration

    /// Recently opened libraries (newest first), for Switch Library.
    private(set) var recentLibraries: [RecentLibraryEntry] = []

    /// Single-writer warning when another device updated the iCloud lease recently (A1 / S3).
    private(set) var foreignWriterWarning: String?

    /// Temporary bypass after Settings → Write anyway (S3).
    private var libraryWriteBypassUntil: Date?

    /// When this Mac last wrote the shared image catalog or an original file.
    private(set) var lastImageWriteAt: Date?

    private init() {
        let configuration = LibraryLocationConfiguration.defaultLocal
        self.libraryLocationConfiguration = configuration
        self.provider = LocalStorageProvider.makeDefault()
        self.recentLibraries = Self.loadRecentLibraries()
    }

    /// Testing / explicit bootstrap. Prefer `shared` in production.
    init(provider: any StorageProvider) {
        self.provider = provider
        self.libraryLocationConfiguration = provider.libraryLocation
        self.recentLibraries = Self.loadRecentLibraries()
    }

    // MARK: - Library location

    /// Default Internal SSD path display (First Launch proposal).
    static var defaultLibraryPathDisplay: String {
        (LocalStorageProvider.defaultLibraryRootURL().path as NSString).abbreviatingWithTildeInPath
    }

    /// Current open library path for Settings guidance.
    var libraryPackagePathDisplay: String {
        guard let root = libraryPackageRootURL else {
            return "No library path available"
        }
        return (root.path as NSString).abbreviatingWithTildeInPath
    }

    /// Applies a library location. Phase 1 local kinds + Phase 2 iCloud Drive.
    func applyLibraryLocation(_ configuration: LibraryLocationConfiguration) throws {
        switch configuration.kind {
        case .internalSSD:
            let rootURL = LocalStorageProvider.defaultLibraryRootURL()
            try activateLocalProvider(rootURL: rootURL, kind: .internalSSD, bookmarkData: configuration.bookmarkData)
        case .externalSSD, .customFolder:
            let rootURL = try Self.resolveBookmarkURL(configuration.bookmarkData)
            try activateLocalProvider(rootURL: rootURL, kind: configuration.kind, bookmarkData: configuration.bookmarkData)
        case .iCloudDrive:
            try useICloudDriveLibrary()
        case .oneDrive, .bonsaiCloud:
            throw StorageError.providerUnavailable(configuration.kind)
        }
    }

    /// Points storage at the shared iCloud Documents library package (Mac ↔ iPhone).
    /// Refused when CloudKit record sync is on — Drive is not the live working disk (P1).
    func useICloudDriveLibrary() throws {
        guard !LibraryCloudSyncEngine.isEnabled else {
            throw StorageError.providerUnavailable(.iCloudDrive)
        }
        guard let rootURL = BonsaiWorldICloudLibrary.libraryRootURL() else {
            throw StorageError.iCloudUnavailable
        }
        let documents = rootURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)
        let configuration = LibraryLocationConfiguration(kind: .iCloudDrive, bookmarkData: nil)
        provider = LocalStorageProvider(rootURL: rootURL, libraryLocation: configuration)
        libraryLocationConfiguration = configuration
        UserDefaults.standard.set(LibraryLocationKind.iCloudDrive.rawValue, forKey: Self.lastLibraryKindKey)
        UserDefaults.standard.removeObject(forKey: Self.lastLibraryBookmarkKey)
        refreshForeignWriterWarning()
        // Do not touch the writer lease on open — that can write nil counts over a phone lease.
    }

    /// Points storage at an on-disk library root and stores a security-scoped bookmark.
    func useLibraryRootURL(_ url: URL, kind: LibraryLocationKind = .customFolder) throws {
        if Self.isInsideBonsaiWorldICloudContainer(url) {
            try useICloudDriveLibrary()
            return
        }
        guard kind.isPhase1Local else {
            if kind == .iCloudDrive {
                try useICloudDriveLibrary()
                return
            }
            throw StorageError.providerUnavailable(kind)
        }
        try activateLocalProvider(rootURL: url, kind: kind, bookmarkData: nil)
    }

    /// Restores the last used library bookmark or iCloud location, if any.
    /// P0: a path inside the iCloud container is always treated as `.iCloudDrive`,
    /// even when prefs still say `customFolder`.
    @discardableResult
    func restoreLastLibraryIfPossible() -> Bool {
        if UserDefaults.standard.string(forKey: Self.lastLibraryKindKey) == LibraryLocationKind.iCloudDrive.rawValue {
            // CloudKit sync: skip legacy Drive live root; resolveLaunchLibrary falls through to App Support.
            if LibraryCloudSyncEngine.isEnabled {
                return false
            }
            do {
                try useICloudDriveLibrary()
                return true
            } catch {
                return false
            }
        }
        guard let bookmark = UserDefaults.standard.data(forKey: Self.lastLibraryBookmarkKey) else {
            return false
        }
        do {
            let url = try Self.resolveBookmarkURL(bookmark)
            if Self.isInsideBonsaiWorldICloudContainer(url) {
                if LibraryCloudSyncEngine.isEnabled {
                    return false
                }
                try useICloudDriveLibrary()
                return true
            }
            let savedKind = LibraryLocationKind(
                rawValue: UserDefaults.standard.string(forKey: Self.lastLibraryKindKey) ?? ""
            ) ?? .customFolder
            let kind: LibraryLocationKind = (savedKind == .externalSSD) ? .externalSSD : .customFolder
            try activateLocalProvider(rootURL: url, kind: kind, bookmarkData: bookmark)
            return true
        } catch {
            return false
        }
    }

    /// True when `url` sits under the Bonsai World iCloud Drive documents tree.
    static func isInsideBonsaiWorldICloudContainer(_ url: URL) -> Bool {
        let path = url.standardizedFileURL.path
        if path.contains("/Mobile Documents/iCloud~no~olafbarmen~BonsaiWorld/") {
            return true
        }
        if let iCloudRoot = BonsaiWorldICloudLibrary.cachedLibraryRootURL()?.standardizedFileURL.path
            ?? BonsaiWorldICloudLibrary.libraryRootURL()?.standardizedFileURL.path {
            return path == iCloudRoot || path.hasPrefix(iCloudRoot + "/")
        }
        return false
    }

    /// Trees.json present on disk (may still be dataless when on iCloud).
    func treesCatalogFileExistsOnDisk() -> Bool {
        packageFileExists(relativePath: LibraryPackageLayout.treesFileName)
    }

    /// Resets to the default Internal SSD library path (does not create folders).
    func useDefaultInternalLibraryLocation() {
        let configuration = LibraryLocationConfiguration.defaultLocal
        provider = LocalStorageProvider.makeDefault()
        libraryLocationConfiguration = configuration
        UserDefaults.standard.set(LibraryLocationKind.internalSSD.rawValue, forKey: Self.lastLibraryKindKey)
        foreignWriterWarning = nil
    }

    /// Recent libraries excluding the currently open package (for Switch Library).
    var recentLibrariesForSwitch: [RecentLibraryEntry] {
        let currentPath = libraryPackageRootURL?.path
        return recentLibraries.filter { entry in
            guard let currentPath else { return true }
            return entry.id != currentPath
        }
    }

    /// Resolves a recent entry to a usable folder URL.
    func resolveRecentLibraryURL(_ entry: RecentLibraryEntry) throws -> URL {
        try Self.resolveBookmarkURL(entry.bookmarkData)
    }

    /// Package root on disk — Phase 1 local or Phase 2 iCloud-rooted provider.
    var libraryPackageRootURL: URL? {
        (provider as? LocalStorageProvider)?.packageRootURL
    }

    var selectableLibraryLocationKinds: [LibraryLocationKind] {
        LibraryLocationKind.selectable
    }

    /// Updates the single-writer lease after a successful Trees.json write (iCloud).
    /// Never lowers counts. Skips when the existing lease cannot be read.
    /// P1: CloudKit record sync replaces the lease — skip when enabled.
    func touchWriterLease(treeCount: Int? = nil, myTreesCount: Int? = nil) {
        // CloudKit record sync replaces Drive WriterLease (P1).
        guard !LibraryCloudSyncEngine.isEnabled else { return }
        guard libraryLocationConfiguration.kind == .iCloudDrive else { return }
        let leasePath = BonsaiWorldICloudLibrary.writerLeaseRelativePath
        var retainedTreeCount = treeCount
        var retainedMyTreesCount = myTreesCount
        if packageFileExists(relativePath: leasePath) {
            let existingData: Data?
            do {
                existingData = try provider.loadPackageFile(relativePath: leasePath)
            } catch {
                return
            }
            guard let existingData else { return }
            guard let existing = try? JSONDecoder().decode(LibraryWriterLease.self, from: existingData) else {
                return
            }
            retainedTreeCount = max(retainedTreeCount ?? 0, existing.treeCount ?? 0)
            if retainedTreeCount == 0 { retainedTreeCount = existing.treeCount }
            retainedMyTreesCount = max(retainedMyTreesCount ?? 0, existing.myTreesCount ?? 0)
            if retainedMyTreesCount == 0 { retainedMyTreesCount = existing.myTreesCount }
            if (existing.treeCount ?? 0) > 0,
               (retainedTreeCount ?? 0) < (existing.treeCount ?? 0) {
                return
            }
        }
        let lease = LibraryWriterLease(
            deviceName: Self.localDeviceName,
            treeCount: retainedTreeCount,
            myTreesCount: retainedMyTreesCount
        )
        guard let data = try? JSONEncoder().encode(lease) else { return }
        try? savePackageFile(relativePath: leasePath, data: data)
        foreignWriterWarning = nil
    }

    /// Allows catalog writes for one minute despite a foreign lease (Settings → Write anyway).
    func allowLibraryWriteDespiteForeignLease(duration: TimeInterval = 60) {
        libraryWriteBypassUntil = Date().addingTimeInterval(duration)
        foreignWriterWarning = nil
    }

    /// Throws when another device holds an active writer lease (unless bypassed).
    /// P1: CloudKit record sync replaces the lease — skip when enabled.
    func beginLibraryCatalogWrite() throws {
        guard !LibraryCloudSyncEngine.isEnabled else { return }
        guard libraryLocationConfiguration.kind == .iCloudDrive else { return }
        if let until = libraryWriteBypassUntil, until > Date() {
            return
        }
        libraryWriteBypassUntil = nil
        guard let data = try? provider.loadPackageFile(
            relativePath: BonsaiWorldICloudLibrary.writerLeaseRelativePath
        ),
              let lease = try? JSONDecoder().decode(LibraryWriterLease.self, from: data)
        else {
            foreignWriterWarning = nil
            return
        }
        if lease.isForeignActive(comparedTo: Self.localDeviceName) {
            let message = lease.blockedWriteMessage(comparedTo: Self.localDeviceName)
            foreignWriterWarning = message
            throw StorageError.foreignWriterActive(message)
        }
        foreignWriterWarning = nil
    }

    /// Reads the lease and sets `foreignWriterWarning` when another device is active.
    func refreshForeignWriterWarning() {
        foreignWriterWarning = nil
        guard !LibraryCloudSyncEngine.isEnabled else { return }
        guard libraryLocationConfiguration.kind == .iCloudDrive else { return }
        guard let data = try? provider.loadPackageFile(
            relativePath: BonsaiWorldICloudLibrary.writerLeaseRelativePath
        ),
              let lease = try? JSONDecoder().decode(LibraryWriterLease.self, from: data)
        else {
            return
        }
        if lease.isForeignActive(comparedTo: Self.localDeviceName) {
            foreignWriterWarning = lease.blockedWriteMessage(comparedTo: Self.localDeviceName)
        }
    }

    // MARK: - Library package (routed)

    func libraryPackageExists() -> Bool {
        provider.libraryPackageExists()
    }

    func ensureLibraryFolderStructure() throws {
        try provider.ensureLibraryFolderStructure()
    }

    func missingRequiredFolders() -> [String] {
        provider.missingRequiredFolders()
    }

    func saveLibraryMetadata(_ data: Data) throws {
        try provider.saveLibraryMetadata(data)
    }

    func loadLibraryMetadata() throws -> Data? {
        try provider.loadLibraryMetadata()
    }

    /// True when the path is on disk, including an iCloud placeholder that has not downloaded.
    func packageFileExists(relativePath: String) -> Bool {
        guard let root = libraryPackageRootURL else { return false }
        let url = root.appendingPathComponent(relativePath, isDirectory: false)
        return FileManager.default.fileExists(atPath: url.path)
    }

    /// Evidence that this package is a real grower library (not a brand-new empty one).
    func libraryHasGrowerFiles() -> Bool {
        if [
            LibraryPackageLayout.imagesCatalogFileName,
            LibraryPackageLayout.yamadoriFileName,
            LibraryPackageLayout.workFileName,
            LibraryPackageLayout.collectionsFileName,
            LibraryPackageLayout.catalogSyncStampFileName,
            LibraryPackageLayout.treesCatalogZipFileName,
            BonsaiWorldICloudLibrary.writerLeaseRelativePath
        ].contains(where: { packageFileExists(relativePath: $0) }) {
            return true
        }
        if let data = try? loadPackageFile(relativePath: LibraryPackageLayout.catalogSyncStampFileName),
           let count = LibraryCatalogOverwriteGuard.itemCount(
            relativePath: LibraryPackageLayout.catalogSyncStampFileName,
            data: data
           ),
           count > 0 {
            return true
        }
        return false
    }

    /// Writes a package file. Protected catalogs check the writer lease and refuse
    /// empty / catastrophic shrinks unless `allowEmptyOverwrite` is set (Empty Personal).
    /// A file that exists but cannot be read is never replaced.
    func savePackageFile(
        relativePath: String,
        data: Data,
        allowEmptyOverwrite: Bool = false
    ) throws {
        if packageFileExists(relativePath: relativePath) {
            let existing: Data?
            do {
                existing = try provider.loadPackageFile(relativePath: relativePath)
            } catch {
                throw StorageError.catalogOverwriteRefused(
                    "Kept \(relativePath) — could not read it. Refused to replace it."
                )
            }
            if existing == nil {
                throw StorageError.catalogOverwriteRefused(
                    "Kept \(relativePath) — it is not on this Mac yet. Refused to replace it."
                )
            }
            if LibraryCatalogOverwriteGuard.isProtected(relativePath) {
                try beginLibraryCatalogWrite()
                if !allowEmptyOverwrite {
                    do {
                        try LibraryCatalogOverwriteGuard.validate(
                            relativePath: relativePath,
                            existing: existing,
                            incoming: data
                        )
                    } catch let error as LibraryCatalogOverwriteGuard.Refusal {
                        throw StorageError.catalogOverwriteRefused(error.localizedDescription)
                    }
                }
            }
        } else if LibraryCatalogOverwriteGuard.isProtected(relativePath) {
            try beginLibraryCatalogWrite()
        }

        try provider.savePackageFile(relativePath: relativePath, data: data)
        if relativePath == LibraryPackageLayout.imagesCatalogFileName {
            lastImageWriteAt = Date()
        }
        // Writer lease is updated only after a Trees.json write with counts — never here.
    }

    func loadPackageFile(relativePath: String) throws -> Data? {
        try provider.loadPackageFile(relativePath: relativePath)
    }

    func deletePackageFile(relativePath: String) throws {
        if packageFileExists(relativePath: relativePath) {
            let existing: Data?
            do {
                existing = try provider.loadPackageFile(relativePath: relativePath)
            } catch {
                throw StorageError.catalogOverwriteRefused(
                    "Kept \(relativePath) — could not read it. Refused to delete it."
                )
            }
            if existing == nil {
                throw StorageError.catalogOverwriteRefused(
                    "Kept \(relativePath) — it is not on this Mac yet. Refused to delete it."
                )
            }
        }
        try provider.deletePackageFile(relativePath: relativePath)
    }

    // MARK: - Routed asset operations

    func saveImage(id: StorageAssetID, data: Data, fileExtension: String) async throws {
        try await provider.saveImage(id: id, data: data, fileExtension: fileExtension)
        lastImageWriteAt = Date()
    }

    func loadImage(id: StorageAssetID, fileExtension: String) async throws -> Data {
        let provider = provider
        return try await Task.detached(priority: .userInitiated) {
            try await provider.loadImage(id: id, fileExtension: fileExtension)
        }.value
    }

    func deleteImage(id: StorageAssetID, fileExtension: String) async throws {
        try await provider.deleteImage(id: id, fileExtension: fileExtension)
        try? provider.deletePackageFile(relativePath: ImageDerivativeKind.thumbnail.relativePath(id: id.id))
        try? provider.deletePackageFile(relativePath: ImageDerivativeKind.preview.relativePath(id: id.id))
    }

    /// Loads Thumbnail / Preview JPEG when present and local (nil if missing or dataless).
    func loadImageDerivative(id: StorageAssetID, kind: ImageDerivativeKind) async throws -> Data? {
        let relativePath = kind.relativePath(id: id.id)
        let provider = provider
        return try await Task.detached(priority: .userInitiated) {
            try provider.loadPackageFile(relativePath: relativePath)
        }.value
    }

    func saveImageDerivative(id: StorageAssetID, kind: ImageDerivativeKind, data: Data) throws {
        try provider.savePackageFile(relativePath: kind.relativePath(id: id.id), data: data)
        lastImageWriteAt = Date()
    }

    func imageDerivativeExists(id: StorageAssetID, kind: ImageDerivativeKind) -> Bool {
        guard let root = libraryPackageRootURL else { return false }
        let url = root.appendingPathComponent(kind.relativePath(id: id.id), isDirectory: false)
        return FileManager.default.fileExists(atPath: url.path)
    }

    func saveDocument(id: StorageAssetID, data: Data) async throws {
        try await provider.saveDocument(id: id, data: data)
    }

    func loadDocument(id: StorageAssetID) async throws -> Data {
        try await provider.loadDocument(id: id)
    }

    func deleteDocument(id: StorageAssetID) async throws {
        try await provider.deleteDocument(id: id)
    }

    // MARK: - Private

    private func activateLocalProvider(rootURL: URL, kind: LibraryLocationKind, bookmarkData: Data?) throws {
        let bookmark: Data
        if let existing = bookmarkData {
            bookmark = existing
        } else {
            bookmark = try Self.makeBookmark(for: rootURL)
        }
        let resolved = LibraryLocationConfiguration(kind: kind, bookmarkData: bookmark)
        provider = LocalStorageProvider(rootURL: rootURL, libraryLocation: resolved)
        libraryLocationConfiguration = resolved
        UserDefaults.standard.set(kind.rawValue, forKey: Self.lastLibraryKindKey)
        rememberOpenedLibrary(url: rootURL, bookmarkData: bookmark)
        foreignWriterWarning = nil
    }

    private static var localDeviceName: String {
        Host.current().localizedName ?? "Mac"
    }

    private func rememberOpenedLibrary(url: URL, bookmarkData: Data) {
        UserDefaults.standard.set(bookmarkData, forKey: Self.lastLibraryBookmarkKey)

        var next = recentLibraries.filter { $0.id != url.path }
        next.insert(RecentLibraryEntry.make(url: url, bookmarkData: bookmarkData), at: 0)
        if next.count > Self.maxRecentLibraries {
            next = Array(next.prefix(Self.maxRecentLibraries))
        }
        recentLibraries = next
        Self.saveRecentLibraries(next)
    }

    private static func makeBookmark(for url: URL) throws -> Data {
        try url.bookmarkData(
            options: [.withSecurityScope],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
    }

    private static func loadRecentLibraries() -> [RecentLibraryEntry] {
        guard let data = UserDefaults.standard.data(forKey: recentLibrariesKey),
              let decoded = try? JSONDecoder().decode([RecentLibraryEntry].self, from: data)
        else {
            return []
        }
        return decoded
    }

    private static func saveRecentLibraries(_ entries: [RecentLibraryEntry]) {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        UserDefaults.standard.set(data, forKey: recentLibrariesKey)
    }

    private static func resolveBookmarkURL(_ bookmarkData: Data?) throws -> URL {
        guard let bookmarkData else {
            throw LibraryError.cannotAccessFolder
        }
        var isStale = false
        let url = try URL(
            resolvingBookmarkData: bookmarkData,
            options: [.withSecurityScope],
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        )
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory),
              isDirectory.boolValue
        else {
            throw LibraryError.notADirectory
        }
        return url
    }
}

// MARK: - Launch fallback

struct UnavailableStorageProvider: StorageProvider {
    var libraryLocation: LibraryLocationConfiguration

    func libraryPackageExists() -> Bool { false }

    func ensureLibraryFolderStructure() throws {
        throw StorageError.libraryUnavailable
    }

    func missingRequiredFolders() -> [String] {
        LibraryPackageLayout.requiredRelativeFolders
    }

    func saveLibraryMetadata(_ data: Data) throws {
        throw StorageError.libraryUnavailable
    }

    func loadLibraryMetadata() throws -> Data? {
        throw StorageError.libraryUnavailable
    }

    func savePackageFile(relativePath: String, data: Data) throws {
        throw StorageError.libraryUnavailable
    }

    func loadPackageFile(relativePath: String) throws -> Data? {
        throw StorageError.libraryUnavailable
    }

    func deletePackageFile(relativePath: String) throws {
        throw StorageError.libraryUnavailable
    }

    func saveImage(id: StorageAssetID, data: Data, fileExtension: String) async throws {
        throw StorageError.libraryUnavailable
    }

    func loadImage(id: StorageAssetID, fileExtension: String) async throws -> Data {
        throw StorageError.libraryUnavailable
    }

    func deleteImage(id: StorageAssetID, fileExtension: String) async throws {
        throw StorageError.libraryUnavailable
    }

    func saveDocument(id: StorageAssetID, data: Data) async throws {
        throw StorageError.libraryUnavailable
    }

    func loadDocument(id: StorageAssetID) async throws -> Data {
        throw StorageError.libraryUnavailable
    }

    func deleteDocument(id: StorageAssetID) async throws {
        throw StorageError.libraryUnavailable
    }
}
