//
//  FormDraftPayloads.swift
//  Bonsai World
//
//  Codable snapshots for P0 form draft autosave (device-local only).
//

import Foundation

struct NewTreeFormDraftPayload: Codable, Equatable, Sendable {
    var nickname: String = ""
    var genusID: UUID?
    var speciesID: UUID?
    var cultivarID: UUID?
    var styleID: UUID?
    var sizeClassID: UUID?
    var treeStageID: UUID?
    var placementGardenID: UUID?
    var locationID: UUID?
    var winterLocationID: UUID?
    var placementStrategyRaw: String = TreePlacementStrategy.seasonal.rawValue
    var seasonPlacementRaw: String = TreeSeasonPlacement.summer.rawValue
    var lightConditionID: UUID?
    var soilMixID: UUID?
    var potTypeID: UUID?
    var potColor: String = ""
    var acquisitionMethodID: UUID?
    var propagationRaw: String?
    var acquisitionDate: Date = .now
    var acquisitionSourceName: String = ""
    var purchasePriceText: String = ""
    var acquisitionNotes: String = ""
    var knowsLastRepotted: Bool = false
    var lastRepottedDate: Date = .now
    var plansRepottingInterval: Bool = false
    var repottingIntervalYears: Int = 3
    var bonsaiName: String = ""
    var isBonsaiNameOverridden: Bool = false
}

struct AddWorkFormDraftPayload: Codable, Equatable, Sendable {
    var workTypeID: UUID?
    var performedAt: Date = .now
    var notes: String = ""
    var fertilizerTypeID: UUID?
    var soilMixID: UUID?
}

struct AddTaskFormDraftPayload: Codable, Equatable, Sendable {
    var title: String = ""
    var workTypeID: UUID?
    var dueDate: Date = .now
    var notes: String = ""
    var fertilizerTypeID: UUID?
}

struct AddInventoryStockFormDraftPayload: Codable, Equatable, Sendable {
    var catalogItemID: UUID?
    var name: String = ""
    var brand: String = ""
    var supplier: String = ""
    var notes: String = ""
    var quantity: Double = 1
    var minimumQuantity: Double = 0
    var wireRollSizeRaw: Int?
    var fertilizerQuantityUnitRaw: String?
    var unitPrice: Double?
    var primaryImageID: UUID?
    var imageIDs: [UUID] = []
}
