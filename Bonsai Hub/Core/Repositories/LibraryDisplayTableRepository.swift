//
//  LibraryDisplayTableRepository.swift
//  Bonsai World
//
//  DisplayTableRepository backed by Database/DisplayTables.json.
//

import Foundation
import Observation

struct LibraryDisplayTablesFile: Codable, Hashable, Sendable {
    var tables: [DisplayTable]

    init(tables: [DisplayTable] = []) {
        self.tables = tables
    }
}

enum LibraryDisplayTableRepositoryError: Error, LocalizedError, Sendable {
    case encodeFailed
    case writeFailed(String)

    var errorDescription: String? {
        switch self {
        case .encodeFailed:
            return "The tables catalog could not be encoded."
        case .writeFailed(let detail):
            return "The tables catalog could not be saved (\(detail))."
        }
    }
}

@Observable
@MainActor
final class LibraryDisplayTableRepository: DisplayTableRepository {
    private let storage: StorageService

    init(storage: StorageService) {
        self.storage = storage
    }

    func getAllDisplayTables() -> [DisplayTable] {
        loadFromDisk()
    }

    func getDisplayTable(id: UUID) -> DisplayTable? {
        loadFromDisk().first { $0.id == id }
    }

    @discardableResult
    func createDisplayTable(_ table: DisplayTable) throws -> DisplayTable {
        var tables = loadFromDisk()
        if tables.contains(where: { $0.id == table.id }) {
            throw DisplayTableRepositoryError.invalidTable("A table with this id already exists.")
        }
        tables.append(table)
        try persist(tables)
        return table
    }

    @discardableResult
    func updateDisplayTable(_ table: DisplayTable) throws -> DisplayTable {
        var tables = loadFromDisk()
        guard let index = tables.firstIndex(where: { $0.id == table.id }) else {
            throw DisplayTableRepositoryError.notFound(table.id)
        }
        tables[index] = table
        try persist(tables)
        return table
    }

    func deleteDisplayTable(id: UUID) throws {
        var tables = loadFromDisk()
        guard tables.contains(where: { $0.id == id }) else {
            throw DisplayTableRepositoryError.notFound(id)
        }
        tables.removeAll { $0.id == id }
        try persist(tables)
    }

    private func loadFromDisk() -> [DisplayTable] {
        do {
            guard let data = try storage.loadPackageFile(
                relativePath: LibraryPackageLayout.displayTablesFileName
            ) else {
                return []
            }
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(LibraryDisplayTablesFile.self, from: data).tables
        } catch {
            return []
        }
    }

    private func persist(_ tables: [DisplayTable]) throws {
        try LibraryCatalogDisk.refuseIfExistingUnreadable(
            storage: storage,
            relativePath: LibraryPackageLayout.displayTablesFileName,
            as: LibraryDisplayTablesFile.self
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data: Data
        do {
            data = try encoder.encode(LibraryDisplayTablesFile(tables: tables))
        } catch {
            throw LibraryDisplayTableRepositoryError.encodeFailed
        }
        do {
            try storage.savePackageFile(
                relativePath: LibraryPackageLayout.displayTablesFileName,
                data: data
            )
        } catch {
            throw LibraryDisplayTableRepositoryError.writeFailed(error.localizedDescription)
        }
    }
}
