//
//  BonsAIKnowledgeSupport.swift
//  Bonsai World
//
//  R2/K12 helpers: species profile digests and question-matched Handbook clips
//  for the on-device model. Text only — never invents care facts.
//

import Foundation

enum BonsAIKnowledgeSupport {
    static func resolveProfile(
        speciesID: UUID?,
        cultivarID: UUID?,
        botanicalName: String
    ) -> SpeciesProfile? {
        if let speciesID {
            return SpeciesProfileCatalog.profile(speciesID: speciesID, cultivarID: cultivarID)
        }
        let name = botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        return SpeciesProfileCatalog.profile(scientificName: name)
    }

    /// Compact species baseline for session instructions (always attached when known).
    static func speciesDigest(for profile: SpeciesProfile) -> String {
        var lines: [String] = [
            "Species profile: \(profile.scientificName) (\(profile.primaryCommonName))",
            "Summary: \(profile.summaryLine)",
            "Plant type: \(profile.plantType). Origin: \(profile.originSummary).",
            "Difficulty: \(profile.traits.difficulty). Bonsai suitability: \(profile.traits.bonsaiSuitability).",
            "Growth: \(profile.traits.growthStrength) / \(profile.traits.growthSpeed).",
            "Winter hardiness: \(profile.traits.winterHardiness). Root frost sensitivity: \(profile.traits.rootFrostSensitivity).",
            "Wiring: \(profile.traits.wiring). Defoliation: \(profile.traits.defoliation)."
        ]
        let attention = profile.attentionHighlights.prefix(6)
        if !attention.isEmpty {
            lines.append("Attention:")
            lines.append(contentsOf: attention.map { "- \($0)" })
        }
        return BonsAIContextText.clip(lines.joined(separator: "\n"), limit: 1600)
    }

    /// Extra Knowledge clipped to the latest question (species sections + Handbook).
    static func questionFocus(prompt: String, profile: SpeciesProfile?) -> String {
        let q = prompt.lowercased()
        guard !q.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return "" }

        var blocks: [String] = []

        if let profile {
            let matched = matchingSections(in: profile, question: q)
            if !matched.isEmpty {
                var lines = ["Species Knowledge (matched to this question):"]
                for section in matched.prefix(3) {
                    lines.append("### \(section.title)")
                    lines.append(contentsOf: section.paragraphs.prefix(2))
                    lines.append(contentsOf: section.bullets.prefix(4).map { "- \($0)" })
                }
                blocks.append(BonsAIContextText.clip(lines.joined(separator: "\n"), limit: 1400))
            }
        }

        if let handbook = handbookClip(for: q) {
            blocks.append(handbook)
        }

        return blocks.joined(separator: "\n\n")
    }

    /// Prompt sent to the model: user question plus any question-matched Knowledge.
    static func enrichedPrompt(prompt: String, tree: BonsAITreeContext?) -> String {
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let profile: SpeciesProfile?
        if let tree, !tree.speciesKnowledge.isEmpty {
            profile = resolveProfile(
                speciesID: tree.speciesID,
                cultivarID: tree.cultivarID,
                botanicalName: tree.species == BonsAIContextText.notRecorded ? "" : tree.species
            )
        } else {
            profile = nil
        }
        let focus = questionFocus(prompt: trimmed, profile: profile)
        guard !focus.isEmpty else { return trimmed }
        return """
        \(trimmed)

        Use the Knowledge below only where it helps answer this question. Prefer the selected tree facts over general Knowledge when they conflict. Do not dump the Knowledge as a list — answer in your own words.

        \(focus)
        """
    }

    // MARK: - Species section matching

    private static func matchingSections(in profile: SpeciesProfile, question: String) -> [SpeciesProfileSection] {
        let keys = topicKeys(in: question)
        guard !keys.isEmpty else {
            return profile.sections.filter { section in
                ["overview", "care", "cultivation", "development"].contains(where: {
                    section.id.localizedCaseInsensitiveContains($0)
                        || section.title.localizedCaseInsensitiveContains($0)
                })
            }
        }
        let scored = profile.sections.compactMap { section -> (Int, SpeciesProfileSection)? in
            let hay = (section.id + " " + section.title + " " + section.paragraphs.joined(separator: " "))
                .lowercased()
            let hits = keys.filter { hay.contains($0) }.count
            return hits > 0 ? (hits, section) : nil
        }
        .sorted { $0.0 > $1.0 }
        .map(\.1)
        return scored
    }

    private static func topicKeys(in question: String) -> [String] {
        var keys: [String] = []
        func add(_ words: [String], ifAny matchers: [String]) {
            if matchers.contains(where: { question.contains($0) }) {
                keys.append(contentsOf: words)
            }
        }
        add(["wire", "wiring"], ifAny: ["wire", "wiring", "tråd"])
        add(["water", "watering", "moisture"], ifAny: ["water", "watering", "vann", "tørr", "dry"])
        add(["winter", "frost", "dormancy", "cold"], ifAny: ["winter", "frost", "vinter", "kulde", "dormant"])
        add(["repot", "root", "soil", "pot"], ifAny: ["repot", "root", "soil", "pot", "ompot", "rot", "jord"])
        add(["fertiliz", "feed", "nutrition"], ifAny: ["fertiliz", "feed", "gjødsl", "næring"])
        add(["prun", "cut", "pinch"], ifAny: ["prun", "pinch", "beskjær", "klipp"])
        add(["leaf", "defoliat", "foliage"], ifAny: ["leaf", "defoliat", "blad", "nål", "needle"])
        add(["pest", "disease", "health", "fungus"], ifAny: ["pest", "disease", "health", "sopp", "lus", "syk"])
        add(["style", "design", "nebari", "trunk"], ifAny: ["style", "design", "nebari", "trunk", "stil"])
        return Array(Set(keys))
    }

    // MARK: - Handbook clips

    private static func handbookClip(for question: String) -> String? {
        if matches(question, ["wire", "wiring", "tråd"]) {
            return clipChapter(
                title: WiringKnowledge.chapterTitle,
                summary: WiringKnowledge.openingLine,
                lessonSummary: WiringKnowledge.lesson(id: "overview")?.summary
            )
        }
        if matches(question, ["water", "watering", "vann", "tørr"]) {
            return clipChapter(
                title: WateringKnowledge.chapterTitle,
                summary: WateringKnowledge.openingLine,
                lessonSummary: WateringKnowledge.lesson(id: "overview")?.summary
            )
        }
        if matches(question, ["råte", "rotråte", "mildew", "meldugg", "canker", "disease", "sopp", "sykdom"])
            || question.contains("root rot") || question.contains("leaf spot"),
           let healthClip = treeHealthClip(for: question) {
            return healthClip
        }
        if matches(question, ["repot", "ompot", "root", "rot", "jord", "soil"]) {
            return clipChapter(
                title: RepottingKnowledge.chapterTitle,
                summary: RepottingKnowledge.openingLine,
                lessonSummary: RepottingKnowledge.lesson(id: "when")?.summary
            )
        }
        if matches(question, ["fertiliz", "feed", "gjødsl", "næring"]) {
            return clipChapter(
                title: FertilizingKnowledge.chapterTitle,
                summary: FertilizingKnowledge.openingLine,
                lessonSummary: FertilizingKnowledge.lesson(id: "overview")?.summary
            )
        }
        if matches(question, ["prun", "beskjær", "pinch", "klipp"]) {
            return clipChapter(
                title: PruningKnowledge.chapterTitle,
                summary: PruningKnowledge.openingLine,
                lessonSummary: PruningKnowledge.lesson(id: "overview")?.summary
            )
        }
        if matches(question, ["winter", "frost", "vinter", "kulde", "season"]) {
            return clipChapter(
                title: SeasonalCareKnowledge.chapterTitle,
                summary: SeasonalCareKnowledge.openingLine,
                lessonSummary: SeasonalCareKnowledge.lesson(id: "overview")?.summary
            )
        }
        if let pestClip = pestClip(for: question) {
            return pestClip
        }
        if let healthClip = treeHealthClip(for: question) {
            return healthClip
        }
        if matches(question, ["pest", "disease", "health", "sopp", "lus", "syk"]) {
            return clipChapter(
                title: TreeHealthKnowledge.chapterTitle,
                summary: TreeHealthKnowledge.openingLine,
                lessonSummary: TreeHealthKnowledge.lesson(id: "overview")?.summary
            )
        }
        return nil
    }

    private static func matches(_ question: String, _ needles: [String]) -> Bool {
        needles.contains { question.contains($0) }
    }

    /// Pest questions get the matching lesson section, not only the Tree Health overview.
    /// A symptom match is labelled as a sign, not as a confirmed identification.
    private static func pestClip(for question: String) -> String? {
        guard let lesson = TreeHealthKnowledge.lesson(id: "pests") else { return nil }
        let words = question.split { !$0.isLetter }.map { String($0) }
        func has(_ word: String) -> Bool { words.contains(word) }

        let sectionID: String? = {
            if has("aphid") || has("bladlus") || has("greenfly") || has("blackfly") { return "aphids" }
            if has("skjoldlus") || has("scales") || question.contains("scale insect") { return "scale" }
            if has("spinnmidd") || question.contains("spider mite") || has("mite") { return "spider-mites" }
            if has("mealybug") || has("mealybugs") || has("ullus") { return "mealybugs" }
            if has("thrip") || has("thrips") { return "thrips" }
            if has("caterpillar") || has("larver") || question.contains("chewing") { return "chewing" }
            if has("pest") || has("pests") || has("lus") { return nil }
            return nil
        }()

        guard has("pest") || has("pests") || has("lus") || sectionID != nil else { return nil }

        var lines = ["Handbook — 08 Pests. Symptoms are signs, not a confirmed identification."]
        if let sectionID, let section = lesson.sections.first(where: { $0.id == sectionID }) {
            lines.append(section.heading)
            lines.append(contentsOf: section.paragraphs.prefix(3))
            lines.append(contentsOf: section.bullets.prefix(5).map { "- \($0)" })
        } else {
            lines.append(lesson.summary)
            lines.append("Groups: Aphids (Bladlus), Scale Insects (Skjoldlus), Spider Mites (Spinnmidd), Mealybugs (Ullus), Thrips (Trips), Caterpillars and Chewing Insects (Larver og gnagere).")
            lines.append("Observe first. Identify correctly. Respond proportionately. This chapter does not prescribe treatments.")
        }
        return BonsAIContextText.clip(lines.joined(separator: "\n"), limit: 1400)
    }

    /// Other Tree Health questions get the matching lesson, not only the overview.
    /// A symptom match is a place to look, not a confirmed cause.
    private static func treeHealthClip(for question: String) -> String? {
        let words = question.split { !$0.isLetter }.map { String($0) }
        func has(_ word: String) -> Bool { words.contains(word) }

        let lessonID: String? = {
            if question.contains("root rot") || has("råte") || has("rotråte")
                || has("mildew") || has("meldugg") || has("rust") || has("rustsopp")
                || has("canker") || question.contains("leaf spot") || has("bladflekk")
                || has("mould") || has("mold") || has("mugg")
                || has("disease") || has("diseases") || has("sopp") || has("sykdom") || has("syk") {
                return "diseases-symptoms"
            }
            if has("wilt") || has("wilting") || has("waterlog") || has("overwater") || has("underwater") {
                return "water-problems"
            }
            if has("root") || has("roots") || has("røtter") {
                return "root-health"
            }
            if has("yellow") || has("chlorosis") || has("nutrient") || has("deficiency") {
                return "nutrient-problems"
            }
            if has("scorch") || has("sunburn") || has("heat") || question.contains("sun scald") {
                return "environmental-stress"
            }
            if has("aftercare") || has("recovering") || question.contains("after work") {
                return "stress-after-work"
            }
            if has("quarantine") || has("karantene") {
                return "prevention-response"
            }
            if has("health") || has("symptom") || has("symptoms") {
                return "overview"
            }
            return nil
        }()

        guard let lessonID, let lesson = TreeHealthKnowledge.lesson(id: lessonID) else { return nil }

        var lines = [
            "Handbook — \(String(format: "%02d", lesson.number)) \(lesson.title).",
            "A matching symptom is a place to look, not a confirmed cause."
        ]
        if lessonID == "overview" {
            lines.append(lesson.summary)
            lines.append("Do not treat a symptom before trying to understand the cause.")
        } else if let section = lesson.sections.first {
            lines.append(section.heading)
            lines.append(contentsOf: section.paragraphs.prefix(2))
            lines.append(contentsOf: section.bullets.prefix(4).map { "- \($0)" })
        }
        lines.append("This chapter does not prescribe treatments.")
        return BonsAIContextText.clip(lines.joined(separator: "\n"), limit: 1400)
    }

    private static func clipChapter(title: String, summary: String, lessonSummary: String?) -> String {
        var lines = [
            "Handbook — \(title):",
            summary
        ]
        if let lessonSummary, !lessonSummary.isEmpty {
            lines.append(lessonSummary)
        }
        return BonsAIContextText.clip(lines.joined(separator: "\n"), limit: 700)
    }
}
