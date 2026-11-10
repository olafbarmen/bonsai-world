//
//  BotanicalCatalog.swift
//  Bonsai World
//
//  In-memory Genus → Species → Cultivar catalog for Botanical Library.
//  Shared by Mac (via ReferencePreviewData) and iPhone.
//

import Foundation
import Observation

/// Mutable store surface used by ``BotanicalService``.
@MainActor
protocol BotanicalMutableStore: AnyObject {
    var revision: Int { get }
    var genus: [Genus] { get set }
    var species: [Species] { get set }
    var cultivars: [Cultivar] { get set }
    func noteMutation()
}

/// Standalone botanical catalog (iPhone Botanical Library; Mac can use the same type).
@Observable
@MainActor
final class BotanicalCatalog: BotanicalMutableStore {
    var genus: [Genus]
    var species: [Species]
    var cultivars: [Cultivar]
    private(set) var revision: Int = 0

    init(
        genus: [Genus] = GenusPreviewData.all,
        species: [Species] = SpeciesPreviewData.all,
        cultivars: [Cultivar] = CultivarPreviewData.all
    ) {
        self.genus = genus
        self.species = species
        self.cultivars = cultivars
    }

    func noteMutation() {
        revision += 1
    }
}

/// On-disk envelope for `Database/BotanicalCatalog.json` (Mac + iPhone).
struct LibraryBotanicalCatalog: Codable, Hashable {
    var schemaVersion: Int
    var genus: [Genus]
    var species: [Species]
    var cultivars: [Cultivar]

    @MainActor
    static func from(store: some BotanicalMutableStore) -> LibraryBotanicalCatalog {
        LibraryBotanicalCatalog(
            schemaVersion: 1,
            genus: store.genus,
            species: store.species,
            cultivars: store.cultivars
        )
    }

    @MainActor
    func apply(to store: some BotanicalMutableStore) {
        store.genus = genus
        store.species = species
        store.cultivars = cultivars
        store.noteMutation()
    }
}
