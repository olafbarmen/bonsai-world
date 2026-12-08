//
//  LibraryCatalogOverwriteGuard.swift
//  BonsaiCore
//
//  Blocks accidental iCloud wipes: empty or drastically smaller catalog JSON
//  must not replace a fuller on-disk file (Mac ↔ iPhone race).
//

import Foundation

/// Shared Mac / iPhone policy for whole-file catalog writes.
public enum LibraryCatalogOverwriteGuard: Sendable {
    public enum Refusal: Error, LocalizedError, Sendable {
        case emptyOverwrite(path: String, existingCount: Int)
        case catastrophicShrink(path: String, existingCount: Int, incomingCount: Int)
        case leaseCountDrop(existingCount: Int, incomingCount: Int?)

        public var errorDescription: String? {
            switch self {
            case .emptyOverwrite(let path, let existingCount):
                return "Kept \(path) (\(existingCount) items) — refused to save an empty catalog over it."
            case .catastrophicShrink(let path, let existing, let incoming):
                return "Kept \(path) (\(existing) → \(incoming) items) — refused a large shrink that looks like a sync wipe."
            case .leaseCountDrop(let existing, let incoming):
                return "Kept WriterLease (\(existing) trees) — refused to replace it with \(incoming.map(String.init) ?? "nil")."
            }
        }
    }

    /// Catalog paths that must not be silently emptied or halved.
    public static let protectedRelativePaths: Set<String> = [
        "Database/Trees.json",
        "Database/Yamadori.json",
        "Database/Locations.json",
        "Database/PotBrandsAndMakers.json",
        "Database/Collections.json",
        "Database/Gardens.json",
        "Database/Projects.json",
        "Images/Catalog.json",
        "Database/CatalogSyncStamp.json",
        "Database/TreesCatalog.zip",
        "Database/WriterLease.json",
    ]

    public static func isProtected(_ relativePath: String) -> Bool {
        protectedRelativePaths.contains(relativePath)
    }

    /// Validates `incoming` against `existing` bytes already on disk.
    /// - Throws: ``Refusal`` when the write would wipe or catastrophically shrink data.
    public static func validate(
        relativePath: String,
        existing: Data?,
        incoming: Data
    ) throws {
        guard isProtected(relativePath) else { return }
        guard let existing, !existing.isEmpty else { return }

        if relativePath == "Database/WriterLease.json" {
            try validateLease(existing: existing, incoming: incoming)
            return
        }

        let existingCount = itemCount(relativePath: relativePath, data: existing) ?? 0
        let incomingCount = itemCount(relativePath: relativePath, data: incoming) ?? 0

        guard existingCount > 0 else { return }

        if incomingCount == 0 {
            throw Refusal.emptyOverwrite(path: relativePath, existingCount: existingCount)
        }

        // Halving (or worse) with at least 5 items lost — typical of stale-memory persistAll.
        let lost = existingCount - incomingCount
        if lost >= 5, incomingCount * 2 < existingCount {
            throw Refusal.catastrophicShrink(
                path: relativePath,
                existingCount: existingCount,
                incomingCount: incomingCount
            )
        }
    }

    /// Best-effort item count for known catalog envelopes.
    public static func itemCount(relativePath: String, data: Data) -> Int? {
        switch relativePath {
        case "Database/TreesCatalog.zip":
            guard let treesJSON = try? LibraryTreesCatalogZip.extractTreesJSON(from: data) else {
                return nil
            }
            return itemCount(relativePath: "Database/Trees.json", data: treesJSON)
        default:
            break
        }

        guard let obj = try? JSONSerialization.jsonObject(with: data) else { return nil }

        switch relativePath {
        case "Database/Trees.json":
            return arrayCount(obj, key: "trees")
        case "Database/Yamadori.json":
            // Findings are the grower's work; trips alone can look "fine" while finds were wiped.
            return arrayCount(obj, key: "finds")
        case "Database/Locations.json":
            return arrayCount(obj, key: "locations")
        case "Database/PotBrandsAndMakers.json":
            let brands = arrayCount(obj, key: "brands") ?? 0
            let makers = arrayCount(obj, key: "makers") ?? 0
            return brands + makers
        case "Database/Collections.json":
            return arrayCount(obj, key: "collections")
        case "Database/Gardens.json":
            return arrayCount(obj, key: "gardens")
        case "Database/Projects.json":
            return arrayCount(obj, key: "projects")
        case "Images/Catalog.json":
            if let arr = obj as? [Any] { return arr.count }
            return arrayCount(obj, key: "assets")
        case "Database/CatalogSyncStamp.json":
            guard let dict = obj as? [String: Any] else { return nil }
            return dict["treeCount"] as? Int
        case "Database/WriterLease.json":
            guard let dict = obj as? [String: Any] else { return nil }
            return dict["treeCount"] as? Int
        default:
            return nil
        }
    }

    private static func validateLease(existing: Data, incoming: Data) throws {
        let existingCount = itemCount(relativePath: "Database/WriterLease.json", data: existing) ?? 0
        guard existingCount > 0 else { return }
        let incomingCount = itemCount(relativePath: "Database/WriterLease.json", data: incoming)
        if incomingCount == nil || (incomingCount ?? 0) < existingCount {
            throw Refusal.leaseCountDrop(existingCount: existingCount, incomingCount: incomingCount)
        }
    }

    private static func arrayCount(_ obj: Any, key: String) -> Int? {
        guard let dict = obj as? [String: Any] else { return nil }
        return (dict[key] as? [Any])?.count
    }
}
