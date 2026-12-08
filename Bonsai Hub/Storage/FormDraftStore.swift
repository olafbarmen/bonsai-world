//
//  FormDraftStore.swift
//  Bonsai World
//
//  P0 — device-local draft autosave for long create sheets (crash / force-quit).
//  Not part of the library package or iCloud sync.
//

import Foundation

enum FormDraftStore {
    private static let folderName = "Bonsai World FormDrafts"

    static func rootURL(fileManager: FileManager = .default) -> URL {
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        return support.appendingPathComponent(folderName, isDirectory: true)
    }

    static func fileURL(key: String, fileManager: FileManager = .default) -> URL {
        let safe = key
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
        return rootURL(fileManager: fileManager)
            .appendingPathComponent(safe)
            .appendingPathExtension("json")
    }

    static func save<T: Encodable>(_ value: T, key: String, fileManager: FileManager = .default) {
        do {
            let url = fileURL(key: key, fileManager: fileManager)
            try fileManager.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(value)
            try data.write(to: url, options: .atomic)
        } catch {
            // Best-effort drafts — never block the form.
        }
    }

    static func load<T: Decodable>(_ type: T.Type, key: String, fileManager: FileManager = .default) -> T? {
        let url = fileURL(key: key, fileManager: fileManager)
        guard fileManager.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url)
        else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    static func clear(key: String, fileManager: FileManager = .default) {
        let url = fileURL(key: key, fileManager: fileManager)
        try? fileManager.removeItem(at: url)
    }
}
