//
//  LibrarySearch.swift
//  Bonsai World
//
//  Context Tools → Search. Library records, Knowledge, then Places.
//

import Foundation

@MainActor
enum LibrarySearch {
    private static let rowLimit = 8

    static func sections(
        query: String,
        treeService: TreeService,
        referenceData: ReferenceDataService,
        userProfile: UserProfileStore,
        taskService: TaskService,
        imageService: ImageService,
        potService: PotService,
        yamadoriService: YamadoriService,
        seedBatchService: SeedBatchService,
        treeProjectService: TreeProjectService,
        nurseryPropagationService: NurseryPropagationService,
        workService: WorkService,
        inventoryStockService: InventoryStockService,
        soilStockService: SoilStockService
    ) -> [LibrarySearchSection] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return [] }

        var sections: [LibrarySearchSection] = []
        append(&sections, title: "Trees", hits: trees(needle, treeService: treeService))
        append(&sections, title: "Locations", hits: locations(needle, referenceData: referenceData))
        append(&sections, title: "Gardens", hits: gardens(needle, userProfile: userProfile))
        append(&sections, title: "Collections", hits: collections(needle, treeService: treeService))
        append(&sections, title: "Pots", hits: pots(needle, potService: potService))
        append(&sections, title: "Yamadori", hits: yamadori(needle, yamadoriService: yamadoriService))
        append(&sections, title: "Seeds", hits: seedBatches(needle, seedBatchService: seedBatchService))
        append(
            &sections,
            title: "Projects",
            hits: treeProjects(needle, treeProjectService: treeProjectService)
        )
        append(
            &sections,
            title: "Propagation",
            hits: nurseryPropagation(needle, nurseryPropagationService: nurseryPropagationService)
        )
        append(
            &sections,
            title: "Work",
            hits: work(needle, workService: workService, treeService: treeService)
        )
        append(
            &sections,
            title: "Inventory",
            hits: inventoryStock(needle, inventoryStockService: inventoryStockService)
        )
        append(
            &sections,
            title: "Soil Stock",
            hits: soilStock(needle, soilStockService: soilStockService, referenceData: referenceData)
        )
        append(
            &sections,
            title: "Soil Mixes",
            hits: soilMixes(needle, referenceData: referenceData)
        )
        append(&sections, title: "Tasks", hits: tasks(needle, taskService: taskService))
        append(&sections, title: "Images", hits: images(needle, imageService: imageService))
        append(&sections, title: "Handbook", hits: handbook(needle))
        append(&sections, title: "Species Library", hits: speciesLibrary(needle))
        append(&sections, title: "Seed Stratification", hits: seedStratification(needle))
        append(&sections, title: "Care Calendar", hits: careCalendar(needle))
        append(&sections, title: "Places", hits: places(needle))
        return sections
    }

    private static func append(
        _ sections: inout [LibrarySearchSection],
        title: String,
        hits: [LibrarySearchHit]
    ) {
        guard !hits.isEmpty else { return }
        sections.append(LibrarySearchSection(title: title, hits: hits))
    }

    private static func matches(_ value: String, needle: String) -> Bool {
        value.localizedStandardContains(needle)
    }

    private static func trees(_ needle: String, treeService: TreeService) -> [LibrarySearchHit] {
        treeService.trees
            .filter { tree in
                matches(tree.bonsaiName, needle: needle)
                    || matches(tree.botanicalName, needle: needle)
                    || matches(tree.nickname, needle: needle)
                    || matches(tree.notes, needle: needle)
            }
            .sorted { $0.bonsaiName.localizedStandardCompare($1.bonsaiName) == .orderedAscending }
            .prefix(rowLimit)
            .map { .tree($0.id) }
    }

    private static func locations(
        _ needle: String,
        referenceData: ReferenceDataService
    ) -> [LibrarySearchHit] {
        referenceData.locations
            .filter { location in
                matches(location.name, needle: needle)
                    || matches(location.locationDescription, needle: needle)
                    || matches(location.notes, needle: needle)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .prefix(rowLimit)
            .map { .location($0.id) }
    }

    private static func gardens(
        _ needle: String,
        userProfile: UserProfileStore
    ) -> [LibrarySearchHit] {
        userProfile.gardens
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

    private static func collections(_ needle: String, treeService: TreeService) -> [LibrarySearchHit] {
        treeService.collections
            .filter { collection in
                matches(collection.name, needle: needle)
                    || matches(collection.description, needle: needle)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .prefix(rowLimit)
            .map { .collection($0.id) }
    }

    private static func pots(_ needle: String, potService: PotService) -> [LibrarySearchHit] {
        potService.pots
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

    private static func yamadori(
        _ needle: String,
        yamadoriService: YamadoriService
    ) -> [LibrarySearchHit] {
        var hits: [LibrarySearchHit] = []
        let trips = yamadoriService.getAllYamadori()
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
            let finds = yamadoriService.getAllFinds()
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

    private static func seedBatches(
        _ needle: String,
        seedBatchService: SeedBatchService
    ) -> [LibrarySearchHit] {
        seedBatchService.batches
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

    private static func treeProjects(
        _ needle: String,
        treeProjectService: TreeProjectService
    ) -> [LibrarySearchHit] {
        treeProjectService.projects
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

    private static func nurseryPropagation(
        _ needle: String,
        nurseryPropagationService: NurseryPropagationService
    ) -> [LibrarySearchHit] {
        nurseryPropagationService.projects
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

    private static func work(
        _ needle: String,
        workService: WorkService,
        treeService: TreeService
    ) -> [LibrarySearchHit] {
        var hits: [LibrarySearchHit] = []
        let types = workService.workTypes
            .filter { type in
                matches(type.name, needle: needle)
                    || matches(type.workDescription, needle: needle)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        for type in types.prefix(rowLimit) {
            hits.append(.workType(type.id))
        }
        if hits.count < rowLimit {
            let records = workService.records
                .filter { record in
                    let typeName = workService.workType(id: record.workTypeID)?.name ?? ""
                    let treeBlob = record.treeIDs
                        .compactMap { treeService.getTree(id: $0)?.bonsaiName }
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

    private static func inventoryStock(
        _ needle: String,
        inventoryStockService: InventoryStockService
    ) -> [LibrarySearchHit] {
        inventoryStockService.items
            .filter { item in
                matches(item.name, needle: needle)
                    || matches(item.notes, needle: needle)
                    || matches(item.kind.title, needle: needle)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .prefix(rowLimit)
            .map { .inventoryStock($0.id) }
    }

    private static func soilStock(
        _ needle: String,
        soilStockService: SoilStockService,
        referenceData: ReferenceDataService
    ) -> [LibrarySearchHit] {
        soilStockService.items
            .filter { item in
                let component = referenceData.soilComponent(id: item.componentID)?.name ?? ""
                return matches(component, needle: needle)
                    || matches(item.brand, needle: needle)
                    || matches(item.supplier, needle: needle)
                    || matches(item.batchReference, needle: needle)
                    || matches(item.notes, needle: needle)
            }
            .sorted {
                let lhs = referenceData.soilComponent(id: $0.componentID)?.name ?? ""
                let rhs = referenceData.soilComponent(id: $1.componentID)?.name ?? ""
                return lhs.localizedStandardCompare(rhs) == .orderedAscending
            }
            .prefix(rowLimit)
            .map { .soilStock($0.id) }
    }

    private static func soilMixes(
        _ needle: String,
        referenceData: ReferenceDataService
    ) -> [LibrarySearchHit] {
        referenceData.soilMixes
            .filter { mix in
                matches(mix.name, needle: needle)
                    || matches(mix.mixDescription, needle: needle)
                    || matches(mix.intendedUse, needle: needle)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .prefix(rowLimit)
            .map { .soilMix($0.id) }
    }

    private static func tasks(_ needle: String, taskService: TaskService) -> [LibrarySearchHit] {
        var seen: Set<String> = []
        var hits: [LibrarySearchHit] = []
        for horizon in TasksHorizon.allCases {
            for occurrence in taskService.pendingOccurrences(due: horizon) {
                guard seen.insert(occurrence.id).inserted else { continue }
                let workName = taskService.workType(id: occurrence.workTypeID)?.name ?? ""
                guard matches(occurrence.title, needle: needle) || matches(workName, needle: needle) else {
                    continue
                }
                hits.append(.task(occurrenceID: occurrence.id, horizon: horizon))
                if hits.count == rowLimit { return hits }
            }
        }
        return hits
    }

    private static func images(_ needle: String, imageService: ImageService) -> [LibrarySearchHit] {
        imageService.allAssets()
            .filter { matches($0.photoName, needle: needle) }
            .sorted { $0.photoName.localizedStandardCompare($1.photoName) == .orderedAscending }
            .prefix(rowLimit)
            .map { .image($0.id) }
    }

    private static func handbook(_ needle: String) -> [LibrarySearchHit] {
        HandbookSearch.hits(matching: needle)
            .prefix(rowLimit)
            .map { .handbook($0.topic) }
    }

    private static func speciesLibrary(_ needle: String) -> [LibrarySearchHit] {
        SpeciesProfileCatalog.matching(search: needle)
            .prefix(rowLimit)
            .map { .speciesProfile($0.id) }
    }

    private static func seedStratification(_ needle: String) -> [LibrarySearchHit] {
        let query = needle.lowercased()
        return SeedStratificationCatalogData.all
            .filter { $0.searchText.contains(query) }
            .prefix(rowLimit)
            .map { .seedStratification($0.speciesID) }
    }

    private static func careCalendar(_ needle: String) -> [LibrarySearchHit] {
        var hits: [LibrarySearchHit] = []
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

    private static func places(_ needle: String) -> [LibrarySearchHit] {
        let searchable = AppRoute.allCases.filter {
            $0.isShippedInNavigation || $0.isSearchableWhileHidden
        }
        var hits: [LibrarySearchHit] = []
        var modulesCovered: Set<AppModule> = []

        for route in searchable where matches(route.title, needle: needle) {
            hits.append(.place(route))
            modulesCovered.insert(route.module)
            if hits.count == rowLimit { return hits }
        }

        let modulesForSearch = AppModule.workspaceModules + [.settings, .social]
        for module in modulesForSearch {
            guard matches(module.title, needle: needle), !modulesCovered.contains(module) else {
                continue
            }
            hits.append(.place(module.defaultRoute))
            if hits.count == rowLimit { return hits }
        }
        return hits
    }
}
