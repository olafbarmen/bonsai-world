//
//  MobileLibraryBackupValidation.swift
//  Bonsai World
//
//  Rejects TreesCatalog-only ZIPs — same policy as Mac LibraryImportService.
//

import Foundation

enum MobileLibraryBackupValidationError: LocalizedError {
    case incompleteCatalogOnlyBackup
    case noSectionsSelected

    var errorDescription: String? {
        switch self {
        case .incompleteCatalogOnlyBackup:
            "This ZIP only has the tree catalog (TreesCatalog / Trees.json) — not a full library backup. Export a full library ZIP from Library Management on Mac or iPhone."
        case .noSectionsSelected:
            "Choose at least one area to restore, or Cancel."
        }
    }
}

enum MobileLibraryBackupValidation {
    /// Same file name pattern as Mac: `Bonsai World Library yyyy-MM-dd.zip`.
    static func suggestedZipFileName(for date: Date = .now) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar.current
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "yyyy-MM-dd"
        return "Bonsai World Library \(formatter.string(from: date)).zip"
    }

    static func rejectIncompleteCatalogOnlyBackup(at libraryRoot: URL) throws {
        let fileManager = FileManager.default
        let database = libraryRoot.appendingPathComponent(MobileLibraryPackageLayout.database, isDirectory: true)
        guard fileManager.fileExists(atPath: database.path) else {
            throw MobileLibraryBackupValidationError.incompleteCatalogOnlyBackup
        }

        let names: Set<String>
        do {
            names = Set(
                try fileManager.contentsOfDirectory(atPath: database.path)
                    .filter { !$0.hasPrefix(".") }
            )
        } catch {
            throw MobileStoredZipError.invalidArchive
        }

        let treeOnlyMarkers: Set<String> = [
            "Trees.json",
            "TreesCatalog.zip",
            "CatalogSyncStamp.json",
            "WriterLease.json",
        ]
        let fullBackupMarkers = [
            "Collections.json",
            "Yamadori.json",
            "Locations.json",
            "Gardens.json",
            "UserProfile.json",
            "Pots.json",
            "Tasks.json",
            "Work.json",
            "SeedBatches.json",
            "NurseryPropagationProjects.json",
            "Projects.json",
            "ReferenceCatalog.json",
            "BotanicalCatalog.json",
            "SoilMixes.json",
            "PotBrandsAndMakers.json",
            "Journal.json",
            "Schedules.json",
        ]
        let hasTrees = names.contains("Trees.json") || names.contains("TreesCatalog.zip")
        let hasFullMarker = fullBackupMarkers.contains { names.contains($0) }
        let nonTreeNames = names.subtracting(treeOnlyMarkers)
        if hasTrees && !hasFullMarker && nonTreeNames.isEmpty {
            throw MobileLibraryBackupValidationError.incompleteCatalogOnlyBackup
        }
    }

    static func countTrees(in libraryRoot: URL) -> Int {
        let treesURL = libraryRoot.appendingPathComponent(MobileLibraryPackageLayout.treesFileName)
        guard let data = try? Data(contentsOf: treesURL) else { return 0 }
        if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let trees = object["trees"] as? [Any] {
            return trees.count
        }
        return (try? LibraryTreesCatalog.decode(data).count) ?? 0
    }
}
