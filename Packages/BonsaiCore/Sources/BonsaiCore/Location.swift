//
//  Location.swift
//  Bonsai World
//
//  Physical place a Tree lives. Canonical shared domain (macOS + iOS).
//  JSON keys match Mac `LocationReference` / `Database/Locations.json`.
//  Shape only — no UI, Garden picker, or map.
//

import Foundation

struct Location: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    /// User Profile Garden that owns this Location. Stored; not edited on iOS in this sprint.
    var gardenID: UUID
    /// Reference Data — Location Type. Stored; not edited on iOS in this sprint.
    var locationTypeID: UUID
    var locationDescription: String
    var notes: String
    var sortOrder: Int
    var isActive: Bool
    /// True for curated Bonsai World master locations. Grower-created rows stay false.
    var isSystemSeed: Bool
    /// Map pin owned by this Location. Trees never store coordinates.
    var geographicPosition: GeographicPosition?
    /// Environmental attributes for Growing Intelligence (Care Weather / Heat watch).
    var environment: LocationEnvironmentProfile
    /// Calendar year when the greenhouse spring heat / vent check was marked done (nil = not done).
    var greenhouseSpringCheckYear: Int?
    /// Last local or synced edit — CloudKit last-write-wins. Older files decode as distantPast.
    var modifiedDate: Date

    init(
        id: UUID = UUID(),
        name: String,
        gardenID: UUID,
        locationTypeID: UUID,
        locationDescription: String = "",
        notes: String = "",
        sortOrder: Int,
        isActive: Bool = true,
        isSystemSeed: Bool = false,
        geographicPosition: GeographicPosition? = nil,
        environment: LocationEnvironmentProfile = .unset,
        greenhouseSpringCheckYear: Int? = nil,
        modifiedDate: Date = .now
    ) {
        self.id = id
        self.name = name
        self.gardenID = gardenID
        self.locationTypeID = locationTypeID
        self.locationDescription = locationDescription
        self.notes = notes
        self.sortOrder = sortOrder
        self.isActive = isActive
        self.isSystemSeed = isSystemSeed
        self.geographicPosition = geographicPosition
        self.environment = environment
        self.greenhouseSpringCheckYear = greenhouseSpringCheckYear
        self.modifiedDate = modifiedDate
    }

    var latitude: Double? { geographicPosition?.latitude }
    var longitude: Double? { geographicPosition?.longitude }

    enum CodingKeys: String, CodingKey {
        case id, name, gardenID, locationTypeID, locationDescription, notes
        case sortOrder, isActive, isSystemSeed, geographicPosition, environment, greenhouseSpringCheckYear
        case modifiedDate
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        gardenID = try container.decode(UUID.self, forKey: .gardenID)
        locationTypeID = try container.decode(UUID.self, forKey: .locationTypeID)
        locationDescription = try container.decodeIfPresent(String.self, forKey: .locationDescription) ?? ""
        notes = try container.decodeIfPresent(String.self, forKey: .notes) ?? ""
        sortOrder = try container.decode(Int.self, forKey: .sortOrder)
        isActive = try container.decodeIfPresent(Bool.self, forKey: .isActive) ?? true
        isSystemSeed = try container.decodeIfPresent(Bool.self, forKey: .isSystemSeed) ?? false
        geographicPosition = try container.decodeIfPresent(GeographicPosition.self, forKey: .geographicPosition)
        environment = try container.decodeIfPresent(LocationEnvironmentProfile.self, forKey: .environment) ?? .unset
        greenhouseSpringCheckYear = try container.decodeIfPresent(Int.self, forKey: .greenhouseSpringCheckYear)
        modifiedDate = try container.decodeIfPresent(Date.self, forKey: .modifiedDate) ?? .distantPast
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(gardenID, forKey: .gardenID)
        try container.encode(locationTypeID, forKey: .locationTypeID)
        try container.encode(locationDescription, forKey: .locationDescription)
        try container.encode(notes, forKey: .notes)
        try container.encode(sortOrder, forKey: .sortOrder)
        try container.encode(isActive, forKey: .isActive)
        try container.encode(isSystemSeed, forKey: .isSystemSeed)
        try container.encodeIfPresent(geographicPosition, forKey: .geographicPosition)
        try container.encode(environment, forKey: .environment)
        try container.encodeIfPresent(greenhouseSpringCheckYear, forKey: .greenhouseSpringCheckYear)
        try container.encode(modifiedDate, forKey: .modifiedDate)
    }
}
