//
//  MobileLibrarySearch.swift
//  Bonsai World
//
//  iPhone Search — same record groups as Mac Context Tools → Search.
//

import Foundation

enum MobileLibrarySearchHit: Identifiable, Hashable, Sendable {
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
    case task(String)
    case image(UUID)
    case handbook(BonsaiHandbookChapter, String)
    case speciesProfile(UUID)
    case seedStratification(UUID)
    case careCalendarChapter(String)
    case place(MobileRoute)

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
        case .task(let id): "task-\(id)"
        case .image(let id): "image-\(id.uuidString)"
        case .handbook(let chapter, let lesson): "handbook-\(chapter.rawValue)-\(lesson)"
        case .speciesProfile(let id): "species-\(id.uuidString)"
        case .seedStratification(let id): "seed-strat-\(id.uuidString)"
        case .careCalendarChapter(let id): "care-cal-\(id)"
        case .place(let route): "place-\(String(describing: route))"
        }
    }
}

struct MobileLibrarySearchSection: Identifiable, Hashable, Sendable {
    let title: String
    let hits: [MobileLibrarySearchHit]

    var id: String { title }
}

@MainActor
enum MobileLibrarySearch {
    private static let rowLimit = 8

    static func sections(query: String, library: DemoLibrary) -> [MobileLibrarySearchSection] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return [] }

        var sections: [MobileLibrarySearchSection] = []
        append(&sections, title: "Trees", hits: trees(needle, library: library))
        append(&sections, title: "Locations", hits: locations(needle, library: library))
        append(&sections, title: "Gardens", hits: gardens(needle, library: library))
        append(&sections, title: "Collections", hits: collections(needle, library: library))
        append(&sections, title: "Pots", hits: pots(needle, library: library))
        append(&sections, title: "Yamadori", hits: yamadori(needle, library: library))
        append(&sections, title: "Seeds", hits: seedBatches(needle, library: library))
        append(&sections, title: "Projects", hits: treeProjects(needle, library: library))
        append(&sections, title: "Propagation", hits: nurseryPropagation(needle, library: library))
        append(&sections, title: "Work", hits: work(needle, library: library))
        append(&sections, title: "Inventory", hits: inventoryStock(needle, library: library))
        append(&sections, title: "Soil Stock", hits: soilStock(needle, library: library))
        append(&sections, title: "Soil Mixes", hits: soilMixes(needle, library: library))
        append(&sections, title: "Tasks", hits: tasks(needle, library: library))
        append(&sections, title: "Images", hits: images(needle, library: library))
        append(&sections, title: "Handbook", hits: handbook(needle))
        append(&sections, title: "Species Library", hits: speciesLibrary(needle))
        append(&sections, title: "Seed Stratification", hits: seedStratification(needle))
        append(&sections, title: "Care Calendar", hits: careCalendar(needle))
        append(&sections, title: "Places", hits: places(needle))
        return sections
    }

    private static func append(
        _ sections: inout [MobileLibrarySearchSection],
        title: String,
        hits: [MobileLibrarySearchHit]
    ) {
        guard !hits.isEmpty else { return }
        sections.append(MobileLibrarySearchSection(title: title, hits: hits))
    }

    private static func matches(_ value: String, needle: String) -> Bool {
        value.localizedStandardContains(needle)
    }

    private static func trees(_ needle: String, library: DemoLibrary) -> [MobileLibrarySearchHit] {
        library.trees
            .filter { tree in
                matches(tree.bonsaiName, needle: needle)
                    || matches(tree.botanicalName, needle: needle)
                    || matches(tree.nickname, needle: needle)
                    || matches(tree.notes, needle: needle)
            }
            .sorted {
                MobileTreePresentation.title(for: $0)
                    .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
            }
            .prefix(rowLimit)
            .map { .tree($0.id) }
    }

    private static func locations(_ needle: String, library: DemoLibrary) -> [MobileLibrarySearchHit] {
        library.locations
            .filter { location in
                matches(location.name, needle: needle)
                    || matches(location.locationDescription, needle: needle)
                    || matches(location.notes, needle: needle)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .prefix(rowLimit)
            .map { .location($0.id) }
    }

    private static func gardens(_ needle: String, library: DemoLibrary) -> [MobileLibrarySearchHit] {
        library.gardens
            .filter { garden in
                matches(garden.name, needle: needle)
                    || matches(garden.city, needle: needle)
                    || matches(garden.country, needle: needle)
                    || matches(garden.region, needle: needle)
                    || matches(garden.address, needle: needle)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .prefix(rowLimit)
            .map { .garden($0.id) }
    }

    private static func collections(_ needle: String, library: DemoLibrary) -> [MobileLibrarySearchHit] {
        library.collections
            .filter { collection in
                matches(collection.name, needle: needle)
                    || matches(collection.description, needle: needle)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .prefix(rowLimit)
            .map { .collection($0.id) }
    }

    private static func pots(_ needle: String, library: DemoLibrary) -> [MobileLibrarySearchHit] {
        library.pots
            .filter { pot in
                let name = pot.name.trimmingCharacters(in: .whitespacesAndNewlines)
                let fallback = name.isEmpty ? "Pot" : name
                return matches(fallback, needle: needle)
                    || matches(pot.notes, needle: needle)
                    || matches(pot.material, needle: needle)
                    || matches(pot.color, needle: needle)
                    || matches(pot.shape, needle: needle)
            }
            .sorted {
                let lhs = $0.name.trimmingCharacters(in: .whitespacesAndNewlines)
                let rhs = $1.name.trimmingCharacters(in: .whitespacesAndNewlines)
                return lhs.localizedStandardCompare(rhs) == .orderedAscending
            }
            .prefix(rowLimit)
            .map { .pot($0.id) }
    }

    private static func yamadori(_ needle: String, library: DemoLibrary) -> [MobileLibrarySearchHit] {
        var hits: [MobileLibrarySearchHit] = []
        let trips = library.yamadoriTrips
            .filter { trip in
                matches(trip.displayName, needle: needle)
                    || matches(trip.locationDescription, needle: needle)
                    || matches(trip.notes, needle: needle)
                    || matches(trip.countryRegion, needle: needle)
            }
            .sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
        for trip in trips.prefix(rowLimit) {
            hits.append(.yamadoriTrip(trip.id))
        }
        if hits.count < rowLimit {
            let finds = library.yamadoriFinds
                .filter { find in
                    matches(find.yamadoriCode, needle: needle)
                        || matches(find.speciesEstimate ?? "", needle: needle)
                        || matches(find.notes, needle: needle)
                }
                .sorted { $0.yamadoriCode.localizedStandardCompare($1.yamadoriCode) == .orderedAscending }
            for find in finds {
                hits.append(.yamadoriFind(find.id))
                if hits.count == rowLimit { break }
            }
        }
        return hits
    }

    private static func seedBatches(_ needle: String, library: DemoLibrary) -> [MobileLibrarySearchHit] {
        library.seedBatches
            .filter { batch in
                matches(batch.batchCode, needle: needle)
                    || matches(batch.botanicalName, needle: needle)
                    || matches(batch.commonName, needle: needle)
                    || matches(batch.nickname, needle: needle)
                    || matches(batch.notes, needle: needle)
            }
            .sorted { $0.batchCode.localizedStandardCompare($1.batchCode) == .orderedAscending }
            .prefix(rowLimit)
            .map { .seedBatch($0.id) }
    }

    private static func treeProjects(_ needle: String, library: DemoLibrary) -> [MobileLibrarySearchHit] {
        library.treeProjects
            .filter { project in
                matches(project.title, needle: needle)
                    || matches(project.projectCode, needle: needle)
                    || matches(project.goalNotes, needle: needle)
                    || matches(project.shapingPlan, needle: needle)
                    || matches(project.purpose?.title ?? "", needle: needle)
                    || matches(project.status.title, needle: needle)
            }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
            .prefix(rowLimit)
            .map { .treeProject($0.id) }
    }

    private static func nurseryPropagation(_ needle: String, library: DemoLibrary) -> [MobileLibrarySearchHit] {
        library.nurseryPropagationProjects
            .filter { project in
                matches(project.projectCode, needle: needle)
                    || matches(project.botanicalName, needle: needle)
                    || matches(project.commonName, needle: needle)
                    || matches(project.notes, needle: needle)
                    || matches(project.kind.title, needle: needle)
                    || matches(project.stage.title, needle: needle)
            }
            .sorted { $0.projectCode.localizedStandardCompare($1.projectCode) == .orderedAscending }
            .prefix(rowLimit)
            .map { .nurseryPropagation($0.id) }
    }

    private static func work(_ needle: String, library: DemoLibrary) -> [MobileLibrarySearchHit] {
        var hits: [MobileLibrarySearchHit] = []
        let types = library.orderedWorkTypes
            .filter { type in
                matches(type.name, needle: needle)
                    || matches(type.workDescription, needle: needle)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        for type in types.prefix(rowLimit) {
            hits.append(.workType(type.id))
        }
        if hits.count < rowLimit {
            let records = library.workRecords
                .filter { record in
                    let typeName = CanonicalWorkTypeID.name(for: record.workTypeID)
                    let treeBlob = record.treeIDs
                        .compactMap { id in library.trees.first { $0.id == id }?.bonsaiName }
                        .joined(separator: " ")
                    return matches(typeName, needle: needle)
                        || matches(record.notes, needle: needle)
                        || matches(treeBlob, needle: needle)
                }
                .sorted { $0.performedAt > $1.performedAt }
            for record in records {
                hits.append(.workRecord(record.id))
                if hits.count == rowLimit { break }
            }
        }
        return hits
    }

    private static func inventoryStock(_ needle: String, library: DemoLibrary) -> [MobileLibrarySearchHit] {
        library.inventoryStock
            .filter { item in
                matches(item.name, needle: needle)
                    || matches(item.notes, needle: needle)
                    || matches(item.kind.title, needle: needle)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .prefix(rowLimit)
            .map { .inventoryStock($0.id) }
    }

    private static func soilStock(_ needle: String, library: DemoLibrary) -> [MobileLibrarySearchHit] {
        library.soilStockItems
            .filter { item in
                let component = library.orderedSoilComponents.first { $0.id == item.componentID }?.name ?? ""
                return matches(component, needle: needle)
                    || matches(item.brand, needle: needle)
                    || matches(item.supplier, needle: needle)
                    || matches(item.batchReference, needle: needle)
                    || matches(item.notes, needle: needle)
            }
            .sorted { lhs, rhs in
                let lName = library.orderedSoilComponents.first { $0.id == lhs.componentID }?.name ?? ""
                let rName = library.orderedSoilComponents.first { $0.id == rhs.componentID }?.name ?? ""
                return lName.localizedStandardCompare(rName) == .orderedAscending
            }
            .prefix(rowLimit)
            .map { .soilStock($0.id) }
    }

    private static func soilMixes(_ needle: String, library: DemoLibrary) -> [MobileLibrarySearchHit] {
        library.soilMixes
            .filter { mix in
                matches(mix.name, needle: needle)
                    || matches(mix.mixDescription, needle: needle)
                    || matches(mix.intendedUse, needle: needle)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .prefix(rowLimit)
            .map { .soilMix($0.id) }
    }

    private static func tasks(_ needle: String, library: DemoLibrary) -> [MobileLibrarySearchHit] {
        var seen: Set<String> = []
        var hits: [MobileLibrarySearchHit] = []
        for horizon in DemoLibrary.MobileTasksHorizon.allCases {
            for item in library.pendingTasks(due: horizon) {
                guard seen.insert(item.id).inserted else { continue }
                let workName = CanonicalWorkTypeID.name(for: item.workTypeID)
                guard matches(item.title, needle: needle) || matches(workName, needle: needle) else {
                    continue
                }
                hits.append(.task(item.id))
                if hits.count == rowLimit { return hits }
            }
        }
        return hits
    }

    private static func images(_ needle: String, library: DemoLibrary) -> [MobileLibrarySearchHit] {
        library.orderedImageAssets
            .filter { matches($0.photoName, needle: needle) }
            .sorted { $0.photoName.localizedStandardCompare($1.photoName) == .orderedAscending }
            .prefix(rowLimit)
            .map { .image($0.id) }
    }

    private static func handbook(_ needle: String) -> [MobileLibrarySearchHit] {
        HandbookSearch.hits(matching: needle)
            .prefix(rowLimit)
            .compactMap { entry -> MobileLibrarySearchHit? in
                switch entry.topic {
                case .pruning(let id): return .handbook(.pruning, id)
                case .wiring(let id): return .handbook(.wiring, id)
                case .repotting(let id): return .handbook(.repotting, id)
                case .watering(let id): return .handbook(.watering, id)
                case .seasonalCare(let id): return .handbook(.seasonalCare, id)
                case .treeHealth(let id): return .handbook(.treeHealth, id)
                case .formsStyles(let id): return .handbook(.formsStyles, id)
                case .fertilizing(let id): return .handbook(.fertilizing, id)
                case .soil(let id): return .handbook(.soilGuides, id)
                case .propagation(let id): return .handbook(.propagation, id)
                case .display(let id): return .handbook(.display, id)
                case .pot(let id): return .handbook(.potGuidelines, id)
                case .material(let id): return .handbook(.material, id)
                case .artistry(let id): return .handbook(.artistry, id)
                case .tools(let id): return .handbook(.tools, id)
                case .deadwood(let id): return .handbook(.deadwood, id)
                case .airLayering(let id): return .handbook(.airLayering, id)
                case .airPruning(let id): return .handbook(.airPruning, id)
                case .advancedTechniques(let id): return .handbook(.advancedTechniques, id)
                case .collectionManagement(let id): return .handbook(.collectionManagement, id)
                case .designIntroduction: return .handbook(.designGuidelines, "introduction")
                case .design(let section): return .handbook(.designGuidelines, section.rawValue)
                }
            }
    }

    private static func speciesLibrary(_ needle: String) -> [MobileLibrarySearchHit] {
        SpeciesProfileCatalog.matching(search: needle)
            .prefix(rowLimit)
            .map { .speciesProfile($0.id) }
    }

    private static func seedStratification(_ needle: String) -> [MobileLibrarySearchHit] {
        let query = needle.lowercased()
        return SeedStratificationCatalogData.all
            .filter { $0.searchText.contains(query) }
            .prefix(rowLimit)
            .map { .seedStratification($0.speciesID) }
    }

    private static func careCalendar(_ needle: String) -> [MobileLibrarySearchHit] {
        var hits: [MobileLibrarySearchHit] = []
        let chapters = CareCalendarKnowledge.temperateChapters + CareCalendarKnowledge.tropicalChapters
        for chapter in chapters {
            let taskBlob = chapter.tasks
                .map { "\($0.title) \($0.line)" }
                .joined(separator: " ")
            let haystack = [chapter.phase, chapter.summary, chapter.note, taskBlob]
                .joined(separator: " ")
            guard matches(haystack, needle: needle) else { continue }
            hits.append(.careCalendarChapter(chapter.id))
            if hits.count == rowLimit { break }
        }
        return hits
    }

    private static func places(_ needle: String) -> [MobileLibrarySearchHit] {
        let catalog: [(MobileRoute, String)] = [
            (.myTrees, "My Trees"),
            (.tasks, "Tasks"),
            (.care, "Care"),
            (.alerts, "Alerts"),
            (.work, "Work"),
            (.pots, "Pots"),
            (.yamadori, "Yamadori"),
            (.seeds, "Seeds"),
            (.soil, "Soil"),
            (.inventory(lowOnly: false), "Inventory"),
            (.collections, "Collections"),
            (.locations, "Locations"),
            (.gardens, "Gardens"),
            (.economy, "Economy"),
            (.images, "Images"),
            (.library, "Library"),
            (.handbook, "Bonsai Handbook"),
            (.speciesLibrary, "Species Library"),
            (.careCalendar, "Care Calendar"),
            (.seedStratification, "Seed Stratification"),
            (.fertilizerGuides, "Fertilizer Guides"),
            (.projects, "Projects"),
            (.propagation, "Propagation")
        ]
        return catalog
            .filter { matches($0.1, needle: needle) }
            .prefix(rowLimit)
            .map { .place($0.0) }
    }
}
