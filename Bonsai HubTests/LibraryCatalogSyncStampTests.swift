//
//  LibraryCatalogSyncStampTests.swift
//  Bonsai HubTests
//
//  Guards iPhone catalog parity: stamp math + Winter Care checklist scope.
//

import Foundation
import Testing
@testable import Bonsai_Hub

struct LibraryCatalogSyncStampTests {
    @Test func dashboardMyTreesMatchesGardenAndIPhoneFilter() {
        let garden = makeTree(id: UUID(), season: .summer, yamadoriNursery: false, disposed: false)
        let nursery = makeTree(id: UUID(), season: .summer, yamadoriNursery: true, disposed: false)
        let former = makeTree(id: UUID(), season: .summer, yamadoriNursery: false, disposed: true)
        let metrics = DashboardCollectionSummary.heroMetrics(
            trees: [garden, nursery, former],
            treeStages: [],
            acquisitionMethods: [],
            disposalMethods: []
        )
        #expect(metrics.first { $0.id == "inCare" }?.count == 1)
        #expect(DashboardCollectionSummary.gardenTreesInCare(from: [garden, nursery, former]).count == 1)
    }

    @Test func stampCountsMatchCatalogFilters() {
        let inCareSummer = makeTree(
            id: UUID(),
            season: .summer,
            yamadoriNursery: false,
            disposed: false
        )
        let inCareWinter = makeTree(
            id: UUID(),
            season: .winter,
            yamadoriNursery: false,
            disposed: false
        )
        let nursery = makeTree(
            id: UUID(),
            season: .summer,
            yamadoriNursery: true,
            disposed: false
        )
        let former = makeTree(
            id: UUID(),
            season: .summer,
            yamadoriNursery: false,
            disposed: true
        )
        let stamp = LibraryCatalogSyncStamp.make(
            from: [inCareSummer, inCareWinter, nursery, former],
            deviceName: "Test Mac"
        )
        #expect(stamp.treeCount == 4)
        #expect(stamp.myTreesCount == 2)
        #expect(stamp.seasonalSummerCount == 1)
    }

    @Test func localCatalogBehindWhenMissingTrees() {
        let stamp = LibraryCatalogSyncStamp(
            treeCount: 126,
            myTreesCount: 105,
            seasonalSummerCount: 0,
            deviceName: "Mac"
        )
        #expect(stamp.isLocalCatalogBehind(localTreeCount: 97))
        #expect(stamp.isLocalCatalogBehind(localTreeCount: 126) == false)
        #expect(stamp.isLocalCatalogBehind(localTreeCount: 125) == false) // within slack 2
        #expect(stamp.isLocalCatalogBehind(localTreeCount: 123))
    }

    @Test func winterChecklistUsesSharedHelper() {
        let summer = makeTree(id: UUID(), season: .summer, yamadoriNursery: false, disposed: false)
        let winter = makeTree(id: UUID(), season: .winter, yamadoriNursery: false, disposed: false)
        let active = LibraryWinterCareCatalog.treesNeedingChecklist(
            from: [summer, winter],
            winterCareActive: true
        )
        #expect(active.map(\.id) == [summer.id])
        let inactive = LibraryWinterCareCatalog.treesNeedingChecklist(
            from: [summer, winter],
            winterCareActive: false
        )
        #expect(inactive.isEmpty)
    }

    /// Phone stuck snapshot (97 trees / ~94 summer) must be detected as behind Mac stamp.
    @Test func phoneStuckSnapshotIsBehindMacStamp() {
        let mac = LibraryCatalogSyncStamp(
            treeCount: 126,
            myTreesCount: 105,
            seasonalSummerCount: 0,
            deviceName: "Mac"
        )
        #expect(mac.isLocalCatalogBehind(localTreeCount: 97))
        #expect(mac.isLocalCatalogBehind(localTreeCount: 117)) // current phone iCloud package
        let winterFromStuckSummerHeavy = LibraryWinterCareCatalog.treesNeedingChecklist(
            from: (0..<94).map { _ in
                makeTree(id: UUID(), season: .summer, yamadoriNursery: false, disposed: false)
            },
            winterCareActive: true
        )
        #expect(winterFromStuckSummerHeavy.count == 94)
        #expect(
            LibraryWinterCareCatalog.treesNeedingChecklist(
                from: (0..<105).map { _ in
                    makeTree(id: UUID(), season: .winter, yamadoriNursery: false, disposed: false)
                },
                winterCareActive: true
            ).isEmpty
        )
    }

    @Test func writerLeaseCatalogCountsDetectBehindPhone() {
        let lease = LibraryWriterLease(
            deviceName: "Mac",
            treeCount: 126,
            myTreesCount: 105
        )
        #expect(lease.isLocalCatalogBehind(localTreeCount: 117))
        #expect(lease.isLocalCatalogBehind(localTreeCount: 126) == false)
        let oldLease = LibraryWriterLease(deviceName: "Mac")
        #expect(oldLease.isLocalCatalogBehind(localTreeCount: 97) == false)
    }

    @Test func homeMyTreesMatchesPackageMyTreesNotTotal() {
        // Regression: Home “Trees” card is myTrees, not trees.count (117 total ≠ 97 Home).
        let myCare = makeTree(id: UUID(), season: .winter, yamadoriNursery: false, disposed: false)
        let nursery = makeTree(id: UUID(), season: .summer, yamadoriNursery: true, disposed: false)
        let former = makeTree(id: UUID(), season: .summer, yamadoriNursery: false, disposed: true)
        let all = [myCare, nursery, former]
        let stamp = LibraryCatalogSyncStamp.make(from: all, deviceName: "Test")
        #expect(stamp.treeCount == 3)
        #expect(stamp.myTreesCount == 1)
        #expect(stamp.treeCount != stamp.myTreesCount)
    }

    @Test func treesCatalogZipRoundTripsTreesJSON() throws {
        let payload = Data(#"{"trees":[{},{},{}]}"#.utf8)
        let archive = try LibraryTreesCatalogZip.makeArchive(treesJSON: payload)
        let extracted = try LibraryTreesCatalogZip.extractTreesJSON(from: archive)
        #expect(extracted == payload)
        #expect(LibraryTreesCatalogZip.packageRelativePath == "Database/TreesCatalog.zip")
    }

    @Test func catalogApplyGateRejectsSmallerThanStamp() {
        let stamp = LibraryCatalogSyncStamp(
            treeCount: 126,
            myTreesCount: 105,
            seasonalSummerCount: 0,
            deviceName: "Mac"
        )
        #expect(stamp.isLocalCatalogBehind(localTreeCount: 117))
        #expect(stamp.isLocalCatalogBehind(localTreeCount: 126) == false)
    }

    @Test func sharedCatalogReaderRoundTripsTreesJSON() throws {
        let tree = makeTree(id: UUID(), season: .summer, yamadoriNursery: false, disposed: false)
        let data = try LibraryTreesCatalog.encode([tree])
        let decoded = try LibraryTreesCatalog.decode(data)
        #expect(decoded.map(\.id) == [tree.id])
        #expect(LibraryTreesCatalog.relativePath == "Database/Trees.json")
        #expect(LibraryTreesCatalog.relativePath == LibraryPackageLayout.treesFileName)
    }

    @Test func sharedCatalogReaderReturnsNilWhenFileMissing() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("BonsaiCatalogRead-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        #expect(try LibraryTreesCatalog.read(packageRoot: root) == nil)
    }

    @Test func sharedCatalogReaderReadsPackageRoot() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("BonsaiCatalogRead-\(UUID().uuidString)", isDirectory: true)
        let database = root.appendingPathComponent("Database", isDirectory: true)
        try FileManager.default.createDirectory(at: database, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let tree = makeTree(id: UUID(), season: .winter, yamadoriNursery: false, disposed: false)
        try LibraryTreesCatalog.encode([tree]).write(
            to: root.appendingPathComponent(LibraryTreesCatalog.relativePath)
        )
        let loaded = try LibraryTreesCatalog.read(packageRoot: root)
        #expect(loaded?.map(\.id) == [tree.id])
    }

    private func makeTree(
        id: UUID,
        season: TreeSeasonPlacement,
        yamadoriNursery: Bool,
        disposed: Bool
    ) -> Tree {
        Tree(
            id: id,
            botanicalName: "Test tree",
            bonsaiName: "TEST-TRE-2026-001",
            locationID: UUID(),
            yamadoriNursery: yamadoriNursery,
            disposalMethodID: disposed
                ? UUID(uuidString: "10000000-0000-4000-8000-090000000005")
                : nil,
            seasonPlacement: season
        )
    }
}
