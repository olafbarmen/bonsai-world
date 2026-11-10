//
//  LibraryReferenceCatalogRepository.swift
//  Bonsai World
//
//  Persists Settings → Reference Data flat lists into Database/ReferenceCatalog.json
//  (same envelope as iPhone MobileReferenceCatalog).
//

import Foundation

/// Flat Reference Data lists — field set matches ``MobileReferenceCatalog``.
struct LibraryReferenceCatalog: Codable, Hashable {
    var schemaVersion: Int
    var acquisitionMethods: [AcquisitionMethod]
    var disposalMethods: [DisposalMethod]
    var suppliers: [Supplier]
    var countries: [Country]
    var styles: [Style]
    var sizeClasses: [SizeClass]
    var treeStages: [TreeStage]
    var workTypes: [WorkType]
    var locationTypes: [LocationType]
    var potTypes: [PotType]
    var lightConditions: [LightCondition]
    var soilComponents: [SoilComponent]
    var fertilizerTypes: [FertilizerType]
    var inventoryPots: [InventoryPot]
    var tools: [Tool]
    var wire: [Wire]
    var chemicals: [Chemical]
    var consumables: [Consumable]

    @MainActor
    static func from(store: ReferencePreviewData) -> LibraryReferenceCatalog {
        LibraryReferenceCatalog(
            schemaVersion: 1,
            acquisitionMethods: store.acquisitionMethods,
            disposalMethods: store.disposalMethods,
            suppliers: store.suppliers,
            countries: store.countries,
            styles: store.styles,
            sizeClasses: store.sizeClasses,
            treeStages: store.treeStages,
            workTypes: store.workTypes,
            locationTypes: store.locationTypes,
            potTypes: store.potTypes,
            lightConditions: store.lightConditions,
            soilComponents: store.soilComponents,
            fertilizerTypes: store.fertilizerTypes,
            inventoryPots: store.inventoryPots,
            tools: store.tools,
            wire: store.wire,
            chemicals: store.chemicals,
            consumables: store.consumables
        )
    }

    @MainActor
    func apply(to store: ReferencePreviewData) {
        store.acquisitionMethods = acquisitionMethods
        store.disposalMethods = disposalMethods
        store.suppliers = suppliers
        store.countries = countries
        store.styles = styles
        store.sizeClasses = sizeClasses
        store.treeStages = treeStages
        store.workTypes = workTypes
        store.locationTypes = locationTypes
        store.potTypes = potTypes
        store.lightConditions = lightConditions
        store.soilComponents = soilComponents
        store.fertilizerTypes = fertilizerTypes
        store.inventoryPots = inventoryPots
        store.tools = tools
        store.wire = wire
        store.chemicals = chemicals
        store.consumables = consumables
        store.noteMutation()
    }
}

private struct LibraryReferenceCatalogFile: Codable {
    var catalog: LibraryReferenceCatalog
}

@MainActor
final class LibraryReferenceCatalogRepository {
    private let storage: StorageService

    init(storage: StorageService) {
        self.storage = storage
    }

    func load() -> LibraryReferenceCatalog? {
        do {
            guard let data = try storage.loadPackageFile(
                relativePath: LibraryPackageLayout.referenceCatalogFileName
            ), !data.isEmpty else { return nil }
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(LibraryReferenceCatalogFile.self, from: data).catalog
        } catch {
            print("Bonsai World: ReferenceCatalog.json unreadable — \(error.localizedDescription)")
            return nil
        }
    }

    func save(_ catalog: LibraryReferenceCatalog) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(LibraryReferenceCatalogFile(catalog: catalog))
        try storage.savePackageFile(
            relativePath: LibraryPackageLayout.referenceCatalogFileName,
            data: data
        )
    }

    func persist(from store: ReferencePreviewData) {
        try? save(LibraryReferenceCatalog.from(store: store))
    }
}
