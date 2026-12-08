//
//  TreeHealthKnowledgeTests.swift
//  Bonsai World
//

import Testing
@testable import Bonsai_Hub

struct TreeHealthKnowledgeTests {
    @Test func thirteenNumberedLessons() {
        #expect(TreeHealthKnowledge.chapterTitle == "Tree Health")
        #expect(TreeHealthKnowledge.lessons.count == 13)
        #expect(TreeHealthKnowledge.lessons.map(\.number) == Array(1...13))
        #expect(TreeHealthKnowledge.lessons.map(\.title) == [
            "Overview",
            "Early Warning Signs",
            "Diagnostic Framework",
            "Water-Related Problems",
            "Root Health",
            "Environmental Stress",
            "Nutrient-Related Problems",
            "Pests",
            "Diseases & Visible Symptoms",
            "Stress After Work",
            "Prevention, Quarantine & Response",
            "Practice",
            "Quick Guides"
        ])
    }

    @Test func observationBeforeTreatmentWithoutPathologyManual() {
        let blob = TreeHealthKnowledge.lessons.flatMap { lesson in
            lesson.sections.flatMap { section in
                section.paragraphs + section.bullets + section.callouts.map(\.body)
            }
        }.joined(separator: " ")

        #expect(blob.contains("Do not treat a symptom before trying to understand the cause."))
        #expect(blob.contains("Yellow leaves do not automatically mean nutrient deficiency."))
        #expect(blob.contains("Do not disturb the roots to satisfy curiosity."))
        #expect(blob.contains("Care → Health"))
        #expect(blob.contains("Thriving, Stable, Needs Attention and Recovering"))
        #expect(blob.contains("This chapter does not prescribe treatments."))
        let pests = TreeHealthKnowledge.lesson(id: "pests")
        #expect(pests?.sections.map(\.heading).contains("Aphids — Bladlus") == true)
        #expect(pests?.sections.map(\.heading).contains("Scale Insects — Skjoldlus") == true)
        #expect(pests?.sections.map(\.heading).contains("Spider Mites — Spinnmidd") == true)
        #expect(pests?.sections.map(\.heading).contains("Mealybugs — Ullus") == true)
        #expect(pests?.sections.map(\.heading).contains("Thrips — Trips") == true)
        #expect(pests?.sections.map(\.heading).contains("Caterpillars and Chewing Insects — Larver og gnagere") == true)
        #expect(pests?.sections.flatMap(\.figures).map(\.assetName) == [
            "pest_aphids", "pest_beech_aphid", "pest_scale_insects", "pest_spider_mites",
            "pest_mealybugs", "pest_thrips", "pest_caterpillars"
        ])
        #expect(blob.contains("Observe first. Identify correctly. Respond proportionately."))
        #expect(blob.contains("Symptoms alone are not sufficient for a reliable diagnosis."))
        #expect(!blob.localizedCaseInsensitiveContains("imidacloprid"))
        #expect(!blob.localizedCaseInsensitiveContains("spray every"))
        #expect(!blob.localizedCaseInsensitiveContains("botrytis cinerea"))
        #expect(!blob.localizedCaseInsensitiveContains("ml per litre"))
    }

    @Test func searchFindsDoNotTreatASymptom() {
        let hits = HandbookSearch.hits(matching: "do not treat a symptom before trying to understand the cause")
        #expect(!hits.isEmpty)
        #expect(hits.contains { $0.topic == .treeHealth("overview") })
    }
}
