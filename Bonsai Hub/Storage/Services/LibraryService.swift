//
//  LibraryService.swift
//  Bonsai World
//
//  Manages the single Bonsai World Library package.
//  All disk work goes through StorageService → StorageProvider.
//  Folder selection goes through DirectoryPicking — this file never references
//  a concrete OS picker (Constitution §11 — platform layer stays isolated).
//

import Foundation
import Observation

/// Creates, opens, and verifies the Bonsai World Library.
@Observable
@MainActor
final class LibraryService {
    private let storage: StorageService
    private let directoryPicker: DirectoryPicking

    /// The open library for this session, if one is ready.
    private(set) var currentLibrary: Library?

    /// When `false`, the First Launch Wizard should be shown.
    private(set) var isLibraryReady = false

    /// Increments when the active library package changes while the app is running.
    private(set) var librarySessionRevision = 0

    init(storage: StorageService, directoryPicker: DirectoryPicking = MacDirectoryPicker()) {
        self.storage = storage
        self.directoryPicker = directoryPicker
    }

    // MARK: - Startup

    /// Resolves an existing valid library (last bookmark or default). Does **not** create one.
    /// P0: never treat an empty shell (Library.json / folders but no Trees.json) as ready —
    /// that was the silent Container fallback that looked like “No trees found”.
    func resolveLaunchLibrary() {
        if storage.restoreLastLibraryIfPossible() {
            if activateIfPersonalLibraryPresent() {
                return
            }
        }

        storage.useDefaultInternalLibraryLocation()
        if storage.libraryPackageExists() {
            if activateIfPersonalLibraryPresent() {
                return
            }
        }

        currentLibrary = nil
        isLibraryReady = false
    }

    /// Opens only when the package has a Trees catalog (or P0 marker from a known migrate).
    @discardableResult
    private func activateIfPersonalLibraryPresent() -> Bool {
        guard storage.libraryPackageExists() else { return false }
        let hasTrees = storage.treesCatalogFileExistsOnDisk()
        let hasMarker = storage.packageFileExists(
            relativePath: LibraryPackageLayout.libraryMigrationMarkerFileName
        )
        guard hasTrees || hasMarker else {
            return false
        }
        guard (try? activateOpenedLibrary()) != nil else { return false }
        ensureP0MigrationMarkerIfNeeded()
        return true
    }

    /// Writes / refreshes the P0 local-first marker so P1 can detect old Drive builds.
    private func ensureP0MigrationMarkerIfNeeded() {
        if storage.packageFileExists(relativePath: LibraryPackageLayout.libraryMigrationMarkerFileName) {
            return
        }
        let count: Int
        if let data = try? storage.loadPackageFile(relativePath: LibraryPackageLayout.treesFileName),
           let trees = try? LibraryTreesCatalog.decode(data) {
            count = trees.count
        } else {
            count = 0
        }
        let marker = LibraryMigrationMarker.makeP0(
            treeCount: count,
            source: storage.libraryPackagePathDisplay
        )
        guard let encoded = try? JSONEncoder().encode(marker) else { return }
        try? storage.savePackageFile(
            relativePath: LibraryPackageLayout.libraryMigrationMarkerFileName,
            data: encoded,
            allowEmptyOverwrite: true
        )
    }

    // MARK: - Create

    /// Presents a folder picker, then creates `Bonsai World Library` inside the chosen parent.
    @discardableResult
    func createNewLibraryUsingFolderPicker(kind: LibraryLocationKind = .customFolder) async throws -> Library {
        let parentURL = try await pickNewLibraryParentFolder()
        return try createNewLibrary(inParentDirectory: parentURL, kind: kind)
    }

    /// Creates a new library package inside `parentDirectory`.
    @discardableResult
    func createNewLibrary(
        inParentDirectory parentDirectory: URL,
        kind: LibraryLocationKind = .customFolder
    ) throws -> Library {
        guard kind.isPhase1Local else {
            throw StorageError.providerUnavailable(kind)
        }

        let didAccess = parentDirectory.startAccessingSecurityScopedResource()
        defer {
            if didAccess { parentDirectory.stopAccessingSecurityScopedResource() }
        }

        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: parentDirectory.path, isDirectory: &isDirectory),
              isDirectory.boolValue
        else {
            throw LibraryError.notADirectory
        }

        let libraryRoot = parentDirectory.appendingPathComponent(Library.defaultName, isDirectory: true)
        do {
            try storage.useLibraryRootURL(libraryRoot, kind: kind)
            try storage.ensureLibraryFolderStructure()
        } catch let error as LibraryError {
            throw error
        } catch {
            throw LibraryError.createFailed(error.localizedDescription)
        }

        let library = Library(
            libraryName: Library.defaultName,
            libraryLocation: storage.libraryLocationConfiguration,
            createdDate: .now,
            version: Library.currentVersion
        )
        try saveManifest(library)
        currentLibrary = library
        isLibraryReady = true
        return library
    }

    /// Creates a library at the default Internal SSD location (no picker).
    @discardableResult
    func createNewLibrary(
        name: String = Library.defaultName,
        location: LibraryLocationConfiguration = .defaultLocal
    ) throws -> Library {
        try storage.applyLibraryLocation(location)
        try storage.ensureLibraryFolderStructure()

        let library = Library(
            libraryName: name,
            libraryLocation: location,
            createdDate: .now,
            version: Library.currentVersion
        )
        try saveManifest(library)
        currentLibrary = library
        isLibraryReady = true
        return library
    }

    /// Creates or opens the shared iCloud Drive library package (Mac ↔ iPhone).
    /// When `seedingFrom` is a previous local package, copies trees/photos into iCloud as needed.
    @discardableResult
    func createOrOpenICloudLibrary(seedingFrom previousRoot: URL? = nil) throws -> Library {
        do {
            try storage.useICloudDriveLibrary()
            try storage.ensureLibraryFolderStructure()
        } catch let error as StorageError {
            throw error
        } catch {
            throw LibraryError.createFailed(error.localizedDescription)
        }

        if let previousRoot,
           let iCloudRoot = storage.libraryPackageRootURL {
            do {
                _ = try LibraryICloudSeedService.seedIfNeeded(from: previousRoot, to: iCloudRoot)
            } catch {
                throw LibraryError.createFailed(error.localizedDescription)
            }
        }

        if let existing = try? loadManifest(), storage.libraryPackageExists() {
            currentLibrary = existing
            isLibraryReady = true
            storage.refreshForeignWriterWarning()
            return existing
        }

        let library = Library(
            libraryName: Library.defaultName,
            libraryLocation: storage.libraryLocationConfiguration,
            createdDate: .now,
            version: Library.currentVersion
        )
        try saveManifest(library)
        currentLibrary = library
        isLibraryReady = true
        return library
    }

    // MARK: - Open

    /// Folder picker only — does not open the library. Call before a safety backup so the panel is not blocked.
    func pickExistingLibraryFolder() async throws -> URL {
        try await pickDirectory(
            title: "Open Bonsai World Library",
            message: "Select an existing Bonsai World Library folder.",
            prompt: "Open"
        )
    }

    /// Parent folder for a new library — picker only.
    func pickNewLibraryParentFolder() async throws -> URL {
        try await pickDirectory(
            title: "Choose a Location for Your Library",
            message: "Bonsai World will create a “\(Library.defaultName)” folder here.",
            prompt: "Choose"
        )
    }

    /// Presents a folder picker and opens a valid Bonsai World Library.
    @discardableResult
    func openExistingLibraryUsingFolderPicker() async throws -> Library {
        let url = try await pickExistingLibraryFolder()
        return try openExistingLibrary(at: url)
    }

    /// Opens and validates a library at `url`. Does not create missing folders.
    @discardableResult
    func openExistingLibrary(at url: URL) throws -> Library {
        let didAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didAccess { url.stopAccessingSecurityScopedResource() }
        }

        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory),
              isDirectory.boolValue
        else {
            throw LibraryError.notADirectory
        }

        try storage.useLibraryRootURL(url, kind: .customFolder)
        try validateLibraryStructure()
        return try activateOpenedLibrary()
    }

    /// Opens the library at the current storage location after validation.
    @discardableResult
    func openExistingLibrary() throws -> Library {
        guard storage.libraryPackageExists() else {
            throw StorageError.libraryUnavailable
        }
        try validateLibraryStructure()
        return try activateOpenedLibrary()
    }

    /// Verifies required folders exist. Throws `LibraryError.invalidStructure` when incomplete.
    func validateLibraryStructure() throws {
        guard storage.libraryPackageExists() else {
            throw LibraryError.invalidStructure(missingFolders: LibraryPackageLayout.requiredRelativeFolders)
        }
        let missing = storage.missingRequiredFolders()
        if !missing.isEmpty {
            throw LibraryError.invalidStructure(missingFolders: missing)
        }
    }

    /// Switches the running app to another on-disk library package.
    @discardableResult
    func switchToLibrary(at url: URL) throws -> Library {
        let library = try openExistingLibrary(at: url)
        librarySessionRevision += 1
        return library
    }

    /// Reloads in-memory services after on-disk library contents change without switching packages.
    func notifyLibraryContentsChanged() {
        guard isLibraryReady else { return }
        librarySessionRevision += 1
    }

    /// Once per session: ask iCloud to fetch Thumbnails and Originals. Not on the 3s timer.
    func requestImageFoldersDownloadOnce() {
        guard !didRequestImageFoldersDownload else { return }
        guard storage.libraryLocationConfiguration.kind == .iCloudDrive else { return }
        guard let root = storage.libraryPackageRootURL else { return }
        didRequestImageFoldersDownload = true
        for relative in [
            LibraryPackageLayout.images,
            LibraryPackageLayout.imagesThumbnails,
            LibraryPackageLayout.imagesOriginals
        ] {
            UbiquitousDownload.request(root.appendingPathComponent(relative, isDirectory: true))
        }
    }

    /// Watches Trees.json and Images/Catalog.json. Does not fetch Originals on a timer.
    func startExternalLibraryRefresh(onChange: @escaping () -> Void) {
        onExternalLibraryChange = onChange
        guard externalRefreshTimer == nil else { return }
        externalContentStamp = externalLibraryStamp()
        let timer = Timer(timeInterval: 3, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refreshExternalLibraryIfChanged()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        externalRefreshTimer = timer
    }

    /// Re-reads iCloud photo files. Safe to call when the window becomes active.
    func refreshExternalLibraryIfChanged() {
        guard isLibraryReady else { return }
        guard storage.libraryLocationConfiguration.kind == .iCloudDrive else { return }
        if let wrote = storage.lastImageWriteAt, Date().timeIntervalSince(wrote) < 3 {
            externalContentStamp = externalLibraryStamp()
            return
        }
        let stamp = externalLibraryStamp()
        guard let stamp else { return }
        if externalContentStamp == nil {
            externalContentStamp = stamp
            return
        }
        guard stamp != externalContentStamp else { return }
        externalContentStamp = stamp
        onExternalLibraryChange?()
    }

    private var externalRefreshTimer: Timer?
    private var externalContentStamp: Date?
    private var onExternalLibraryChange: (() -> Void)?
    private var didRequestImageFoldersDownload = false

    /// Newest Trees.json or Images/Catalog.json. Does not walk Originals or ask iCloud to fetch Images.
    private func externalLibraryStamp() -> Date? {
        guard let root = storage.libraryPackageRootURL else { return nil }
        var dates: [Date] = []
        for relative in [LibraryPackageLayout.treesFileName, LibraryPackageLayout.imagesCatalogFileName] {
            let url = root.appendingPathComponent(relative)
            if let date = try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate {
                dates.append(date)
            }
        }
        return dates.max()
    }

    /// Creates any missing folders on an already-selected library (repair).
    func verifyLibraryStructure() throws {
        try storage.ensureLibraryFolderStructure()
    }

    // MARK: - Private

    private func activateOpenedLibrary() throws -> Library {
        try validateLibraryStructure()

        if let library = try loadManifest() {
            currentLibrary = library
            isLibraryReady = true
            return library
        }

        let library = Library(
            libraryName: Library.defaultName,
            libraryLocation: storage.libraryLocationConfiguration,
            createdDate: .now,
            version: Library.currentVersion
        )
        try saveManifest(library)
        currentLibrary = library
        isLibraryReady = true
        return library
    }

    private func saveManifest(_ library: Library) throws {
        let data = try JSONEncoder().encode(library)
        try storage.saveLibraryMetadata(data)
    }

    private func loadManifest() throws -> Library? {
        guard let data = try storage.loadLibraryMetadata() else { return nil }
        return try JSONDecoder().decode(Library.self, from: data)
    }

    private func pickDirectory(title: String, message: String, prompt: String) async throws -> URL {
        do {
            return try await directoryPicker.pickDirectory(title: title, message: message, prompt: prompt)
        } catch is DirectoryPickingCancelled {
            throw LibraryError.folderPickerCancelled
        }
    }
}
