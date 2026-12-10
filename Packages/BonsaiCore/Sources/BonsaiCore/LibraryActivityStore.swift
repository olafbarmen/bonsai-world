//
//  LibraryActivityStore.swift
//  BonsaiCore
//
//  Recent activity — meaningful actions (not field autosave). Device-local.
//  Dashboard / Home show a short preview; full list caps at ``maxStored``.
//  Batch actions (Water All, Complete All) record as one event with related IDs.
//

import Foundation
import Observation

struct LibraryActivityEvent: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var createdAt: Date
    var title: String
    var detail: String?
    /// Related tree IDs for batch detail (B2).
    var relatedTreeIDs: [UUID]
    /// Display names for batch detail (trees, finds, …).
    var relatedNames: [String]

    init(
        id: UUID = UUID(),
        createdAt: Date = .now,
        title: String,
        detail: String? = nil,
        relatedTreeIDs: [UUID] = [],
        relatedNames: [String] = []
    ) {
        self.id = id
        self.createdAt = createdAt
        self.title = title
        self.detail = detail
        self.relatedTreeIDs = relatedTreeIDs
        self.relatedNames = relatedNames
    }

    var hasExpandableDetail: Bool {
        relatedNames.count > 1 || relatedTreeIDs.count > 1
    }
}

@Observable
@MainActor
final class LibraryActivityStore {
    static let shared = LibraryActivityStore()

    static let maxStored = 100
    static let dashboardPreviewCount = 15

    private static let defaultsKey = "bonsai.world.libraryActivity.v1"

    private(set) var events: [LibraryActivityEvent] = []
    private var suppressDepth = 0

    private init() {
        events = Self.load()
    }

    var previewEvents: [LibraryActivityEvent] {
        Array(events.prefix(Self.dashboardPreviewCount))
    }

    var isSuppressed: Bool { suppressDepth > 0 }

    func suppressing<T>(_ body: () throws -> T) rethrows -> T {
        suppressDepth += 1
        defer { suppressDepth -= 1 }
        return try body()
    }

    func record(
        title: String,
        detail: String? = nil,
        relatedTreeIDs: [UUID] = [],
        relatedNames: [String] = []
    ) {
        guard !isSuppressed else { return }
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let cleanedDetail = detail?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let event = LibraryActivityEvent(
            title: trimmed,
            detail: (cleanedDetail?.isEmpty == false) ? cleanedDetail : nil,
            relatedTreeIDs: relatedTreeIDs,
            relatedNames: relatedNames
        )
        events.insert(event, at: 0)
        if events.count > Self.maxStored {
            events = Array(events.prefix(Self.maxStored))
        }
        persist()
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(events) else { return }
        UserDefaults.standard.set(data, forKey: Self.defaultsKey)
    }

    private static func load() -> [LibraryActivityEvent] {
        guard let data = UserDefaults.standard.data(forKey: defaultsKey),
              let decoded = try? JSONDecoder().decode([LibraryActivityEvent].self, from: data)
        else { return [] }
        return Array(decoded.prefix(maxStored))
    }
}
