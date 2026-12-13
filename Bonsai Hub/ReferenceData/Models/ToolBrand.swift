//
//  ToolBrand.swift
//  Bonsai World
//
//  Reference Data — Inventory Preparation — tool brands (Kaneshin, Okatsune, …).
//  Brand is never part of the tool type name — pick brand on the inventory item.
//

import Foundation

struct ToolBrand: ReferenceListItem {
    var id: UUID
    var name: String
    var sortOrder: Int
    var isActive: Bool

    init(id: UUID = UUID(), name: String, sortOrder: Int, isActive: Bool = true) {
        self.id = id
        self.name = name
        self.sortOrder = sortOrder
        self.isActive = isActive
    }
}
