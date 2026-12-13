//
//  MobileReferenceCatalog.swift
//  Bonsai World
//
//  Standalone Settings → Reference Data store (flat lists).
//  Seeded from PreviewData when missing; grower can add / edit / deactivate.
//

import Foundation

struct MobileReferenceCatalog: Codable, Hashable, Sendable {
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

    static func seededFromPreview() -> MobileReferenceCatalog {
        MobileReferenceCatalog(
            schemaVersion: 1,
            acquisitionMethods: AcquisitionMethodPreviewData.all,
            disposalMethods: DisposalMethodPreviewData.all,
            suppliers: SupplierPreviewData.all,
            countries: CountryPreviewData.all,
            styles: StylePreviewData.all,
            sizeClasses: SizeClassPreviewData.all,
            treeStages: TreeStagePreviewData.all,
            workTypes: WorkTypePreviewData.all,
            locationTypes: LocationTypePreviewData.all,
            potTypes: PotTypePreviewData.all,
            lightConditions: LightConditionPreviewData.all,
            soilComponents: SoilComponentPreviewData.all,
            fertilizerTypes: FertilizerTypePreviewData.all,
            inventoryPots: InventoryPotPreviewData.all,
            toolGroups: ToolPreviewData.groups,
            tools: ToolPreviewData.all,
            toolBrands: ToolPreviewData.brands,
            wire: WirePreviewData.all,
            chemicals: ChemicalPreviewData.all,
            consumables: ConsumablePreviewData.all
        )
    }

    /// Categories managed in this catalog (Soil Mixes / Locations / Botanical stay elsewhere).
    static let editableCategories: [ReferenceDataCategory] = [
        .acquisitionMethods, .disposalMethods, .suppliers, .countries,
        .styles, .sizeClasses, .treeStages,
        .workTypes,
        .locationTypes, .potTypes, .lightConditions,
        .soilComponents,
        .fertilizerTypes,
        .inventoryPots, .toolGroups, .tools, .toolBrands, .wire, .chemicals, .consumables
    ]

    func records(in category: ReferenceDataCategory) -> [ReferenceDataRecord] {
        switch category {
        case .acquisitionMethods: AcquisitionMethod.mapRecords(acquisitionMethods)
        case .disposalMethods: DisposalMethod.mapRecords(disposalMethods)
        case .suppliers: Supplier.mapRecords(suppliers)
        case .countries: Country.mapRecords(countries)
        case .styles: Style.mapRecords(styles)
        case .sizeClasses: SizeClass.mapRecords(sizeClasses)
        case .treeStages: TreeStage.mapRecords(treeStages)
        case .workTypes: WorkType.mapRecords(workTypes)
        case .locationTypes: LocationType.mapRecords(locationTypes)
        case .potTypes: PotType.mapRecords(potTypes)
        case .lightConditions: LightCondition.mapRecords(lightConditions)
        case .soilComponents: SoilComponent.mapRecords(soilComponents)
        case .fertilizerTypes: FertilizerType.mapRecords(fertilizerTypes)
        case .inventoryPots: InventoryPot.mapRecords(inventoryPots)
        case .toolGroups: ToolGroup.mapRecords(toolGroups)
        case .tools: Tool.mapRecords(tools, groups: toolGroups)
        case .toolBrands: ToolBrand.mapRecords(toolBrands)
        case .wire: Wire.mapRecords(wire)
        case .chemicals: Chemical.mapRecords(chemicals)
        case .consumables: Consumable.mapRecords(consumables)
        case .botanicalLibrary, .locations, .soilMixes:
            []
        }
    }

    mutating func save(_ draft: ReferenceDataDraft, in category: ReferenceDataCategory) -> Bool {
        let trimmed = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        var working = draft
        working.name = trimmed

        switch category {
        case .acquisitionMethods: AcquisitionMethod.upsert(working, into: &acquisitionMethods)
        case .disposalMethods: DisposalMethod.upsert(working, into: &disposalMethods)
        case .suppliers: Supplier.upsert(working, into: &suppliers)
        case .countries: Country.upsert(working, into: &countries)
        case .styles: Style.upsert(working, into: &styles)
        case .sizeClasses: SizeClass.upsert(working, into: &sizeClasses)
        case .treeStages: TreeStage.upsert(working, into: &treeStages)
        case .workTypes: upsertWorkType(working)
        case .locationTypes: LocationType.upsert(working, into: &locationTypes)
        case .potTypes: PotType.upsert(working, into: &potTypes)
        case .lightConditions: LightCondition.upsert(working, into: &lightConditions)
        case .soilComponents: SoilComponent.upsert(working, into: &soilComponents)
        case .fertilizerTypes: upsertFertilizerType(working)
        case .inventoryPots: InventoryPot.upsert(working, into: &inventoryPots)
        case .toolGroups: ToolGroup.upsert(working, into: &toolGroups)
        case .tools: Tool.upsert(working, into: &tools)
        case .toolBrands: ToolBrand.upsert(working, into: &toolBrands)
        case .wire: Wire.upsert(working, into: &wire)
        case .chemicals: Chemical.upsert(working, into: &chemicals)
        case .consumables: Consumable.upsert(working, into: &consumables)
        case .botanicalLibrary, .locations, .soilMixes:
            return false
        }
        return true
    }

    mutating func setActive(_ id: UUID, in category: ReferenceDataCategory, isActive: Bool) {
        switch category {
        case .acquisitionMethods: AcquisitionMethod.setActive(id, isActive: isActive, in: &acquisitionMethods)
        case .disposalMethods: DisposalMethod.setActive(id, isActive: isActive, in: &disposalMethods)
        case .suppliers: Supplier.setActive(id, isActive: isActive, in: &suppliers)
        case .countries: Country.setActive(id, isActive: isActive, in: &countries)
        case .styles: Style.setActive(id, isActive: isActive, in: &styles)
        case .sizeClasses: SizeClass.setActive(id, isActive: isActive, in: &sizeClasses)
        case .treeStages: TreeStage.setActive(id, isActive: isActive, in: &treeStages)
        case .workTypes:
            if let i = workTypes.firstIndex(where: { $0.id == id }) { workTypes[i].isActive = isActive }
        case .locationTypes: LocationType.setActive(id, isActive: isActive, in: &locationTypes)
        case .potTypes: PotType.setActive(id, isActive: isActive, in: &potTypes)
        case .lightConditions: LightCondition.setActive(id, isActive: isActive, in: &lightConditions)
        case .soilComponents: SoilComponent.setActive(id, isActive: isActive, in: &soilComponents)
        case .fertilizerTypes:
            if let i = fertilizerTypes.firstIndex(where: { $0.id == id }) { fertilizerTypes[i].isActive = isActive }
        case .inventoryPots: InventoryPot.setActive(id, isActive: isActive, in: &inventoryPots)
        case .toolGroups: ToolGroup.setActive(id, isActive: isActive, in: &toolGroups)
        case .tools: Tool.setActive(id, isActive: isActive, in: &tools)
        case .toolBrands: ToolBrand.setActive(id, isActive: isActive, in: &toolBrands)
        case .wire: Wire.setActive(id, isActive: isActive, in: &wire)
        case .chemicals: Chemical.setActive(id, isActive: isActive, in: &chemicals)
        case .consumables: Consumable.setActive(id, isActive: isActive, in: &consumables)
        case .botanicalLibrary, .locations, .soilMixes:
            break
        }
    }

    mutating func delete(_ id: UUID, in category: ReferenceDataCategory) {
        switch category {
        case .acquisitionMethods: AcquisitionMethod.delete(id, from: &acquisitionMethods)
        case .disposalMethods: DisposalMethod.delete(id, from: &disposalMethods)
        case .suppliers: Supplier.delete(id, from: &suppliers)
        case .countries: Country.delete(id, from: &countries)
        case .styles: Style.delete(id, from: &styles)
        case .sizeClasses: SizeClass.delete(id, from: &sizeClasses)
        case .treeStages: TreeStage.delete(id, from: &treeStages)
        case .workTypes: workTypes.removeAll { $0.id == id }
        case .locationTypes: LocationType.delete(id, from: &locationTypes)
        case .potTypes: PotType.delete(id, from: &potTypes)
        case .lightConditions: LightCondition.delete(id, from: &lightConditions)
        case .soilComponents: SoilComponent.delete(id, from: &soilComponents)
        case .fertilizerTypes: fertilizerTypes.removeAll { $0.id == id }
        case .inventoryPots: InventoryPot.delete(id, from: &inventoryPots)
        case .toolGroups: ToolGroup.delete(id, from: &toolGroups)
        case .tools: Tool.delete(id, from: &tools)
        case .toolBrands: ToolBrand.delete(id, from: &toolBrands)
        case .wire: Wire.delete(id, from: &wire)
        case .chemicals: Chemical.delete(id, from: &chemicals)
        case .consumables: Consumable.delete(id, from: &consumables)
        case .botanicalLibrary, .locations, .soilMixes:
            break
        }
    }

    private mutating func upsertWorkType(_ draft: ReferenceDataDraft) {
        if let id = draft.entityID, let index = workTypes.firstIndex(where: { $0.id == id }) {
            workTypes[index].name = draft.name
            workTypes[index].sortOrder = draft.sortOrder
            workTypes[index].isActive = draft.isActive
        } else {
            workTypes.append(
                WorkType(
                    name: draft.name,
                    category: .other,
                    sortOrder: draft.sortOrder,
                    isActive: draft.isActive
                )
            )
        }
    }

    private mutating func upsertFertilizerType(_ draft: ReferenceDataDraft) {
        if let id = draft.entityID, let index = fertilizerTypes.firstIndex(where: { $0.id == id }) {
            fertilizerTypes[index].name = draft.name
            fertilizerTypes[index].sortOrder = draft.sortOrder
            fertilizerTypes[index].isActive = draft.isActive
        } else {
            fertilizerTypes.append(
                FertilizerType(
                    name: draft.name,
                    sortOrder: draft.sortOrder,
                    isActive: draft.isActive
                )
            )
        }
    }

    enum CodingKeys: String, CodingKey {
        case schemaVersion, acquisitionMethods, disposalMethods, suppliers, countries
        case styles, sizeClasses, treeStages, workTypes, locationTypes, potTypes
        case lightConditions, soilComponents, fertilizerTypes, inventoryPots
        case toolGroups, tools, toolBrands, wire, chemicals, consumables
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

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(schemaVersion, forKey: .schemaVersion)
        try c.encode(acquisitionMethods, forKey: .acquisitionMethods)
        try c.encode(disposalMethods, forKey: .disposalMethods)
        try c.encode(suppliers, forKey: .suppliers)
        try c.encode(countries, forKey: .countries)
        try c.encode(styles, forKey: .styles)
        try c.encode(sizeClasses, forKey: .sizeClasses)
        try c.encode(treeStages, forKey: .treeStages)
        try c.encode(workTypes, forKey: .workTypes)
        try c.encode(locationTypes, forKey: .locationTypes)
        try c.encode(potTypes, forKey: .potTypes)
        try c.encode(lightConditions, forKey: .lightConditions)
        try c.encode(soilComponents, forKey: .soilComponents)
        try c.encode(fertilizerTypes, forKey: .fertilizerTypes)
        try c.encode(inventoryPots, forKey: .inventoryPots)
        try c.encode(toolGroups, forKey: .toolGroups)
        try c.encode(tools, forKey: .tools)
        try c.encode(toolBrands, forKey: .toolBrands)
        try c.encode(wire, forKey: .wire)
        try c.encode(chemicals, forKey: .chemicals)
        try c.encode(consumables, forKey: .consumables)
    }
}
