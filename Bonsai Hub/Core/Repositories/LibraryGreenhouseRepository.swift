//
//  LibraryGreenhouseRepository.swift
//  Bonsai World
//
//  GreenhouseRepository backed by Database/Greenhouses.json.
//

import Foundation
import Observation

struct LibraryGreenhousesFile: Codable, Hashable, Sendable {
    var greenhouses: [Greenhouse]

    init(greenhouses: [Greenhouse] = []) {
        self.greenhouses = greenhouses
    }
}

enum LibraryGreenhouseRepositoryError: Error, LocalizedError, Sendable {
    case encodeFailed
    case writeFailed(String)

    var errorDescription: String? {
        switch self {
        case .encodeFailed:
            return "The greenhouses catalog could not be encoded."
        case .writeFailed(let detail):
            return "The greenhouses catalog could not be saved (\(detail))."
        }
    }
}

@Observable
@MainActor
final class LibraryGreenhouseRepository: GreenhouseRepository {
    private let storage: StorageService

    init(storage: StorageService) {
        self.storage = storage
    }

    func getAllGreenhouses() -> [Greenhouse] {
        loadFromDisk()
    }

    func getGreenhouse(id: UUID) -> Greenhouse? {
        loadFromDisk().first { $0.id == id }
    }

    @discardableResult
    func createGreenhouse(_ greenhouse: Greenhouse) throws -> Greenhouse {
        var items = loadFromDisk()
        if items.contains(where: { $0.id == greenhouse.id }) {
            throw GreenhouseRepositoryError.invalidGreenhouse("A greenhouse with this id already exists.")
        }
        if items.contains(where: { $0.locationID == greenhouse.locationID }) {
            throw GreenhouseRepositoryError.invalidGreenhouse("A greenhouse already uses this Location.")
        }
        items.append(greenhouse)
        try persist(items)
        return greenhouse
    }

    @discardableResult
    func updateGreenhouse(_ greenhouse: Greenhouse) throws -> Greenhouse {
        var items = loadFromDisk()
        guard let index = items.firstIndex(where: { $0.id == greenhouse.id }) else {
            throw GreenhouseRepositoryError.notFound(greenhouse.id)
        }
        if items.contains(where: { $0.id != greenhouse.id && $0.locationID == greenhouse.locationID }) {
            throw GreenhouseRepositoryError.invalidGreenhouse("A greenhouse already uses this Location.")
        }
        items[index] = greenhouse
        try persist(items)
        return greenhouse
    }

    func deleteGreenhouse(id: UUID) throws {
        var items = loadFromDisk()
        guard items.contains(where: { $0.id == id }) else {
            throw GreenhouseRepositoryError.notFound(id)
        }
        items.removeAll { $0.id == id }
        try persist(items)
    }

    private func loadFromDisk() -> [Greenhouse] {
        do {
            guard let data = try storage.loadPackageFile(
                relativePath: LibraryPackageLayout.greenhousesFileName
            ) else {
                return []
            }
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(LibraryGreenhousesFile.self, from: data).greenhouses
        } catch {
            return []
        }
    }

    private func persist(_ greenhouses: [Greenhouse]) throws {
        try LibraryCatalogDisk.refuseIfExistingUnreadable(
            storage: storage,
            relativePath: LibraryPackageLayout.greenhousesFileName,
            as: LibraryGreenhousesFile.self
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data: Data
        do {
            data = try encoder.encode(LibraryGreenhousesFile(greenhouses: greenhouses))
        } catch {
            throw LibraryGreenhouseRepositoryError.encodeFailed
        }
        do {
            try storage.savePackageFile(
                relativePath: LibraryPackageLayout.greenhousesFileName,
                data: data
            )
        } catch {
            throw LibraryGreenhouseRepositoryError.writeFailed(error.localizedDescription)
        }
    }
}
