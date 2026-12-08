//
//  LibraryTreeRepository.swift
//  Bonsai World
//
//  TreeRepository backed by Database/Trees.json in the library package.
//
//  deleteTree is a low-level catalog primitive for accidental / duplicate
//  correction only (Blueprint §4.5). End-of-ownership and end-of-life must
//  preserve the Tree via disposal / lifecycle fields on updateTree — never delete.
//

import Foundation
import Observation

/// Errors from library tree catalog persistence.
enum LibraryTreeRepositoryError: Error, LocalizedError, Sendable {
    case encodeFailed
    case writeFailed(String)
    case foreignWriterActive(String)
    case catalogUnreadable(String)

    var errorDescription: String? {
        switch self {
        case .encodeFailed:
            return "The tree catalog could not be encoded."
        case .writeFailed(let detail):
            return "The tree catalog could not be saved (\(detail))."
        case .foreignWriterActive(let message):
            return message
        case .catalogUnreadable(let detail):
            return "The tree catalog could not be read (\(detail))."
        }
    }
}

/// Result of reading `Database/Trees.json`. Dataless / locked iCloud is not “no trees”.
enum TreesCatalogRead: Sendable {
    case missing
    case loaded([Tree])
    case unreadable(String)
}

/// Library-backed `TreeRepository` implementation.
@Observable
@MainActor
final class LibraryTreeRepository: TreeRepository {
    private let storage: StorageService

    init(storage: StorageService) {
        self.storage = storage
    }

    // MARK: - Reads

    func getAllTrees() -> [Tree] {
        switch readTreesCatalog() {
        case .loaded(let trees):
            return trees
        case .missing:
            return []
        case .unreadable(let detail):
            print("Bonsai World: Trees.json unreadable: \(detail)")
            return []
        }
    }

    /// Distinguishes a real empty catalog from an iCloud read miss.
    func readTreesCatalog() -> TreesCatalogRead {
        do {
            guard let data = try storage.loadPackageFile(
                relativePath: LibraryTreesCatalog.relativePath
            ) else {
                if treesFileExistsOnDisk() {
                    return .unreadable("iCloud has not materialized Trees.json")
                }
                return .missing
            }
            if data.isEmpty {
                return .unreadable("Trees.json is empty")
            }
            return .loaded(try LibraryTreesCatalog.decode(data))
        } catch {
            return .unreadable(error.localizedDescription)
        }
    }

    func getTree(id: UUID) -> Tree? {
        getAllTrees().first { $0.id == id }
    }

    // MARK: - Writes

    @discardableResult
    func createTree(_ tree: Tree) throws -> Tree {
        var trees = try treesForWrite()
        if trees.contains(where: { $0.id == tree.id }) {
            throw TreeRepositoryError.invalidTree("A tree with this id already exists.")
        }

        var inserted = tree
        if inserted.createdDate == .distantPast {
            inserted.createdDate = .now
        }
        if inserted.modifiedDate == .distantPast {
            inserted.modifiedDate = .now
        }
        trees.append(inserted)

        do {
            try persistAllTreesToDisk(trees)
        } catch let error as LibraryTreeRepositoryError {
            throw TreeRepositoryError.invalidTree(error.localizedDescription)
        }

        return inserted
    }

    @discardableResult
    func updateTree(_ tree: Tree) throws -> Tree {
        var trees = try treesForWrite()
        guard let index = trees.firstIndex(where: { $0.id == tree.id }) else {
            throw TreeRepositoryError.notFound(tree.id)
        }

        let existing = trees[index]
        // Stale in-memory tree must not clobber a newer disk row (phone/Mac race).
        if tree.modifiedDate < existing.modifiedDate {
            return existing
        }

        var updated = tree
        updated.id = existing.id
        if existing.yamadoriNursery, !tree.yamadoriNursery {
            updated.bonsaiName = tree.bonsaiName.trimmingCharacters(in: .whitespacesAndNewlines)
            updated.yamadoriNursery = false
        } else {
            // Permanent registry code — never overwritten from an incoming draft.
            updated.bonsaiName = existing.bonsaiName
            updated.yamadoriNursery = existing.yamadoriNursery
        }
        updated.createdDate = existing.createdDate
        // Callers set `.now` for local edits; CloudKit keeps the remote stamp.
        updated.modifiedDate = tree.modifiedDate
        trees[index] = updated

        do {
            try persistAllTreesToDisk(trees)
        } catch let error as LibraryTreeRepositoryError {
            throw TreeRepositoryError.invalidTree(error.localizedDescription)
        }

        return updated
    }

    /// CloudKit batch merge — one catalog write. Preserves each remote `modifiedDate`.
    func applyCloudKitBatch(upserts: [Tree], deleteIDs: [UUID]) throws {
        var trees = try treesForWrite()
        var changed = false

        if !deleteIDs.isEmpty {
            let deleteSet = Set(deleteIDs)
            let before = trees.count
            trees.removeAll { deleteSet.contains($0.id) }
            if trees.count != before {
                changed = true
            }
        }

        for remote in upserts {
            if let index = trees.firstIndex(where: { $0.id == remote.id }) {
                let existing = trees[index]
                // Strict newer — equal stamps are already on disk (avoids rewrite storms).
                guard remote.modifiedDate > existing.modifiedDate else { continue }

                var updated = remote
                updated.id = existing.id
                if existing.yamadoriNursery, !remote.yamadoriNursery {
                    updated.bonsaiName = remote.bonsaiName.trimmingCharacters(in: .whitespacesAndNewlines)
                    updated.yamadoriNursery = false
                } else {
                    updated.bonsaiName = existing.bonsaiName
                    updated.yamadoriNursery = existing.yamadoriNursery
                }
                updated.createdDate = existing.createdDate
                trees[index] = updated
                changed = true
            } else {
                var inserted = remote
                if inserted.createdDate == .distantPast {
                    inserted.createdDate = .now
                }
                if inserted.modifiedDate == .distantPast {
                    inserted.modifiedDate = .now
                }
                trees.append(inserted)
                changed = true
            }
        }

        guard changed else { return }

        do {
            try persistAllTreesToDisk(trees, mergeWithDisk: false)
        } catch let error as LibraryTreeRepositoryError {
            throw TreeRepositoryError.invalidTree(error.localizedDescription)
        }
    }

    /// Patches photo membership from the on-disk row — does not replace Season or other fields.
    func patchPhotoMembership(
        treeID: UUID,
        primaryImageID: UUID?,
        imageIDs: [UUID]
    ) throws {
        var trees = try treesForWrite()
        guard let index = trees.firstIndex(where: { $0.id == treeID }) else {
            throw TreeRepositoryError.notFound(treeID)
        }
        trees[index].primaryImageID = primaryImageID
        trees[index].imageIDs = imageIDs
        // Keep modifiedDate — index backfill is not a grower edit (S3).
        do {
            try persistAllTreesToDisk(trees)
        } catch let error as LibraryTreeRepositoryError {
            throw TreeRepositoryError.invalidTree(error.localizedDescription)
        }
    }

    /// Renames Bonsai Name on the disk row only (XXX migration) — preserves Season etc.
    func patchBonsaiName(treeID: UUID, bonsaiName: String) throws {
        var trees = try treesForWrite()
        guard let index = trees.firstIndex(where: { $0.id == treeID }) else {
            throw TreeRepositoryError.notFound(treeID)
        }
        trees[index].bonsaiName = bonsaiName
        trees[index].modifiedDate = .now
        do {
            try persistAllTreesToDisk(trees)
        } catch let error as LibraryTreeRepositoryError {
            throw TreeRepositoryError.invalidTree(error.localizedDescription)
        }
    }

    func repairBotanicalIdentities(_ trees: [Tree]) throws {
        var catalog = try treesForWrite()
        let incoming = Dictionary(uniqueKeysWithValues: trees.map { ($0.id, $0) })
        var changed = false

        for index in catalog.indices {
            guard let repaired = incoming[catalog[index].id] else { continue }
            let existing = catalog[index]
            guard existing.genusID != repaired.genusID
                || existing.speciesID != repaired.speciesID
                || existing.cultivarID != repaired.cultivarID
            else {
                continue
            }
            catalog[index].genusID = repaired.genusID
            catalog[index].speciesID = repaired.speciesID
            catalog[index].cultivarID = repaired.cultivarID
            catalog[index].modifiedDate = .now
            changed = true
        }

        if changed {
            try persistAllTreesToDisk(catalog)
        }
    }

    /// Physically removes a Tree from the catalog.
    ///
    /// **Product rule (Blueprint §4.5):** call only for accidental registration or
    /// duplicate-record correction (development / invalid data). Sold, gifted, dead,
    /// and lost outcomes must keep the Tree and record disposal via ``updateTree``.
    func deleteTree(id: UUID) throws {
        var trees = try treesForWrite()
        guard trees.contains(where: { $0.id == id }) else {
            throw TreeRepositoryError.notFound(id)
        }

        trees.removeAll { $0.id == id }

        do {
            // Intentional delete must not merge — merge keeps disk-only trees and
            // would resurrect the row we just removed.
            try persistAllTreesToDisk(trees, mergeWithDisk: false)
        } catch let error as LibraryTreeRepositoryError {
            throw TreeRepositoryError.invalidTree(error.localizedDescription)
        }
    }

    /// Replaces the entire on-disk catalog in one atomic write.
    func replaceCatalog(with trees: [Tree]) throws {
        try persistAllTreesToDisk(trees, mergeWithDisk: false)
    }

    /// Removes `Database/Trees.json` when present.
    func discardPersistedCatalog() throws {
        try storage.deletePackageFile(relativePath: LibraryPackageLayout.treesFileName)
    }

    // MARK: - Private

    private func treesForWrite() throws -> [Tree] {
        switch readTreesCatalog() {
        case .loaded(let trees):
            return trees
        case .missing:
            return []
        case .unreadable(let detail):
            throw LibraryTreeRepositoryError.catalogUnreadable(detail)
        }
    }

    private func treesFileExistsOnDisk() -> Bool {
        guard let root = storage.libraryPackageRootURL else { return false }
        let url = root.appendingPathComponent(LibraryTreesCatalog.relativePath, isDirectory: false)
        return FileManager.default.fileExists(atPath: url.path)
    }

    /// Encodes and writes the full tree catalog to `Database/Trees.json`.
    ///
    /// When `mergeWithDisk` is true (default), merges with a fresh disk read
    /// (last-write-wins per tree) so a stale in-memory catalog cannot drop peers.
    /// Pass `false` for intentional delete / full replace.
    /// Honours the iCloud writer lease (S3).
    private func persistAllTreesToDisk(_ trees: [Tree], mergeWithDisk: Bool = true) throws {
        do {
            try storage.beginLibraryCatalogWrite()
        } catch let StorageError.foreignWriterActive(message) {
            throw LibraryTreeRepositoryError.foreignWriterActive(message)
        } catch {
            throw LibraryTreeRepositoryError.writeFailed(error.localizedDescription)
        }

        let toWrite: [Tree]
        if mergeWithDisk {
            let disk = try treesForWrite()
            toWrite = LibraryTreeCatalogMerge.merge(disk: disk, proposed: trees)
        } else {
            toWrite = trees
        }

        let data: Data
        do {
            data = try LibraryTreesCatalog.encode(toWrite)
        } catch {
            throw LibraryTreeRepositoryError.encodeFailed
        }

        do {
            try storage.savePackageFile(
                relativePath: LibraryTreesCatalog.relativePath,
                data: data
            )
        } catch {
            throw LibraryTreeRepositoryError.writeFailed(error.localizedDescription)
        }

        // Drive ZIP / stamp / lease heal is retired when CloudKit record sync is on (P1).
        guard !LibraryCloudSyncEngine.isEnabled else { return }

        do {
            let zipData = try LibraryTreesCatalogZip.makeArchive(treesJSON: data)
            try storage.savePackageFile(
                relativePath: LibraryPackageLayout.treesCatalogZipFileName,
                data: zipData
            )
        } catch {
            print("Bonsai World: could not write TreesCatalog.zip: \(error.localizedDescription)")
        }

        let stamp = LibraryCatalogSyncStamp.make(
            from: toWrite,
            deviceName: Host.current().localizedName ?? "Mac"
        )
        do {
            let stampData = try LibraryTreesCatalog.makeEncoder().encode(stamp)
            try storage.savePackageFile(
                relativePath: LibraryPackageLayout.catalogSyncStampFileName,
                data: stampData
            )
        } catch {
            print("Bonsai World: could not write CatalogSyncStamp: \(error.localizedDescription)")
        }
        storage.touchWriterLease(treeCount: stamp.treeCount, myTreesCount: stamp.myTreesCount)
    }
}
