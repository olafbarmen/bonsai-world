//
//  EconomyValuation.swift
//  BonsaiCore
//
//  Shared money rules for Economy. Current value falls back to purchase price.
//

import Foundation

enum EconomyValuation {
    /// Effective current worth: explicit current value, else purchase price.
    static func effectiveCurrent(currentValue: Decimal?, purchasePrice: Decimal?) -> Decimal? {
        currentValue ?? purchasePrice
    }
}

extension Tree {
    /// Purchase price when set.
    var economyPurchasePrice: Decimal? { purchasePrice }

    /// Current worth for Economy totals (``currentValue``, else ``purchasePrice``).
    var economyCurrentValue: Decimal? {
        EconomyValuation.effectiveCurrent(currentValue: currentValue, purchasePrice: purchasePrice)
    }
}

extension Pot {
    /// Owned pots that still count as assets (not sold / broken / retired).
    var isEconomyAsset: Bool {
        switch status {
        case .available, .reserved, .inUse: true
        case .sold, .broken, .retired: false
        }
    }

    var economyPurchasePrice: Decimal? { purchasePrice }

    var economyCurrentValue: Decimal? {
        EconomyValuation.effectiveCurrent(currentValue: currentValue, purchasePrice: purchasePrice)
    }
}
