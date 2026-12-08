//
//  LibraryWorkRepository.swift
//  Bonsai World
//
//  WorkRepository backed by Database/Work.json in the library package.
//  Full CRUD — Work records accumulate one entry per registered activity.
//

import Foundation
import Observation

/// On-disk work catalog envelope for `Database/Work.json`.
struct LibraryWorkFile: Codable, Hashable, Sendable {
    var records: [WorkRecord]

    init(records: [WorkRecord] = []) {
        self.records = records
    }
}

/// Errors from library work catalog persistence.
enum LibraryWorkRepositoryError: Error, LocalizedError, Sendable {
    case encodeFailed
    case writeFailed(String)

    var errorDescription: String? {
        switch self {
        case .encodeFailed:
            return "The work catalog could not be encoded."
        case .writeFailed(let detail):
            return "The work catalog could not be saved (\(detail))."
        }
    }
}

/// Library-backed `WorkRepository` implementation.
@Observable
@MainActor
final class LibraryWorkRepository: WorkRepository {
    private let storage: StorageService

    init(storage: StorageService) {
        self.storage = storage
    }

    // MARK: - Reads

    func getAllWork() -> [WorkRecord] {
        loadWorkFromDisk()
    }

    func getWork(id: UUID) -> WorkRecord? {
        loadWorkFromDisk().first { $0.id == id }
    }

    // MARK: - Writes

    @discardableResult
    func createWork(_ record: WorkRecord) throws -> WorkRecord {
        var records = loadWorkFromDisk()
        if records.contains(where: { $0.id == record.id }) {
            throw WorkRepositoryError.invalidWork("A work record with this id already exists.")
        }

        records.append(record)

        do {
            try persistAllWorkToDisk(records)
        } catch let error as LibraryWorkRepositoryError {
            throw WorkRepositoryError.invalidWork(error.localizedDescription)
        }

        return record
    }

    @discardableResult
    func updateWork(_ record: WorkRecord) throws -> WorkRecord {
        var records = loadWorkFromDisk()
        guard let index = records.firstIndex(where: { $0.id == record.id }) else {
            throw WorkRepositoryError.notFound(record.id)
        }

        records[index] = record

        do {
            try persistAllWorkToDisk(records)
        } catch let error as LibraryWorkRepositoryError {
            throw WorkRepositoryError.invalidWork(error.localizedDescription)
        }

        return record
    }

    func deleteWork(id: UUID) throws {
        var records = loadWorkFromDisk()
        guard records.contains(where: { $0.id == id }) else {
            throw WorkRepositoryError.notFound(id)
        }

        records.removeAll { $0.id == id }

        do {
            try persistAllWorkToDisk(records)
        } catch let error as LibraryWorkRepositoryError {
            throw WorkRepositoryError.invalidWork(error.localizedDescription)
        }
    }

    // MARK: - Private

    private enum WorkCatalogRead {
        case missing
        case loaded([WorkRecord])
        case unreadable(String)
    }

    /// Loads work records from disk. Returns `[]` when the file is missing.
    /// Unreadable existing files stay `[]` for display, but writes are refused.
    private func loadWorkFromDisk() -> [WorkRecord] {
        switch readWorkCatalog() {
        case .missing, .unreadable:
            return []
        case .loaded(let records):
            return records
        }
    }

    private func readWorkCatalog() -> WorkCatalogRead {
        do {
            guard let data = try storage.loadPackageFile(
                relativePath: LibraryPackageLayout.workFileName
            ) else {
                if storage.packageFileExists(relativePath: LibraryPackageLayout.workFileName) {
                    return .unreadable("Work.json exists but is not readable yet")
                }
                return .missing
            }
            let file = try JSONDecoder().decode(LibraryWorkFile.self, from: data)
            return .loaded(file.records)
        } catch {
            return .unreadable(error.localizedDescription)
        }
    }

    /// Encodes and writes the full work catalog to `Database/Work.json`.
    /// Refuses to replace an existing file that could not be read (P0 safe-save).
    private func persistAllWorkToDisk(_ records: [WorkRecord]) throws {
        if case .unreadable(let detail) = readWorkCatalog() {
            throw LibraryWorkRepositoryError.writeFailed(
                "Kept Work.json — could not read it (\(detail)). Refused to replace it."
            )
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        let file = LibraryWorkFile(records: records)
        let data: Data
        do {
            data = try encoder.encode(file)
        } catch {
            throw LibraryWorkRepositoryError.encodeFailed
        }

        do {
            try storage.savePackageFile(
                relativePath: LibraryPackageLayout.workFileName,
                data: data
            )
        } catch {
            throw LibraryWorkRepositoryError.writeFailed(error.localizedDescription)
        }
    }
}
