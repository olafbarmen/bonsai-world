//
//  BonsaiNameSequenceStore.swift
//  Bonsai World
//
//  Persists per-species Bonsai Name sequence high-water marks in the library package.
//  Marks follow remaining trees (In Care + Former). Delete frees a number; disposal does not.
//

import Foundation
import Observation

/// On-disk envelope for `Database/BonsaiNameSequences.json`.
struct BonsaiNameSequenceFile: Codable, Hashable, Sendable {
    /// Highest sequence still in use per species ID. Keys are species UUIDs.
    var highWaterBySpeciesID: [UUID: Int]

    init(highWaterBySpeciesID: [UUID: Int] = [:]) {
        self.highWaterBySpeciesID = highWaterBySpeciesID
    }
}

/// Library-backed Bonsai Name sequence high-water marks.
@Observable
@MainActor
final class BonsaiNameSequenceStore {
    private var highWaterBySpeciesID: [UUID: Int] = [:]
    private let storage: StorageService
    private var libraryPersistenceEnabled: Bool

    init(storage: StorageService, libraryPersistenceEnabled: Bool = false) {
        self.storage = storage
        self.libraryPersistenceEnabled = libraryPersistenceEnabled
        reload()
    }

    /// Enables writing to the library package (after First Launch Wizard completes).
    func setLibraryPersistenceEnabled(_ enabled: Bool) {
        libraryPersistenceEnabled = enabled
        if enabled {
            persist()
        }
    }

    func reload() {
        do {
            guard let data = try storage.loadPackageFile(
                relativePath: LibraryPackageLayout.bonsaiNameSequencesFileName
            ) else {
                highWaterBySpeciesID = [:]
                return
            }
            let decoder = JSONDecoder()
            let file = try decoder.decode(BonsaiNameSequenceFile.self, from: data)
            highWaterBySpeciesID = file.highWaterBySpeciesID
        } catch {
            highWaterBySpeciesID = [:]
        }
    }

    /// Next available sequence for a species (does not consume or persist).
    func nextSequence(forSpecies speciesID: UUID, existingTrees: [Tree]) -> Int {
        TreeNamingService.nextSequence(
            forSpecies: speciesID,
            existingTrees: existingTrees
        )
    }

    /// Records a sequence from a tree's permanent Bonsai Name, if parseable.
    func noteTree(_ tree: Tree) {
        guard let speciesID = tree.speciesID,
              let sequence = TreeNamingService.parseBonsaiNameSequence(tree.bonsaiName)
        else { return }
        noteSequence(speciesID: speciesID, sequence: sequence)
    }

    /// Raises the high-water mark for a species. Never lowers existing values.
    func noteSequence(speciesID: UUID, sequence: Int) {
        guard sequence > 0 else { return }
        let current = highWaterBySpeciesID[speciesID] ?? 0
        guard sequence > current else { return }
        highWaterBySpeciesID[speciesID] = sequence
        persist()
    }

    /// Sets high-water marks from remaining trees. Lowers when a deleted tree freed a number.
    func reconcile(with trees: [Tree]) {
        // Sequence high-water only moves up — never wipe marks when the tree list is empty/unread.
        var next = highWaterBySpeciesID
        var changed = false
        for tree in trees {
            guard let speciesID = tree.speciesID,
                  let sequence = TreeNamingService.parseBonsaiNameSequence(tree.bonsaiName)
            else { continue }
            let previous = next[speciesID] ?? 0
            if sequence > previous {
                next[speciesID] = sequence
                changed = true
            }
        }
        guard changed else { return }
        highWaterBySpeciesID = next
        persist()
    }

    // MARK: - Private

    private func persist() {
        guard libraryPersistenceEnabled else { return }
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let file = BonsaiNameSequenceFile(highWaterBySpeciesID: highWaterBySpeciesID)
            let data = try encoder.encode(file)
            try storage.savePackageFile(
                relativePath: LibraryPackageLayout.bonsaiNameSequencesFileName,
                data: data
            )
        } catch {
            // Best-effort persistence.
        }
    }
}
