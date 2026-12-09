//
//  EconomyLedgerService.swift
//  Bonsai World
//
//  Mac Economy ledger repository + service. Models live in BonsaiCore.
//

import Foundation
import Observation

@MainActor
protocol EconomyLedgerRepository: AnyObject {
    func getAll() -> [EconomyLedgerEntry]
    func get(id: UUID) -> EconomyLedgerEntry?
    @discardableResult
    func create(_ entry: EconomyLedgerEntry) throws -> EconomyLedgerEntry
    @discardableResult
    func update(_ entry: EconomyLedgerEntry) throws -> EconomyLedgerEntry
    func delete(id: UUID) throws
}

@MainActor
final class LibraryEconomyLedgerRepository: EconomyLedgerRepository {
    private let storage: StorageService
    private var entries: [EconomyLedgerEntry] = []
    private var didLoad = false

    init(storage: StorageService) { self.storage = storage }

    func getAll() -> [EconomyLedgerEntry] {
        ensureLoaded(); return entries
    }

    func get(id: UUID) -> EconomyLedgerEntry? {
        ensureLoaded(); return entries.first { $0.id == id }
    }

    func create(_ entry: EconomyLedgerEntry) throws -> EconomyLedgerEntry {
        ensureLoaded()
        entries.append(entry)
        try persist()
        return entry
    }

    func update(_ entry: EconomyLedgerEntry) throws -> EconomyLedgerEntry {
        ensureLoaded()
        guard let index = entries.firstIndex(where: { $0.id == entry.id }) else {
            throw LibraryCatalogRepositoryError.notFound(entry.id)
        }
        entries[index] = entry
        try persist()
        return entry
    }

    func delete(id: UUID) throws {
        ensureLoaded()
        entries.removeAll { $0.id == id }
        try persist()
    }

    private func ensureLoaded() {
        guard !didLoad else { return }
        didLoad = true
        do {
            guard let data = try storage.loadPackageFile(
                relativePath: LibraryPackageLayout.economyLedgerFileName
            ), !data.isEmpty else { return }
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            entries = try decoder.decode(LibraryEconomyLedgerFile.self, from: data).entries
        } catch {
            entries = []
        }
    }

    private func persist() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(LibraryEconomyLedgerFile(entries: entries))
        try storage.savePackageFile(
            relativePath: LibraryPackageLayout.economyLedgerFileName,
            data: data
        )
    }
}

@MainActor
final class PreviewEconomyLedgerRepository: EconomyLedgerRepository {
    private var entries: [EconomyLedgerEntry] = []
    func getAll() -> [EconomyLedgerEntry] { entries }
    func get(id: UUID) -> EconomyLedgerEntry? { entries.first { $0.id == id } }
    func create(_ entry: EconomyLedgerEntry) throws -> EconomyLedgerEntry {
        entries.append(entry); return entry
    }
    func update(_ entry: EconomyLedgerEntry) throws -> EconomyLedgerEntry {
        guard let i = entries.firstIndex(where: { $0.id == entry.id }) else {
            throw LibraryCatalogRepositoryError.notFound(entry.id)
        }
        entries[i] = entry; return entry
    }
    func delete(id: UUID) throws { entries.removeAll { $0.id == id } }
}

@Observable
@MainActor
final class EconomyLedgerService {
    private var repository: any EconomyLedgerRepository
    private(set) var entries: [EconomyLedgerEntry] = []

    init(repository: any EconomyLedgerRepository) {
        self.repository = repository
        reload()
    }

    func attachRepository(_ repository: any EconomyLedgerRepository) {
        self.repository = repository
        reload()
    }

    private func reload() {
        entries = repository.getAll().sorted { $0.updatedAt > $1.updatedAt }
    }

    func entries(kind: EconomyLedgerKind) -> [EconomyLedgerEntry] {
        entries.filter { $0.kind == kind }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    func entry(id: UUID) -> EconomyLedgerEntry? {
        entries.first { $0.id == id }
    }

    @discardableResult
    func upsert(_ entry: EconomyLedgerEntry) throws -> EconomyLedgerEntry {
        let trimmed = entry.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw LibraryCatalogRepositoryError.invalid("Enter a name.")
        }
        var saved = entry
        saved.title = trimmed
        saved.notes = entry.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        saved.updatedAt = .now
        if repository.get(id: entry.id) == nil {
            saved.createdAt = .now
            let created = try repository.create(saved)
            reload()
            return created
        }
        let updated = try repository.update(saved)
        reload()
        return updated
    }

    func delete(id: UUID) throws {
        try repository.delete(id: id)
        reload()
    }
}
