//
//  LibrarySearchHit.swift
//  Bonsai World
//
//  One Search result — a stored record, Knowledge entry, or Workspace place.
//

import Foundation

enum LibrarySearchHit: Identifiable, Hashable, Sendable {
    case tree(UUID)
    case location(UUID)
    case garden(UUID)
    case collection(UUID)
    case pot(UUID)
    case yamadoriTrip(UUID)
    case yamadoriFind(UUID)
    case seedBatch(UUID)
    case treeProject(UUID)
    case nurseryPropagation(UUID)
    case workType(UUID)
    case workRecord(UUID)
    case inventoryStock(UUID)
    case soilStock(UUID)
    case soilMix(UUID)
    case task(occurrenceID: String, horizon: TasksHorizon)
    case image(UUID)
    case handbook(HandbookTopic)
    case speciesProfile(UUID)
    case seedStratification(UUID)
    case careCalendarChapter(String)
    case place(AppRoute)

    var id: String {
        switch self {
        case .tree(let id): "tree-\(id.uuidString)"
        case .location(let id): "location-\(id.uuidString)"
        case .garden(let id): "garden-\(id.uuidString)"
        case .collection(let id): "collection-\(id.uuidString)"
        case .pot(let id): "pot-\(id.uuidString)"
        case .yamadoriTrip(let id): "yamadori-trip-\(id.uuidString)"
        case .yamadoriFind(let id): "yamadori-find-\(id.uuidString)"
        case .seedBatch(let id): "seed-batch-\(id.uuidString)"
        case .treeProject(let id): "tree-project-\(id.uuidString)"
        case .nurseryPropagation(let id): "nursery-prop-\(id.uuidString)"
        case .workType(let id): "work-type-\(id.uuidString)"
        case .workRecord(let id): "work-record-\(id.uuidString)"
        case .inventoryStock(let id): "inventory-stock-\(id.uuidString)"
        case .soilStock(let id): "soil-stock-\(id.uuidString)"
        case .soilMix(let id): "soil-mix-\(id.uuidString)"
        case .task(let occurrenceID, _): "task-\(occurrenceID)"
        case .image(let id): "image-\(id.uuidString)"
        case .handbook(let topic): "handbook-\(String(describing: topic))"
        case .speciesProfile(let id): "species-\(id.uuidString)"
        case .seedStratification(let id): "seed-strat-\(id.uuidString)"
        case .careCalendarChapter(let id): "care-cal-\(id)"
        case .place(let route): "place-\(route.rawValue)"
        }
    }
}

struct LibrarySearchSection: Identifiable, Hashable, Sendable {
    let title: String
    let hits: [LibrarySearchHit]

    var id: String { title }
}
