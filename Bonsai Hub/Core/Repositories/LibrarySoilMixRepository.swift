//
//  LibrarySoilMixRepository.swift
//  Bonsai World
//
//  Soil Mix catalog backed by Database/SoilMixes.json — same envelope as iOS.
//

import Foundation
import Observation

/// On-disk envelope for `Database/SoilMixes.json` (shared with iPhone).
struct LibrarySoilMixesFile: Codable, Hashable, Sendable {
    var schemaVersion: Int
    var mixes: [SoilMix]

    init(schemaVersion: Int = 1, mixes: [SoilMix] = []) {
        self.schemaVersion = schemaVersion
        self.mixes = mixes
    }
}

enum LibrarySoilMixRepositoryError: Error, LocalizedError, Sendable {
    case encodeFailed
    case writeFailed(String)

    var errorDescription: String? {
        switch self {
        case .encodeFailed:
            return "The soil mix catalog could not be encoded."
        case .writeFailed(let detail):
            return "The soil mix catalog could not be saved (\(detail))."
        }
    }
}

/// Library-backed Soil Mix persistence.
@Observable
@MainActor
final class LibrarySoilMixRepository {
    private let storage: StorageService

    init(storage: StorageService) {
        self.storage = storage
    }

    func getAllMixes() -> [SoilMix] {
        loadFromDisk().mixes
    }

    /// Replaces the entire on-disk catalog in one atomic write.
    func replaceCatalog(mixes: [SoilMix]) throws {
        try persistToDisk(LibrarySoilMixesFile(mixes: mixes))
    }

    /// Removes `Database/SoilMixes.json` when present.
    func discardPersistedCatalog() throws {
        try storage.deletePackageFile(relativePath: LibraryPackageLayout.soilMixesFileName)
    }

    // MARK: - Private

    private func loadFromDisk() -> LibrarySoilMixesFile {
        do {
            guard let data = try storage.loadPackageFile(
                relativePath: LibraryPackageLayout.soilMixesFileName
            ) else {
                return LibrarySoilMixesFile()
            }
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(LibrarySoilMixesFile.self, from: data)
        } catch {
            return LibrarySoilMixesFile()
        }
    }

    private func persistToDisk(_ file: LibrarySoilMixesFile) throws {
        try LibraryCatalogDisk.refuseIfExistingUnreadable(
            storage: storage,
            relativePath: LibraryPackageLayout.soilMixesFileName,
            as: LibrarySoilMixesFile.self
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        let data: Data
        do {
            data = try encoder.encode(file)
        } catch {
            throw LibrarySoilMixRepositoryError.encodeFailed
        }

        do {
            try storage.savePackageFile(
                relativePath: LibraryPackageLayout.soilMixesFileName,
                data: data
            )
        } catch {
            throw LibrarySoilMixRepositoryError.writeFailed(error.localizedDescription)
        }
    }
}
