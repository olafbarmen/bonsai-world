//
//  MobileSoilStockError.swift
//  Bonsai World
//

import Foundation

enum MobileSoilStockError: Error, LocalizedError, Sendable {
    case bagSizeMustBePositive
    case bagCountCannotBeNegative
    case missingComponent
    case notFound

    var errorDescription: String? {
        switch self {
        case .bagSizeMustBePositive:
            return "Bag size must be greater than zero."
        case .bagCountCannotBeNegative:
            return "Bag count cannot be negative."
        case .missingComponent:
            return "Choose a material from the catalog."
        case .notFound:
            return "Soil stock line not found."
        }
    }
}
