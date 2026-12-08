//
//  LocalDerivativeStore.swift
//  Bonsai World
//
//  P0 — Thumbnails (and optional Previews) that never live in an iCloud-managed
//  working folder. Lists read here first so UI stays fast offline.
//

import Foundation

enum LocalDerivativeStore {
    private static let folderName = "Bonsai World LocalDerivatives"

    static func rootURL(fileManager: FileManager = .default) -> URL {
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        return support.appendingPathComponent(folderName, isDirectory: true)
    }

    static func fileURL(id: UUID, kind: ImageDerivativeKind, fileManager: FileManager = .default) -> URL {
        rootURL(fileManager: fileManager)
            .appendingPathComponent(kind.rawValue, isDirectory: true)
            .appendingPathComponent(id.uuidString)
            .appendingPathExtension("jpg")
    }

    static func load(id: UUID, kind: ImageDerivativeKind, fileManager: FileManager = .default) -> Data? {
        let url = fileURL(id: id, kind: kind, fileManager: fileManager)
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        guard let data = try? handle.readToEnd(), !data.isEmpty else { return nil }
        return data
    }

    static func save(id: UUID, kind: ImageDerivativeKind, data: Data, fileManager: FileManager = .default) {
        let url = fileURL(id: id, kind: kind, fileManager: fileManager)
        do {
            try fileManager.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try data.write(to: url, options: .atomic)
        } catch {
            // Best-effort cache — package remains source for rebuild.
        }
    }

    static func exists(id: UUID, kind: ImageDerivativeKind, fileManager: FileManager = .default) -> Bool {
        fileManager.fileExists(atPath: fileURL(id: id, kind: kind, fileManager: fileManager).path)
    }
}
