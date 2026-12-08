//
//  SeedSpeciesSearch.swift
//  Bonsai World
//
//  Seed batch species pick: stratification catalog + botanical names from Trees.
//

import Foundation

/// One row in New Seed Batch species search (catalog and/or Trees).
struct SeedSpeciesChoice: Identifiable, Hashable, Sendable {
    var id: UUID { speciesID }
    var speciesID: UUID
    var scientificName: String
    var commonName: String
    /// True when a stratification profile exists for this pick.
    var hasCatalogProfile: Bool

    var pickerLabel: String {
        if commonName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return scientificName
        }
        return "\(scientificName) — \(commonName)"
    }
}

enum SeedSpeciesSearch {
    /// Catalog matches first, then distinct tree botanical names not already in the catalog hit list.
    static func matches(
        search: String,
        catalogProfiles: [SpeciesStratificationProfile],
        treeBotanicals: [(scientificName: String, commonName: String, speciesID: UUID?)]
    ) -> [SeedSpeciesChoice] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard query.count >= 2 else { return [] }

        let catalogHits = catalogProfiles.filter { $0.searchText.contains(query) }
        var seenScientific = Set(catalogHits.map { $0.scientificName.lowercased() })
        var results: [SeedSpeciesChoice] = catalogHits.map {
            SeedSpeciesChoice(
                speciesID: $0.speciesID,
                scientificName: $0.scientificName,
                commonName: $0.commonName,
                hasCatalogProfile: true
            )
        }

        for tree in treeBotanicals {
            let scientific = tree.scientificName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !scientific.isEmpty else { continue }
            let key = scientific.lowercased()
            guard key.contains(query) || tree.commonName.lowercased().contains(query) else { continue }
            guard !seenScientific.contains(key) else { continue }
            seenScientific.insert(key)

            let catalogMatch = catalogProfiles.first {
                $0.scientificName.caseInsensitiveCompare(scientific) == .orderedSame
            }
            if let catalogMatch {
                results.append(
                    SeedSpeciesChoice(
                        speciesID: catalogMatch.speciesID,
                        scientificName: catalogMatch.scientificName,
                        commonName: catalogMatch.commonName,
                        hasCatalogProfile: true
                    )
                )
            } else {
                let id = tree.speciesID ?? SeedStratificationCatalogData.speciesID(forScientificName: scientific)
                results.append(
                    SeedSpeciesChoice(
                        speciesID: id,
                        scientificName: scientific,
                        commonName: tree.commonName.trimmingCharacters(in: .whitespacesAndNewlines),
                        hasCatalogProfile: false
                    )
                )
            }
        }

        return Array(results.prefix(40))
    }
}
