//
//  LibraryTreeCatalogMergeTests.swift
//  Bonsai HubTests
//
//  S3 sync policy — last-write-wins per Tree by modifiedDate.
//

import Foundation
import Testing
@testable import Bonsai_Hub

struct LibraryTreeCatalogMergeTests {
    @Test func newerProposedTreeWins() {
        let id = UUID()
        let older = makeTree(id: id, season: .winter, modified: Date(timeIntervalSince1970: 100))
        let newer = makeTree(id: id, season: .summer, modified: Date(timeIntervalSince1970: 200))
        let merged = LibraryTreeCatalogMerge.merge(disk: [older], proposed: [newer])
        #expect(merged.count == 1)
        #expect(merged[0].seasonPlacement == .summer)
    }

    @Test func newerDiskTreeWinsOverStaleProposed() {
        let id = UUID()
        let disk = makeTree(id: id, season: .winter, modified: Date(timeIntervalSince1970: 300))
        let stale = makeTree(id: id, season: .summer, modified: Date(timeIntervalSince1970: 100))
        let merged = LibraryTreeCatalogMerge.merge(disk: [disk], proposed: [stale])
        #expect(merged.count == 1)
        #expect(merged[0].seasonPlacement == .winter)
    }

    @Test func diskOnlyTreesAreKept() {
        let keepID = UUID()
        let editID = UUID()
        let diskOnly = makeTree(id: keepID, season: .winter, modified: Date(timeIntervalSince1970: 50))
        let sharedDisk = makeTree(id: editID, season: .summer, modified: Date(timeIntervalSince1970: 100))
        let sharedProposed = makeTree(id: editID, season: .winter, modified: Date(timeIntervalSince1970: 200))
        let merged = LibraryTreeCatalogMerge.merge(
            disk: [diskOnly, sharedDisk],
            proposed: [sharedProposed]
        )
        #expect(merged.count == 2)
        #expect(merged.contains { $0.id == keepID && $0.seasonPlacement == .winter })
        #expect(merged.contains { $0.id == editID && $0.seasonPlacement == .winter })
    }

    /// Documents why Delete Tree must write with mergeWithDisk: false —
    /// merge alone cannot express intentional removal.
    @Test func mergeCannotExpressDeletion() {
        let keep = makeTree(id: UUID(), season: .summer, modified: Date(timeIntervalSince1970: 100))
        let remove = makeTree(id: UUID(), season: .winter, modified: Date(timeIntervalSince1970: 100))
        let merged = LibraryTreeCatalogMerge.merge(disk: [keep, remove], proposed: [keep])
        #expect(merged.count == 2)
        #expect(merged.contains { $0.id == remove.id })
    }

    private func makeTree(id: UUID, season: TreeSeasonPlacement, modified: Date) -> Tree {
        Tree(
            id: id,
            botanicalName: "Test tree",
            bonsaiName: "TEST-TRE-2026-001",
            locationID: UUID(),
            seasonPlacement: season,
            modifiedDate: modified
        )
    }
}
