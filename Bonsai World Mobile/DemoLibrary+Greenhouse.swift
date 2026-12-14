//
//  DemoLibrary+Greenhouse.swift
//  Bonsai World
//
//  Errors for Greenhouse CRUD (methods live on DemoLibrary — private(set) access).
//

import Foundation

enum MobileGreenhouseError: Error, LocalizedError, Sendable {
    case missingName
    case missingGarden
    case missingLocationType
    case duplicateLocation
    case treesStillPresent
    case notFound

    var errorDescription: String? {
        switch self {
        case .missingName:
            return "Enter a name for the greenhouse."
        case .missingGarden:
            return "Choose a garden."
        case .missingLocationType:
            return "Reference Data is missing the Greenhouse or Cold Frame location type."
        case .duplicateLocation:
            return "A greenhouse already uses this Location name."
        case .treesStillPresent:
            return "Move or reassign trees before deleting this greenhouse."
        case .notFound:
            return "Greenhouse not found."
        }
    }
}
