//
//  Collection.swift
//  Bonsai World
//
//  Collections are organizational — not part of the physical hierarchy.
//  Canonical shared domain (macOS + iOS). Shape only — no UI or storage.
//
//  Physical hierarchy (owns geography):
//    User → Gardens → Locations → Trees
//
//  Organizational:
//    Collections → Tree references only (many-to-many)
//
//  Gardens own Address + Garden Position (Map Center).
//  Locations own Latitude / Longitude.
//  Trees reference exactly one Location and never store coordinates.
//  Collections never own a geographic position. On the map they appear only as a Collection Filter.
//

import Foundation

// MARK: - Collection type

/// Manual membership vs rule-based Smart Collections.
/// System Smart Collection placeholders are seeded for navigation; filter rules are not evaluated yet.
enum CollectionType: String, Codable, CaseIterable, Hashable, Sendable {
    case manual
    case smart

    var displayName: String {
        switch self {
        case .manual:
            "Manual Collection"
        case .smart:
            "Smart Collection"
        }
    }
}

// MARK: - Smart Collection foundation (unused until Smart Collections ship)

/// Reserved configuration for Smart Collections — not evaluated yet.
struct SmartCollectionDefinition: Codable, Hashable, Sendable {
    /// Filter criteria that determine automatic membership (future).
    var filterRules: [SmartCollectionFilterRule] = []
    /// Optional sort order for resolved member trees (future).
    var sort: SmartCollectionSort?
    /// Optional grouping of resolved members (future).
    var grouping: SmartCollectionGrouping?
}

/// Filter rule placeholder — schema defined when Smart Collections ship.
struct SmartCollectionFilterRule: Codable, Hashable, Sendable {}

/// Sort placeholder — schema defined when Smart Collections ship.
struct SmartCollectionSort: Codable, Hashable, Sendable {}

/// Grouping placeholder — schema defined when Smart Collections ship.
struct SmartCollectionGrouping: Codable, Hashable, Sendable {}

// MARK: - Collection

struct Collection: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var description: String
    /// Manual vs Smart. Existing records without this field decode as `.manual`.
    var type: CollectionType
    /// Optional accent token (for example a hex string or named token). Presentation maps this later.
    var color: String?
    /// Optional SF Symbol name for the collection.
    var icon: String?
    /// Manual member trees — **Tree IDs only**. Never stores Tree objects or a separate tree catalog.
    /// For `.manual` collections this is the membership source of truth.
    /// Smart collections (future) will resolve membership from ``smartDefinition`` instead.
    /// Membership only — never latitude / longitude.
    var treeIDs: [UUID]
    /// Smart Collection rules and presentation options. `nil` for manual collections. Unused until Smart Collections ship.
    var smartDefinition: SmartCollectionDefinition?

    // MARK: - Care / Watering policy (manual Collections)

    /// When true, this Manual Collection defines watering policy for members.
    /// A Tree may have only one Care-policy Collection (``Tree/carePolicyCollectionID``).
    var isCarePolicyCollection: Bool
    var wateringMode: WateringMode
    /// Times per day when ``wateringMode`` is ``WateringMode/auto`` (1…3).
    var autoTimesPerDay: Int
    /// Stored for a future high-temp watch slice — not evaluated yet.
    var heatWatchEnabled: Bool

    /// Last local write. CloudKit last-write-wins stamp. Legacy records decode as `.distantPast`.
    var modifiedDate: Date

    init(
        id: UUID = UUID(),
        name: String,
        description: String = "",
        type: CollectionType = .manual,
        color: String? = nil,
        icon: String? = nil,
        treeIDs: [UUID] = [],
        smartDefinition: SmartCollectionDefinition? = nil,
        isCarePolicyCollection: Bool = false,
        wateringMode: WateringMode = .silent,
        autoTimesPerDay: Int = 1,
        heatWatchEnabled: Bool = false,
        modifiedDate: Date = .now
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.type = type
        self.color = color
        self.icon = icon
        self.treeIDs = treeIDs
        self.smartDefinition = smartDefinition
        self.isCarePolicyCollection = isCarePolicyCollection
        self.wateringMode = wateringMode
        self.autoTimesPerDay = WateringMode.clampedTimes(autoTimesPerDay)
        self.heatWatchEnabled = heatWatchEnabled
        self.modifiedDate = modifiedDate
    }

    enum CodingKeys: String, CodingKey {
        case id, name, description, type, color, icon, treeIDs, smartDefinition
        case isCarePolicyCollection, wateringMode, autoTimesPerDay, heatWatchEnabled
        case modifiedDate
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        description = try container.decodeIfPresent(String.self, forKey: .description) ?? ""
        type = try container.decodeIfPresent(CollectionType.self, forKey: .type) ?? .manual
        color = try container.decodeIfPresent(String.self, forKey: .color)
        icon = try container.decodeIfPresent(String.self, forKey: .icon)
        treeIDs = try container.decodeIfPresent([UUID].self, forKey: .treeIDs) ?? []
        smartDefinition = try container.decodeIfPresent(SmartCollectionDefinition.self, forKey: .smartDefinition)
        isCarePolicyCollection = try container.decodeIfPresent(Bool.self, forKey: .isCarePolicyCollection) ?? false
        wateringMode = try container.decodeIfPresent(WateringMode.self, forKey: .wateringMode) ?? .silent
        autoTimesPerDay = WateringMode.clampedTimes(
            try container.decodeIfPresent(Int.self, forKey: .autoTimesPerDay) ?? 1
        )
        heatWatchEnabled = try container.decodeIfPresent(Bool.self, forKey: .heatWatchEnabled) ?? false
        modifiedDate = try container.decodeIfPresent(Date.self, forKey: .modifiedDate) ?? .distantPast
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(description, forKey: .description)
        try container.encode(type, forKey: .type)
        try container.encodeIfPresent(color, forKey: .color)
        try container.encodeIfPresent(icon, forKey: .icon)
        try container.encode(treeIDs, forKey: .treeIDs)
        if let smartDefinition {
            try container.encode(smartDefinition, forKey: .smartDefinition)
        }
        try container.encode(isCarePolicyCollection, forKey: .isCarePolicyCollection)
        try container.encode(wateringMode, forKey: .wateringMode)
        try container.encode(autoTimesPerDay, forKey: .autoTimesPerDay)
        try container.encode(heatWatchEnabled, forKey: .heatWatchEnabled)
        try container.encode(modifiedDate, forKey: .modifiedDate)
    }
}

extension Collection {
    /// Default for new and legacy collections.
    static let defaultType: CollectionType = .manual

    /// When `true`, Collection Detail shows the Kind summary row (Manual / Smart).
    static let showsKindInSummary = false

    var isManual: Bool { type == .manual }
    var isSmart: Bool { type == .smart }

    /// Manual Collections and Favorite Trees carry real membership and sync via CloudKit.
    /// Other system Smart Collections resolve membership locally and never sync.
    var syncsViaCloudKit: Bool {
        Self.syncsViaCloudKit(id: id, type: type)
    }

    static func syncsViaCloudKit(id: UUID, type: CollectionType) -> Bool {
        if SystemSmartCollections.isFavoriteTrees(id) { return true }
        if SystemSmartCollections.ids.contains(id) { return false }
        return type == .manual
    }

    /// Resolves a CloudKit pull against the local record. Returns `nil` when local stays.
    /// Last write wins on ``modifiedDate``. When both sides still carry the legacy
    /// pre-sync stamp, membership is unioned so neither device's list is dropped.
    static func cloudKitMerge(local: Collection, remote: Collection) -> Collection? {
        let legacyStamp = Date(timeIntervalSince1970: 0)
        if local.modifiedDate <= legacyStamp, remote.modifiedDate <= legacyStamp {
            var merged = remote
            merged.modifiedDate = local.modifiedDate
            var seen = Set(remote.treeIDs)
            for id in local.treeIDs where seen.insert(id).inserted {
                merged.treeIDs.append(id)
            }
            return merged == local ? nil : merged
        }
        guard remote.modifiedDate >= local.modifiedDate else { return nil }
        var comparable = remote
        comparable.modifiedDate = local.modifiedDate
        return comparable == local ? nil : remote
    }
}
