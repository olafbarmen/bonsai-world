//
//  LibraryEmptyPersonalService.swift
//  Bonsai World
//
//  Empty Personal Library — clears grower belongings; keeps knowledge / reference / brands.
//

import Foundation

enum LibraryEmptyPersonalError: Error, LocalizedError, Sendable {
    case libraryUnavailable
    case writeFailed(String)

    var errorDescription: String? {
        switch self {
        case .libraryUnavailable:
            return "No library is open."
        case .writeFailed(let detail):
            return "Could not write empty catalogs (\(detail))."
        }
    }
}

/// Wipes personal catalogs, image/document bytes, and user profile fields for a clean test start.
@MainActor
enum LibraryEmptyPersonalService {
    /// Confirmation phrase the grower must type exactly.
    static let confirmationPhrase = "EMPTY"

    static func emptyPersonalLibrary(
        storage: StorageService,
        libraryService: LibraryService,
        userProfile: UserProfileStore,
        treeService: TreeService
    ) throws {
        guard storage.libraryPackageExists(),
              storage.libraryPackageRootURL != nil else {
            throw LibraryEmptyPersonalError.libraryUnavailable
        }

        // Catalogs first — never block the wipe on slow / failing image folder clears
        // (Internal SSD often symlinks Originals into iCloud).
        try writeEmptyPersonalCatalogs(storage: storage)

        clearPersonalMediaFoldersBestEffort(storage: storage)

        try storage.ensureLibraryFolderStructure()
        userProfile.resetPersonalProfileForEmptyLibrary()

        // Bypass “refuse empty over non-empty memory” — Empty Personal is intentional.
        treeService.adoptDiskCatalogAfterIntentionalEmpty()

        libraryService.notifyLibraryContentsChanged()
    }

    private static func writeEmptyPersonalCatalogs(storage: StorageService) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        func save(_ value: some Encodable, relativePath: String) throws {
            do {
                let data = try encoder.encode(value)
                // Intentional wipe — bypass empty-overwrite guard.
                try storage.savePackageFile(
                    relativePath: relativePath,
                    data: data,
                    allowEmptyOverwrite: true
                )
            } catch {
                throw LibraryEmptyPersonalError.writeFailed(
                    "\(relativePath): \(error.localizedDescription)"
                )
            }
        }

        let emptyTreesData: Data
        do {
            emptyTreesData = try LibraryTreesCatalog.encode([])
        } catch {
            throw LibraryEmptyPersonalError.writeFailed(
                "\(LibraryPackageLayout.treesFileName): \(error.localizedDescription)"
            )
        }
        do {
            try storage.savePackageFile(
                relativePath: LibraryPackageLayout.treesFileName,
                data: emptyTreesData,
                allowEmptyOverwrite: true
            )
        } catch {
            throw LibraryEmptyPersonalError.writeFailed(
                "\(LibraryPackageLayout.treesFileName): \(error.localizedDescription)"
            )
        }

        // Drive ZIP / stamp / lease heal is retired when CloudKit record sync is on (P1).
        if !LibraryCloudSyncEngine.isEnabled {
            do {
                let zipData = try LibraryTreesCatalogZip.makeArchive(treesJSON: emptyTreesData)
                try storage.savePackageFile(
                    relativePath: LibraryPackageLayout.treesCatalogZipFileName,
                    data: zipData,
                    allowEmptyOverwrite: true
                )
            } catch {
                throw LibraryEmptyPersonalError.writeFailed(
                    "\(LibraryPackageLayout.treesCatalogZipFileName): \(error.localizedDescription)"
                )
            }

            let stamp = LibraryCatalogSyncStamp.make(
                from: [],
                deviceName: Host.current().localizedName ?? "Mac"
            )
            do {
                let stampData = try LibraryTreesCatalog.makeEncoder().encode(stamp)
                try storage.savePackageFile(
                    relativePath: LibraryPackageLayout.catalogSyncStampFileName,
                    data: stampData,
                    allowEmptyOverwrite: true
                )
            } catch {
                throw LibraryEmptyPersonalError.writeFailed(
                    "\(LibraryPackageLayout.catalogSyncStampFileName): \(error.localizedDescription)"
                )
            }
            let lease = LibraryWriterLease(
                deviceName: Host.current().localizedName ?? "Mac",
                treeCount: 0,
                myTreesCount: 0
            )
            do {
                let leaseData = try JSONEncoder().encode(lease)
                try storage.savePackageFile(
                    relativePath: BonsaiWorldICloudLibrary.writerLeaseRelativePath,
                    data: leaseData,
                    allowEmptyOverwrite: true
                )
            } catch {
                throw LibraryEmptyPersonalError.writeFailed(
                    "\(BonsaiWorldICloudLibrary.writerLeaseRelativePath): \(error.localizedDescription)"
                )
            }
        }

        try save(LibraryCollectionsFile(), relativePath: LibraryPackageLayout.collectionsFileName)
        try save(LibraryPotsFile(), relativePath: LibraryPackageLayout.potsFileName)
        try save(LibraryDisplayTablesFile(), relativePath: LibraryPackageLayout.displayTablesFileName)
        try save(LibraryGreenhousesFile(), relativePath: LibraryPackageLayout.greenhousesFileName)
        try save(LibraryYamadoriFile(), relativePath: LibraryPackageLayout.yamadoriFileName)
        try save(LibraryProjectsFile(), relativePath: LibraryPackageLayout.projectsFileName)
        try save(LibrarySeedBatchesFile(), relativePath: LibraryPackageLayout.seedBatchesFileName)
        try save(
            LibraryNurseryPropagationFile(),
            relativePath: LibraryPackageLayout.nurseryPropagationProjectsFileName
        )
        try save(LibraryWorkFile(), relativePath: LibraryPackageLayout.workFileName)
        try save(LibraryJournalFile(), relativePath: LibraryPackageLayout.journalFileName)
        try save(LibraryTaskFile(), relativePath: LibraryPackageLayout.tasksFileName)
        try save(LibraryScheduleFile(), relativePath: LibraryPackageLayout.schedulesFileName)
        try save(LibrarySoilStockFile(), relativePath: LibraryPackageLayout.soilStockFileName)
        try save(
            LibraryInventoryStockFile(),
            relativePath: LibraryPackageLayout.inventoryStockFileName
        )
        try save(LibraryMediaCatalogFile(), relativePath: LibraryPackageLayout.mediaLibraryFileName)
        try save(LibrarySimpleCatalogFile(), relativePath: LibraryPackageLayout.simpleCatalogFileName)
        try save(LibraryLocationsFile(), relativePath: LibraryPackageLayout.locationsFileName)
        try save(LibraryGardensFile(), relativePath: LibraryPackageLayout.gardensFileName)
        try save(
            LibraryUserProfileFile(name: "", email: "", language: .english, profileImageID: nil),
            relativePath: LibraryPackageLayout.userProfileFileName
        )
        try save(TreePhotoIndex(), relativePath: LibraryPackageLayout.treePhotoIndexFileName)
        try save(
            TreeMeasurementHistoryFile(),
            relativePath: LibraryPackageLayout.treeMeasurementHistoryFileName
        )
        try save(BonsaiNameSequenceFile(), relativePath: LibraryPackageLayout.bonsaiNameSequencesFileName)

        try save([ImageAsset](), relativePath: LibraryPackageLayout.imagesCatalogFileName)
        try save(
            [ImagePresentationMetadata](),
            relativePath: LibraryPackageLayout.imagesPresentationsFileName
        )

        struct EmptyPhotoSSOT: Encodable {
            var treeIsPhotoSourceOfTruth = true
        }
        try save(EmptyPhotoSSOT(), relativePath: LibraryPackageLayout.treePhotoSSOTStateFileName)
    }

    /// Best-effort media wipe. Symlinked iCloud folders must not abort catalog emptying.
    private static func clearPersonalMediaFoldersBestEffort(storage: StorageService) {
        guard let root = storage.libraryPackageRootURL else { return }
        let fileManager = FileManager.default
        for folder in LibraryPackageLayout.personalContentFolderRelativePaths {
            let url = root.appendingPathComponent(folder, isDirectory: true)
            do {
                try clearDirectoryContents(at: url, fileManager: fileManager)
            } catch {
                print(
                    "Bonsai World: Empty Personal could not clear \(folder) — \(error.localizedDescription)"
                )
            }
        }
    }

    private static func clearDirectoryContents(at directory: URL, fileManager: FileManager) throws {
        var isDirectory: ObjCBool = false
        guard fileManager.fileExists(atPath: directory.path, isDirectory: &isDirectory),
              isDirectory.boolValue
        else { return }
        let items = try fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )
        for item in items {
            try? fileManager.removeItem(at: item)
        }
    }
}
