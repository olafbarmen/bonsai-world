//
//  ReferenceDataCategory.swift
//  Bonsai World
//
//  Categories managed in Settings → Reference Data.
//  Botanical taxonomy is one hierarchical library — not separate lists.
//

import Foundation

enum ReferenceDataCategory: String, CaseIterable, Identifiable, Hashable {
    case botanicalLibrary

    // Acquisition
    case acquisitionMethods
    case disposalMethods
    case suppliers
    case countries

    // Tree
    case styles
    case sizeClasses
    case treeStages

    // Work
    case workTypes

    // Growing
    case locations
    case locationTypes
    case potTypes
    case lightConditions

    // Soil
    case soilComponents
    case soilMixes

    // Fertilizer
    case fertilizerTypes

    // Inventory Preparation (lists only — no quantities)
    case inventoryPots
    case toolGroups
    case tools
    case toolBrands
    case wire
    case chemicals
    case consumables

    var id: Self { self }

    var title: String {
        switch self {
        case .botanicalLibrary: "Botanical Library"
        case .acquisitionMethods: "Acquisition Methods"
        case .disposalMethods: "Disposal Methods"
        case .suppliers: "Suppliers"
        case .countries: "Countries"
        case .styles: "Styles"
        case .sizeClasses: "Size Classes"
        case .treeStages: "Tree Stage"
        case .workTypes: "Work Types"
        case .locations: "Locations"
        case .locationTypes: "Location Types"
        case .potTypes: "Pot Types"
        case .lightConditions: "Light Conditions"
        case .soilComponents: "Soil Components"
        case .soilMixes: "Soil Mixes"
        case .fertilizerTypes: "Fertilizer Types"
        case .inventoryPots: "Pots"
        case .toolGroups: "Tool Groups"
        case .tools: "Tool Types"
        case .toolBrands: "Tool Brands"
        case .wire: "Wire"
        case .chemicals: "Chemicals"
        case .consumables: "Consumables"
        }
    }

    var group: ReferenceDataCategoryGroup {
        switch self {
        case .botanicalLibrary:
            .botanical
        case .acquisitionMethods, .disposalMethods, .suppliers, .countries:
            .acquisition
        case .styles, .sizeClasses, .treeStages:
            .tree
        case .workTypes:
            .work
        case .locations, .locationTypes, .potTypes, .lightConditions:
            .growing
        case .soilComponents, .soilMixes:
            .soil
        case .fertilizerTypes:
            .fertilizer
        case .inventoryPots, .toolGroups, .tools, .toolBrands, .wire, .chemicals, .consumables:
            .inventory
        }
    }
}

enum ReferenceDataCategoryGroup: String, CaseIterable, Identifiable {
    case botanical
    case acquisition
    case tree
    case work
    case growing
    case soil
    case fertilizer
    case inventory

    var id: Self { self }

    var title: String {
        switch self {
        case .botanical: "Botanical"
        case .acquisition: "Acquisition"
        case .tree: "Tree"
        case .work: "Work"
        case .growing: "Growing"
        case .soil: "Soil"
        case .fertilizer: "Fertilizer"
        case .inventory: "Inventory Preparation"
        }
    }

    var categories: [ReferenceDataCategory] {
        ReferenceDataCategory.allCases.filter { $0.group == self }
    }
}

/// Row model for flat Reference Data Manager lists (UI-facing).
struct ReferenceDataRecord: Identifiable, Hashable, Sendable {
    var id: UUID
    var name: String
    var sortOrder: Int
    var isActive: Bool
    /// Optional parent label (unused for flat lists).
    var subtitle: String?
    var parentID: UUID?
}

/// Draft for Add / Edit sheets on flat reference lists.
struct ReferenceDataDraft: Identifiable, Hashable, Sendable {
    /// Stable identity for sheet presentation.
    var id: UUID
    /// Existing entity id when editing; `nil` when creating.
    var entityID: UUID?
    var name: String
    var sortOrder: Int
    var isActive: Bool
    var parentID: UUID?
    /// Tool Types — comma-separated search aliases.
    var searchAliases: String?

    var isNew: Bool { entityID == nil }

    static func blank(sortOrder: Int, parentID: UUID? = nil) -> ReferenceDataDraft {
        ReferenceDataDraft(
            id: UUID(),
            entityID: nil,
            name: "",
            sortOrder: sortOrder,
            isActive: true,
            parentID: parentID,
            searchAliases: nil
        )
    }
}

enum SettingsPane: String, CaseIterable, Identifiable, Hashable {
    case gettingStarted
    case macAndIPhone
    case sendFeedback
    case userProfile
    case regionalSettings
    case referenceData
    case potBrandsAndMakers
    case appearance
    case experience
    case notifications
    case care
    case seasonalAlerts
    case social
    case libraryManagement
    case seedStratificationKnowledge
    case bonsAIAddOn

    var id: Self { self }

    var title: String {
        switch self {
        case .gettingStarted: "Welcome to Bonsai World"
        case .macAndIPhone: "Mac and iPhone"
        case .sendFeedback: "Send feedback"
        case .userProfile: "User Profile"
        case .regionalSettings: "Regional Settings"
        case .referenceData: "Reference Data"
        case .potBrandsAndMakers: "Pot Brands & Makers"
        case .appearance: "Appearance"
        case .experience: "Experience"
        case .notifications: "Notifications"
        case .care: "Care"
        case .seasonalAlerts: "Seasonal alerts"
        case .social: "Social"
        case .libraryManagement: "Library Management"
        case .seedStratificationKnowledge: "Seed Stratification"
        case .bonsAIAddOn: "API Add-on"
        }
    }

    var systemImage: String {
        switch self {
        case .gettingStarted: "hand.wave"
        case .macAndIPhone: "laptopcomputer.and.iphone"
        case .sendFeedback: "envelope"
        case .userProfile: "person.crop.circle"
        case .regionalSettings: "globe"
        case .referenceData: "list.bullet.rectangle"
        case .potBrandsAndMakers: "seal"
        case .appearance: "paintbrush"
        case .experience: "square.stack.3d.up"
        case .notifications: "bell"
        case .care: "drop"
        case .seasonalAlerts: "calendar.badge.exclamationmark"
        case .social: "person.2"
        case .libraryManagement: "externaldrive"
        case .seedStratificationKnowledge: "leaf.arrow.triangle.circlepath"
        case .bonsAIAddOn: "sparkles"
        }
    }
}
