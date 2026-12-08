//
//  JournalService.swift
//  Bonsai World
//
//  Tree-scoped journal notes. Timeline and Tree History are consumers.
//

import Foundation
import Observation

enum JournalServiceError: Error, LocalizedError, Sendable {
    case emptyText

    var errorDescription: String? {
        switch self {
        case .emptyText:
            return "Write a journal note before saving."
        }
    }
}

@Observable
@MainActor
final class JournalService {
    private var journalRepository: JournalRepository

    @ObservationIgnored weak var cloudSyncApplier: MacLibraryCloudSyncApplier?
    @ObservationIgnored private var isApplyingCloudKit = false

    private(set) var entries: [JournalEntry] = []
    private(set) var revision: Int = 0

    init(journalRepository: JournalRepository? = nil) {
        self.journalRepository = journalRepository ?? PreviewJournalRepository()
        entries = self.journalRepository.getAllEntries()
    }

    func attachLibraryJournalRepository(_ repository: JournalRepository) {
        journalRepository = repository
        entries = repository.getAllEntries()
        revision += 1
    }

    /// Newest first.
    func history(for treeID: UUID) -> [JournalEntry] {
        _ = revision
        return entries
            .filter { $0.treeID == treeID }
            .sorted { $0.recordedAt > $1.recordedAt }
    }

    @discardableResult
    func registerEntry(
        treeID: UUID,
        recordedAt: Date = .now,
        text: String,
        isBeforeOwnership: Bool = false
    ) throws -> JournalEntry {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw JournalServiceError.emptyText }

        let entry = JournalEntry(
            treeID: treeID,
            recordedAt: recordedAt,
            text: trimmed,
            isBeforeOwnership: isBeforeOwnership
        )
        try journalRepository.createEntry(entry)
        entries.append(entry)
        revision += 1
        noteCloudKitChange(id: entry.id)
        return entry
    }

    @discardableResult
    func updateEntry(_ entry: JournalEntry) throws -> JournalEntry {
        var updated = entry
        updated.modifiedDate = .now
        let saved = try journalRepository.updateEntry(updated)
        if let index = entries.firstIndex(where: { $0.id == saved.id }) {
            entries[index] = saved
        }
        revision += 1
        noteCloudKitChange(id: saved.id)
        return saved
    }

    func deleteEntry(id: UUID) throws {
        try journalRepository.deleteEntry(id: id)
        entries.removeAll { $0.id == id }
        revision += 1
        noteCloudKitChange(id: id, deleted: true)
    }

    /// Merges Journal entries from CloudKit (last write wins on `modifiedDate`). Does not re-enqueue.
    func applyRemoteJournalEntries(upserts: [JournalEntry], deletedIDs: [UUID]) {
        isApplyingCloudKit = true
        defer {
            isApplyingCloudKit = false
            entries = journalRepository.getAllEntries()
            revision += 1
        }
        for id in deletedIDs where journalRepository.getEntry(id: id) != nil {
            try? journalRepository.deleteEntry(id: id)
        }
        for remote in upserts {
            if let local = journalRepository.getEntry(id: remote.id) {
                guard remote.modifiedDate >= local.modifiedDate else { continue }
                var comparable = remote
                comparable.modifiedDate = local.modifiedDate
                if comparable == local { continue }
                _ = try? journalRepository.updateEntry(remote)
            } else {
                _ = try? journalRepository.createEntry(remote)
            }
        }
    }

    private func noteCloudKitChange(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        cloudSyncApplier?.noteLocalJournalEntry(id: id, deleted: deleted)
    }
}
