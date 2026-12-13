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
    var toolGroups: [ToolGroup]
    var tools: [Tool]
    var toolBrands: [ToolBrand]
    var wire: [Wire]
    var chemicals: [Chemical]
    var consumables: [Consumable]

    enum CodingKeys: String, CodingKey {
        case schemaVersion, acquisitionMethods, disposalMethods, suppliers, countries
        case styles, sizeClasses, treeStages, workTypes, locationTypes, potTypes
        case lightConditions, soilComponents, fertilizerTypes, inventoryPots
        case toolGroups, tools, toolBrands, wire, chemicals, consumables
    }

    init(
        schemaVersion: Int,
        acquisitionMethods: [AcquisitionMethod],
        disposalMethods: [DisposalMethod],
        suppliers: [Supplier],
        countries: [Country],
        styles: [Style],
        sizeClasses: [SizeClass],
        treeStages: [TreeStage],
        workTypes: [WorkType],
        locationTypes: [LocationType],
        potTypes: [PotType],
        lightConditions: [LightCondition],
        soilComponents: [SoilComponent],
        fertilizerTypes: [FertilizerType],
        inventoryPots: [InventoryPot],
        toolGroups: [ToolGroup],
        tools: [Tool],
        toolBrands: [ToolBrand],
        wire: [Wire],
        chemicals: [Chemical],
        consumables: [Consumable]
    ) {
        self.schemaVersion = schemaVersion
        self.acquisitionMethods = acquisitionMethods
        self.disposalMethods = disposalMethods
        self.suppliers = suppliers
        self.countries = countries
        self.styles = styles
        self.sizeClasses = sizeClasses
        self.treeStages = treeStages
        self.workTypes = workTypes
        self.locationTypes = locationTypes
        self.potTypes = potTypes
        self.lightConditions = lightConditions
        self.soilComponents = soilComponents
        self.fertilizerTypes = fertilizerTypes
        self.inventoryPots = inventoryPots
        self.toolGroups = toolGroups
        self.tools = tools
        self.toolBrands = toolBrands
        self.wire = wire
        self.chemicals = chemicals
        self.consumables = consumables
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        acquisitionMethods = try c.decodeIfPresent([AcquisitionMethod].self, forKey: .acquisitionMethods) ?? []
        disposalMethods = try c.decodeIfPresent([DisposalMethod].self, forKey: .disposalMethods) ?? []
        suppliers = try c.decodeIfPresent([Supplier].self, forKey: .suppliers) ?? []
        countries = try c.decodeIfPresent([Country].self, forKey: .countries) ?? []
        styles = try c.decodeIfPresent([Style].self, forKey: .styles) ?? []
        sizeClasses = try c.decodeIfPresent([SizeClass].self, forKey: .sizeClasses) ?? []
        treeStages = try c.decodeIfPresent([TreeStage].self, forKey: .treeStages) ?? []
        workTypes = try c.decodeIfPresent([WorkType].self, forKey: .workTypes) ?? []
        locationTypes = try c.decodeIfPresent([LocationType].self, forKey: .locationTypes) ?? []
        potTypes = try c.decodeIfPresent([PotType].self, forKey: .potTypes) ?? []
        lightConditions = try c.decodeIfPresent([LightCondition].self, forKey: .lightConditions) ?? []
        soilComponents = try c.decodeIfPresent([SoilComponent].self, forKey: .soilComponents) ?? []
        fertilizerTypes = try c.decodeIfPresent([FertilizerType].self, forKey: .fertilizerTypes) ?? []
        inventoryPots = try c.decodeIfPresent([InventoryPot].self, forKey: .inventoryPots) ?? []
        toolGroups = try c.decodeIfPresent([ToolGroup].self, forKey: .toolGroups) ?? []
        tools = try c.decodeIfPresent([Tool].self, forKey: .tools) ?? []
        toolBrands = try c.decodeIfPresent([ToolBrand].self, forKey: .toolBrands) ?? []
        wire = try c.decodeIfPresent([Wire].self, forKey: .wire) ?? []
        chemicals = try c.decodeIfPresent([Chemical].self, forKey: .chemicals) ?? []
        consumables = try c.decodeIfPresent([Consumable].self, forKey: .consumables) ?? []
    }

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
            toolGroups: store.toolGroups,
            tools: store.tools,
            toolBrands: store.toolBrands,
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
        store.toolGroups = toolGroups
        store.tools = tools
        store.toolBrands = toolBrands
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
