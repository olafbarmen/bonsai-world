//
//  LibraryMigrationMarker.swift
//  Bonsai World
//
//  P0 marker written into Database/ so P1 can put old Drive-package builds
//  into read-only mode once the live library has moved.
//

import Foundation

struct LibraryMigrationMarker: Codable, Sendable, Equatable {
    var schema: String
    var phase: String
    var lockedAt: String?
    var canonicalTreeCount: Int?
    var source: String?
    var note: String?
    var writtenAt: String?

    static let schemaV1 = "bonsai.world.libraryMigrationMarker.v1"
    static let phaseP0 = "P0"
    static let phaseP1Moved = "P1-moved"
    static let phaseP2DriveRetired = "P2-drive-retired"

    static func makeP0(treeCount: Int, source: String) -> LibraryMigrationMarker {
        let formatter = ISO8601DateFormatter()
        return LibraryMigrationMarker(
            schema: schemaV1,
            phase: phaseP0,
            lockedAt: "2026-11-12",
            canonicalTreeCount: treeCount,
            source: source,
            note: "Live library is local-first. iCloud Drive package is transport/legacy until P1.",
            writtenAt: formatter.string(from: Date())
        )
    }
}
