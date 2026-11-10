//
//  SeedBatchPresentation.swift
//  Bonsai World
//
//  Presentation helpers for SeedBatch — mirrors TreePresentation for nickname.
//

import Foundation

enum SeedBatchPresentation {
    /// List / header title — same rule as ``SeedBatch/displayTitle``.
    static func title(for batch: SeedBatch) -> String {
        batch.displayTitle
    }

    /// Optional nickname when set.
    static func nicknameIfPresent(for batch: SeedBatch) -> String? {
        let trimmed = batch.nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
