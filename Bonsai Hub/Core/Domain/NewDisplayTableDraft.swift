//
//  NewDisplayTableDraft.swift
//  Bonsai World
//

import Foundation

struct NewDisplayTableDraft: Hashable, Sendable {
    var role: DisplayTableRole = .display
    var name: String = ""
    var tableType: String = ""
    var maker: String = ""
    var countryOrigin: String = ""
    var madeYear: Int?
    var lengthMillimetres: Int?
    var widthMillimetres: Int?
    var heightMillimetres: Int?
    var color: String = ""
    var woodSpecies: String = ""
    var finish: String = ""
    var shape: String = ""
    var condition: String = ""
    var weightGrams: Int?
    var workKind: DisplayTableWorkKind = .turntable
    var capacityKilograms: Int?
    var heightAdjustable: Bool = false
    var minHeightMillimetres: Int?
    var maxHeightMillimetres: Int?
    var purchaseDate: Date?
    var purchasePrice: Decimal?
    var currentValue: Decimal?
    var purchaseSellerName: String = ""
    var purchaseNotes: String = ""
    var notes: String = ""
}
