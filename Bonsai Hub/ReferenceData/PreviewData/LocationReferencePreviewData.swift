//
//  LocationReferencePreviewData.swift
//  Bonsai World
//
//  Reference Data seed — Growing → Locations (scoped to Default Garden).
//

import Foundation

enum LocationReferencePreviewData {
    private static func typeID(_ n: Int) -> UUID {
        ReferencePreviewSeed.id(list: 15, n: n)
    }

    private static var gardenID: UUID { GardenSeed.defaultGardenID }

    /// Generic Bonsai World master locations only. Personal placements stay in the grower's library.
    static let all: [LocationReference] = [
        LocationReference(
            id: ReferencePreviewSeed.id(list: 11, n: 1),
            name: "Hage",
            gardenID: gardenID,
            locationTypeID: typeID(2), // Outdoor
            sortOrder: 1,
            isSystemSeed: true
        ),
        LocationReference(
            id: ReferencePreviewSeed.id(list: 11, n: 2),
            name: "Drivhus",
            gardenID: gardenID,
            locationTypeID: typeID(1), // Greenhouse
            sortOrder: 2,
            isSystemSeed: true
        ),
        LocationReference(
            id: ReferencePreviewSeed.id(list: 11, n: 3),
            name: "Kaldbenk",
            gardenID: gardenID,
            locationTypeID: typeID(7), // Cold Frame
            sortOrder: 3,
            isSystemSeed: true
        ),
        LocationReference(
            id: ReferencePreviewSeed.id(list: 11, n: 4),
            name: "Bonsai-bord",
            gardenID: gardenID,
            locationTypeID: typeID(5), // Bench
            sortOrder: 4,
            isSystemSeed: true
        ),
        LocationReference(
            id: ReferencePreviewSeed.id(list: 11, n: 5),
            name: "Vinterlagring",
            gardenID: gardenID,
            locationTypeID: typeID(4), // Winter Storage
            sortOrder: 5,
            isSystemSeed: true
        ),
        LocationReference(
            id: ReferencePreviewSeed.id(list: 11, n: 6),
            name: "Innendørs",
            gardenID: gardenID,
            locationTypeID: typeID(3), // Indoor
            sortOrder: 6,
            isSystemSeed: true
        ),
    ]
}
