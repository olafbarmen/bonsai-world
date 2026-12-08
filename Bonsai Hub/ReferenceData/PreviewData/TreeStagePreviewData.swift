//
//  TreeStagePreviewData.swift
//  Bonsai World
//
//  Authoritative Tree Stage reference list (English).
//  Development stages only — origin/propagation belongs on Propagation / Acquisition.
//  Growers can still add custom stages in Settings → Reference Data.
//

import Foundation

enum TreeStagePreviewData {
    static let listNumber = 8

    static let canonicalNames: [String] = [
        "Young Plant",
        "Pre-Bonsai",
        "Trunk Development",
        "Primary Branch Development",
        "Refinement",
        "Developed Bonsai",
    ]

    /// Former seed names (pre–development-stage vocabulary). Used by migration.
    static let previousCanonicalNames: [String] = [
        "Seedling",
        "Cutting",
        "Nursery Stock",
        "Yamadori – Newly Collected",
        "Pre-Bonsai",
        "In Training",
        "Refinement",
        "Exhibition",
    ]

    /// Legacy display name retained for migration / optional custom stages.
    static let legacyNewlyCollectedYamadoriName = "Yamadori – Newly Collected"

    static let all: [TreeStage] = ReferencePreviewSeed.names(list: listNumber, canonicalNames)
        .map { TreeStage(id: $0.id, name: $0.name, sortOrder: $0.sortOrder) }

    static func id(for canonicalName: String) -> UUID? {
        guard let index = canonicalNames.firstIndex(where: {
            $0.caseInsensitiveCompare(canonicalName) == .orderedSame
        }) else { return nil }
        return ReferencePreviewSeed.id(list: listNumber, n: index + 1)
    }

    static func stage(id: UUID) -> TreeStage? {
        all.first { $0.id == id }
    }

    /// Previous seed UUID for list 8 index `n` (1-based).
    static func previousSeedID(n: Int) -> UUID {
        ReferencePreviewSeed.id(list: listNumber, n: n)
    }

    /// Merge grower custom stages with the development-stage seed (Mac + mobile).
    static func mergeDevelopmentStages(existing: [TreeStage]) -> [TreeStage] {
        let previousSeedNames = Set(previousCanonicalNames.map(ReferencePreviewSeed.normalized))
        let newSeedNames = Set(canonicalNames.map(ReferencePreviewSeed.normalized))

        var merged = existing.filter { stage in
            let key = ReferencePreviewSeed.normalized(stage.name)
            return !previousSeedNames.contains(key) || newSeedNames.contains(key)
        }

        for seed in all {
            let key = ReferencePreviewSeed.normalized(seed.name)
            if let index = merged.firstIndex(where: {
                ReferencePreviewSeed.normalized($0.name) == key
            }) {
                merged[index].id = seed.id
                merged[index].name = seed.name
                merged[index].sortOrder = seed.sortOrder
                merged[index].isActive = true
            } else {
                merged.append(seed)
            }
        }

        return merged.sorted { lhs, rhs in
            if lhs.sortOrder != rhs.sortOrder { return lhs.sortOrder < rhs.sortOrder }
            return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }
    }

    static func remappedStageID(from originalID: UUID, stages: [TreeStage]) -> UUID? {
        if stage(id: originalID) != nil {
            return originalID
        }
        if let existing = stages.first(where: { $0.id == originalID }) {
            if let canonical = canonicalStageName(fromLegacyName: existing.name),
               let newID = id(for: canonical) {
                return newID
            }
            return existing.id
        }
        return migratedStageID(from: originalID)
    }

    /// Maps legacy / previous display names to current canonical Tree Stage names.
    static func canonicalStageName(fromLegacyName name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if let exact = canonicalNames.first(where: {
            $0.caseInsensitiveCompare(trimmed) == .orderedSame
        }) {
            return exact
        }

        switch ReferencePreviewSeed.normalized(trimmed) {
        case "frøplante", "seed", "seedling", "cutting", "nursery stock",
             "ungplante", "yamadori",
             ReferencePreviewSeed.normalized(legacyNewlyCollectedYamadoriName):
            return "Young Plant"
        case "prebonsai", "pre-bonsai":
            return "Pre-Bonsai"
        case "under utvikling", "in training", "bonsai", "in development", "development":
            return "Trunk Development"
        case "primary branch development", "branch development":
            return "Primary Branch Development"
        case "trunk development":
            return "Trunk Development"
        case "refinement":
            return "Refinement"
        case "exhibition", "ferdig bonsai", "finished bonsai", "finished",
             "developed bonsai":
            return "Developed Bonsai"
        case "young plant":
            return "Young Plant"
        default:
            return nil
        }
    }

    /// Former Norwegian Tree Status values (list 8).
    private static let norwegianStatusNames = [
        "Frøplante",
        "Stikling",
        "Ungplante",
        "Prebonsai",
        "Under utvikling",
        "Bonsai",
        "Ferdig bonsai",
    ]

    /// Former English Development Stage values (list 20).
    private static let legacyDevelopmentStageNames = [
        "Seed",
        "Seedling",
        "Cutting",
        "Nursery Stock",
        "Yamadori",
        "Pre-Bonsai",
        "In Training",
        "Refinement",
        "Exhibition",
    ]

    static func legacyName(for id: UUID) -> String? {
        if let match = norwegianStatusNames.enumerated().first(where: {
            ReferencePreviewSeed.id(list: 8, n: $0.offset + 1) == id
        }) {
            return match.element
        }
        if let match = legacyDevelopmentStageNames.enumerated().first(where: {
            ReferencePreviewSeed.id(list: 20, n: $0.offset + 1) == id
        }) {
            return match.element
        }
        if let match = previousCanonicalNames.enumerated().first(where: {
            previousSeedID(n: $0.offset + 1) == id
        }) {
            return match.element
        }
        return nil
    }

    static func migratedStageID(from legacyID: UUID) -> UUID? {
        guard let legacyName = legacyName(for: legacyID),
              let canonical = canonicalStageName(fromLegacyName: legacyName)
        else { return nil }
        return id(for: canonical)
    }
}
