//
//  YamadoriDetailView.swift
//  Bonsai World
//
//  Trip detail — site, plan, checklists, and Finds.
//

import MapKit
import SwiftUI

struct YamadoriDetailView: View {
    /// Beside the Yamadori list, the first card lines up with the list top.
    var embeddedBesideList: Bool = false
    private static let autoSaveDebounceMilliseconds: UInt64 = 600
    private static let savedIndicatorMilliseconds: UInt64 = 1200

    @Environment(AppState.self) private var appState
    @Environment(YamadoriService.self) private var yamadoriService
    @Environment(TreeService.self) private var treeService
    @Environment(ImageService.self) private var imageService
    @Environment(ImageImportService.self) private var imageImportService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(\.scenePhase) private var scenePhase

    @State private var draft: YamadoriTripDetailDraft?
    @State private var lastPersistedDraft: YamadoriTripDetailDraft?
    @State private var autoSaveStatus: TreeAutoSaveStatus = .idle
    @State private var autoSaveTask: Task<Void, Never>?
    @State private var savedIndicatorTask: Task<Void, Never>?
    @State private var errorMessage: String?
    @State private var confirmDelete = false
    @State private var noteText = ""
    @State private var planText = ""
    @State private var participants: [String] = []
    @State private var newParticipantName = ""
    @State private var glanceTripID: UUID?
    @State private var glanceSaveTask: Task<Void, Never>?
    @State private var findFilter: YamadoriFindGlanceFilter = .all

    private var trip: Yamadori? {
        guard let id = appState.selectedYamadoriID else { return nil }
        return yamadoriService.getYamadori(id: id)
    }

    private var tripFinds: [YamadoriFind] {
        guard let trip else { return [] }
        return yamadoriService.finds(forYamadoriID: trip.id)
            .sorted {
                $0.yamadoriCode.localizedCaseInsensitiveCompare($1.yamadoriCode) == .orderedAscending
            }
    }

    private var isEditing: Bool { appState.yamadoriDetailInteractionMode.isEditing }

    var body: some View {
        Group {
            if let trip {
                content(for: trip)
            } else {
                ContentUnavailableView(
                    "Select a Yamadori",
                    systemImage: "mountain.2",
                    description: Text("Choose a trip from the list.")
                )
            }
        }
        .onChange(of: appState.selectedYamadoriID) { oldID, _ in
            persistBeforeLeaving(tripID: oldID)
        }
        .onChange(of: draft) { _, newDraft in
            guard isEditing, newDraft != nil else { return }
            scheduleAutoSave()
        }
        .onDisappear {
            flushGlanceSave()
            flushAutoSaveIfNeeded()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .inactive || phase == .background {
                flushAutoSaveIfNeeded()
            }
        }
        .saveWhenLibraryCloses {
            flushGlanceSave()
            flushAutoSaveIfNeeded()
        }
        .onAppear {
            loadGlanceFields()
            consumePendingQuickAction()
        }
        .onChange(of: appState.selectedYamadoriID) { _, _ in
            loadGlanceFields()
        }
        .onChange(of: appState.pendingYamadoriQuickAction) { _, _ in
            consumePendingQuickAction()
        }
        .alert("Could Not Update Yamadori", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
        .confirmationDialog("Delete this Yamadori?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete Trip and Finds", role: .destructive) {
                deleteSelectedTrip()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently deletes the trip and all Finds on it.")
        }
    }

    private func consumePendingQuickAction() {
        guard let request = appState.pendingYamadoriQuickAction,
              appState.selectedYamadoriFindID == nil else { return }
        // Move to My Trees needs a Find / Yamadori Tree — don't swallow it here.
        if request.command == .transferToTree { return }
        handle(request.command)
        appState.clearPendingYamadoriQuickAction()
    }

    @ViewBuilder
    private func content(for trip: Yamadori) -> some View {
        VStack(spacing: 0) {
            if isEditing {
                TreeAutoSaveBanner(status: autoSaveStatus)
            }
            FaloAdaptiveDesktopWorkspace(profile: workspaceProfile) {
                VStack(alignment: .leading, spacing: FaloSpacing.large) {
                    tripHero(trip)
                    FaloEqualHeightRow(spacing: FaloSpacing.small, expandsToProposedWidth: true) {
                        tripNoteCard
                        participantsCard
                        tripPhotosCard(trip)
                    }
                    planNotesCard
                    findsSection
                    wildSiteCard(trip)
                    collectionPlanSection(trip)
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
        }
        .navigationTitle(displayName(for: trip))
    }

    private var workspaceProfile: FaloAdaptiveWorkspaceProfile {
        var profile = FaloAdaptiveWorkspaceProfile.treeDetail
        if embeddedBesideList {
            profile.topInset = 0
            profile.minimumContentWidth = 360
        }
        return profile
    }

    private func tripHero(_ trip: Yamadori) -> some View {
        FaloEqualHeightRow(spacing: FaloSpacing.small, expandsToProposedWidth: true) {
            glanceCard {
                HStack(alignment: .top, spacing: FaloSpacing.medium) {
                    tripHeroPhoto(trip)
                    VStack(alignment: .leading, spacing: FaloSpacing.small) {
                        if isEditing, let binding = draftBinding {
                            DetailEditableTextRow(label: "Display Name", text: binding.displayName)
                            DatePicker(
                                "Trip Date",
                                selection: Binding(
                                    get: { binding.wrappedValue.tripDate ?? .now },
                                    set: { binding.wrappedValue.tripDate = $0 }
                                ),
                                displayedComponents: .date
                            )
                            .labelsHidden()
                            .datePickerStyle(.compact)
                        } else {
                            Text(displayName(for: trip))
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                                .lineLimit(2)
                            Label(tripDateLabel(trip), systemImage: "calendar")
                            if let place = placeLabel(trip) {
                                Label(place, systemImage: "mappin.and.ellipse")
                            }
                        }
                        HStack(spacing: FaloSpacing.small) {
                            countChip(title: "\(collectedFinds.count) Collected", systemImage: "bell")
                            countChip(title: "\(uncollectedFinds.count) Uncollected", systemImage: "leaf")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            YamadoriSiteMapCard(
                title: "Area Map",
                latitude: tripMapLatitudeBinding(for: trip),
                longitude: tripMapLongitudeBinding(for: trip),
                primaryTitle: displayName(for: trip),
                isEditing: isEditing,
                secondaryPins: findMapPins,
                focusedLatitudeDelta: 0.12,
                mapHeight: 148,
                fillsAvailableHeight: true
            )
            .frame(minWidth: 180, idealWidth: 220)
        }
    }

    private func tripHeroPhoto(_ trip: Yamadori) -> some View {
        let shape = RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
        return Group {
            if let imageID = trip.listImageID {
                GalleryThumbnailImage(imageID: imageID, context: .galleryCard)
            } else {
                Image(systemName: "mountain.2")
                    .font(.system(size: 28))
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(BonsaiWorldColors.raisedSurface)
            }
        }
        .frame(width: 168, height: 126)
        .clipShape(shape)
        .overlay { shape.strokeBorder(BonsaiWorldColors.border, lineWidth: 1) }
    }

    private var tripNoteCard: some View {
        DetailCard(title: "Trip note", fillsAvailableHeight: true) {
            growingNote(noteField)
        }
    }

    private var planNotesCard: some View {
        DetailCard(title: "Plan Notes") {
            growingNote(planField)
        }
    }

    /// One line when empty. The box grows downward as the note gets longer.
    private func growingNote(_ text: Binding<String>) -> some View {
        TextField("", text: text, axis: .vertical)
            .textFieldStyle(.plain)
            .font(FaloTypography.body)
            .lineLimit(1...40)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var participantsCard: some View {
        DetailCard(title: "Participants", fillsAvailableHeight: true) {
            Text(participants.count == 1 ? "1 participant" : "\(participants.count) participants")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            if participants.isEmpty {
                Text("No participants")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
            } else {
                ForEach(Array(participants.enumerated()), id: \.offset) { index, name in
                    HStack(spacing: FaloSpacing.small) {
                        Image(systemName: "person")
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                        Text(name)
                            .font(FaloTypography.body)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Button {
                            participants.remove(at: index)
                            commitGlanceFields()
                        } label: {
                            Image(systemName: "minus.circle")
                                .foregroundStyle(BonsaiWorldColors.textTertiary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Remove \(name)")
                    }
                }
            }
            HStack(spacing: FaloSpacing.small) {
                TextField("Name", text: $newParticipantName)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(addParticipant)
                Button("Add", action: addParticipant)
                    .disabled(newParticipantName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }

    private func tripPhotosCard(_ trip: Yamadori) -> some View {
        DetailCard(title: "Trip photos", fillsAvailableHeight: true) {
            HStack {
                Spacer(minLength: 0)
                Button("Add photo") { addTripPhoto(to: trip) }
                    .buttonStyle(.borderless)
            }
            if trip.imageIDs.isEmpty {
                Text("No photos")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: FaloSpacing.small) {
                        ForEach(trip.imageIDs, id: \.self) { imageID in
                            GalleryThumbnailImage(imageID: imageID, context: .galleryCard)
                                .frame(width: 92, height: 68)
                                .clipShape(RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous)
                                        .strokeBorder(
                                            imageID == trip.primaryImageID ? BonsaiWorldColors.accent : BonsaiWorldColors.border,
                                            lineWidth: imageID == trip.primaryImageID ? 2 : 1
                                        )
                                }
                                .contextMenu {
                                    Button("Set as Primary") {
                                        try? yamadoriService.setTripPrimaryPhoto(tripID: trip.id, imageID: imageID)
                                    }
                                    Button("Remove", role: .destructive) {
                                        try? yamadoriService.removeTripPhoto(tripID: trip.id, imageID: imageID)
                                    }
                                }
                        }
                    }
                }
                .frame(height: 68)
            }
        }
    }

    private func countChip(title: String, systemImage: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
            Text(title)
        }
        .font(FaloTypography.caption.weight(.semibold))
        .foregroundStyle(BonsaiWorldColors.accent)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(BonsaiWorldColors.accentSubtle, in: Capsule())
    }

    private func glanceCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            content()
        }
        .padding(FaloSpacing.medium)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                .fill(BonsaiWorldColors.surface)
        }
    }

    private func wildSiteCard(_ trip: Yamadori) -> some View {
        DetailCard(title: "Wild Site") {
            if isEditing, let binding = draftBinding {
                DetailEditableTextRow(label: "Location Description", text: binding.locationDescription)
                DetailEditableTextRow(label: "Country / Region", text: binding.countryRegion)
                DetailEditableTextRow(label: "Latitude", text: latitudeBinding(binding))
                DetailEditableTextRow(label: "Longitude", text: longitudeBinding(binding))
                DetailEditableTextRow(label: "Permission Notes", text: binding.permissionNotes)
                DetailEditableTextRow(label: "Land Ownership", text: binding.landOwnershipNotes)
            } else {
                DetailLabeledRow(label: "Location Description", value: trip.locationDescription)
                DetailLabeledRow(label: "Country / Region", value: trip.countryRegion)
                DetailLabeledRow(label: "Coordinates", value: coordinatesText(trip))
                DetailLabeledRow(label: "Permission Notes", value: trip.permissionNotes)
                DetailLabeledRow(label: "Land Ownership", value: trip.landOwnershipNotes)
            }
        }
    }

    private var findMapPins: [YamadoriMapPin] {
        tripFinds.compactMap { find in
            guard let lat = find.latitude, let lon = find.longitude else { return nil }
            return YamadoriMapPin(
                id: find.id,
                title: findDisplayName(find),
                latitude: lat,
                longitude: lon,
                kind: .find
            )
        }
    }

    private func tripMapLatitudeBinding(for trip: Yamadori) -> Binding<Double?> {
        Binding(
            get: { isEditing ? (draft?.latitude ?? trip.latitude) : trip.latitude },
            set: { newValue in
                guard isEditing else { return }
                var next = draft ?? YamadoriTripDetailDraft(from: trip)
                next.latitude = newValue
                draft = next
            }
        )
    }

    private func tripMapLongitudeBinding(for trip: Yamadori) -> Binding<Double?> {
        Binding(
            get: { isEditing ? (draft?.longitude ?? trip.longitude) : trip.longitude },
            set: { newValue in
                guard isEditing else { return }
                var next = draft ?? YamadoriTripDetailDraft(from: trip)
                next.longitude = newValue
                draft = next
            }
        )
    }

    private var findsSection: some View {
        DetailCard(title: "Finds") {
            HStack(spacing: FaloSpacing.small) {
                findFilterChip(.all, count: tripFinds.count)
                findFilterChip(.collected, count: collectedFinds.count)
                findFilterChip(.uncollected, count: uncollectedFinds.count)
                Spacer(minLength: FaloSpacing.small)
                Button {
                    addFind()
                } label: {
                    HStack(spacing: FaloSpacing.xSmall) {
                        Text("Add Find")
                        Image(systemName: "plus")
                    }
                    .font(FaloTypography.caption.weight(.semibold))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(BonsaiWorldColors.accent, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(isEditing)
            }
            let visible = filteredFinds
            if visible.isEmpty {
                Text(tripFinds.isEmpty ? "None yet" : "No finds")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            } else {
                ForEach(visible) { find in
                    Button {
                        openFind(find)
                    } label: {
                        findRow(find)
                    }
                    .buttonStyle(.plain)
                    .disabled(isEditing)
                    .contextMenu {
                        Button("Open Find") { openFind(find) }
                        Button("Open Find Workspace") {
                            appState.openYamadoriFindInPlace(findID: find.id, tripID: find.yamadoriID)
                        }
                    }
                }
            }
        }
    }

    private func findRow(_ find: YamadoriFind) -> some View {
        HStack(alignment: .center, spacing: FaloSpacing.small) {
            if let imageID = find.listImageID {
                GalleryThumbnailImage(imageID: imageID, context: .galleryCard)
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous)
                    .fill(BonsaiWorldColors.raisedSurface)
                    .frame(width: 56, height: 56)
                    .overlay {
                        Image(systemName: "leaf")
                            .foregroundStyle(BonsaiWorldColors.textTertiary)
                    }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(find.yamadoriCode)
                    .font(FaloTypography.body.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                Text(speciesLabel(find))
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .lineLimit(1)
                HStack(spacing: 4) {
                    if let trip, let place = placeLabel(trip) {
                        Text(place).lineLimit(1)
                        Text("·")
                    }
                    Text(findDateLabel(find)).lineLimit(1)
                }
                .font(.system(size: 12))
                .foregroundStyle(BonsaiWorldColors.textTertiary)
            }
            Spacer(minLength: 4)
            Text(find.status.title)
                .font(FaloTypography.caption.weight(.semibold))
                .foregroundStyle(BonsaiWorldColors.accent)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(BonsaiWorldColors.accentSubtle, in: Capsule())
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(BonsaiWorldColors.textTertiary)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private func findFilterChip(_ filter: YamadoriFindGlanceFilter, count: Int) -> some View {
        let selected = findFilter == filter
        return Button {
            findFilter = filter
        } label: {
            HStack(spacing: 6) {
                Image(systemName: filter.systemImage)
                Text(filter.title)
                Text("\(count)")
            }
            .font(FaloTypography.caption.weight(.semibold))
            .foregroundStyle(selected ? BonsaiWorldColors.accent : BonsaiWorldColors.textPrimary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(selected ? BonsaiWorldColors.accentSubtle : BonsaiWorldColors.raisedSurface, in: Capsule())
            .overlay {
                Capsule().strokeBorder(BonsaiWorldColors.border, lineWidth: selected ? 0 : 1)
            }
        }
        .buttonStyle(.plain)
    }

    private func collectionPlanSection(_ trip: Yamadori) -> some View {
        DetailCard(title: "Collection Plan") {
            if isEditing, let binding = draftBinding {
                DetailEditableTextRow(label: "Window Notes", text: binding.collectionWindowNotes)
                DetailEditableTextRow(label: "Preparation", text: binding.preparationNotes)
                DetailEditableTextRow(label: "Equipment", text: binding.equipmentNotes)
            } else {
                DetailLabeledRow(label: "Window Notes", value: trip.collectionWindowNotes)
                DetailLabeledRow(label: "Preparation", value: trip.preparationNotes)
                DetailLabeledRow(label: "Equipment", value: trip.equipmentNotes)
            }

            checklistBlock(title: "Pre-Collection", items: trip.preCollectionChecklist, kit: false, tripID: trip.id)
            checklistBlock(title: "Collection Kit", items: trip.collectionKitChecklist, kit: true, tripID: trip.id)
        }
    }

    private func checklistBlock(title: String, items: [YamadoriChecklistItem], kit: Bool, tripID: UUID) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text(title)
                .font(FaloCardTypography.fieldLabel)
                .foregroundStyle(.secondary)
            ForEach(items) { item in
                Toggle(item.title, isOn: Binding(
                    get: { item.isComplete },
                    set: { newValue in
                        try? yamadoriService.setChecklistItem(
                            id: tripID,
                            itemID: item.id,
                            isComplete: newValue,
                            kit: kit
                        )
                    }
                ))
                .disabled(isEditing)
            }
        }
    }

    // MARK: - Edit / actions

    private var draftBinding: Binding<YamadoriTripDetailDraft>? {
        guard draft != nil else { return nil }
        return Binding(
            get: { draft! },
            set: { draft = $0 }
        )
    }

    private func beginEditing(_ trip: Yamadori) {
        var captured = YamadoriTripDetailDraft(from: trip)
        captured.notes = noteText
        captured.collectionPlanNotes = planText
        captured.participants = participants
        draft = captured
        lastPersistedDraft = captured
        autoSaveStatus = .idle
        appState.yamadoriDetailInteractionMode = .editing
    }

    /// Finish — flush pending Auto Save, then leave Edit Mode (does not discard).
    private func finishEditing() {
        autoSaveTask?.cancel()
        autoSaveTask = nil
        persistDraftNow(exitEditing: true)
    }

    private func scheduleAutoSave() {
        guard isEditing, let draft else { return }
        guard draft != lastPersistedDraft else { return }
        autoSaveTask?.cancel()
        autoSaveTask = Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: Self.autoSaveDebounceMilliseconds * 1_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            persistDraftNow(exitEditing: false)
        }
    }

    private func flushAutoSaveIfNeeded() {
        guard isEditing else { return }
        guard let draft, draft != lastPersistedDraft else { return }
        autoSaveTask?.cancel()
        autoSaveTask = nil
        persistDraftNow(exitEditing: false)
    }

    private func persistBeforeLeaving(tripID: UUID?) {
        if isEditing, let tripID, let draft, draft != lastPersistedDraft {
            try? yamadoriService.applyTripDraft(id: tripID, draft: draft)
        }
        leaveEditing()
    }

    private func persistDraftNow(exitEditing: Bool) {
        guard isEditing, let trip else {
            if exitEditing { leaveEditing() }
            return
        }
        guard let currentDraft = draft else {
            if exitEditing { leaveEditing() }
            return
        }
        if currentDraft == lastPersistedDraft {
            if exitEditing { leaveEditing() }
            return
        }

        autoSaveStatus = .saving
        let beforeTrip = trip
        do {
            try yamadoriService.applyTripDraft(id: trip.id, draft: currentDraft)
            if let afterTrip = yamadoriService.getYamadori(id: trip.id) {
                appState.libraryUndo.noteYamadoriEdit(before: beforeTrip, after: afterTrip)
                appState.libraryUndo.closeYamadoriEdit(trip.id)
            }
            if let updated = yamadoriService.getYamadori(id: trip.id) {
                let refreshed = YamadoriTripDetailDraft(from: updated)
                draft = refreshed
                lastPersistedDraft = refreshed
            } else {
                lastPersistedDraft = currentDraft
            }
            autoSaveStatus = .saved
            showSavedThenIdle()
            if exitEditing { leaveEditing() }
        } catch {
            autoSaveStatus = .failed
            errorMessage = error.localizedDescription
        }
    }

    private func leaveEditing() {
        autoSaveTask?.cancel()
        autoSaveTask = nil
        savedIndicatorTask?.cancel()
        savedIndicatorTask = nil
        draft = nil
        lastPersistedDraft = nil
        autoSaveStatus = .idle
        appState.yamadoriDetailInteractionMode = .viewing
    }

    private func showSavedThenIdle() {
        savedIndicatorTask?.cancel()
        savedIndicatorTask = Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: Self.savedIndicatorMilliseconds * 1_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            if autoSaveStatus == .saved {
                autoSaveStatus = .idle
            }
        }
    }

    private func handle(_ command: YamadoriQuickActionCommand) {
        guard let trip else { return }
        switch command {
        case .editYamadori:
            beginEditing(trip)
        case .addFind:
            addFind()
        case .deleteYamadori:
            confirmDelete = true
        case .cancel:
            finishEditing()
        default:
            break
        }
    }

    private func deleteSelectedTrip() {
        guard let trip else { return }
        let finds = yamadoriService.finds.filter { $0.yamadoriID == trip.id }
        do {
            try yamadoriService.deleteYamadori(id: trip.id)
            appState.libraryUndo.noteYamadoriDeleted(trip: trip, finds: finds)
            appState.selectedYamadoriID = nil
            appState.selectedYamadoriFindID = nil
            appState.yamadoriDetailInteractionMode = .viewing
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func addFind() {
        guard let trip else { return }
        do {
            let find = try yamadoriService.createFind(onYamadoriID: trip.id)
            appState.libraryUndo.noteFindCreated(find)
            openFind(find)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Opens Find at its home tab (Uncollected Findings / Yamadori Trees / Transferred).
    private func openFind(_ find: YamadoriFind) {
        let tree = find.linkedTreeID.flatMap { treeService.getTree(id: $0) }
        appState.openYamadoriFindAtLastPosition(find: find, tree: tree)
    }

    private var collectedFinds: [YamadoriFind] {
        tripFinds.filter { $0.status == .collected }
    }

    private var uncollectedFinds: [YamadoriFind] {
        tripFinds.filter(\.status.isUncollected)
    }

    private var filteredFinds: [YamadoriFind] {
        switch findFilter {
        case .all: tripFinds
        case .collected: collectedFinds
        case .uncollected: uncollectedFinds
        }
    }

    private var noteField: Binding<String> {
        Binding(
            get: { noteText },
            set: { newValue in
                noteText = newValue
                applyGlanceChange { $0.notes = newValue }
            }
        )
    }

    private var planField: Binding<String> {
        Binding(
            get: { planText },
            set: { newValue in
                planText = newValue
                applyGlanceChange { $0.collectionPlanNotes = newValue }
            }
        )
    }

    private func loadGlanceFields() {
        guard let trip else { return }
        guard glanceTripID != trip.id else { return }
        glanceSaveTask?.cancel()
        glanceTripID = trip.id
        noteText = trip.notes
        planText = trip.collectionPlanNotes
        participants = trip.participants
        newParticipantName = ""
        findFilter = .all
    }

    private func addParticipant() {
        let name = newParticipantName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        participants.append(name)
        newParticipantName = ""
        commitGlanceFields()
    }

    private func commitGlanceFields() {
        applyGlanceChange { draft in
            draft.notes = noteText
            draft.collectionPlanNotes = planText
            draft.participants = participants
        }
    }

    private func flushGlanceSave() {
        glanceSaveTask?.cancel()
        glanceSaveTask = nil
        guard let trip, !isEditing else { return }
        var next = YamadoriTripDetailDraft(from: trip)
        next.notes = noteText
        next.collectionPlanNotes = planText
        next.participants = participants
        guard next != YamadoriTripDetailDraft(from: trip) else { return }
        let before = trip
        do {
            try yamadoriService.applyTripDraft(id: trip.id, draft: next)
            if let after = yamadoriService.getYamadori(id: trip.id) {
                appState.libraryUndo.noteYamadoriEdit(before: before, after: after)
                appState.libraryUndo.closeYamadoriEdit(trip.id)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func applyGlanceChange(_ mutate: (inout YamadoriTripDetailDraft) -> Void) {
        if isEditing, var current = draft {
            mutate(&current)
            draft = current
            return
        }
        glanceSaveTask?.cancel()
        glanceSaveTask = Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: Self.autoSaveDebounceMilliseconds * 1_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled, let trip, !isEditing else { return }
            var next = YamadoriTripDetailDraft(from: trip)
            next.notes = noteText
            next.collectionPlanNotes = planText
            next.participants = participants
            guard next != YamadoriTripDetailDraft(from: trip) else { return }
            let before = trip
            do {
                try yamadoriService.applyTripDraft(id: trip.id, draft: next)
                if let after = yamadoriService.getYamadori(id: trip.id) {
                    appState.libraryUndo.noteYamadoriEdit(before: before, after: after)
                    appState.libraryUndo.closeYamadoriEdit(trip.id)
                }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func addTripPhoto(to trip: Yamadori) {
        Task { @MainActor in
            do {
                let assets = try await imageImportService.importGalleryImagesFromFinder()
                for asset in assets {
                    try yamadoriService.addTripPhoto(tripID: trip.id, imageID: asset.id)
                }
            } catch is CancellationError {
                return
            } catch ImageImportError.cancelled {
                return
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func tripDateLabel(_ trip: Yamadori) -> String {
        guard let date = trip.tripDate else { return FaloDisplayValue.empty }
        return Self.dateFormatter.string(from: date)
    }

    private func placeLabel(_ trip: Yamadori) -> String? {
        let location = trip.locationDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        let region = trip.countryRegion.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = [location, region].filter { !$0.isEmpty }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func speciesLabel(_ find: YamadoriFind) -> String {
        let estimate = find.speciesEstimate?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !estimate.isEmpty { return estimate }
        let genus = find.genusID.flatMap { referenceData.genus(id: $0)?.name } ?? ""
        let species = find.speciesID.flatMap { referenceData.species(id: $0)?.name } ?? ""
        let botanical = [genus, species].filter { !$0.isEmpty }.joined(separator: " ")
        if !botanical.isEmpty { return botanical }
        let name = find.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? FaloDisplayValue.empty : name
    }

    private func findDateLabel(_ find: YamadoriFind) -> String {
        let date = find.collectionDate ?? find.discoveryDate ?? trip?.tripDate
        guard let date else { return FaloDisplayValue.empty }
        return Self.dateFormatter.string(from: date)
    }

    private func displayName(for trip: Yamadori) -> String {
        let trimmed = trip.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        if !trip.locationDescription.isEmpty { return trip.locationDescription }
        return "Yamadori"
    }

    private func findDisplayName(_ find: YamadoriFind) -> String {
        let trimmed = find.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? find.yamadoriCode : trimmed
    }

    private func coordinatesText(_ trip: Yamadori) -> String {
        guard let lat = trip.latitude, let lon = trip.longitude else { return "" }
        return String(format: "%.5f, %.5f", lat, lon)
    }

    private func latitudeBinding(_ binding: Binding<YamadoriTripDetailDraft>) -> Binding<String> {
        Binding(
            get: { binding.wrappedValue.latitude.map { String($0) } ?? "" },
            set: { text in
                var draft = binding.wrappedValue
                draft.latitude = Double(text.replacingOccurrences(of: ",", with: "."))
                binding.wrappedValue = draft
            }
        )
    }

    private func longitudeBinding(_ binding: Binding<YamadoriTripDetailDraft>) -> Binding<String> {
        Binding(
            get: { binding.wrappedValue.longitude.map { String($0) } ?? "" },
            set: { text in
                var draft = binding.wrappedValue
                draft.longitude = Double(text.replacingOccurrences(of: ",", with: "."))
                binding.wrappedValue = draft
            }
        )
    }

    private enum YamadoriFindGlanceFilter: String, CaseIterable, Identifiable {
        case all
        case collected
        case uncollected

        var id: String { rawValue }

        var title: String {
            switch self {
            case .all: "All"
            case .collected: "Collected"
            case .uncollected: "Uncollected"
            }
        }

        var systemImage: String {
            switch self {
            case .all: "circle.grid.2x2"
            case .collected: "bell"
            case .uncollected: "leaf"
            }
        }
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()
}
