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
