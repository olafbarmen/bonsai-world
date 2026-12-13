//
//  MobileSearchView.swift
//  Bonsai World
//
//  Global Search — same groups as Mac Context Tools → Search.
//

import SwiftUI

private struct OpenMobileSearchKey: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

extension EnvironmentValues {
    var openMobileSearch: () -> Void {
        get { self[OpenMobileSearchKey.self] }
        set { self[OpenMobileSearchKey.self] = newValue }
    }
}

struct MobileSearchView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    /// Tab bar Search has no Done; sheet-style entry may show one.
    var showsCloseButton: Bool = true
    /// Opens the destination (tab navigation or after dismiss).
    var onOpen: (MobileRoute) -> Void

    @State private var query = ""
    @FocusState private var isSearchFocused: Bool

    private var sections: [MobileLibrarySearchSection] {
        MobileLibrarySearch.sections(query: query, library: library)
    }

    var body: some View {
        Group {
            if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                ContentUnavailableView(
                    "Search",
                    systemImage: "magnifyingglass",
                    description: Text("Trees, Pots, Yamadori, Seeds, Work, Inventory, Soil, Knowledge, and Places.")
                )
            } else if sections.isEmpty {
                ContentUnavailableView(
                    "No Results",
                    systemImage: "magnifyingglass",
                    description: Text("Nothing matches “\(query)”.")
                )
            } else {
                List {
                    ForEach(sections) { section in
                        Section(section.title) {
                            ForEach(section.hits) { hit in
                                Button {
                                    if let route = route(for: hit) {
                                        onOpen(route)
                                    }
                                } label: {
                                    hitRow(hit)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .listRowBackground(BonsaiWorldColors.surface)
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
        }
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Search")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search")
        .toolbar {
            if showsCloseButton {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .onAppear { isSearchFocused = true }
    }

    @ViewBuilder
    private func hitRow(_ hit: MobileLibrarySearchHit) -> some View {
        switch hit {
        case .tree(let id):
            if let tree = library.trees.first(where: { $0.id == id }) {
                labeledRow(
                    title: MobileTreePresentation.title(for: tree),
                    detail: treeSubtitle(tree)
                )
            }
        case .location(let id):
            if let location = library.locations.first(where: { $0.id == id }) {
                labeledRow(title: location.name, detail: location.locationDescription)
            }
        case .garden(let id):
            if let garden = library.gardens.first(where: { $0.id == id }) {
                let place = [garden.city, garden.country]
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
                    .joined(separator: ", ")
                labeledRow(title: garden.name, detail: place.isEmpty ? "Garden" : place)
            }
        case .collection(let id):
            if let collection = library.collections.first(where: { $0.id == id }) {
                labeledRow(
                    title: collection.name,
                    detail: collection.isSmart ? "Smart Collections" : "My Collections"
                )
            }
        case .pot(let id):
            if let pot = library.pots.first(where: { $0.id == id }) {
                let name = pot.name.trimmingCharacters(in: .whitespacesAndNewlines)
                labeledRow(
                    title: name.isEmpty ? "Pot" : name,
                    detail: [pot.material, pot.color, pot.status.title]
                        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                        .filter { !$0.isEmpty }
                        .joined(separator: " · ")
                )
            }
        case .yamadoriTrip(let id):
            if let trip = library.yamadoriTrips.first(where: { $0.id == id }) {
                let name = trip.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
                labeledRow(
                    title: name.isEmpty ? "Trip" : name,
                    detail: trip.locationDescription
                )
            }
        case .yamadoriFind(let id):
            if let find = library.yamadoriFinds.first(where: { $0.id == id }) {
                labeledRow(title: find.yamadoriCode, detail: find.speciesEstimate ?? "Find")
            }
        case .seedBatch(let id):
            if let batch = library.seedBatches.first(where: { $0.id == id }) {
                let species = [batch.botanicalName, batch.commonName]
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .first { !$0.isEmpty } ?? "Seed batch"
                labeledRow(title: batch.batchCode, detail: species)
            }
        case .treeProject(let id):
            if let project = library.treeProjects.first(where: { $0.id == id }) {
                let title = project.title.trimmingCharacters(in: .whitespacesAndNewlines)
                labeledRow(
                    title: title.isEmpty ? project.projectCode : title,
                    detail: [
                        project.projectCode,
                        project.status.title,
                        project.purpose?.title ?? ""
                    ]
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty && $0 != title }
                    .joined(separator: " · ")
                )
            }
        case .nurseryPropagation(let id):
            if let project = library.nurseryPropagationProjects.first(where: { $0.id == id }) {
                let species = [project.botanicalName, project.commonName]
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .first { !$0.isEmpty } ?? project.kind.singularTitle
                labeledRow(
                    title: project.projectCode.isEmpty ? project.kind.projectNoun : project.projectCode,
                    detail: [species, project.kind.title, project.stage.title]
                        .filter { !$0.isEmpty }
                        .joined(separator: " · ")
                )
            }
        case .workType(let id):
            if let type = library.orderedWorkTypes.first(where: { $0.id == id }) {
                labeledRow(title: type.name, detail: type.category.title)
            }
        case .workRecord(let id):
            if let record = library.workRecords.first(where: { $0.id == id }) {
                let typeName = CanonicalWorkTypeID.name(for: record.workTypeID)
                let treeName = record.treeIDs
                    .compactMap { tid in library.trees.first { $0.id == tid }?.bonsaiName }
                    .first ?? ""
                let date = record.performedAt.formatted(date: .abbreviated, time: .omitted)
                labeledRow(
                    title: typeName.isEmpty ? "Work" : typeName,
                    detail: [treeName, date].filter { !$0.isEmpty }.joined(separator: " · ")
                )
            }
        case .inventoryStock(let id):
            if let item = library.inventoryItem(id: id) {
                labeledRow(title: item.name, detail: item.kind.title)
            }
        case .soilStock(let id):
            if let item = library.soilStockItems.first(where: { $0.id == id }) {
                let name = library.orderedSoilComponents.first { $0.id == item.componentID }?.name ?? "Soil"
                let brand = item.brand.trimmingCharacters(in: .whitespacesAndNewlines)
                labeledRow(title: name, detail: brand.isEmpty ? "Soil Stock" : brand)
            }
        case .soilMix(let id):
            if let mix = library.soilMixes.first(where: { $0.id == id }) {
                labeledRow(title: mix.name, detail: mix.intendedUse)
            }
        case .task(let itemID):
            if let item = taskItem(id: itemID) {
                let workName = CanonicalWorkTypeID.name(for: item.workTypeID)
                let treeName = library.trees.first { $0.id == item.treeID }?.bonsaiName ?? ""
                labeledRow(
                    title: item.title,
                    detail: [workName, treeName].filter { !$0.isEmpty }.joined(separator: " · ")
                )
            }
        case .image(let id):
            if let asset = library.imageAssets[id] {
                labeledRow(title: asset.photoName, detail: "Images")
            }
        case .handbook(let chapter, let lessonID):
            if let entry = HandbookSearch.catalog.first(where: { $0.topic.chapter == chapter && handbookLessonID($0.topic) == lessonID }) {
                labeledRow(title: entry.numberedTitle, detail: entry.chapterTitle)
            } else {
                labeledRow(title: chapter.title, detail: "Bonsai Handbook")
            }
        case .speciesProfile(let id):
            if let profile = SpeciesProfileCatalog.profile(id: id) {
                labeledRow(title: profile.scientificName, detail: profile.primaryCommonName)
            }
        case .seedStratification(let speciesID):
            if let profile = SeedStratificationCatalogData.all.first(where: { $0.speciesID == speciesID }) {
                labeledRow(
                    title: profile.scientificName,
                    detail: [profile.commonName, "Seed Stratification"].filter { !$0.isEmpty }.joined(separator: " · ")
                )
            }
        case .careCalendarChapter(let chapterID):
            let chapters = CareCalendarKnowledge.temperateChapters + CareCalendarKnowledge.tropicalChapters
            if let chapter = chapters.first(where: { $0.id == chapterID }) {
                labeledRow(title: chapter.phase, detail: chapter.summary)
            } else {
                labeledRow(title: CareCalendarKnowledge.pageTitle, detail: "Knowledge")
            }
        case .place(let route):
            labeledRow(title: placeTitle(route), detail: "Places")
        }
    }

    private func labeledRow(title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(FaloTypography.caption.weight(.semibold))
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            if !detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(detail)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .lineLimit(1)
            }
        }
    }

    private func treeSubtitle(_ tree: Tree) -> String {
        let botanical = tree.botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
        let group = tree.isInCare ? "My Trees" : "Former Trees"
        if botanical.isEmpty { return group }
        return "\(botanical) · \(group)"
    }

    private func taskItem(id: String) -> DemoLibrary.MobileTaskItem? {
        for horizon in DemoLibrary.MobileTasksHorizon.allCases {
            if let item = library.pendingTasks(due: horizon).first(where: { $0.id == id }) {
                return item
            }
        }
        return nil
    }

    private func handbookLessonID(_ topic: HandbookTopic) -> String? {
        switch topic {
        case .designIntroduction: "introduction"
        case .design(let section): section.rawValue
        case .formsStyles(let id), .artistry(let id), .material(let id), .pot(let id),
             .airPruning(let id), .soil(let id), .fertilizing(let id), .pruning(let id),
             .wiring(let id), .repotting(let id), .watering(let id), .display(let id),
             .propagation(let id), .airLayering(let id), .tools(let id), .deadwood(let id),
             .advancedTechniques(let id), .collectionManagement(let id), .treeHealth(let id),
             .seasonalCare(let id):
            id
        }
    }

    private func placeTitle(_ route: MobileRoute) -> String {
        switch route {
        case .myTrees: "My Trees"
        case .tasks: "Tasks"
        case .care: "Care"
        case .alerts: "Alerts"
        case .work: "Work"
        case .pots: "Pots"
        case .yamadori: "Yamadori"
        case .seeds: "Seeds"
        case .soil: "Soil"
        case .inventory: "Inventory"
        case .collections: "Collections"
        case .locations: "Locations"
        case .gardens: "Gardens"
        case .economy: "Economy"
        case .images: "Images"
        case .library: "Library"
        case .handbook: "Bonsai Handbook"
        case .speciesLibrary: "Species Library"
        case .careCalendar: "Care Calendar"
        case .seedStratification: "Seed Stratification"
        case .fertilizerGuides: "Fertilizer Guides"
        case .projects: "Projects"
        case .propagation: "Propagation"
        default: "Place"
        }
    }

    private func route(for hit: MobileLibrarySearchHit) -> MobileRoute? {
        switch hit {
        case .tree(let id): return .tree(id)
        case .location(let id): return .location(id)
        case .garden(let id): return .garden(id)
        case .collection(let id): return .collection(id)
        case .pot(let id): return .pot(id)
        case .yamadoriTrip(let id): return .yamadoriTrip(id)
        case .yamadoriFind(let id): return .yamadoriFind(id)
        case .seedBatch(let id): return .seedBatch(id)
        case .treeProject(let id): return .treeProject(id)
        case .nurseryPropagation(let id): return .nurseryPropagationProject(id)
        case .workType:
            return .work
        case .workRecord(let recordID):
            if let record = library.workRecords.first(where: { $0.id == recordID }),
               let treeID = record.treeIDs.first {
                return .tree(treeID)
            }
            return .work
        case .inventoryStock(let id): return .inventoryItem(id)
        case .soilStock(let id): return .soilStock(id)
        case .soilMix(let id): return .soilMix(id)
        case .task(let itemID):
            if let item = taskItem(id: itemID) {
                return .tree(item.treeID)
            }
            return .tasks
        case .image(let id):
            if let tree = library.trees.first(where: { $0.imageIDs.contains(id) || $0.listImageID == id }) {
                return .imagesForTree(tree.id)
            }
            return .images
        case .handbook(let chapter, let lessonID):
            return .handbookLesson(chapter, lessonID)
        case .speciesProfile(let id): return .speciesProfile(id)
        case .seedStratification: return .seedStratification
        case .careCalendarChapter(let id): return .careCalendarEntry(id)
        case .place(let route): return route
        }
    }
}
