//
//  SearchSheet.swift
//  Bonsai World
//
//  Context Tools → Search. Library records, Knowledge, and Places.
//

import SwiftUI

struct SearchSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(TreeService.self) private var treeService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(UserProfileStore.self) private var userProfile
    @Environment(TaskService.self) private var taskService
    @Environment(ImageService.self) private var imageService
    @Environment(PotService.self) private var potService
    @Environment(YamadoriService.self) private var yamadoriService
    @Environment(SeedBatchService.self) private var seedBatchService
    @Environment(TreeProjectService.self) private var treeProjectService
    @Environment(NurseryPropagationService.self) private var nurseryPropagationService
    @Environment(WorkService.self) private var workService
    @Environment(InventoryStockService.self) private var inventoryStockService
    @Environment(SoilStockService.self) private var soilStockService
    @Environment(\.dismiss) private var dismiss

    @State private var query = ""

    private var sections: [LibrarySearchSection] {
        LibrarySearch.sections(
            query: query,
            treeService: treeService,
            referenceData: referenceData,
            userProfile: userProfile,
            taskService: taskService,
            imageService: imageService,
            potService: potService,
            yamadoriService: yamadoriService,
            seedBatchService: seedBatchService,
            treeProjectService: treeProjectService,
            nurseryPropagationService: nurseryPropagationService,
            workService: workService,
            inventoryStockService: inventoryStockService,
            soilStockService: soilStockService
        )
    }

    var body: some View {
        NavigationStack {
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
                                        open(hit)
                                    } label: {
                                        hitRow(hit)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .faloScrollSurface()
                }
            }
            .searchable(text: $query, prompt: "Search")
            .navigationTitle("Search")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .keyboardShortcut(.cancelAction)
                }
            }
        }
        .frame(minWidth: 480, minHeight: 520)
    }

    @ViewBuilder
    private func hitRow(_ hit: LibrarySearchHit) -> some View {
        switch hit {
        case .tree(let id):
            if let tree = treeService.getTree(id: id) {
                HStack(spacing: FaloSpacing.medium) {
                    TreeListThumbnail(imageID: tree.listImageID, imageService: imageService)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(TreePresentation.registryName(for: tree))
                            .foregroundStyle(.primary)
                        Text(treeSubtitle(tree))
                            .font(FaloTypography.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }
        case .location(let id):
            if let location = referenceData.location(id: id) {
                labeledRow(title: location.name, detail: location.locationDescription)
            }
        case .garden(let id):
            if let garden = userProfile.garden(id: id) {
                let place = [garden.city, garden.country]
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
                    .joined(separator: ", ")
                labeledRow(title: garden.name, detail: place.isEmpty ? "Garden" : place)
            }
        case .collection(let id):
            if let collection = treeService.collection(id: id) {
                labeledRow(title: collection.name, detail: collectionGroupName(collection))
            }
        case .pot(let id):
            if let pot = potService.getPot(id: id) {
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
            if let trip = yamadoriService.getYamadori(id: id) {
                let name = trip.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
                labeledRow(
                    title: name.isEmpty ? "Trip" : name,
                    detail: trip.locationDescription
                )
            }
        case .yamadoriFind(let id):
            if let find = yamadoriService.getFind(id: id) {
                labeledRow(
                    title: find.yamadoriCode,
                    detail: find.speciesEstimate ?? "Find"
                )
            }
        case .seedBatch(let id):
            if let batch = seedBatchService.batch(id: id) {
                let species = [batch.botanicalName, batch.commonName]
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .first { !$0.isEmpty } ?? "Seed batch"
                labeledRow(title: batch.batchCode, detail: species)
            }
        case .treeProject(let id):
            if let project = treeProjectService.project(id: id) {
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
            if let project = nurseryPropagationService.project(id: id) {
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
            if let type = workService.workType(id: id) {
                labeledRow(title: type.name, detail: type.category.title)
            }
        case .workRecord(let id):
            if let record = workService.records.first(where: { $0.id == id }) {
                let typeName = workService.workType(id: record.workTypeID)?.name ?? "Work"
                let treeName = record.treeIDs
                    .compactMap { treeService.getTree(id: $0)?.bonsaiName }
                    .first ?? ""
                let date = record.performedAt.formatted(date: .abbreviated, time: .omitted)
                labeledRow(
                    title: typeName,
                    detail: [treeName, date].filter { !$0.isEmpty }.joined(separator: " · ")
                )
            }
        case .inventoryStock(let id):
            if let item = inventoryStockService.item(id: id) {
                labeledRow(title: item.name, detail: item.kind.title)
            }
        case .soilStock(let id):
            if let item = soilStockService.items.first(where: { $0.id == id }) {
                let name = referenceData.soilComponent(id: item.componentID)?.name ?? "Soil"
                let brand = item.brand.trimmingCharacters(in: .whitespacesAndNewlines)
                labeledRow(
                    title: name,
                    detail: brand.isEmpty ? "Soil Stock" : brand
                )
            }
        case .soilMix(let id):
            if let mix = referenceData.soilMix(id: id) {
                labeledRow(title: mix.name, detail: mix.intendedUse)
            }
        case .task(let occurrenceID, let horizon):
            if let occurrence = taskOccurrence(id: occurrenceID, horizon: horizon) {
                let workName = taskService.workType(id: occurrence.workTypeID)?.name ?? "Task"
                let treeName: String = {
                    if occurrence.libraryInventoryKind == .soilStocktake { return "Soil" }
                    if let kind = occurrence.libraryInventoryKind, kind.isSeasonalPrep {
                        return "Library prep"
                    }
                    guard let treeID = occurrence.treeID else { return "" }
                    return treeService.getTree(id: treeID)?.bonsaiName ?? ""
                }()
                labeledRow(
                    title: occurrence.title,
                    detail: [workName, treeName, horizon.title].filter { !$0.isEmpty }.joined(separator: " · ")
                )
            }
        case .image(let id):
            HStack(spacing: FaloSpacing.medium) {
                TreeListThumbnail(imageID: id, imageService: imageService)
                Text(imageService.photoName(for: id))
                    .foregroundStyle(.primary)
            }
        case .handbook(let topic):
            if let entry = HandbookSearch.catalog.first(where: { $0.topic == topic }) {
                labeledRow(title: entry.numberedTitle, detail: entry.chapterTitle)
            } else {
                labeledRow(title: topic.chapter.title, detail: "Bonsai Handbook")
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
            labeledRow(title: route.title, detail: route.module.title)
        }
    }

    private func labeledRow(title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .foregroundStyle(.primary)
            if !detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(detail)
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private func treeSubtitle(_ tree: Tree) -> String {
        let botanical = tree.botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
        let group = tree.isInCare ? "My Trees" : "Former Trees"
        if botanical.isEmpty { return group }
        return "\(botanical) · \(group)"
    }

    private func collectionGroupName(_ collection: Collection) -> String {
        if SystemSmartCollections.lifecycleOutcome(for: collection.id) != nil {
            return "Former Trees"
        }
        return collection.isSmart ? "Smart Collections" : "My Collections"
    }

    private func taskOccurrence(id: String, horizon: TasksHorizon) -> TaskOccurrence? {
        taskService.pendingOccurrences(due: horizon).first { $0.id == id }
    }

    private func open(_ hit: LibrarySearchHit) {
        switch hit {
        case .tree(let id):
            appState.showTreeFromMap(treeID: id)
        case .location(let id):
            appState.selectedLocationID = id
            appState.selectSection(.locationsPlaces)
        case .garden(let id):
            appState.selectedGardenID = id
            appState.selectSection(.locationsGardens)
        case .collection(let id):
            appState.selectedCollectionID = id
            appState.lastOpenedCollectionID = id
            appState.selectSection(.gardenCollections)
        case .pot(let id):
            appState.selectedPotID = id
            appState.selectSection(.inventoryPots)
        case .yamadoriTrip(let id):
            appState.selectedYamadoriID = id
            appState.selectedYamadoriFindID = nil
            appState.selectSection(.nurseryYamadori)
        case .yamadoriFind(let id):
            if let find = yamadoriService.getFind(id: id) {
                appState.selectedYamadoriFindID = find.id
                appState.selectedYamadoriID = find.yamadoriID
            }
            appState.selectSection(.nurseryYamadori)
        case .seedBatch(let id):
            appState.selectedSeedBatchID = id
            appState.selectSection(.nurserySeeds)
        case .treeProject(let id):
            appState.selectedProjectID = id
            appState.selectSection(.projectsList)
        case .nurseryPropagation(let id):
            if let project = nurseryPropagationService.project(id: id) {
                appState.openNurseryProjectInPlace(projectID: project.id, kind: project.kind)
            }
        case .workType(let id):
            appState.selectedWorkTypeID = id
            appState.selectSection(.workshopWork)
        case .workRecord(let id):
            if let record = workService.records.first(where: { $0.id == id }),
               let treeID = record.treeIDs.first {
                appState.showTreeFromMap(treeID: treeID)
            } else {
                appState.selectSection(.workshopWork)
            }
        case .inventoryStock(let id):
            if let item = inventoryStockService.item(id: id) {
                appState.selectedInventoryStockID = id
                appState.selectSection(item.kind.appRoute)
            }
        case .soilStock(let id):
            appState.selectedSoilStockID = id
            appState.selectedSoilWorkspaceTab = .stock
            appState.selectSection(.inventorySoil)
        case .soilMix(let id):
            appState.selectedSoilMixID = id
            appState.selectedSoilWorkspaceTab = .mixes
            appState.selectSection(.inventorySoilMixes)
        case .task(_, let horizon):
            appState.selectSection(AppRoute(tasksHorizon: horizon))
        case .image(let id):
            appState.selectedMediaImageID = id
            appState.selectSection(.mediaImages)
        case .handbook(let topic):
            appState.openHandbookTopic(topic)
        case .speciesProfile(let id):
            appState.selectedSpeciesProfileID = id
            appState.selectSection(.knowledgeSpeciesLibrary)
        case .seedStratification:
            appState.selectSection(.knowledgeSeedStratification)
        case .careCalendarChapter:
            appState.selectSection(.knowledgeCareCalendar)
        case .place(let route):
            appState.selectSection(route)
        }
        dismiss()
    }
}
