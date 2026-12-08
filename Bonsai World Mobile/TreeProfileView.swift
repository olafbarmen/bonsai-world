//
//  TreeProfileView.swift
//  Bonsai World
//
//  Field Tree Profile — canonical Tree, not a Mac detail replica.
//

import PhotosUI
import SwiftUI
import UIKit

struct TreeProfileView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appendMobileRoute) private var appendMobileRoute
    let treeID: UUID

    @State private var isShowingAddPhotoOptions = false
    @State private var isShowingCamera = false
    @State private var photoPickerItem: PhotosPickerItem?
    @State private var isPhotoPickerPresented = false
    @State private var isShowingAddWork = false
    @State private var isShowingAddJournal = false
    @State private var journalEntryPendingEdit: JournalEntry?
    @State private var journalEntryPendingDelete: JournalEntry?
    @State private var workSheet: DueWorkSheetRequest?
    @State private var postponeItem: DemoLibrary.MobileTaskItem?
    @State private var isShowingMove = false
    @State private var photoPendingRemoval: UUID?
    @State private var confirmRemovePhoto = false
    @State private var confirmDeleteTree = false
    @State private var confirmRemovePot = false
    @State private var isAssignPotPresented = false
    @State private var plannedPotPicker: PlannedPotPicker?
    @State private var workTypeFilter: TreeWorkTypeFilter = .all
    @State private var didLoadWorkFilter = false
    @State private var photoViewer: PhotoViewerRequest?
    @State private var botanical = BotanicalService()
    @State private var didLoadBotanical = false

    private struct PlannedPotPicker: Identifiable {
        let id: String
        let taskID: UUID?
        let scheduleID: UUID?
    }

    private struct DueWorkSheetRequest: Identifiable {
        var id: String
        let workTypeID: UUID
        let completingTaskID: UUID?
        let completingScheduleID: UUID?
    }

    private struct PhotoViewerRequest: Identifiable {
        let id = UUID()
        let pages: [MobilePhotoPage]
        let index: Int
    }

    private enum TreeWorkTypeFilter: Hashable {
        case all
        case type(UUID)
    }

    /// In-page jumps for Design, Care, Story, and Next Work.
    private enum ProfileJump: Hashable {
        case design
        case care
        case story
        case nextWork
    }

    private var tree: Tree? { library.tree(id: treeID) }
    private var cameraAvailable: Bool { MobilePhotoImport.isCameraAvailable }
    private var linkedFind: YamadoriFind? { library.find(linkedToTreeID: treeID) }
    private var canMoveToMyTrees: Bool {
        tree?.yamadoriNursery == true && linkedFind?.status.canTransferToTree == true
    }

    var body: some View {
        Group {
            if let tree {
                profileList(tree)
            } else {
                ContentUnavailableView("Tree not found", systemImage: "leaf")
            }
        }
        .fullScreenCover(item: $photoViewer) { viewer in
            MobilePhotoViewer(pages: viewer.pages, startIndex: viewer.index)
        }
    }

    @ViewBuilder
    private func profileList(_ tree: Tree) -> some View {
        ScrollViewReader { proxy in
        List {
            identityHero(tree)
            glanceSection(tree, proxy: proxy)
            nextBestStepSection(tree, proxy: proxy)
            currentStateSection(tree)
                .id(ProfileJump.design)
            dimensionsSection(tree)
            shapingSection(tree)
            healthCareSection(tree)
                .id(ProfileJump.care)
            nextWorkSection(tree)
                .id(ProfileJump.nextWork)
            fertilizationSection(tree)
            carePlanSection()
            checkTodaySection(tree)
            collectionsSection(tree)
            additionalInformationSection(tree)
            identityDetailsSection(tree)
            photosSection(tree)
                .id(ProfileJump.story)
            timelineSection(tree)
            journalSection(tree)

            Section {
                NavigationLink(value: MobileRoute.bonsai(tree.id)) {
                    Text("BonsAI")
                        .font(FaloTypography.body)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }
                .listRowBackground(BonsaiWorldColors.surface)
                .accessibilityHint("Ask BonsAI about this tree")
            }

            workSection(tree)

            if canMoveToMyTrees {
                Section {
                    Button("Move to My Trees") {
                        isShowingMove = true
                    }
                    .font(FaloTypography.caption.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.accent)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                    .listRowBackground(BonsaiWorldColors.surface)
                    .accessibilityLabel("Move to My Trees")
                }
            }

            if !trimmed(tree.notes).isEmpty {
                Section("Notes") {
                    Text(tree.notes)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .listRowBackground(BonsaiWorldColors.surface)
                }
            }

            Section {
                Button("Delete Tree", role: .destructive) {
                    confirmDeleteTree = true
                }
                .font(FaloTypography.caption)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
                .listRowBackground(BonsaiWorldColors.surface)
                .accessibilityLabel("Delete Tree")
                .accessibilityHint("Permanently removes this tree, its photos, and its work history")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .contentMargins(.top, 0, for: .scrollContent)
        .navigationTitle(FaloDisplayValue.text(tree.bonsaiName, empty: "Untitled Tree"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Add Journal") {
                        isShowingAddJournal = true
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("Tree actions")
            }
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: MobileRoute.editTree(tree.id)) {
                    Text("Edit")
                        .foregroundStyle(BonsaiWorldColors.accent)
                }
                .accessibilityLabel("Edit Tree")
            }
        }
        .sheet(isPresented: $isShowingMove) {
            if let findID = linkedFind?.id {
                MoveYamadoriToMyTreesView(findID: findID) { _ in }
            }
        }
        .sheet(isPresented: $isAssignPotPresented) {
            AssignInventoryPotView(
                treeID: tree.id,
                excludingPotID: library.pot(linkedToTreeID: tree.id)?.id
            )
        }
        .sheet(item: $plannedPotPicker) { picker in
            AssignInventoryPotView(treeID: tree.id) { potID in
                if let taskID = picker.taskID {
                    _ = library.setPlannedPot(potID, taskID: taskID)
                } else if let scheduleID = picker.scheduleID {
                    _ = library.setPlannedPot(potID, scheduleID: scheduleID, treeID: tree.id)
                }
            }
        }
        .confirmationDialog("Add Photo", isPresented: $isShowingAddPhotoOptions, titleVisibility: .visible) {
            if cameraAvailable {
                Button("Take Photo") { isShowingCamera = true }
            }
            Button("Choose from Photos") { isPhotoPickerPresented = true }
            Button("Cancel", role: .cancel) {}
        }
        .photosPicker(isPresented: $isPhotoPickerPresented, selection: $photoPickerItem, matching: .images)
        .onChange(of: photoPickerItem) { _, newItem in
            guard let newItem else { return }
            Task { await importPickedItem(newItem) }
        }
        .fullScreenCover(isPresented: $isShowingCamera) {
            MobileCameraPicker(
                onImage: { image in
                    isShowingCamera = false
                    importCameraImage(image)
                },
                onCancel: { isShowingCamera = false }
            )
            .ignoresSafeArea()
        }
        .sheet(isPresented: $isShowingAddWork) {
            AddWorkLogView(treeID: tree.id)
        }
        .sheet(isPresented: $isShowingAddJournal) {
            AddJournalView(treeID: tree.id)
        }
        .sheet(item: $journalEntryPendingEdit) { entry in
            AddJournalView(treeID: tree.id, existingEntry: entry)
        }
        .confirmationDialog(
            "Delete this journal note?",
            isPresented: Binding(
                get: { journalEntryPendingDelete != nil },
                set: { if !$0 { journalEntryPendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let id = journalEntryPendingDelete?.id {
                    library.deleteJournalEntry(id: id)
                }
                journalEntryPendingDelete = nil
            }
            Button("Cancel", role: .cancel) {
                journalEntryPendingDelete = nil
            }
        } message: {
            Text("Removes this note from the tree.")
        }
        .sheet(item: $workSheet) { request in
            AddWorkLogView(
                treeID: tree.id,
                initialWorkTypeID: request.workTypeID,
                completingTaskID: request.completingTaskID,
                completingScheduleID: request.completingScheduleID
            )
        }
        .sheet(item: $postponeItem) { item in
            PostponeTaskSheet(item: item)
        }
        .onAppear {
            loadWorkTypeFilterIfNeeded(for: tree)
            loadBotanicalCatalogIfNeeded()
        }
        .onChange(of: workTypeFilter) { _, newValue in
            Self.rememberWorkTypeFilter(newValue, for: tree.id)
        }
        .confirmationDialog(
            "Remove this photo?",
            isPresented: $confirmRemovePhoto,
            titleVisibility: .visible
        ) {
            Button("Remove", role: .destructive) {
                if let imageID = photoPendingRemoval {
                    library.removePhoto(fromTree: treeID, imageID: imageID)
                }
                photoPendingRemoval = nil
            }
            Button("Cancel", role: .cancel) {
                photoPendingRemoval = nil
            }
        }
        .confirmationDialog(
            "Delete \(MobileTreePresentation.title(for: tree))?",
            isPresented: $confirmDeleteTree,
            titleVisibility: .visible
        ) {
            Button("Delete Tree", role: .destructive) {
                library.deleteTree(id: treeID)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Photos, work history, and tasks for this tree are removed. This cannot be undone.")
        }
        .confirmationDialog(
            "Remove inventory pot from this tree?",
            isPresented: $confirmRemovePot,
            titleVisibility: .visible
        ) {
            Button("Remove Inventory Pot", role: .destructive) {
                _ = library.unassignCurrentPot(fromTreeID: tree.id)
            }
            Button("Cancel", role: .cancel) {}
        }
        }
    }

    private static func workTypeFilterKey(for treeID: UUID) -> String {
        "bonsai.mobile.workTypeFilter.tree.\(treeID.uuidString)"
    }

    private static func rememberedWorkTypeFilter(for treeID: UUID) -> TreeWorkTypeFilter {
        guard let raw = UserDefaults.standard.string(forKey: workTypeFilterKey(for: treeID)) else {
            return .all
        }
        if raw == "all" { return .all }
        guard let id = UUID(uuidString: raw) else { return .all }
        return .type(id)
    }

    private static func rememberWorkTypeFilter(_ filter: TreeWorkTypeFilter, for treeID: UUID) {
        switch filter {
        case .all:
            UserDefaults.standard.set("all", forKey: workTypeFilterKey(for: treeID))
        case .type(let id):
            UserDefaults.standard.set(id.uuidString, forKey: workTypeFilterKey(for: treeID))
        }
    }

    private func loadWorkTypeFilterIfNeeded(for tree: Tree) {
        guard !didLoadWorkFilter else { return }
        let remembered = Self.rememberedWorkTypeFilter(for: tree.id)
        let typeIDs = Set(workTypeIDs(in: library.work(for: tree.id)))
        if case .type(let id) = remembered, !typeIDs.contains(id) {
            workTypeFilter = .all
        } else {
            workTypeFilter = remembered
        }
        didLoadWorkFilter = true
    }

    private func presentPhotoViewer(_ tree: Tree, imageID: UUID?) {
        let pages = tree.imageIDs.compactMap { id -> MobilePhotoPage? in
            guard let data = library.jpegData(for: id), !data.isEmpty else { return nil }
            return MobilePhotoPage(id: id, data: data)
        }
        guard !pages.isEmpty else { return }
        let index = pages.firstIndex { $0.id == imageID } ?? 0
        photoViewer = PhotoViewerRequest(pages: pages, index: index)
    }

    private func currentInventoryPot(for tree: Tree) -> Pot? {
        if let potID = tree.currentPotID, let pot = library.pot(id: potID) {
            return pot
        }
        return library.pot(linkedToTreeID: tree.id)
    }

    @ViewBuilder
    private func potLine(_ pot: Pot) -> some View {
        NavigationLink(value: MobileRoute.pot(pot.id)) {
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                Text("Pot")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                if pot.listImageID != nil {
                    MobileLibraryImage(imageID: pot.listImageID, side: 64)
                } else {
                    VStack(spacing: FaloSpacing.xSmall) {
                        Image(systemName: "shippingbox.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                        Text(library.displayName(for: pot))
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(width: 72)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .listRowBackground(BonsaiWorldColors.surface)
        .accessibilityLabel("Pot, \(library.displayName(for: pot))")
        .accessibilityHint("Opens this pot")
    }

    @ViewBuilder
    private func identityHero(_ tree: Tree) -> some View {
        let photoCount = tree.imageIDs.count
        let location = library.locationName(for: tree.locationID)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let stage = library.orderedTreeStages.first { $0.id == tree.treeStageID }?.name
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let botanical = tree.botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
        Section {
            HStack(alignment: .top, spacing: FaloSpacing.medium) {
                ZStack(alignment: .bottomTrailing) {
                    Button {
                        presentPhotoViewer(tree, imageID: tree.primaryImageID ?? tree.imageIDs.first)
                    } label: {
                        MobileTreeImage(tree: tree, style: .profile)
                    }
                    .buttonStyle(.plain)
                    .disabled(photoCount == 0)
                    .accessibilityLabel("Photo")
                    .accessibilityHint(photoCount == 0 ? "" : "Shows the photo large. Pinch to zoom")

                    if photoCount > 0 {
                        Text(photoCount == 1 ? "1 photo" : "\(photoCount) photos")
                            .font(FaloTypography.caption.weight(.medium))
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background {
                                Capsule(style: .continuous)
                                    .fill(BonsaiWorldColors.canvas.opacity(0.92))
                            }
                            .padding(FaloSpacing.xSmall)
                            .accessibilityLabel(photoCount == 1 ? "1 photo" : "\(photoCount) photos")
                    }
                }

                VStack(alignment: .leading, spacing: FaloSpacing.small) {
                    Text(FaloDisplayValue.text(tree.bonsaiName, empty: "Untitled Tree"))
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    if !botanical.isEmpty {
                        Text(botanical)
                            .font(FaloTypography.body)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    MobileChipFlow(spacing: FaloSpacing.xSmall) {
                        profileStatusChip(
                            title: tree.healthStatus.title,
                            systemImage: tree.healthStatus.systemImage,
                            isEmphasized: tree.healthStatus == .needsAttention
                                || tree.healthStatus == .recovering
                        )
                        if !location.isEmpty {
                            profileStatusChip(title: location, systemImage: "mappin.and.ellipse")
                        }
                        if !stage.isEmpty {
                            profileStatusChip(title: stage, systemImage: "leaf")
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, FaloSpacing.small)
            .listRowBackground(BonsaiWorldColors.surface)
        }
    }

    private func identityDetailsSection(_ tree: Tree) -> some View {
        let trip = yamadoriTripTitle(for: tree)
        return Section {
            identityCard(tree, trip: trip)
        }
    }

    private func identityCard(_ tree: Tree, trip: String) -> some View {
        let speciesName: String = {
            guard let speciesID = tree.speciesID, let species = botanical.species(id: speciesID) else { return "" }
            return species.epithet.isEmpty ? species.name : species.epithet
        }()
        let rows: [(String, String)] = {
            var items = [
                ("Nickname", tree.nickname),
                ("Genus", tree.genusID.flatMap { botanical.genus(id: $0)?.name } ?? ""),
                ("Species", speciesName),
                ("Cultivar", tree.cultivarID.flatMap { botanical.cultivar(id: $0)?.name } ?? ""),
                ("Propagation", tree.propagation?.title ?? ""),
                ("Origin", originTitle(for: tree)),
            ]
            if !trip.isEmpty {
                items.append(("Trip", trip))
            }
            items.append(("Country of Origin", tree.countryOfOrigin))
            return items
        }()
        return VStack(alignment: .leading, spacing: FaloSpacing.small) {
            ForEach(rows, id: \.0) { row in
                HStack(alignment: .firstTextBaseline, spacing: FaloSpacing.small) {
                    Text(row.0)
                        .font(FaloTypography.body)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(FaloDisplayValue.text(row.1))
                        .font(FaloTypography.body.weight(.semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
        }
        .padding(FaloSpacing.small)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                .fill(BonsaiWorldColors.raisedSurface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Identity")
    }

    private func profileStatusChip(title: String, systemImage: String, isEmphasized: Bool = false) -> some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(isEmphasized ? BonsaiWorldColors.statusAttention : BonsaiWorldColors.accent)
            Text(title)
                .font(FaloTypography.caption.weight(.medium))
                .foregroundStyle(isEmphasized ? BonsaiWorldColors.textPrimary : BonsaiWorldColors.textSecondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background {
            Capsule(style: .continuous)
                .fill(
                    isEmphasized
                        ? BonsaiWorldColors.statusAttention.opacity(0.18)
                        : BonsaiWorldColors.accentSubtle
                )
        }
        .accessibilityElement(children: .combine)
    }

    private func originTitle(for tree: Tree) -> String {
        if let methodID = tree.acquisitionMethodID,
           let name = library.orderedAcquisitionMethods.first(where: { $0.id == methodID })?.name,
           !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return name
        }
        return tree.acquisitionSourceName
    }

    private func yamadoriTripTitle(for tree: Tree) -> String {
        guard let findID = tree.sourceYamadoriID,
              let find = library.yamadoriFind(id: findID),
              let trip = library.yamadoriTrip(id: find.yamadoriID)
        else { return "" }
        let name = trip.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty { return name }
        let place = trip.locationDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        return place.isEmpty ? "Yamadori" : place
    }

    private func loadBotanicalCatalogIfNeeded() {
        guard !didLoadBotanical else { return }
        didLoadBotanical = true
        if let loaded = library.loadBotanicalCatalogFromStore() {
            botanical.replaceCatalog(loaded)
        }
    }

    private func glanceSection(_ tree: Tree, proxy: ScrollViewProxy) -> some View {
        let style = library.orderedStyles.first { $0.id == tree.styleID }?.name ?? ""
        let botanical = tree.botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
        let stage = library.orderedTreeStages.first { $0.id == tree.treeStageID }?.name ?? ""
        let light = library.orderedLightConditions.first { $0.id == tree.lightConditionID }?.name ?? ""
        let design = glanceLine(style.isEmpty ? [stage] : [style, botanical])
        let care = glanceLine([light, nextStep(for: tree)?.title ?? "Nothing planned"])
        let photoCount = tree.imageIDs.count
        let photos = photoCount == 1 ? "1 photo" : "\(photoCount) photos"
        let workCount = library.work(for: tree.id).count
        let work = workCount == 1 ? "1 work" : "\(workCount) work"
        return Section {
            HStack(alignment: .top, spacing: FaloSpacing.small) {
                glanceCard(title: "Design", detail: design, systemImage: "leaf", jump: .design, proxy: proxy)
                glanceCard(title: "Care", detail: care, systemImage: "drop", jump: .care, proxy: proxy)
                glanceCard(title: "Story", detail: "\(photos) · \(work)", systemImage: "photo", jump: .story, proxy: proxy)
            }
            .listRowBackground(BonsaiWorldColors.surface)
        } header: {
            profileSectionHeader("Your tree, at a glance")
        }
    }

    private func glanceCard(
        title: String,
        detail: String,
        systemImage: String,
        jump: ProfileJump,
        proxy: ScrollViewProxy
    ) -> some View {
        Button {
            withAnimation {
                proxy.scrollTo(jump, anchor: .top)
            }
        } label: {
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                Image(systemName: systemImage)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.accent)
                Text(title)
                    .font(FaloTypography.caption.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                Text(detail)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(FaloSpacing.small)
            .background(BonsaiWorldColors.accentSubtle, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityHint("Scrolls to \(title)")
    }

    private func glanceLine(_ parts: [String]) -> String {
        let cleaned = parts
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return cleaned.isEmpty ? FaloDisplayValue.empty : cleaned.joined(separator: " · ")
    }

    private func nextBestStepSection(_ tree: Tree, proxy: ScrollViewProxy) -> some View {
        let step = nextStep(for: tree)
        return Section {
            HStack(alignment: .center, spacing: FaloSpacing.small) {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text(step?.title ?? "Nothing planned")
                        .font(FaloTypography.body.weight(.semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    if let detail = step?.detail {
                        Text(detail)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if step != nil {
                    Button {
                        withAnimation {
                            proxy.scrollTo(ProfileJump.nextWork, anchor: .top)
                        }
                    } label: {
                        accentCapsule("Open plan")
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Scrolls to Next Work")
                }
            }
            .listRowBackground(BonsaiWorldColors.surface)
        } header: {
            profileSectionHeader("Next best step")
        }
    }

    private func nextStep(for tree: Tree) -> (title: String, detail: String)? {
        if let item = library.pendingTasks(forTree: tree.id).min(by: { $0.dueDate < $1.dueDate }) {
            let name = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
            let title = name.isEmpty ? CanonicalWorkTypeID.name(for: item.workTypeID) : name
            let due = item.dueDate.formatted(date: .abbreviated, time: .omitted)
            return (title, "Due \(due)")
        }
        if let task = library.pendingRepotTasks(forTree: tree.id).min(by: { $0.dueDate < $1.dueDate }) {
            let due = task.dueDate.formatted(date: .abbreviated, time: .omitted)
            return (task.title, "Due \(due)")
        }
        if let schedule = library.activeSchedules(forTree: tree.id).first {
            let title = schedule.title.trimmingCharacters(in: .whitespacesAndNewlines)
            let name = title.isEmpty ? CanonicalWorkTypeID.name(for: schedule.workTypeID) : title
            return (name, schedule.recurrence.summary)
        }
        return nil
    }

    private func dimensionsSection(_ tree: Tree) -> some View {
        Section {
            HStack(alignment: .top, spacing: FaloSpacing.small) {
                dimensionColumn(
                    title: "Height",
                    systemImage: "arrow.up.and.down",
                    value: measurementLabel(tree.heightMillimetres)
                )
                dimensionColumn(
                    title: "Trunk",
                    systemImage: "circle.circle",
                    value: measurementLabel(tree.trunkDiameterMillimetres)
                )
                dimensionColumn(
                    title: "Canopy",
                    systemImage: "cloud",
                    value: measurementLabel(tree.crownWidthMillimetres)
                )
            }
            .listRowBackground(BonsaiWorldColors.surface)
            if let nebari = tree.nebariWidthMillimetres {
                profileRow(label: "Nebari Width", value: centimetresLabel(fromMillimetres: nebari))
            }
        } header: {
            profileSectionHeader("Tree dimensions")
        }
    }

    private func measurementLabel(_ millimetres: Int?) -> String {
        guard let millimetres else { return FaloDisplayValue.empty }
        return centimetresLabel(fromMillimetres: millimetres)
    }

    private func dimensionColumn(title: String, systemImage: String, value: String) -> some View {
        VStack(spacing: FaloSpacing.xSmall) {
            Image(systemName: systemImage)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(BonsaiWorldColors.accent)
            Text(title)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            Text(value)
                .font(FaloTypography.body.weight(.semibold))
                .foregroundStyle(BonsaiWorldColors.textPrimary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private func shapingSection(_ tree: Tree) -> some View {
        let inProgress = shapingInProgressSummary(for: tree)
        return Section {
            NavigationLink {
                TreeShapingView(treeID: tree.id)
            } label: {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text("Open Shaping")
                        .font(FaloTypography.body.weight(.semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Text(inProgress.isEmpty ? "Areas and status" : inProgress)
                        .font(FaloTypography.caption)
                        .foregroundStyle(
                            inProgress.isEmpty
                                ? BonsaiWorldColors.textSecondary
                                : BonsaiWorldColors.statusAttention
                        )
                }
            }
            .listRowBackground(BonsaiWorldColors.surface)
            .accessibilityHint("Open Shaping")
        } header: {
            profileSectionHeader("Shaping")
        }
    }

    private func carePlanSection() -> some View {
        Section {
            VStack(alignment: .leading, spacing: FaloSpacing.small) {
                Text("Care plan")
                    .font(FaloTypography.body.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                Text("Review seasonal tasks and notes")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                Button {
                    appendMobileRoute(.care)
                } label: {
                    accentCapsule("Open care")
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens Care")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .listRowBackground(BonsaiWorldColors.surface)
        }
    }

    private func checkTodaySection(_ tree: Tree) -> some View {
        Section {
            HStack(alignment: .top, spacing: FaloSpacing.small) {
                checkTodayButton(
                    title: "Moisture",
                    systemImage: "drop",
                    done: workLoggedToday(tree, names: ["Watering"]),
                    route: .carePage(.watering),
                    hint: "Opens Watering"
                )
                checkTodayButton(
                    title: "Foliage",
                    systemImage: "leaf",
                    done: workLoggedToday(tree, names: ["Pest Inspection", "Disease Inspection"]),
                    route: .carePage(.health),
                    hint: "Opens Health"
                )
                checkTodayButton(
                    title: "Frost",
                    systemImage: "snowflake",
                    done: workLoggedToday(
                        tree,
                        names: ["Frost Protection", "Winter Preparation", "Move to Winter Storage"]
                    ),
                    route: .carePage(.winter),
                    hint: "Opens Winter Care"
                )
            }
            .listRowBackground(BonsaiWorldColors.surface)
        } header: {
            profileSectionHeader("Check today")
        }
    }

    private func checkTodayButton(
        title: String,
        systemImage: String,
        done: Bool,
        route: MobileRoute,
        hint: String
    ) -> some View {
        Button {
            appendMobileRoute(route)
        } label: {
            VStack(spacing: FaloSpacing.small) {
                Image(systemName: systemImage)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.accent)
                Text(title)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(done ? BonsaiWorldColors.accent : BonsaiWorldColors.textTertiary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(done ? "Logged today" : "Not logged today")
        .accessibilityHint(hint)
    }

    private func workLoggedToday(_ tree: Tree, names: [String]) -> Bool {
        let ids = Set(CanonicalWorkTypeID.catalog.filter { names.contains($0.name) }.map(\.id))
        guard !ids.isEmpty else { return false }
        return library.work(for: tree.id).contains { record in
            ids.contains(record.workTypeID) && Calendar.current.isDateInToday(record.performedAt)
        }
    }

    private func accentCapsule(_ title: String) -> some View {
        Text(title)
            .font(FaloTypography.caption.weight(.semibold))
            .foregroundStyle(Color.white)
            .padding(.horizontal, FaloSpacing.medium)
            .padding(.vertical, FaloSpacing.small)
            .background(BonsaiWorldColors.accent, in: Capsule())
    }

    @ViewBuilder
    private func currentStateSection(_ tree: Tree) -> some View {
        Section {
            profileRow(
                label: "Stage",
                value: library.orderedTreeStages.first { $0.id == tree.treeStageID }?.name ?? "",
                systemImage: "leaf"
            )
            profileRow(
                label: "Light",
                value: library.orderedLightConditions.first { $0.id == tree.lightConditionID }?.name ?? "",
                systemImage: "sun.max"
            )
            if let mixID = tree.soilMixID, let mixName = library.soilMix(id: mixID)?.name, !mixName.isEmpty {
                NavigationLink(value: MobileRoute.soilMix(mixID)) {
                    profileLinkLabel(label: "Soil", value: mixName, systemImage: "square.3.layers.3d.down.right")
                }
                .listRowBackground(BonsaiWorldColors.surface)
            }
            if let pot = library.pot(linkedToTreeID: tree.id) {
                NavigationLink(value: MobileRoute.pot(pot.id)) {
                    profileLinkLabel(label: "Pot", value: library.displayName(for: pot), systemImage: "shippingbox")
                }
                .listRowBackground(BonsaiWorldColors.surface)
                Button("Change Inventory Pot") {
                    isAssignPotPresented = true
                }
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.accent)
                .listRowBackground(BonsaiWorldColors.surface)
                Button("Remove Inventory Pot", role: .destructive) {
                    confirmRemovePot = true
                }
                .font(FaloTypography.body)
                .listRowBackground(BonsaiWorldColors.surface)
            } else {
                profileRow(label: "Pot", value: potDescription(for: tree), systemImage: "shippingbox")
                Button("Assign Inventory Pot") {
                    isAssignPotPresented = true
                }
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.accent)
                .listRowBackground(BonsaiWorldColors.surface)
            }
            profileRow(
                label: "Style",
                value: library.orderedStyles.first { $0.id == tree.styleID }?.name ?? "",
                systemImage: "paintbrush.pointed"
            )
            profileRow(
                label: "Last repotted",
                value: tree.lastRepottedDate?.formatted(date: .abbreviated, time: .omitted) ?? FaloDisplayValue.empty,
                systemImage: "calendar"
            )
        } header: {
            profileSectionHeader("Current State")
        }
    }

    @ViewBuilder
    private func healthCareSection(_ tree: Tree) -> some View {
        let cause = tree.healthCause.trimmingCharacters(in: .whitespacesAndNewlines)
        Section {
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                HStack(spacing: FaloSpacing.small) {
                    Image(systemName: tree.healthStatus.systemImage)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(
                            tree.healthStatus == .needsAttention || tree.healthStatus == .recovering
                                ? BonsaiWorldColors.statusAttention
                                : BonsaiWorldColors.accent
                        )
                    Text(tree.healthStatus.title)
                        .font(FaloTypography.body.weight(.semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }
                if !cause.isEmpty {
                    Text(cause)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
            }
            .listRowBackground(BonsaiWorldColors.surface)
            profileRow(label: "Placement strategy", value: tree.placementStrategy.title, systemImage: "mappin.and.ellipse")
            if tree.placementStrategy.offersWinterPlace {
                profileRow(label: "Season", value: tree.seasonPlacement.title, systemImage: "calendar")
            }
            if let watered = relativeDayLabel(lastWorkDate(for: tree, requiresFertilizer: false, watering: true)) {
                profileRow(label: "Last Watered", value: watered, systemImage: "drop")
            }
            if let fed = relativeDayLabel(lastWorkDate(for: tree, requiresFertilizer: true, watering: false)) {
                profileRow(label: "Last Fertilized", value: fed, systemImage: "leaf")
            }
        } header: {
            profileSectionHeader("Health & Care")
        }
    }

    @ViewBuilder
    private func fertilizationSection(_ tree: Tree) -> some View {
        let next = library.pendingTasks(forTree: tree.id)
            .filter { isFertilizer($0.workTypeID) }
            .min { $0.dueDate < $1.dueDate }
        Section {
            if let next {
                profileRow(label: "When", value: next.dueDate.formatted(date: .abbreviated, time: .omitted))
            } else {
                Text("Nothing planned")
                    .font(FaloTypography.body)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .listRowBackground(BonsaiWorldColors.surface)
            }
        } header: {
            profileSectionHeader("Fertilization")
        }
    }

    @ViewBuilder
    private func collectionsSection(_ tree: Tree) -> some View {
        let memberships = library.collections
            .filter { $0.isManual && $0.treeIDs.contains(tree.id) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        Section {
            if memberships.isEmpty {
                profileRow(label: "Memberships", value: "None")
            } else if memberships.count == 1 {
                NavigationLink(value: MobileRoute.collection(memberships[0].id)) {
                    profileLinkLabel(label: "Collection", value: memberships[0].name)
                }
                .listRowBackground(BonsaiWorldColors.surface)
            } else {
                profileRow(label: "Collections", value: "\(memberships.count)")
                ForEach(memberships) { collection in
                    NavigationLink(value: MobileRoute.collection(collection.id)) {
                        Text(collection.name)
                            .font(FaloTypography.body)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                    }
                    .listRowBackground(BonsaiWorldColors.surface)
                }
            }
        } header: {
            profileSectionHeader("Collections")
        }
    }

    @ViewBuilder
    private func additionalInformationSection(_ tree: Tree) -> some View {
        let acquired = tree.acquisitionDate?.formatted(date: .abbreviated, time: .omitted) ?? ""
        let sourceName = tree.acquisitionSourceName.trimmingCharacters(in: .whitespacesAndNewlines)
        let method = library.orderedAcquisitionMethods.first { $0.id == tree.acquisitionMethodID }?.name ?? ""
        let source = sourceName.isEmpty ? method : sourceName
        Section {
            profileRow(label: "Acquired", value: acquired)
            profileRow(label: "Source", value: source)
            if let price = tree.purchasePrice {
                profileRow(label: "Value", value: "\(price) \(MobileRegionalPreferences.shared.currency.code)")
            }
        } header: {
            profileSectionHeader("Additional Information")
        }
    }

    @ViewBuilder
    private func timelineSection(_ tree: Tree) -> some View {
        let records = library.work(for: tree.id)
        Section {
            if records.isEmpty {
                Text("None yet")
                    .font(FaloTypography.body)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .listRowBackground(BonsaiWorldColors.surface)
            } else {
                ForEach(records.prefix(12)) { record in
                    VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                        Text(record.performedAt.formatted(date: .abbreviated, time: .omitted))
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                        Text(CanonicalWorkTypeID.name(for: record.workTypeID))
                            .font(FaloTypography.body)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                    }
                    .listRowBackground(BonsaiWorldColors.surface)
                }
            }
        } header: {
            profileSectionHeader("Timeline")
        }
    }

    @ViewBuilder
    private func journalSection(_ tree: Tree) -> some View {
        let entries = library.journalHistory(for: tree.id)
        Section {
            if entries.isEmpty {
                Text("No journal notes yet.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .listRowBackground(BonsaiWorldColors.surface)
            } else {
                ForEach(entries) { entry in
                    VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                        HStack(alignment: .firstTextBaseline, spacing: FaloSpacing.small) {
                            Text(entry.recordedAt.formatted(date: .abbreviated, time: .omitted))
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                            if entry.isBeforeOwnership {
                                Text("Before ownership")
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                            }
                            Spacer(minLength: FaloSpacing.small)
                            Button("Edit") {
                                journalEntryPendingEdit = entry
                            }
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.accent)
                            Button("Delete", role: .destructive) {
                                journalEntryPendingDelete = entry
                            }
                            .font(FaloTypography.caption)
                        }
                        Text(entry.text)
                            .font(FaloTypography.body)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .listRowBackground(BonsaiWorldColors.surface)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button("Delete", role: .destructive) {
                            journalEntryPendingDelete = entry
                        }
                        Button("Edit") {
                            journalEntryPendingEdit = entry
                        }
                        .tint(BonsaiWorldColors.accent)
                    }
                    .contextMenu {
                        Button("Edit") {
                            journalEntryPendingEdit = entry
                        }
                        Button("Delete", role: .destructive) {
                            journalEntryPendingDelete = entry
                        }
                    }
                }
            }

            Button("Add Journal") {
                isShowingAddJournal = true
            }
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.accent)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
            .listRowBackground(BonsaiWorldColors.surface)
            .accessibilityLabel("Add Journal")
            .accessibilityHint("Add a journal note for this tree")
        } header: {
            profileSectionHeader("Journal")
        }
    }

    private func isFertilizer(_ workTypeID: UUID) -> Bool {
        if library.orderedWorkTypes.first(where: { $0.id == workTypeID })?.behaviour.requiresFertilizer == true {
            return true
        }
        return CanonicalWorkTypeID.name(for: workTypeID).localizedCaseInsensitiveContains("fertil")
    }

    private func potDescription(for tree: Tree) -> String {
        let type = library.orderedPotTypes.first { $0.id == tree.potTypeID }?.name ?? ""
        let color = tree.potColor.trimmingCharacters(in: .whitespacesAndNewlines)
        return [type, color].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func lastWorkDate(for tree: Tree, requiresFertilizer: Bool, watering: Bool) -> Date? {
        library.work(for: tree.id)
            .filter { record in
                guard let type = library.orderedWorkTypes.first(where: { $0.id == record.workTypeID }) else {
                    return false
                }
                if requiresFertilizer { return type.behaviour.requiresFertilizer }
                if watering { return type.behaviour.expiresIfMissed || record.workTypeID == CanonicalWorkTypeID.watering }
                return false
            }
            .map(\.performedAt)
            .max()
    }

    private func relativeDayLabel(_ date: Date?) -> String? {
        guard let date else { return nil }
        if Calendar.current.isDateInToday(date) { return "Today" }
        if Calendar.current.isDateInYesterday(date) { return "Yesterday" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: .now)
    }

    private func profileLinkLabel(label: String, value: String, systemImage: String? = nil) -> some View {
        HStack(spacing: FaloSpacing.small) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.accent)
                    .frame(width: 24)
            }
            Text(label)
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            Spacer(minLength: FaloSpacing.small)
            Text(value)
                .font(FaloTypography.body.weight(.semibold))
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .multilineTextAlignment(.trailing)
        }
    }

    @ViewBuilder
    private func photosSection(_ tree: Tree) -> some View {
        Section {
            if tree.imageIDs.isEmpty {
                Text("No photos yet.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .listRowBackground(BonsaiWorldColors.surface)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: FaloSpacing.small) {
                        ForEach(tree.imageIDs, id: \.self) { imageID in
                            Button {
                                presentPhotoViewer(tree, imageID: imageID)
                            } label: {
                                ZStack(alignment: .bottomLeading) {
                                    MobileTreeImage(tree: tree, imageID: imageID, style: .thumbnail)
                                    if tree.primaryImageID == imageID {
                                        Text("Primary")
                                            .font(FaloTypography.caption)
                                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                                            .padding(.horizontal, FaloSpacing.xSmall)
                                            .padding(.vertical, 2)
                                            .background(BonsaiWorldColors.surface.opacity(0.92))
                                            .clipShape(RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous))
                                            .padding(FaloSpacing.xSmall)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button("Set as Primary") {
                                    library.setPrimaryImage(treeID: tree.id, imageID: imageID)
                                }
                                Button("Remove Photo", role: .destructive) {
                                    photoPendingRemoval = imageID
                                    confirmRemovePhoto = true
                                }
                            }
                            .accessibilityLabel(tree.primaryImageID == imageID ? "Primary photo" : "Photo")
                            .accessibilityHint("Shows the photo large. Pinch to zoom. Long press for more options")
                        }
                    }
                    .padding(.vertical, FaloSpacing.xSmall)
                }
                .listRowBackground(BonsaiWorldColors.surface)
            }

            Button("Add Photo") {
                isShowingAddPhotoOptions = true
            }
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.accent)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
            .listRowBackground(BonsaiWorldColors.surface)
            .accessibilityLabel("Add Photo")
            .accessibilityHint("Take a photo or choose from Photos")

            if !tree.imageIDs.isEmpty {
                Button {
                    presentPhotoViewer(tree, imageID: tree.primaryImageID ?? tree.imageIDs.first)
                } label: {
                    accentCapsule("Open gallery")
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .listRowBackground(BonsaiWorldColors.surface)
                .accessibilityLabel("Open gallery")
                .accessibilityHint("Shows the photos large")

                Text("Long press a photo to remove it.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
                    .listRowBackground(BonsaiWorldColors.surface)
            }
        } header: {
            profileSectionHeader("Tree story")
        }
    }

    @ViewBuilder
    private func nextWorkSection(_ tree: Tree) -> some View {
        let dueItems = library.pendingTasks(forTree: tree.id)
        let schedules = library.activeSchedules(forTree: tree.id)
        let dueTaskIDs = Set(dueItems.compactMap(\.careTaskID))
        let repotTasks = library.pendingRepotTasks(forTree: tree.id).filter { !dueTaskIDs.contains($0.id) }
        let isEmpty = dueItems.isEmpty && schedules.isEmpty && repotTasks.isEmpty
        Section {
            if isEmpty {
                Text("Nothing planned")
                    .font(FaloTypography.body)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .listRowBackground(BonsaiWorldColors.surface)
            } else {
                ForEach(dueItems) { item in
                    dueNowRow(item)
                }
                scheduleRows(schedules: schedules, repotTasks: repotTasks, tree: tree)
            }
        } header: {
            profileSectionHeader("Next Work")
        } footer: {
            if !dueItems.isEmpty {
                Text("Swipe left to complete. Swipe right to Postpone.")
                    .font(FaloTypography.caption)
            }
        }
    }

    @ViewBuilder
    private func scheduleRows(
        schedules: [CareSchedule],
        repotTasks: [CareTask],
        tree: Tree
    ) -> some View {
        ForEach(schedules) { schedule in
                    VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                        Text(schedule.title.isEmpty
                             ? CanonicalWorkTypeID.name(for: schedule.workTypeID)
                             : schedule.title)
                            .font(FaloTypography.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                        Text("\(CanonicalWorkTypeID.name(for: schedule.workTypeID)) · \(schedule.recurrence.summary)")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                        if !schedule.notes.isEmpty {
                            Text(schedule.notes)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textTertiary)
                        }
                        if isRepotting(schedule.workTypeID) {
                            plannedPotControl(
                                pot: library.plannedPot(forScheduleID: schedule.id, treeID: tree.id),
                                taskID: nil,
                                scheduleID: schedule.id
                            )
                        }
                    }
                    .padding(.vertical, FaloSpacing.xSmall)
                    .listRowBackground(BonsaiWorldColors.surface)
                }
                ForEach(repotTasks) { task in
                    VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                        Text(task.title)
                            .font(FaloTypography.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                        Text("Due \(task.dueDate.formatted(date: .abbreviated, time: .omitted))")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                        plannedPotControl(
                            pot: library.plannedPot(forTaskID: task.id),
                            taskID: task.id,
                            scheduleID: nil
                        )
                    }
                    .padding(.vertical, FaloSpacing.xSmall)
                    .listRowBackground(BonsaiWorldColors.surface)
                }
    }

    private func dueNowRow(_ item: DemoLibrary.MobileTaskItem) -> some View {
        let typeName = CanonicalWorkTypeID.name(for: item.workTypeID)
        let title = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let dueDay = Calendar.current.startOfDay(for: item.dueDate)
        let today = Calendar.current.startOfDay(for: .now)
        let dueLabel = dueDay < today ? "Overdue" : "Today"
        return VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text(title.isEmpty ? typeName : title)
                .font(FaloTypography.body)
                .fontWeight(.semibold)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            Text("\(typeName) · \(dueLabel)")
                .font(FaloTypography.caption)
                .foregroundStyle(
                    dueLabel == "Overdue"
                        ? BonsaiWorldColors.statusAttention
                        : BonsaiWorldColors.textTertiary
                )
            if isRepotting(item.workTypeID) {
                plannedPotControl(
                    pot: library.plannedPot(for: item),
                    taskID: item.careTaskID,
                    scheduleID: item.scheduleID
                )
            }
        }
        .padding(.vertical, FaloSpacing.xSmall)
        .frame(maxWidth: .infinity, alignment: .leading)
        .listRowBackground(BonsaiWorldColors.surface)
        .accessibilityHint("Swipe left to complete, swipe right to postpone")
        .swipeActions(edge: .leading, allowsFullSwipe: false) {
            Button("Postpone…") {
                postponeItem = item
            }
            .tint(BonsaiWorldColors.statusAttention)
            .accessibilityLabel("Postpone")
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button("Complete") {
                completeDueItem(item)
            }
            .tint(BonsaiWorldColors.accent)
            .accessibilityLabel("Complete \(title.isEmpty ? typeName : title)")
        }
    }

    private func isRepotting(_ workTypeID: UUID) -> Bool {
        if workTypeID == CanonicalWorkTypeID.repotting { return true }
        return CanonicalWorkTypeID.name(for: workTypeID).localizedCaseInsensitiveContains("repot")
    }

    @ViewBuilder
    private func plannedPotControl(pot: Pot?, taskID: UUID?, scheduleID: UUID?) -> some View {
        HStack(spacing: FaloSpacing.small) {
            if let pot {
                Text(library.displayName(for: pot))
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .lineLimit(1)
                Button("Change Pot") {
                    plannedPotPicker = PlannedPotPicker(
                        id: taskID?.uuidString ?? scheduleID?.uuidString ?? "pot",
                        taskID: taskID,
                        scheduleID: scheduleID
                    )
                }
                .font(FaloTypography.caption)
                Button("Remove Pot", role: .destructive) {
                    if let taskID {
                        _ = library.setPlannedPot(nil, taskID: taskID)
                    } else if let scheduleID {
                        _ = library.setPlannedPot(nil, scheduleID: scheduleID, treeID: treeID)
                    }
                }
                .font(FaloTypography.caption)
            } else {
                Button("Assign Pot") {
                    plannedPotPicker = PlannedPotPicker(
                        id: taskID?.uuidString ?? scheduleID?.uuidString ?? "pot",
                        taskID: taskID,
                        scheduleID: scheduleID
                    )
                }
                .font(FaloTypography.caption)
            }
        }
    }

    private func completeDueItem(_ item: DemoLibrary.MobileTaskItem) {
        if item.isInstant {
            _ = library.completeOccurrenceInstantly(item)
        } else {
            workSheet = DueWorkSheetRequest(
                id: item.id,
                workTypeID: item.workTypeID,
                completingTaskID: item.careTaskID,
                completingScheduleID: item.scheduleID
            )
        }
    }

    @ViewBuilder
    private func workSection(_ tree: Tree) -> some View {
        let records = library.work(for: tree.id)
        let typeIDs = workTypeIDs(in: records)
        let filtered = filteredWork(records)
        Section("Work") {
            if !typeIDs.isEmpty {
                Picker("Type", selection: $workTypeFilter) {
                    Text("All").tag(TreeWorkTypeFilter.all)
                    ForEach(typeIDs, id: \.self) { typeID in
                        Text(CanonicalWorkTypeID.name(for: typeID))
                            .tag(TreeWorkTypeFilter.type(typeID))
                    }
                }
                .accessibilityLabel("Work type filter")
            }

            if records.isEmpty {
                Text("No work recorded yet.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .listRowBackground(BonsaiWorldColors.surface)
            } else if filtered.isEmpty {
                Text("No work matches this type.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .listRowBackground(BonsaiWorldColors.surface)
            } else {
                ForEach(filtered) { record in
                    workRow(record)
                }
            }

            Button("Add Work") {
                isShowingAddWork = true
            }
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.accent)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
            .listRowBackground(BonsaiWorldColors.surface)
            .accessibilityLabel("Add Work")
            .accessibilityHint("Log work for this tree")
        }
    }

    private func workTypeIDs(in records: [WorkRecord]) -> [UUID] {
        let present = Set(records.map(\.workTypeID))
        return CanonicalWorkTypeID.catalog
            .map(\.id)
            .filter(present.contains)
    }

    private func filteredWork(_ records: [WorkRecord]) -> [WorkRecord] {
        switch workTypeFilter {
        case .all:
            return records
        case .type(let id):
            return records.filter { $0.workTypeID == id }
        }
    }

    @ViewBuilder
    private func workRow(_ record: WorkRecord) -> some View {
        let typeName = CanonicalWorkTypeID.name(for: record.workTypeID)
        let notes = record.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let mixID = record.soilMixID
        let mixName = mixID.flatMap { library.soilMix(id: $0)?.name }
            .flatMap { name -> String? in
                let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                return trimmed.isEmpty ? nil : trimmed
            }
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text(typeName)
                .font(FaloTypography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            Text(record.performedAt, style: .date)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            if let mixID, let mixName {
                NavigationLink(value: MobileRoute.soilMix(mixID)) {
                    Text(mixName)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
                .accessibilityHint("Open soil mix")
            }
            if !notes.isEmpty {
                Text(notes)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        }
        .listRowBackground(BonsaiWorldColors.surface)
    }

    private func profileSectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 22, weight: .semibold))
            .foregroundStyle(BonsaiWorldColors.textPrimary)
            .textCase(nil)
    }

    @ViewBuilder
    private func profileRow(label: String, value: String, systemImage: String? = nil) -> some View {
        if !value.isEmpty {
            HStack(spacing: FaloSpacing.small) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.accent)
                        .frame(width: 24)
                }
                Text(label)
                    .font(FaloTypography.body)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                Spacer(minLength: FaloSpacing.small)
                Text(value)
                    .font(FaloTypography.body.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .multilineTextAlignment(.trailing)
            }
            .listRowBackground(BonsaiWorldColors.surface)
        }
    }

    private func importPickedItem(_ item: PhotosPickerItem) async {
        photoPickerItem = nil
        guard let jpeg = await MobilePhotoImport.jpeg(from: item) else { return }
        _ = library.addPhoto(
            to: treeID,
            jpegData: jpeg.data,
            width: jpeg.width,
            height: jpeg.height,
            fileName: jpeg.fileName
        )
    }

    private func importCameraImage(_ image: UIImage) {
        guard let jpeg = MobilePhotoImport.jpeg(from: image, fileName: "camera.jpg") else { return }
        _ = library.addPhoto(
            to: treeID,
            jpegData: jpeg.data,
            width: jpeg.width,
            height: jpeg.height,
            fileName: jpeg.fileName
        )
    }

    private func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func centimetresLabel(fromMillimetres mm: Int) -> String {
        let cm = Decimal(mm) / 10
        return "\(cm) cm"
    }

    private func shapingInProgressSummary(for tree: Tree) -> String {
        guard let areas = tree.shaping?.areas else { return "" }
        let titles = ShapingAreaID.allCases.compactMap { area -> String? in
            guard let record = areas[area.rawValue], record.status == .inProgress else { return nil }
            return area.title
        }
        guard !titles.isEmpty else { return "" }
        if titles.count == 1 { return "In Progress · \(titles[0])" }
        return "In Progress · \(titles.count) areas"
    }
}

/// Wraps status chips the way the Mac hero does when the column is narrow.
private struct MobileChipFlow: Layout {
    var spacing: CGFloat = 4

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 0
        guard width > 0 else {
            let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
            let total = sizes.reduce(CGFloat(0)) { $0 + $1.width }
            let gaps = spacing * CGFloat(max(0, sizes.count - 1))
            let height = sizes.map(\.height).max() ?? 0
            return CGSize(width: total + gaps, height: height)
        }
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }
        return CGSize(width: width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }
    }
}

#Preview {
    NavigationStack {
        TreeProfileView(treeID: DemoLibrary.sampleTrees[0].id)
    }
    .environment(DemoLibrary.preview)
}
