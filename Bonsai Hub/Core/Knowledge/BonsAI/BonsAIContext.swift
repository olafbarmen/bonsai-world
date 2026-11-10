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

    var instructions: String {
        var lines = [
            "You are BonsAI, the bonsai assistant inside Bonsai World.",
            "Answer the latest question directly, in the language of the question.",
            "Give the practical steps. Stay on the question they just asked.",
            "Do not repeat an earlier answer, and do not mention repotting, chemicals, guarantees, or a disclaimer unless they asked about that.",
            "If a disease or treatment is uncertain, say so in one short sentence, then give the most useful next step.",
            "When a photo is included, describe only what you can see. Do not invent details that are not in the photo."
        ]
        if let tree {
            lines.append("A tree is selected. Use only the facts below for that tree. If a fact says Not recorded, do not invent it.")
            lines.append(tree.promptBlock)
        } else {
            lines.append("No tree is selected. Answer the general question.")
        }
        return lines.joined(separator: "\n")
    }
}

/// Facts copied from one tree at the moment BonsAI is opened.
struct BonsAITreeContext: Equatable, Sendable {
    var name: String
    var species: String
    var age: String
    var size: String
    var health: String
    var history: String
    var workLog: String

    var promptBlock: String {
        """
        Tree: \(name)
        Species: \(species)
        Age: \(age)
        Size: \(size)
        Health: \(health)
        History: \(BonsAIContextText.clip(history, limit: 1200))
        Work log:
        \(BonsAIContextText.clip(workLog, limit: 1200))
        """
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
