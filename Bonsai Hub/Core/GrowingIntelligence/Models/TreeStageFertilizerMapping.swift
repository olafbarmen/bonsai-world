//
//  TreeStageFertilizerMapping.swift
//  Bonsai World
//
//  Maps authoritative Tree Stage names to fertilization engine stages.
//

import Foundation

enum TreeStageFertilizerMapping {
    /// Default Tree Stage when collecting / transferring Yamadori into My Trees.
    static let defaultYamadoriTreeStageName = "Young Plant"

    /// Legacy stage name kept for migration + custom stages growers may still keep.
    static let legacyNewlyCollectedYamadoriName = TreeStagePreviewData.legacyNewlyCollectedYamadoriName

    @available(*, deprecated, renamed: "legacyNewlyCollectedYamadoriName")
    static let newlyCollectedYamadoriName = legacyNewlyCollectedYamadoriName

    static func fertilizerStage(forTreeStageName name: String) -> FertilizerStage? {
        switch normalized(name) {
        case "young plant",
             "seedling", "cutting", "nursery stock",
             "pre-bonsai", "prebonsai",
             "trunk development",
             "primary branch development",
             "in training":
            return .development
        case normalized(legacyNewlyCollectedYamadoriName):
            return .establishment
        case "refinement", "exhibition", "developed bonsai":
            return .refinement
        default:
            return nil
        }
    }

    static func isNewlyCollectedYamadori(_ name: String) -> Bool {
        normalized(name) == normalized(legacyNewlyCollectedYamadoriName)
    }

    static func fertilizationModeTitle(forTreeStageName name: String) -> String? {
        fertilizerStage(forTreeStageName: name)?.title
    }

    private static func normalized(_ name: String) -> String {
        ReferencePreviewSeed.normalized(name)
    }
}
