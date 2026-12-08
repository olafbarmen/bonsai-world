//
//  TreePlacementStrategy.swift
//  BonsaiCore
//
//  Whether a Tree moves with the seasons, or stays outdoors year-round.
//  Home / Winter Locations are stored on Tree; ``locationID`` is standing now
//  and follows Season for seasonal trees.
//

import Foundation

/// Year-round placement policy for a Tree.
enum TreePlacementStrategy: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    /// Moves between Home (summer) and Winter Locations by season.
    case seasonal
    /// Stays outdoors. Empty Winter means Home only; a Winter place follows Season.
    case alwaysOutdoors
    /// Stays at Home year-round. No Winter place.
    case alwaysIndoors

    var id: Self { self }

    var title: String {
        switch self {
        case .seasonal: "Seasonal — in / out by season"
        case .alwaysOutdoors: "Always outdoors"
        case .alwaysIndoors: "Always indoors"
        }
    }

    /// Home, Winter, and Season. Empty Winter on Always outdoors means one place.
    var offersWinterPlace: Bool {
        switch self {
        case .seasonal, .alwaysOutdoors: true
        case .alwaysIndoors: false
        }
    }
}

/// Current season mode for a seasonal Tree (not used for Always outdoors reminders).
/// Drives ``Tree/locationID`` (standing now) from Home / Winter.
enum TreeSeasonPlacement: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case summer
    case winter

    var id: Self { self }

    var title: String {
        switch self {
        case .summer: "Summer"
        case .winter: "Winter"
        }
    }
}
