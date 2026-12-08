//
//  TreeListColumnFilters.swift
//  Bonsai World
//
//  AND filters for the Trees list — one value per list column, plus Genus.
//

import Foundation

struct TreeListColumnFilters: Equatable, Sendable {
    var genusID: UUID?
    var botanicalName: String?
    var tripName: String?
    var ageYears: Int?
    var styleID: UUID?
    var treeStageID: UUID?
    var locationID: UUID?
    var potName: String?
    var acquisitionYear: Int?
    var lastRepotYear: Int?

    var isActive: Bool {
        genusID != nil
            || botanicalName != nil
            || tripName != nil
            || ageYears != nil
            || styleID != nil
            || treeStageID != nil
            || locationID != nil
            || potName != nil
            || acquisitionYear != nil
            || lastRepotYear != nil
    }

    mutating func clear() {
        self = TreeListColumnFilters()
    }
}

enum TreeListColumnFilterMatching {
    @MainActor
    static func matches(
        tree: Tree,
        tripName: String,
        potName: String,
        lastRepotDate: Date?,
        filters: TreeListColumnFilters
    ) -> Bool {
        guard filters.isActive else { return true }

        if let genusID = filters.genusID, tree.genusID != genusID {
            return false
        }
        if let botanicalName = filters.botanicalName {
            let trimmed = tree.botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.caseInsensitiveCompare(botanicalName) != .orderedSame {
                return false
            }
        }
        if let wantedTrip = filters.tripName {
            let trip = tripName.trimmingCharacters(in: .whitespacesAndNewlines)
            if trip.isEmpty || trip.caseInsensitiveCompare(wantedTrip) != .orderedSame {
                return false
            }
        }
        if let ageYears = filters.ageYears, tree.ageInWholeYears() != ageYears {
            return false
        }
        if let styleID = filters.styleID, tree.styleID != styleID {
            return false
        }
        if let treeStageID = filters.treeStageID, tree.treeStageID != treeStageID {
            return false
        }
        if let locationID = filters.locationID, tree.locationID != locationID {
            return false
        }
        if let wantedPot = filters.potName {
            let pot = potName.trimmingCharacters(in: .whitespacesAndNewlines)
            if pot.isEmpty || pot.caseInsensitiveCompare(wantedPot) != .orderedSame {
                return false
            }
        }
        if let acquisitionYear = filters.acquisitionYear {
            guard let date = tree.acquisitionDate else { return false }
            if Calendar.current.component(.year, from: date) != acquisitionYear {
                return false
            }
        }
        if let lastRepotYear = filters.lastRepotYear {
            guard let date = lastRepotDate else { return false }
            if Calendar.current.component(.year, from: date) != lastRepotYear {
                return false
            }
        }
        return true
    }
}
