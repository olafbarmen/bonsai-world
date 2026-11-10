//
//  LibraryZipBackupWorkflow.swift
//  Bonsai World
//
//  Shared “Save a backup (ZIP)” flow — Library Management and launch reminder.
//  Always suggests the same file name and the folder next to the open library
//  (never inside the package next to Database / Images).
//

import Foundation
import UniformTypeIdentifiers

enum LibraryZipBackupOutcome: Sendable {
    case cancelled
    case saved(URL)
    case failed(String)
}

@MainActor
enum LibraryZipBackupWorkflow {
    /// Flushes in-memory catalogs, asks for a destination, writes the ZIP.
    static func saveBackupZIP(
        storage: StorageService,
        userProfile: UserProfileStore,
        referenceDataManager: ReferenceDataManager,
        botanicalService: BotanicalService,
        appSettings: AppSettings
    ) async -> LibraryZipBackupOutcome {
        userProfile.flushProfileToOpenLibrary()
        referenceDataManager.flushReferenceCatalogToOpenLibrary()
        botanicalService.flushBotanicalCatalogToOpenLibrary()

        guard let libraryRoot = storage.libraryPackageRootURL else {
            return .failed(
                LibraryExportError.libraryUnavailable.errorDescription ?? "Library unavailable."
            )
        }

        let suggestedName = LibraryExportService.suggestedZipFileName()
        let suggestedDirectory = LibraryExportService.suggestedZipDirectory(
            libraryRootURL: libraryRoot
        )

        guard let destination = await ExportSavePanel.chooseURL(
            suggestedName: suggestedName,
            contentType: UTType(filenameExtension: "zip") ?? .archive,
            directoryURL: suggestedDirectory
        ) else {
            return .cancelled
        }

        if LibraryExportService.isURLInsideLibraryPackage(
            destination,
            libraryRootURL: libraryRoot
        ) {
            return .failed(
                "Save the ZIP next to the library folder — not inside it (not in Database, Images, or Backups)."
            )
        }

        do {
            try await Task.detached(priority: .userInitiated) {
                try LibraryExportService.exportLibraryZip(
                    libraryRootURL: libraryRoot,
                    destinationURL: destination
                )
            }.value
            appSettings.noteLibraryBackupCompleted()
            return .saved(destination)
        } catch {
            return .failed(error.localizedDescription)
        }
    }
}
