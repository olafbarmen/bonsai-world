//
//  SeasonalAlertCatalog.swift
//  Bonsai World
//
//  Built-in seasonal alerts (group level — not per tree). Matched to Care
//  Calendar phases and botanical groups in My Trees.
//

import Foundation

enum SeasonalAlertTreeGroup: String, Codable, CaseIterable, Identifiable, Sendable {
    case acerMaples
    case otherDeciduous
    case deciduousStructure
    case pineSingleFlush
    case pineTwoFlush
    case pineNeedles
    case juniperPad
    case juniperStructure
    case larch
    case spruceFir
    case floweringAfterBloom
    case floweringBuds
    case indoorTropical

    var id: String { rawValue }

    var title: String {
        switch self {
        case .acerMaples: "Maples (Acer)"
        case .otherDeciduous: "Other deciduous"
        case .deciduousStructure: "Deciduous (structure)"
        case .pineSingleFlush: "Pines — single-flush"
        case .pineTwoFlush: "Pines — two-flush"
        case .pineNeedles: "Pines — needles"
        case .juniperPad: "Junipers (pads)"
        case .juniperStructure: "Junipers (structure)"
        case .larch: "Larch"
        case .spruceFir: "Spruce / fir"
        case .floweringAfterBloom: "Flowering (after bloom)"
        case .floweringBuds: "Flowering (buds)"
        case .indoorTropical: "Indoor / tropical"
        }
    }
}

struct SeasonalAlertDefinition: Identifiable, Codable, Hashable, Sendable {
    var id: String
    var title: String
    var tip: String
    /// Care Calendar phase names (e.g. "Late spring").
    var phases: [String]
    var group: SeasonalAlertTreeGroup
    var isBuiltIn: Bool
    /// Handbook chapter key: pruning, wiring, seasonalCare, treeHealth, …
    var handbookChapter: String?
    /// Lesson id inside that chapter (e.g. conifer-pine-growth).
    var handbookLessonID: String?

    var phaseLabel: String {
        phases.joined(separator: " · ")
    }

    var handbookTopic: HandbookTopic? {
        guard let handbookChapter, let handbookLessonID else { return nil }
        switch handbookChapter {
        case "pruning": return .pruning(handbookLessonID)
        case "wiring": return .wiring(handbookLessonID)
        case "seasonalCare": return .seasonalCare(handbookLessonID)
        case "treeHealth": return .treeHealth(handbookLessonID)
        case "repotting": return .repotting(handbookLessonID)
        default: return nil
        }
    }
}

enum SeasonalAlertCatalog {
    /// Built-in rows for My World → Seasonal alerts.
    static let builtIn: [SeasonalAlertDefinition] = [
        .init(
            id: "maples-pinch",
            title: "Check pinching on maples",
            tip: "Refined: early leaf pinch. Developing: leave extension. Add a Task on trees that need it.",
            phases: ["Late spring"],
            group: .acerMaples,
            isBuiltIn: true,
            handbookChapter: "pruning",
            handbookLessonID: "refinement"
        ),
        .init(
            id: "deciduous-shoot",
            title: "Check shoot trimming on deciduous",
            tip: "Cut past silhouette on refined trees; leave runners for trunk building.",
            phases: ["Late spring", "Early summer"],
            group: .otherDeciduous,
            isBuiltIn: true,
            handbookChapter: "pruning",
            handbookLessonID: "development"
        ),
        .init(
            id: "deciduous-structure",
            title: "Check structural prune after leaf drop",
            tip: "Cut to the winter line once sap is down.",
            phases: ["Autumn", "Late autumn"],
            group: .deciduousStructure,
            isBuiltIn: true,
            handbookChapter: "pruning",
            handbookLessonID: "structural"
        ),
        .init(
            id: "pine-candle-single",
            title: "Check candle pinching on single-flush pines",
            tip: "Finger-pinch extended candles; strong zones first.",
            phases: ["Late spring"],
            group: .pineSingleFlush,
            isBuiltIn: true,
            handbookChapter: "pruning",
            handbookLessonID: "conifer-pine-growth"
        ),
        .init(
            id: "pine-decandle",
            title: "Check decandling on two-flush pines",
            tip: "Only strong trees; weak zones first. Stop feed about four weeks before.",
            phases: ["Early summer", "High summer"],
            group: .pineTwoFlush,
            isBuiltIn: true,
            handbookChapter: "pruning",
            handbookLessonID: "conifer-pine-growth"
        ),
        .init(
            id: "pine-needles",
            title: "Check old-needle pluck on pines",
            tip: "Light to inner buds; keep balanced pairs.",
            phases: ["Early autumn"],
            group: .pineNeedles,
            isBuiltIn: true,
            handbookChapter: "pruning",
            handbookLessonID: "conifer-pine-growth"
        ),
        .init(
            id: "juniper-pad",
            title: "Check pad maintenance on junipers",
            tip: "Scissors into the pad; never strip a branch bare.",
            phases: ["Spring", "Late spring", "Early summer"],
            group: .juniperPad,
            isBuiltIn: true,
            handbookChapter: "pruning",
            handbookLessonID: "conifer-pine-growth"
        ),
        .init(
            id: "juniper-structure",
            title: "Check wiring / structure on junipers",
            tip: "Soft flush is done; leave green on every kept branch.",
            phases: ["Autumn"],
            group: .juniperStructure,
            isBuiltIn: true,
            handbookChapter: "wiring",
            handbookLessonID: "timing"
        ),
        .init(
            id: "larch-season",
            title: "Check larch season work",
            tip: "Deciduous timing — not pine candles. Wire/prune when bare.",
            phases: ["Early spring", "Autumn"],
            group: .larch,
            isBuiltIn: true,
            handbookChapter: "pruning",
            handbookLessonID: "species"
        ),
        .init(
            id: "spruce-fir",
            title: "Check spruce/fir tip work",
            tip: "Light only — no maple pinch, no pine candles.",
            phases: ["Late spring"],
            group: .spruceFir,
            isBuiltIn: true,
            handbookChapter: "pruning",
            handbookLessonID: "conifer-pine-growth"
        ),
        .init(
            id: "flowering-after-bloom",
            title: "Check after-bloom prune on flowering trees",
            tip: "Shape now; leave next year’s flower wood later.",
            phases: ["Spring"],
            group: .floweringAfterBloom,
            isBuiltIn: true,
            handbookChapter: "pruning",
            handbookLessonID: "species"
        ),
        .init(
            id: "flowering-buds",
            title: "Leave next year’s flower buds",
            tip: "No prune on bloom wood.",
            phases: ["Late summer", "Early autumn", "Autumn", "Early winter"],
            group: .floweringBuds,
            isBuiltIn: true,
            handbookChapter: "pruning",
            handbookLessonID: "timing"
        ),
        .init(
            id: "indoor-tropical",
            title: "Check indoor trim & pests",
            tip: "Extension trim; look under leaves for mite and scale.",
            phases: ["Midwinter", "Early winter", "High summer", "Late summer"],
            group: .indoorTropical,
            isBuiltIn: true,
            handbookChapter: "seasonalCare",
            handbookLessonID: "summer"
        ),
        .init(
            id: "early-winter-plan",
            title: "Plan spring cuts and candle work",
            tip: "Deciduous first in spring. Decide single-flush pinch vs two-flush decandle — do neither now. Add Tasks when the window opens.",
            phases: ["Early winter", "Midwinter"],
            group: .deciduousStructure,
            isBuiltIn: true,
            handbookChapter: "pruning",
            handbookLessonID: "timing"
        )
    ]

    static func definition(id: String, custom: [SeasonalAlertDefinition]) -> SeasonalAlertDefinition? {
        builtIn.first { $0.id == id } ?? custom.first { $0.id == id }
    }

    /// Care Calendar phase for the default garden right now.
    static func currentPhases(garden: Garden?) -> Set<String> {
        let entry = CareCalendarKnowledge.entry(
            on: .now,
            hemisphere: garden?.hemisphere,
            season: garden?.season
        )
        guard let entry else { return [] }
        return Set(entry.chapters.map(\.phase))
    }

    static func matches(_ tree: Tree, group: SeasonalAlertTreeGroup) -> Bool {
        let botanical = tree.botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
        let genus = botanical.split(whereSeparator: { $0 == " " || $0 == "×" }).first
            .map(String.init)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let profile: SpeciesProfile? = {
            if let speciesID = tree.speciesID {
                return SpeciesProfileCatalog.profile(speciesID: speciesID, cultivarID: tree.cultivarID)
            }
            return SpeciesProfileCatalog.profile(scientificName: botanical)
        }()
        let scientific = profile?.scientificName ?? botanical
        let plantType = (profile?.plantType ?? "").lowercased()
        let g = genus.isEmpty
            ? (scientific.split(separator: " ").first.map(String.init) ?? "")
            : genus

        switch group {
        case .acerMaples:
            return g.caseInsensitiveCompare("Acer") == .orderedSame
        case .otherDeciduous:
            guard isDeciduousGenus(g) || plantType.contains("deciduous") else { return false }
            return g.caseInsensitiveCompare("Acer") != .orderedSame
                && g.caseInsensitiveCompare("Larix") != .orderedSame
        case .deciduousStructure:
            return isDeciduousGenus(g) || plantType.contains("deciduous") || g.caseInsensitiveCompare("Larix") == .orderedSame
        case .pineSingleFlush:
            return isPine(g) && !isTwoFlushPine(scientific)
        case .pineTwoFlush:
            return isPine(g) && isTwoFlushPine(scientific)
        case .pineNeedles:
            return isPine(g)
        case .juniperPad, .juniperStructure:
            return g.caseInsensitiveCompare("Juniperus") == .orderedSame
        case .larch:
            return g.caseInsensitiveCompare("Larix") == .orderedSame
        case .spruceFir:
            return g.caseInsensitiveCompare("Picea") == .orderedSame
                || g.caseInsensitiveCompare("Abies") == .orderedSame
        case .floweringAfterBloom, .floweringBuds:
            return isFloweringGenus(g) || plantType.contains("flower")
        case .indoorTropical:
            return plantType.contains("tropical")
                || plantType.contains("indoor")
                || plantType.contains("subtropical")
                || isIndoorGenus(g)
        }
    }

    static func matchingTreeCount(trees: [Tree], group: SeasonalAlertTreeGroup) -> Int {
        trees.filter { $0.isInCare && matches($0, group: group) }.count
    }

    // MARK: - Genus helpers

    private static func isPine(_ genus: String) -> Bool {
        genus.caseInsensitiveCompare("Pinus") == .orderedSame
    }

    private static func isTwoFlushPine(_ scientific: String) -> Bool {
        let s = scientific.lowercased()
        return s.contains("thunbergii")
            || s.contains("densiflora")
            || s.contains("parviflora")
            || s.contains("halepensis")
    }

    private static func isDeciduousGenus(_ genus: String) -> Bool {
        let names = [
            "Ulmus", "Zelkova", "Carpinus", "Fagus", "Betula", "Quercus", "Fraxinus",
            "Crataegus", "Malus", "Prunus", "Sorbus", "Stewartia", "Ginkgo", "Acer",
            "Alnus", "Salix", "Tilia", "Ostrya", "Parrotia"
        ]
        return names.contains { $0.caseInsensitiveCompare(genus) == .orderedSame }
    }

    private static func isFloweringGenus(_ genus: String) -> Bool {
        let names = [
            "Rhododendron", "Chaenomeles", "Malus", "Prunus", "Crataegus",
            "Wisteria", "Camellia", "Forsythia", "Pyracantha", "Cotoneaster"
        ]
        return names.contains { $0.caseInsensitiveCompare(genus) == .orderedSame }
    }

    private static func isIndoorGenus(_ genus: String) -> Bool {
        let names = [
            "Ficus", "Serissa", "Carmona", "Sageretia", "Schefflera", "Portulacaria",
            "Adenium", "Bougainvillea", "Podocarpus", "Olea", "Citrus", "Murraya"
        ]
        return names.contains { $0.caseInsensitiveCompare(genus) == .orderedSame }
    }
}

struct SeasonalAlertActive: Identifiable, Hashable, Sendable {
    var definition: SeasonalAlertDefinition
    var treeCount: Int

    var id: String { definition.id }
    var title: String { definition.title }
    var tip: String { definition.tip }
}
