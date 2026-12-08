//
//  TreeStageTests.swift
//  Bonsai World
//

import Foundation
import Testing
@testable import Bonsai_Hub

struct TreeStageTests {
    private let engine = FertilizerEngine()
    private let locationID = UUID()

    // MARK: - Fertilization mode mapping

    @Test(arguments: [
        ("Young Plant", FertilizerStage.development),
        ("Pre-Bonsai", FertilizerStage.development),
        ("Trunk Development", FertilizerStage.development),
        ("Primary Branch Development", FertilizerStage.development),
        ("Refinement", FertilizerStage.refinement),
        ("Developed Bonsai", FertilizerStage.refinement),
        ("Yamadori – Newly Collected", FertilizerStage.establishment),
    ])
    func treeStageMapsToFertilizerStage(name: String, expected: FertilizerStage) {
        #expect(TreeStageFertilizerMapping.fertilizerStage(forTreeStageName: name) == expected)
    }

    // MARK: - Yamadori newly collected safety rule (legacy custom stage)

    @Test func newlyCollectedYamadoriSpringIsNoFeeding() {
        assertNoFeeding(season: .spring, growth: .activeExtension)
    }

    @Test func newlyCollectedYamadoriSummerIsNoFeeding() {
        assertNoFeeding(season: .summer, growth: .activeExtension)
    }

    @Test func newlyCollectedYamadoriDevelopmentLikeGrowthIsNoFeeding() {
        assertNoFeeding(season: .spring, growth: .budsOpening)
        assertNoFeeding(season: .summer, growth: .firstFlushHardened)
    }

    @Test func newlyCollectedYamadoriTreePlanIsNoFeedingInSpring() {
        let tree = makeTree(stageName: TreeStageFertilizerMapping.legacyNewlyCollectedYamadoriName)
        let plan = planner.plan(
            for: tree,
            treeStageName: TreeStageFertilizerMapping.legacyNewlyCollectedYamadoriName,
            speciesName: "Acer palmatum",
            now: date(year: 2026, month: 4, day: 15)
        )
        #expect(plan.recommendation == "No feeding")
        #expect(plan.advice?.intensity == FertilizerIntensity.none)
        #expect(plan.advice?.isFeeding == false)
    }

    // MARK: - Acquisition method independence

    @Test func yamadoriAcquisitionDoesNotImplyNewlyCollectedStage() {
        let yamadoriMethodID = UUID()
        var tree = makeTree(stageName: "Trunk Development")
        tree.acquisitionMethodID = yamadoriMethodID

        let plan = planner.plan(
            for: tree,
            treeStageName: "Trunk Development",
            speciesName: "Acer palmatum",
            now: date(year: 2026, month: 4, day: 15)
        )
        #expect(plan.recommendation != "No feeding" || plan.advice?.isFeeding == true)
        #expect(!TreeStageFertilizerMapping.isNewlyCollectedYamadori("Trunk Development"))
    }

    // MARK: - Legacy migration

    @Test(arguments: [
        ("Frøplante", "Young Plant"),
        ("Stikling", "Young Plant"),
        ("Ungplante", "Young Plant"),
        ("Prebonsai", "Pre-Bonsai"),
        ("Under utvikling", "Trunk Development"),
        ("Bonsai", "Trunk Development"),
        ("Ferdig bonsai", "Developed Bonsai"),
        ("Yamadori", "Young Plant"),
        ("Yamadori – Newly Collected", "Young Plant"),
        ("Seed", "Young Plant"),
        ("Seedling", "Young Plant"),
        ("Cutting", "Young Plant"),
        ("Nursery Stock", "Young Plant"),
        ("In Training", "Trunk Development"),
        ("Exhibition", "Developed Bonsai"),
        ("Refinement", "Refinement"),
        ("Pre-Bonsai", "Pre-Bonsai"),
    ])
    func legacyNamesMigrateToCanonical(legacy: String, canonical: String) {
        #expect(TreeStageLegacyCatalog.canonicalStageName(fromLegacyName: legacy) == canonical)
    }

    @Test func canonicalSeedHasSixDevelopmentStages() {
        #expect(TreeStagePreviewData.canonicalNames == [
            "Young Plant",
            "Pre-Bonsai",
            "Trunk Development",
            "Primary Branch Development",
            "Refinement",
            "Developed Bonsai",
        ])
        #expect(TreeStagePreviewData.all.count == 6)
    }

    @Test func mergeKeepsCustomStages() {
        let custom = TreeStage(
            id: UUID(),
            name: "Show Prep",
            sortOrder: 99,
            isActive: true
        )
        let oldSeed = TreeStage(
            id: TreeStagePreviewData.previousSeedID(n: 1),
            name: "Seedling",
            sortOrder: 1,
            isActive: true
        )
        let merged = TreeStagePreviewData.mergeDevelopmentStages(
            existing: [oldSeed, custom]
        )
        #expect(merged.contains { $0.name == "Show Prep" })
        #expect(merged.contains { $0.name == "Young Plant" })
        #expect(!merged.contains { ReferencePreviewSeed.normalized($0.name) == "seedling" })
    }

    private let planner = TreeFertilizationPlanner()

    private func assertNoFeeding(season: FertilizerSeason, growth: FertilizerGrowth) {
        let advice = engine.advice(
            for: FertilizerQuery(
                kind: .japaneseMaple,
                stage: .establishment,
                season: season,
                growth: growth,
                health: .healthy,
                isNewlyCollectedYamadori: true
            )
        )
        #expect(advice.intensity == FertilizerIntensity.none)
        #expect(!advice.isFeeding)
        #expect(advice.whenToStart.contains("Do not fertilize"))
    }

    private func makeTree(stageName: String) -> Tree {
        Tree(
            botanicalName: "Acer palmatum",
            treeStageID: TreeStagePreviewData.id(for: stageName),
            healthStatus: .stable,
            fertilizerHealth: .healthy,
            locationID: locationID
        )
    }

    private func date(year: Int, month: Int, day: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        return Calendar(identifier: .gregorian).date(from: components)!
    }
}
