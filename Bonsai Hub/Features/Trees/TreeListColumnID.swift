//
//  TreeListColumnID.swift
//  Bonsai World
//
//  Identifiers for Tree List information columns.
//  Visibility and order are owned by TreeListColumnConfiguration.
//

import Foundation

/// Columns available in the Trees collection data grid.
/// Botanical Name is the identity column (always visible).
enum TreeListColumnID: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case botanicalName
    /// Yamadori Trees / Transferred only — inserted after Botanical Name at render time.
    case trip
    case age
    case style
    case treeStatus
    case location
    case pot
    case acquisition
    case lastRepot

    var id: String { rawValue }

    var title: String {
        switch self {
        case .botanicalName: "Botanical Name"
        case .trip: "Trip"
        case .age: "Age"
        case .style: "Style"
        case .treeStatus: "Tree Stage"
        case .location: "Location"
        case .pot: "Pot"
        case .acquisition: "Acquisition"
        case .lastRepot: "Last Repot"
        }
    }

    /// Identity column — cannot be hidden.
    var isRequired: Bool {
        self == .botanicalName
    }

    /// Soft minimum so labels remain readable when many columns share the row.
    var minimumWidth: CGFloat {
        switch self {
        case .botanicalName: 196
        case .trip: 120
        case .style, .location, .pot: 80
        case .treeStatus, .lastRepot: 80
        case .acquisition, .age: 64
        }
    }

    /// Default column order for Garden Trees (Trip is injected on Yamadori list scopes).
    /// Count must stay ≤ slots in `TreeListView.table` (indexed `tableColumn(at:)`).
    static let defaultOrder: [TreeListColumnID] = [
        .botanicalName,
        .age,
        .style,
        .treeStatus,
        .location,
        .pot,
        .acquisition,
        .lastRepot
    ]

    static var maximumColumnCount: Int { allCases.count }
}
