//
//  PotColorPalette.swift
//  BonsaiCore
//
//  Fixed pot-color names for Tree Pot Description pickers (Mac + iPhone).
//

import Foundation

enum PotColorPalette {
    /// Menu order: A→Å, with Other last.
    static let names: [String] = [
        "Black",
        "Blue",
        "Celadon",
        "Cream",
        "Dark brown",
        "Green",
        "Grey",
        "Red",
        "Terracotta",
        "Turquoise",
        "Unglazed brown",
        "White",
        "Yellow",
        "Other",
    ]

    /// Options for a picker, keeping an unknown existing value so old free-text is not lost.
    static func pickerOptions(includingCurrent current: String) -> [String] {
        let trimmed = current.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !names.contains(where: { $0 == trimmed }) else {
            return names
        }
        return [trimmed] + names
    }
}
