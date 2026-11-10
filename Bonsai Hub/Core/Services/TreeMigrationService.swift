//
//  TreeMigrationService.swift
//  Bonsai World
//
//  One-time migration from PreviewTreeRepository seed catalog to
//  Database/Trees.json. Orchestration only — persistence stays in
//  LibraryTreeRepository.
//

import Foundation

/// First-run tree catalog. New libraries start empty.
/// The development seed in OlafDevelopmentTrees.json is never copied in.
@MainActor
enum TreeMigrationService {

    enum Result: Sendable, Equatable {
        /// No active library — migration deferred.
        case skippedLibraryNotReady
        /// `Database/Trees.json` already present.
        case notRequired
        /// Empty catalog written and verified.
        case migrated(treeCount: Int)
        /// Write or verification failed; catalog file rolled back when needed.
        case failed
    }

    /// Never seeds an empty Trees.json on open. Empty catalogs are created only by
    /// explicit Create / Empty Personal / Continue with empty library (allowEmptyOverwrite).
    static func migrateIfNeeded(
        storage: StorageService,
        libraryReady: Bool,
        libraryRepository: LibraryTreeRepository,
        bonsaiNameSequences: BonsaiNameSequenceStore
    ) -> Result {
        guard libraryReady else {
            return .skippedLibraryNotReady
        }
        _ = storage
        _ = libraryRepository
        _ = bonsaiNameSequences
        return .notRequired
    }

    /// Whether `Database/Trees.json` is on disk. An iCloud placeholder counts as present.
    static func persistentCatalogExists(in storage: StorageService) -> Bool {
        storage.packageFileExists(relativePath: LibraryPackageLayout.treesFileName)
    }

    // MARK: - Private

    private static func verifyPersistedCatalog(
        in storage: StorageService,
        libraryRepository: LibraryTreeRepository,
        expectedCount: Int,
        expectedIDs: Set<UUID>
    ) -> Bool {
        guard persistentCatalogExists(in: storage) else {
            return false
        }

        let loaded = libraryRepository.getAllTrees()
        guard loaded.count == expectedCount else {
            return false
        }

        return Set(loaded.map(\.id)) == expectedIDs
    }
}
