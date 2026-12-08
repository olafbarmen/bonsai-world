//
//  PreviewDisplayTableRepository.swift
//  Bonsai World
//

import Foundation
import Observation

@Observable
@MainActor
final class PreviewDisplayTableRepository: DisplayTableRepository {
    private var tables: [DisplayTable]

    init(tables: [DisplayTable] = []) {
        self.tables = tables
    }

    func getAllDisplayTables() -> [DisplayTable] { tables }

    func getDisplayTable(id: UUID) -> DisplayTable? {
        tables.first { $0.id == id }
    }

    @discardableResult
    func createDisplayTable(_ table: DisplayTable) throws -> DisplayTable {
        guard !tables.contains(where: { $0.id == table.id }) else {
            throw DisplayTableRepositoryError.invalidTable("A table with this id already exists.")
        }
        tables.append(table)
        return table
    }

    @discardableResult
    func updateDisplayTable(_ table: DisplayTable) throws -> DisplayTable {
        guard let index = tables.firstIndex(where: { $0.id == table.id }) else {
            throw DisplayTableRepositoryError.notFound(table.id)
        }
        tables[index] = table
        return table
    }

    func deleteDisplayTable(id: UUID) throws {
        guard tables.contains(where: { $0.id == id }) else {
            throw DisplayTableRepositoryError.notFound(id)
        }
        tables.removeAll { $0.id == id }
    }
}
