//
//  TreeStageMigrationService.swift
//  Bonsai World
//
//  Migrations for Tree Stage vocabulary (v1 legacy status → stages, v2 development stages).
//

import Foundation

@MainActor
enum TreeStageMigrationService {
    private static let completedKeyV1 = "bonsai.world.migration.treeStage.v1"
    private static let completedKeyV2 = "bonsai.world.migration.treeStage.v2"

    struct AmbiguousLegacyValue: Sendable, Equatable {
        var treeID: UUID
        var legacyStageID: UUID
        var legacyName: String?
    }

    enum Result: Sendable, Equatable {
        case notRequired
        case migrated(treeCount: Int, remappedCount: Int, ambiguous: [AmbiguousLegacyValue])
        case failed
    }

    /// Early boot (before library ReferenceCatalog.json is applied).
    static func migrateIfNeeded(
        treeService: TreeService,
        referencePreviewData: ReferencePreviewData
    ) -> Result {
        migrateV1IfNeeded(
            treeService: treeService,
            referencePreviewData: referencePreviewData
        )
    }

    /// After ReferenceCatalog.json is loaded — merges development stages and remaps trees.
    static func migrateDevelopmentStagesIfNeeded(
        treeService: TreeService,
        referencePreviewData: ReferencePreviewData,
        persistCatalog: (() -> Void)? = nil
    ) -> Result {
        migrateV2IfNeeded(
            treeService: treeService,
            referencePreviewData: referencePreviewData,
            persistCatalog: persistCatalog
        )
    }

    // MARK: - v1 (Tree Status / Development Stage → Tree Stage)

    private static func migrateV1IfNeeded(
        treeService: TreeService,
        referencePreviewData: ReferencePreviewData
    ) -> Result {
        guard !UserDefaults.standard.bool(forKey: completedKeyV1) else {
            return .notRequired
        }

        // v1 replaced the catalog with whatever seed was current at the time.
        // v2 will rewrite to the development-stage vocabulary.
        referencePreviewData.treeStages = TreeStagePreviewData.all
        referencePreviewData.noteMutation()

        let outcome = remapTrees(
            treeService: treeService,
            stages: referencePreviewData.treeStages
        )

        UserDefaults.standard.set(true, forKey: completedKeyV1)
        return outcome
    }

    // MARK: - v2 (origin-mixed stages → development stages)

    private static func migrateV2IfNeeded(
        treeService: TreeService,
        referencePreviewData: ReferencePreviewData,
        persistCatalog: (() -> Void)?
    ) -> Result {
        guard !UserDefaults.standard.bool(forKey: completedKeyV2) else {
            return .notRequired
        }

        referencePreviewData.treeStages = TreeStagePreviewData.mergeDevelopmentStages(
            existing: referencePreviewData.treeStages
        )
        referencePreviewData.noteMutation()
        persistCatalog?()

        let outcome = remapTrees(
            treeService: treeService,
            stages: referencePreviewData.treeStages
        )

        UserDefaults.standard.set(true, forKey: completedKeyV2)
        return outcome
    }

    private static func remapTrees(
        treeService: TreeService,
        stages: [TreeStage]
    ) -> Result {
        var trees = treeService.getAllTrees()
        var remappedCount = 0
        var ambiguous: [AmbiguousLegacyValue] = []

        for index in trees.indices {
            let originalID = trees[index].treeStageID
            guard let originalID else { continue }

            if let newID = TreeStagePreviewData.remappedStageID(from: originalID, stages: stages) {
                if newID != originalID {
                    trees[index].treeStageID = newID
                    remappedCount += 1
                }
                continue
            }

            ambiguous.append(
                AmbiguousLegacyValue(
                    treeID: trees[index].id,
                    legacyStageID: originalID,
                    legacyName: TreeStageLegacyCatalog.legacyName(for: originalID)
                )
            )
        }

        do {
            for tree in trees where tree.treeStageID != treeService.getTree(id: tree.id)?.treeStageID {
                _ = try treeService.updateTree(tree)
            }
        } catch {
            return .failed
        }

        return .migrated(
            treeCount: trees.count,
            remappedCount: remappedCount,
            ambiguous: ambiguous
        )
    }
}
