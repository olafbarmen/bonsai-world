//
//  DisposalMethodPreviewData.swift
//  Bonsai World
//
//  Reference Data — Disposal Methods.
//

import Foundation

enum DisposalMethodPreviewData {
    /// Seed IDs stay index-stable — append only (never insert before Other).
    static let all: [DisposalMethod] = {
        var methods = ReferencePreviewSeed.names(list: 9, [
            "Sold",
            "Gifted",
            "Donated",
            "Exchanged",
            "Died",
            "Lost",
            "Other",
        ]).map { DisposalMethod(id: $0.id, name: $0.name, sortOrder: $0.sortOrder) }
        methods.append(
            DisposalMethod(
                id: ReferencePreviewSeed.id(list: 9, n: 8),
                name: "Merged to new tree",
                sortOrder: 8,
                outcome: .merged
            )
        )
        return methods
    }()
}
