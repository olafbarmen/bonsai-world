//
//  SeasonalPrepNavigation.swift
//  Bonsai World
//
//  Destinations for annual seasonal prep Tasks (Inventory / Care).
//

import Foundation

enum SeasonalPrepNavigation {
    static func routes(for kind: CareTaskLibraryInventoryKind) -> [AppRoute] {
        switch kind {
        case .soilStocktake:
            [.inventorySoil]
        case .seasonalSoilAndPots:
            [.inventorySoil, .inventoryPots]
        case .seasonalFertilizer:
            [.inventoryFertilizers]
        case .seasonalMeshAndTieWire:
            [.inventoryWire, .inventoryConsumables]
        case .seasonalWinterProtection:
            [.careWinter]
        case .seasonalSpringWireCheck:
            [.gardenTrees]
        }
    }

    static func buttonTitle(for route: AppRoute) -> String {
        switch route {
        case .inventorySoil: "Open Soil"
        case .inventoryPots: "Open Pots"
        case .inventoryFertilizers: "Open Fertilizers"
        case .inventoryWire: "Open Wire"
        case .inventoryConsumables: "Open Consumables"
        case .careWinter: "Open Winter Care"
        case .gardenTrees: "Open Trees"
        default: route.title
        }
    }

    /// Inventory list kinds that should show a prep banner for this reminder.
    static func inventoryKinds(for prep: CareTaskLibraryInventoryKind) -> [InventoryStockKind] {
        switch prep {
        case .seasonalFertilizer: [.fertilizer]
        case .seasonalMeshAndTieWire: [.wire, .consumable]
        default: []
        }
    }

    static func showsOnSoilStock(_ prep: CareTaskLibraryInventoryKind) -> Bool {
        prep == .seasonalSoilAndPots
    }

    static func showsOnPots(_ prep: CareTaskLibraryInventoryKind) -> Bool {
        prep == .seasonalSoilAndPots
    }
}
