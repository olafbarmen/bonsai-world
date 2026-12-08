//
//  ProjectCodeService.swift
//  BonsaiCore
//
//  Allocates PRJ-GEN-SPE[-CUL]-YYYY-NNN codes (species/cultivar abbreviations
//  via TreeNamingService, sequence per calendar year across all projects).
//

import Foundation

enum ProjectCodeService {
    /// Builds `PRJ-LAR-DEC-2026-001` (or with cultivar segment).
    static func makeCode(
        genusName: String,
        speciesName: String,
        cultivarName: String? = nil,
        year: Int,
        sequence: Int
    ) -> String {
        let body = TreeNamingService.makeBonsaiName(
            genusName: genusName,
            speciesName: speciesName,
            cultivarName: cultivarName,
            acquisitionYear: year,
            sequence: sequence
        )
        guard !body.isEmpty else { return "" }
        return "PRJ-\(body)"
    }

    /// Parses year + trailing sequence from a PRJ-…-YYYY-NNN code.
    static func parseYearAndSequence(_ code: String) -> (year: Int, sequence: Int)? {
        let parts = code.trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
            .split(separator: "-")
            .map(String.init)
        guard parts.count >= 4, parts[0] == "PRJ",
              let year = Int(parts[parts.count - 2]), parts[parts.count - 2].count == 4,
              let sequence = Int(parts[parts.count - 1]), sequence > 0
        else { return nil }
        return (year, sequence)
    }

    /// Next year sequence given existing project codes.
    static func nextCode(
        genusName: String,
        speciesName: String,
        cultivarName: String? = nil,
        year: Int = Calendar.current.component(.year, from: .now),
        existing: [TreeProject]
    ) -> String {
        let used = existing.compactMap { parseYearAndSequence($0.projectCode) }
            .filter { $0.year == year }
            .map(\.sequence)
        let next = (used.max() ?? 0) + 1
        return makeCode(
            genusName: genusName,
            speciesName: speciesName,
            cultivarName: cultivarName,
            year: year,
            sequence: next
        )
    }
}
