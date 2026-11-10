//
//  UbiquitousDownload.swift
//  Bonsai World
//
//  Serial background iCloud materialize — never call startDownloadingUbiquitousItem
//  on a thumbnail / UI load path (bird XPC can block the calling thread indefinitely).
//

import Foundation

enum UbiquitousDownload {
    private static let queue = DispatchQueue(
        label: "no.olafbarmen.BonsaiWorld.mac.cloudDownload",
        qos: .utility
    )
    private static let lock = NSLock()
    private static var recentlyRequested: Set<String> = []

    static func request(_ url: URL) {
        let path = url.standardizedFileURL.path
        lock.lock()
        let already = recentlyRequested.contains(path)
        if !already { recentlyRequested.insert(path) }
        lock.unlock()
        guard !already else { return }
        queue.async {
            try? FileManager.default.startDownloadingUbiquitousItem(at: url)
            queue.asyncAfter(deadline: .now() + 20) {
                lock.lock()
                recentlyRequested.remove(path)
                lock.unlock()
            }
        }
    }
}

/// Local `getattrlist` cache — avoids repeating SF_DATALESS checks while scrolling.
enum DatalessFileCache {
    private static let lock = NSLock()
    private static var values: [String: (dataless: Bool, checkedAt: Date)] = [:]
    private static let ttl: TimeInterval = 5

    static func value(for path: String) -> Bool? {
        lock.lock()
        defer { lock.unlock() }
        guard let entry = values[path], Date().timeIntervalSince(entry.checkedAt) < ttl else {
            return nil
        }
        return entry.dataless
    }

    static func set(_ dataless: Bool, for path: String) {
        lock.lock()
        values[path] = (dataless, Date())
        lock.unlock()
    }
}
