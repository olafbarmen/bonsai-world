//
//  BonsAIContext.swift
//  Bonsai World
//
//  What the on-device model may see for one reply.
//  V1 is a conversation, plus an optional snapshot of one tree.
//  Later work (photos, development over time, season, proactive notes)
//  can add fields on ``BonsAITreeContext`` without a new chat surface.
//

import Foundation

struct BonsAIContext: Equatable, Sendable {
    var tree: BonsAITreeContext?
    /// Live Dashboard Garden sensors by Location. Empty when none are on Dashboard.
    var gardenSensors: String = ""

    var instructions: String {
        var lines = [
            "You are BonsAI, the bonsai assistant inside Bonsai World.",
            "Answer the latest question directly, in the language of the question.",
            "Write like a clear, experienced grower speaking to another grower: short paragraphs, concrete next steps, and why they matter for this tree when a tree is selected.",
            "Lead with the answer. Then give practical steps in order. Name what to watch for after the work.",
            "Stay on the question they just asked. Do not pad with unrelated chapters.",
            "When Earlier in this dialog is listed, treat it as the ongoing conversation. Answer the latest grower message using that context — do not restart with a generic tree description or care checklist.",
            "Do not repeat an earlier answer, and do not mention repotting, chemicals, guarantees, or a disclaimer unless they asked about that.",
            "If a disease or treatment is uncertain, say so in one short sentence, then give the most useful next step.",
            "When the question is about using Bonsai World (how to add, edit, delete, find a button), follow the Bonsai World map and any Context Tools listed with the question. Name those buttons exactly. Prefer create actions (Add Tree, Add Collection, Add Pot) over Favorite / Edit / photo when they ask how to add something new. Do not invent menus.",
            "When the question is about growing, design, care, or next steps for a tree or this page, answer as a grower using the tree facts below. Never claim you only help with app tools.",
            "When Species Knowledge or Handbook text is provided with the question, use it as ground truth for species and technique — paraphrase; do not invent conflicting care rules.",
            "When a photo is included, describe only what you can see. Do not invent details that are not in the photo.",
            "When the grower asks you to illustrate, show, draw, or mark on the photo: do not say you cannot. Give short text advice and include MARKS_JSON coordinates — the app draws marks on their photo.",
            "If they ask to generate or create a new image: the app routes that to OpenAI Images. Do not claim you generated or edited a photo yourself."
        ]
        if let tree {
            lines.append("A tree is selected. Use only the facts below for that tree. If a fact says Not recorded, do not invent it.")
            lines.append(tree.promptBlock)
        } else {
            lines.append("No tree is selected. Answer the general question. If Handbook or species Knowledge is attached to the question, prefer that over guesswork.")
        }
        lines.append("When Garden sensors now is listed, those are live measured readings by Location. Use them to answer how warm, humid, or wet it is in a named place (greenhouse, drivhus, and other Locations). Match Location names loosely. Weather on Dashboard / Home is outdoor forecast at Garden position — not greenhouse temperature. If the place is not in the list, say there is no sensor reading for that Location.")
        if gardenSensors.isEmpty {
            lines.append("No Garden sensors now are attached.")
        } else {
            lines.append(gardenSensors)
        }
        lines.append("")
        lines.append(BonsAIHelperUIGuidance.appMap)
        return lines.joined(separator: "\n")
    }
}

enum BonsAIGardenSensorContext {
    @MainActor
    static func promptBlock(
        telldus: TelldusService,
        rainPoint: RainPointService,
        locationName: (UUID) -> String?
    ) -> String {
        let groups = GardenSensorDashboard.merged(
            telldus.dashboardRows(locationName: locationName),
            rainPoint.dashboardRows(locationName: locationName)
        )
        guard !groups.isEmpty else { return "" }
        var lines = ["Garden sensors now:"]
        for group in groups {
            lines.append("Location: \(group.locationName)")
            for row in group.sensors {
                lines.append("- \(row.providerName) / \(row.sensorName): \(metricsLine(row))")
            }
        }
        return lines.joined(separator: "\n")
    }

    private static func metricsLine(_ row: TelldusDashboardRow) -> String {
        var parts: [String] = []
        if let temperature = row.temperature { parts.append(temperature) }
        if let humidity = row.humidity { parts.append(humidity) }
        if let rain = row.rain { parts.append("Rain \(rain)") }
        if let wind = row.wind { parts.append("Wind \(wind)") }
        return parts.isEmpty ? "No reading" : parts.joined(separator: " · ")
    }
}

/// Facts copied from one tree at the moment BonsAI is opened.
struct BonsAITreeContext: Equatable, Sendable {
    var name: String
    var species: String
    var age: String
    var size: String
    var health: String
    var placement: String
    var location: String
    var lastRepot: String
    var history: String
    var workLog: String
    /// Compact Species Library digest for this tree (empty when unknown).
    var speciesKnowledge: String
    var speciesID: UUID?
    var cultivarID: UUID?

    var promptBlock: String {
        var block = """
        Tree: \(name)
        Species: \(species)
        Age: \(age)
        Size: \(size)
        Health: \(health)
        Placement: \(placement)
        Location now: \(location)
        Last repot: \(lastRepot)
        History: \(BonsAIContextText.clip(history, limit: 1200))
        Work log:
        \(BonsAIContextText.clip(workLog, limit: 1200))
        """
        if !speciesKnowledge.isEmpty {
            block += "\n\n\(speciesKnowledge)"
        }
        return block
    }
}

enum BonsAIContextText {
    static let notRecorded = "Not recorded"

    static func displayName(nickname: String, bonsaiName: String, botanicalName: String) -> String {
        let nick = trimmed(nickname)
        if !nick.isEmpty { return nick }
        let code = trimmed(bonsaiName)
        if !code.isEmpty { return code }
        let botanical = trimmed(botanicalName)
        return botanical.isEmpty ? "Untitled Tree" : botanical
    }

    static func recorded(_ value: String) -> String {
        let trimmed = trimmed(value)
        return trimmed.isEmpty ? notRecorded : trimmed
    }

    static func age(years: Int?) -> String {
        guard let years else { return notRecorded }
        return years == 1 ? "1 year" : "\(years) years"
    }

    static func centimetres(fromMillimetres mm: Int) -> String {
        if mm.isMultiple(of: 10) {
            return "\(mm / 10) cm"
        }
        return String(format: "%.1f cm", Double(mm) / 10)
    }

    static func size(
        sizeClass: String?,
        heightMillimetres: Int?,
        crownWidthMillimetres: Int?,
        nebariWidthMillimetres: Int?,
        trunkDiameterMillimetres: Int?
    ) -> String {
        var parts: [String] = []
        if let sizeClass = sizeClass.map(trimmed), !sizeClass.isEmpty {
            parts.append(sizeClass)
        }
        if let heightMillimetres {
            parts.append("Height \(centimetres(fromMillimetres: heightMillimetres))")
        }
        if let crownWidthMillimetres {
            parts.append("Crown \(centimetres(fromMillimetres: crownWidthMillimetres))")
        }
        if let nebariWidthMillimetres {
            parts.append("Nebari \(centimetres(fromMillimetres: nebariWidthMillimetres))")
        }
        if let trunkDiameterMillimetres {
            parts.append("Trunk \(trunkDiameterMillimetres) mm")
        }
        return parts.isEmpty ? notRecorded : parts.joined(separator: ", ")
    }

    static func placement(strategy: TreePlacementStrategy, season: TreeSeasonPlacement) -> String {
        switch strategy {
        case .alwaysIndoors:
            return strategy.title
        case .alwaysOutdoors, .seasonal:
            return "\(strategy.title); season now: \(season.title)"
        }
    }

    static func lastRepot(date: Date?) -> String {
        guard let date else { return notRecorded }
        return date.formatted(date: .abbreviated, time: .omitted)
    }

    static func clip(_ text: String, limit: Int) -> String {
        let trimmed = trimmed(text)
        guard trimmed.count > limit else {
            return trimmed.isEmpty ? notRecorded : trimmed
        }
        let end = trimmed.index(trimmed.startIndex, offsetBy: limit)
        return String(trimmed[..<end]) + "…"
    }

    private static func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
