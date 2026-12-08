//
//  LibraryCatalogDisk.swift
//  Bonsai World
//
//  P0 — refuse to overwrite a catalog that exists but cannot be decoded.
//  Readable-but-corrupt / dataless must never become an empty in-memory rewrite.
//

import Foundation

@MainActor
enum LibraryCatalogDisk {
    /// Throws when `relativePath` exists on disk but cannot be loaded and decoded as `File`.
    static func refuseIfExistingUnreadable<File: Decodable>(
        storage: StorageService,
        relativePath: String,
        as type: File.Type
    ) throws {
        guard storage.packageFileExists(relativePath: relativePath) else { return }
        do {
            guard let data = try storage.loadPackageFile(relativePath: relativePath) else {
                throw StorageError.catalogOverwriteRefused(
                    "Kept \(relativePath) — it is not on this Mac yet. Refused to replace it."
                )
            }
            _ = try decodeCatalog(File.self, from: data)
        } catch let error as StorageError {
            throw error
        } catch {
            throw StorageError.catalogOverwriteRefused(
                "Kept \(relativePath) — could not read it (\(error.localizedDescription)). Refused to replace it."
            )
        }
    }

    /// Catalogs are written either with the default date numbers or ISO-8601 strings.
    /// A readable file must pass with the strategy it was saved with.
    private static func decodeCatalog<File: Decodable>(_ type: File.Type, from data: Data) throws -> File {
        if let file = try? JSONDecoder().decode(File.self, from: data) {
            return file
        }
        let iso = JSONDecoder()
        iso.dateDecodingStrategy = .iso8601
        return try iso.decode(File.self, from: data)
    }
}
