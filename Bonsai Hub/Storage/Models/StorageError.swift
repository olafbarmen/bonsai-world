//
//  StorageError.swift
//  Bonsai World
//
//  Errors from StorageProvider / StorageService.
//

import Foundation

enum StorageError: Error, Sendable, LocalizedError {
    case notImplemented
    case assetNotFound(StorageAssetID)
    /// File exists as an iCloud placeholder; bytes are not on this Mac yet.
    case notDownloaded(StorageAssetID)
    case libraryUnavailable
    /// Requested location requires a provider that is not yet available.
    case providerUnavailable(LibraryLocationKind)
    /// iCloud is off, unsigned, or the ubiquity container is unavailable.
    case iCloudUnavailable
    /// Another device holds the writer lease — catalog write blocked (S3 sync policy).
    case foreignWriterActive(String)
    /// Empty / catastrophic catalog overwrite blocked (sync wipe guard).
    case catalogOverwriteRefused(String)

    var errorDescription: String? {
        switch self {
        case .notImplemented:
            "This storage operation is not implemented yet."
        case .assetNotFound(let id):
            "Storage asset not found (\(id.id.uuidString))."
        case .notDownloaded:
            "This photo is still downloading from iCloud."
        case .libraryUnavailable:
            "The Bonsai World Library is unavailable."
        case .providerUnavailable(let kind):
            "Storage provider for \(kind.displayName) is not available yet."
        case .iCloudUnavailable:
            "iCloud Drive is not available. Sign in to iCloud on this Mac, then try again."
        case .foreignWriterActive(let message):
            message
        case .catalogOverwriteRefused(let message):
            message
        }
    }
}
