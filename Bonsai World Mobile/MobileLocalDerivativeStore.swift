//
//  MobileLocalDerivativeStore.swift
//  Bonsai World
//
//  P0 — Thumbnails/Previews outside the iCloud working folder (Mac parity).
//

import Foundation

enum MobileLocalDerivativeStore {
    private static let folderName = "Bonsai World LocalDerivatives"

    static func rootURL(fileManager: FileManager = .default) -> URL {
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        return support.appendingPathComponent(folderName, isDirectory: true)
    }

    static func fileURL(
        id: UUID,
        kind: MobileImageDerivativeKind,
        fileManager: FileManager = .default
    ) -> URL {
        let kindName: String = {
            switch kind {
            case .thumbnail: "thumbnail"
            case .preview: "preview"
            }
        }()
        return rootURL(fileManager: fileManager)
            .appendingPathComponent(kindName, isDirectory: true)
            .appendingPathComponent(id.uuidString)
            .appendingPathExtension("jpg")
    }

    static func load(
        id: UUID,
        kind: MobileImageDerivativeKind,
        fileManager: FileManager = .default
    ) -> Data? {
        let url = fileURL(id: id, kind: kind, fileManager: fileManager)
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        guard let data = try? handle.readToEnd(), !data.isEmpty else { return nil }
        return data
    }

    static func save(
        id: UUID,
        kind: MobileImageDerivativeKind,
        data: Data,
        fileManager: FileManager = .default
    ) {
        let url = fileURL(id: id, kind: kind, fileManager: fileManager)
        do {
            try fileManager.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try data.write(to: url, options: .atomic)
        } catch {
            // Best-effort — package remains rebuild source.
        }
    }

    static func exists(
        id: UUID,
        kind: MobileImageDerivativeKind,
        fileManager: FileManager = .default
    ) -> Bool {
        fileManager.fileExists(atPath: fileURL(id: id, kind: kind, fileManager: fileManager).path)
    }
}
