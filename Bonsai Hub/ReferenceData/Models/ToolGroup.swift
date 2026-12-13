//
//  ToolGroup.swift
//  Bonsai World
//
//  Reference Data — Inventory Preparation — main tool groups (Pliers, Scissors, …).
//

import Foundation

struct ToolGroup: ReferenceListItem {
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
