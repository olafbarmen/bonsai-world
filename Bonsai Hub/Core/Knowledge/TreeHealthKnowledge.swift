//
//  TreeHealthKnowledge.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Tree Health.
//  Observe, investigate, then act. How-to for watering, soil, feeding and
//  repotting lives in those chapters. Care → Health is the practical surface.
//

import Foundation

struct TreeHealthCallout: Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var body: String
}

struct TreeHealthFigure: Identifiable, Hashable, Sendable {
    var id: String
    var assetName: String
    var caption: String
    var sourceURL: String? = nil
    var licenseURL: String? = nil
}

struct TreeHealthSection: Identifiable, Hashable, Sendable {
    var id: String
    var heading: String
    var paragraphs: [String]
    var bullets: [String]
    var callouts: [TreeHealthCallout]
    var figures: [TreeHealthFigure] = []
}

struct TreeHealthLesson: Identifiable, Hashable, Sendable {
    var id: String
    var number: Int
    var title: String
    var summary: String
    var sections: [TreeHealthSection]
}

enum TreeHealthKnowledge {
    static let chapterTitle = "Tree Health"

    static let openingLine =
        "Understanding problems early and making better decisions for healthier bonsai."

    static let disclaimer =
        "Similar symptoms may have different causes. This chapter trains observation, not plant pathology. It does not prescribe chemical treatments. Species, season, climate and the tree’s history always matter. Care → Health is the practical surface in the programme."

    static let lessons: [TreeHealthLesson] = [
        overview,
        earlyWarning,
        diagnosticFramework,
        waterProblems,
        rootHealth,
        environmentalStress,
        nutrientProblems,
        pests,
        diseasesAndSymptoms,
        stressAfterWork,
        preventionAndResponse,
        practice,
        quickGuides
    ]

    static func lesson(id: String) -> TreeHealthLesson? {
        lessons.first { $0.id == id }
    }
}

// 01–07 and 09–13 live in TreeHealthBodyKnowledge.swift.
// 08 Pests lives in TreeHealthPestsKnowledge.swift.
