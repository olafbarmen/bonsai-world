//
//  WinterAdvice.swift
//  Bonsai World
//
//  Advisory output from WinterEngine — info only (iOS mirror of Mac).
//

import Foundation

struct WinterAdvice: Hashable, Sendable {
    var lines: [String]

    var hasContent: Bool { !lines.isEmpty }

    static let empty = WinterAdvice(lines: [])
}
