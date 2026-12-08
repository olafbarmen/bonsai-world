//
//  StockDetailQuickAction.swift
//  Bonsai World
//
//  Context Tools → Soil / Inventory stock detail (Edit Mode like Pot).
//

import Foundation

enum StockDetailQuickActionCommand: String, Hashable, Sendable {
    case edit
    case finish
}

struct StockDetailQuickActionRequest: Hashable, Sendable, Identifiable {
    let id: UUID
    let command: StockDetailQuickActionCommand

    init(command: StockDetailQuickActionCommand) {
        self.id = UUID()
        self.command = command
    }
}
