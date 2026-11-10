//
//  LibraryBotanicalCatalogRepository.swift
//  Bonsai World
//
//  Mac: persists Botanical Library into Database/BotanicalCatalog.json.
//

import Foundation

@MainActor
final class LibraryBotanicalCatalogRepository {
    private let storage: StorageService

    init(storage: StorageService) {
        self.storage = storage
    }

    func load() -> LibraryBotanicalCatalog? {
        do {
            guard let data = try storage.loadPackageFile(
                relativePath: LibraryPackageLayout.botanicalCatalogFileName
            ), !data.isEmpty else { return nil }
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(LibraryBotanicalCatalog.self, from: data)
        } catch {
            print("Bonsai World: BotanicalCatalog.json unreadable — \(error.localizedDescription)")
            return nil
        }
    }

    func save(_ catalog: LibraryBotanicalCatalog) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(catalog)
        try storage.savePackageFile(
            relativePath: LibraryPackageLayout.botanicalCatalogFileName,
            data: data
        )
    }

    func persist(from store: some BotanicalMutableStore) {
        try? save(LibraryBotanicalCatalog.from(store: store))
    }
}
