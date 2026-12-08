//
//  DisplayTableDetailDraft.swift
//  Bonsai World
//

import Foundation

struct DisplayTableDetailDraft: Hashable, Sendable {
    var name: String
    var tableType: String
    var maker: String
    var countryOrigin: String
    var madeYear: Int?
    var lengthMillimetres: Int?
    var widthMillimetres: Int?
    var heightMillimetres: Int?
    var color: String
    var woodSpecies: String
    var finish: String
    var shape: String
    var condition: String
    var weightGrams: Int?
    var purchaseDate: Date?
    var purchasePrice: Decimal?
    var currentValue: Decimal?
    var purchaseSellerName: String
    var purchaseNotes: String
    var notes: String
    var primaryImageID: UUID?
    var imageIDs: [UUID]

    static func from(_ table: DisplayTable) -> DisplayTableDetailDraft {
        DisplayTableDetailDraft(
            name: table.name,
            tableType: table.tableType,
            maker: table.maker,
            countryOrigin: table.countryOrigin,
            madeYear: table.madeYear,
            lengthMillimetres: table.lengthMillimetres,
            widthMillimetres: table.widthMillimetres,
            heightMillimetres: table.heightMillimetres,
            color: table.color,
            woodSpecies: table.woodSpecies,
            finish: table.finish,
            shape: table.shape,
            condition: table.condition,
            weightGrams: table.weightGrams,
            purchaseDate: table.purchaseDate,
            purchasePrice: table.purchasePrice,
            currentValue: table.currentValue,
            purchaseSellerName: table.purchaseSellerName,
            purchaseNotes: table.purchaseNotes,
            notes: table.notes,
            primaryImageID: table.primaryImageID,
            imageIDs: table.imageIDs
        )
    }
}
