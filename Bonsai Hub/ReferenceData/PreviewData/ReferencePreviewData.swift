//
//  ReferencePreviewData.swift
//  Bonsai World
//
//  Aggregates per-list PreviewData seeds for Reference Data.
//  Loaded by ReferenceDataService / ReferenceDataManager. Not persistence.
//

import Foundation
import Observation

/// In-memory Reference Data catalog composed from typed PreviewData files.
@Observable
@MainActor
final class ReferencePreviewData: BotanicalMutableStore {
    var genus: [Genus]
    var species: [Species]
    var cultivars: [Cultivar]

    var acquisitionMethods: [AcquisitionMethod]
    var disposalMethods: [DisposalMethod]
    var suppliers: [Supplier]
    var countries: [Country]

    var styles: [Style]
    var sizeClasses: [SizeClass]
    var treeStages: [TreeStage]
    var workTypes: [WorkType]

    var locations: [LocationReference]
    var locationTypes: [LocationType]
    var potTypes: [PotType]
    var lightConditions: [LightCondition]

    /// Curated seed plus user additions — Settings → Pot Brands & Makers.
    /// Library migration copies seed once when the catalog file is absent.
    var potBrands: [PotBrand]
    var potMakers: [PotMaker]

    var soilComponents: [SoilComponent]
    var soilMixes: [SoilMix]

    var fertilizerTypes: [FertilizerType]

    var inventoryPots: [InventoryPot]
    var toolGroups: [ToolGroup]
    var tools: [Tool]
    var toolBrands: [ToolBrand]
    var wire: [Wire]
    var chemicals: [Chemical]
    var consumables: [Consumable]

    /// Incremented on catalog mutations so readers (Service / Manager) refresh.
    private(set) var revision: Int = 0

    init() {
        genus = GenusPreviewData.all
        species = SpeciesPreviewData.all
        cultivars = CultivarPreviewData.all

        acquisitionMethods = AcquisitionMethodPreviewData.all
        disposalMethods = DisposalMethodPreviewData.all
        suppliers = SupplierPreviewData.all
        countries = CountryPreviewData.all

        styles = StylePreviewData.all
        sizeClasses = SizeClassPreviewData.all
        treeStages = TreeStagePreviewData.all
        workTypes = WorkTypePreviewData.all

        locations = LocationReferencePreviewData.all
        locationTypes = LocationTypePreviewData.all
        potTypes = PotTypePreviewData.all
        lightConditions = LightConditionPreviewData.all

        potBrands = PotBrandPreviewData.all
        potMakers = PotMakerPreviewData.all

        soilComponents = SoilComponentPreviewData.all
        soilMixes = SoilMixPreviewData.all

        fertilizerTypes = FertilizerTypePreviewData.all

        inventoryPots = InventoryPotPreviewData.all
        toolGroups = ToolPreviewData.groups
        tools = ToolPreviewData.all
        toolBrands = ToolPreviewData.brands
        wire = WirePreviewData.all
        chemicals = ChemicalPreviewData.all
        consumables = ConsumablePreviewData.all
    }

    func noteMutation() {
        revision += 1
    }
}
