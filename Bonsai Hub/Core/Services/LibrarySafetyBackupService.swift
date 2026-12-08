//
//  LibrarySafetyBackupService.swift
//  Bonsai World
//
//  Automatic ZIP before destructive library operations. Stored outside the
//  iCloud package so backups do not fight CloudDocs or nest inside themselves.
//

import Foundation

enum LibrarySafetyBackupError: Error, LocalizedError, Sendable {
    case libraryUnavailable
    case writeFailed(String)

    var errorDescription: String? {
        switch self {
        case .libraryUnavailable:
            return "No library is open to back up."
        case .writeFailed(let detail):
            return "Automatic safety backup failed (\(detail))."
        }
    }
}

enum LibrarySafetyBackupService {
    private static let folderName = "Bonsai World Safety Backups"
    private static let keepLast = 8
    private static let lastDailyCatalogSnapshotKey = "bonsai.world.lastDailyCatalogSnapshotDay"

    /// Application Support folder for automatic ZIPs (not inside iCloud library).
    static func backupsDirectory(
        fileManager: FileManager = .default
    ) throws -> URL {
        let appSupport = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let dir = appSupport.appendingPathComponent(folderName, isDirectory: true)
        try fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// Writes `auto-yyyyMMdd-HHmmss.zip` of the open library. Prunes older autos.
    @discardableResult
    static func writeAutomaticZip(
        libraryRootURL: URL,
        reason: String,
        fileManager: FileManager = .default
    ) throws -> URL {
        guard fileManager.fileExists(atPath: libraryRootURL.path) else {
            throw LibrarySafetyBackupError.libraryUnavailable
        }

        let dir = try backupsDirectory(fileManager: fileManager)
        let stamp = Self.fileStamp()
        let safeReason = reason
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: " ", with: "-")
            .prefix(40)
        let name = "auto-\(stamp)-\(safeReason).zip"
        let destination = dir.appendingPathComponent(String(name), isDirectory: false)

        do {
            try LibraryExportService.exportLibraryZip(
                libraryRootURL: libraryRootURL,
                destinationURL: destination
            )
        } catch {
            throw LibrarySafetyBackupError.writeFailed(error.localizedDescription)
        }

        try? pruneOldBackups(in: dir, fileManager: fileManager)
        return destination
    }

    /// Once per calendar day: copies `Database/` catalogs next to safety ZIPs (P0).
    /// Skips Originals so the snapshot stays small and fast.
    @discardableResult
    static func writeDailyCatalogSnapshotIfNeeded(
        libraryRootURL: URL,
        fileManager: FileManager = .default
    ) throws -> URL? {
        let day = Self.dayStamp()
        if UserDefaults.standard.string(forKey: lastDailyCatalogSnapshotKey) == day {
            return nil
        }
        guard fileManager.fileExists(atPath: libraryRootURL.path) else {
            throw LibrarySafetyBackupError.libraryUnavailable
        }
        let database = libraryRootURL.appendingPathComponent(LibraryPackageLayout.database, isDirectory: true)
        guard fileManager.fileExists(atPath: database.path) else {
            throw LibrarySafetyBackupError.libraryUnavailable
        }
        let dir = try backupsDirectory(fileManager: fileManager)
        let destination = dir.appendingPathComponent("daily-catalogs-\(day)", isDirectory: true)
        if fileManager.fileExists(atPath: destination.path) {
            try fileManager.removeItem(at: destination)
        }
        try fileManager.copyItem(at: database, to: destination)
        let catalog = libraryRootURL.appendingPathComponent(
            LibraryPackageLayout.imagesCatalogFileName,
            isDirectory: false
        )
        if fileManager.fileExists(atPath: catalog.path) {
            let imagesDir = destination.appendingPathComponent("Images", isDirectory: true)
            try? fileManager.createDirectory(at: imagesDir, withIntermediateDirectories: true)
            try? fileManager.copyItem(
                at: catalog,
                to: imagesDir.appendingPathComponent("Catalog.json", isDirectory: false)
            )
        }
        UserDefaults.standard.set(day, forKey: lastDailyCatalogSnapshotKey)
        return destination
    }

    private static func dayStamp() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd"
        return formatter.string(from: Date())
    }

    private static func fileStamp() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter.string(from: Date())
    }

    private static func pruneOldBackups(in directory: URL, fileManager: FileManager) throws {
        let zips = try fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        )
        .filter { $0.pathExtension.lowercased() == "zip" && $0.lastPathComponent.hasPrefix("auto-") }
        .sorted { a, b in
            let da = (try? a.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            let db = (try? b.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            return da > db
        }

        for stale in zips.dropFirst(keepLast) {
            try? fileManager.removeItem(at: stale)
        }
    }
}
