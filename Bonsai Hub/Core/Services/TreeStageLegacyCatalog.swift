//
//  TreeStageLegacyCatalog.swift
//  Bonsai World
//
//  Legacy Tree Status / Development Stage names and stable IDs for migration.
//  Canonical logic lives in TreeStagePreviewData (shared Mac + mobile).
//

import Foundation

enum TreeStageLegacyCatalog {
    static func legacyName(for id: UUID) -> String? {
        TreeStagePreviewData.legacyName(for: id)
    }

    static func canonicalStageName(fromLegacyName name: String) -> String? {
        TreeStagePreviewData.canonicalStageName(fromLegacyName: name)
    }

    static func migrationNote(forLegacyName name: String) -> String? {
        switch ReferencePreviewSeed.normalized(name) {
        case "seed":
            return "Seed was mapped to Young Plant. Ungerminated seed state is not tracked as a Tree Stage."
        case ReferencePreviewSeed.normalized(TreeStagePreviewData.legacyNewlyCollectedYamadoriName),
             "yamadori":
            return "Yamadori – Newly Collected was mapped to Young Plant. Origin stays on Propagation / Acquisition."
        default:
            return nil
        }
    }

    static func migratedStageID(from legacyID: UUID) -> UUID? {
        TreeStagePreviewData.migratedStageID(from: legacyID)
    }
}
