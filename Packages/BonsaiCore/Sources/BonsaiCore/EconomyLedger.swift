//
//  EconomyLedger.swift
//  BonsaiCore
//
//  Manual Economy lines: Other Assets, Education spend, and future service income.
//  Shared Mac + iPhone JSON shape (`Database/EconomyLedger.json`).
//

import Foundation

enum EconomyLedgerKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case otherAsset
    case education
    case serviceIncome

    var id: Self { self }

    var title: String {
        switch self {
        case .otherAsset: "Other Assets"
        case .education: "Education"
        case .serviceIncome: "Services"
        }
    }
}

struct EconomyLedgerEntry: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var kind: EconomyLedgerKind
    var title: String
    var notes: String
    /// Education spend or service income amount.
    var amount: Decimal?
    /// Other asset purchase price.
    var purchasePrice: Decimal?
    /// Other asset current value (falls back to purchase when nil).
    var currentValue: Decimal?
    var date: Date?
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        kind: EconomyLedgerKind,
        title: String,
        notes: String = "",
        amount: Decimal? = nil,
        purchasePrice: Decimal? = nil,
        currentValue: Decimal? = nil,
        date: Date? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.notes = notes
        self.amount = amount
        self.purchasePrice = purchasePrice
        self.currentValue = currentValue
        self.date = date
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var economyPurchasePrice: Decimal? {
        switch kind {
        case .otherAsset: purchasePrice
        case .education, .serviceIncome: amount
        }
    }

    var economyCurrentValue: Decimal? {
        switch kind {
        case .otherAsset:
            EconomyValuation.effectiveCurrent(currentValue: currentValue, purchasePrice: purchasePrice)
        case .education, .serviceIncome:
            amount
        }
    }
}

struct LibraryEconomyLedgerFile: Codable, Hashable, Sendable {
    var schemaVersion: Int
    var entries: [EconomyLedgerEntry]

    init(schemaVersion: Int = 1, entries: [EconomyLedgerEntry] = []) {
        self.schemaVersion = schemaVersion
        self.entries = entries
    }
}
