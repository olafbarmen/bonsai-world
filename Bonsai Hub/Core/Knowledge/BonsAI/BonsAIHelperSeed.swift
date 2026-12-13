//
//  BonsAIHelperSeed.swift
//  Bonsai World
//
//  Question typed in the title-bar BonsAI helper, handed to the full BonsAI page.
//

import Foundation

@MainActor
enum BonsAIHelperSeed {
    private(set) static var pendingDraft: String?

    static func store(_ draft: String) {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        pendingDraft = trimmed.isEmpty ? nil : trimmed
    }

    static func take() -> String? {
        defer { pendingDraft = nil }
        return pendingDraft
    }
}
