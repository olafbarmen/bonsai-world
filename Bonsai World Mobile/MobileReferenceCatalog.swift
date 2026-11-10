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
    var tools: [Tool]
    var wire: [Wire]
    var chemicals: [Chemical]
    var consumables: [Consumable]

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
            tools: ToolPreviewData.all,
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
        .inventoryPots, .tools, .wire, .chemicals, .consumables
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
        case .tools: Tool.mapRecords(tools)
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
        case .tools: Tool.upsert(working, into: &tools)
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
        case .tools: Tool.setActive(id, isActive: isActive, in: &tools)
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
        case .tools: Tool.delete(id, from: &tools)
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
}
