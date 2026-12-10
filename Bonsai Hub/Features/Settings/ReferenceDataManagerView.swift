//
//  ReferenceDataManagerView.swift
//  Bonsai World
//
//  Settings → Reference Data — manage reference vocabularies in memory.
//  Botanical taxonomy uses Botanical Library (hierarchical); other lists stay flat.
//

import SwiftUI

struct ReferenceDataManagerView: View {
    @Environment(ReferenceDataManager.self) private var manager
    @Environment(UserProfileStore.self) private var profile
    @Environment(AppState.self) private var appState

    @State private var selectedCategory: ReferenceDataCategory = .botanicalLibrary
    @State private var selectedItemID: UUID?
    @State private var editorDraft: ReferenceDataDraft?
    @State private var soilMixDraft: SoilMixDraft?
    @State private var workTypeDraft: WorkTypeDraft?
    @State private var fertilizerTypeDraft: FertilizerTypeDraft?
    @State private var locationDraft: LocationReferenceDraft?
    @State private var pendingDeleteID: UUID?

    private var records: [ReferenceDataRecord] {
        _ = manager.revision
        return manager.records(in: selectedCategory)
    }

    private var selectedRecord: ReferenceDataRecord? {
        guard let selectedItemID else { return nil }
        return records.first { $0.id == selectedItemID }
    }

    private var showsBotanicalLibrary: Bool {
        selectedCategory == .botanicalLibrary
    }

    var body: some View {
        HSplitView {
            categorySidebar
                .frame(minWidth: 180, idealWidth: 200, maxWidth: 260)

            Group {
                if showsBotanicalLibrary {
                    BotanicalLibraryView()
                } else if selectedCategory == .locations {
                    HSplitView {
                        itemList
                            .frame(minWidth: 280, idealWidth: 340, maxWidth: 460)
                        locationInfoColumn
                            .frame(minWidth: 280, idealWidth: 360)
                    }
                } else {
                    itemList
                }
            }
            .frame(minWidth: 360)
        }
        .bonsaiWorkspaceNavigationTitle("Reference Data")
        .sheet(item: $editorDraft) { draft in
            ReferenceDataEditorSheet(category: selectedCategory, draft: draft)
        }
        .sheet(item: $soilMixDraft) { draft in
            SoilMixEditorSheet(draft: draft)
        }
        .sheet(item: $workTypeDraft) { draft in
            WorkTypeEditorSheet(draft: draft)
        }
        .sheet(item: $fertilizerTypeDraft) { draft in
            FertilizerTypeEditorSheet(draft: draft)
        }
        .sheet(item: $locationDraft) { draft in
            LocationReferenceEditorSheet(draft: draft)
        }
        .confirmationDialog(
            "Delete \(selectedCategory.title)?",
            isPresented: Binding(
                get: { pendingDeleteID != nil },
                set: { if !$0 { pendingDeleteID = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let id = pendingDeleteID {
                    if selectedCategory == .locations,
                       let location = manager.location(id: id) {
                        appState.libraryUndo.noteLocationDeleted(location)
                    }
                    manager.delete(id, in: selectedCategory)
                    if selectedItemID == id {
                        selectedItemID = nil
                    }
                }
                pendingDeleteID = nil
            }
            Button("Cancel", role: .cancel) {
                pendingDeleteID = nil
            }
        } message: {
            if let record = selectedRecord {
                if selectedCategory == .locations {
                    Text("“\(record.name)” will be removed from this session. Use Edit → Undo to restore.")
                } else {
                    Text("“\(record.name)” will be removed from this session. This cannot be undone.")
                }
            } else {
                Text("This item will be removed from this session.")
            }
        }
        .onChange(of: selectedCategory) { _, _ in
            selectedItemID = nil
        }
    }

    // MARK: - Category sidebar

    private var categorySidebar: some View {
        List(selection: $selectedCategory) {
            ForEach(ReferenceDataCategoryGroup.allCases) { group in
                Section(group.title) {
                    ForEach(group.categories) { category in
                        Text(category.title)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .tag(category)
                            .listRowBackground(
                                SidebarRowBackground(
                                    isSelected: selectedCategory == category,
                                    baseFill: BonsaiWorldColors.canvas
                                )
                            )
                    }
                }
            }
        }
        .faloWarmContentList()
        .listStyle(.sidebar)
    }

    // MARK: - Flat item list

    private var itemList: some View {
        VStack(spacing: 0) {
            List(selection: $selectedItemID) {
                ForEach(records) { record in
                    ReferenceDataItemRow(record: record) { isActive in
                        manager.setActive(record.id, in: selectedCategory, isActive: isActive)
                    }
                    .tag(record.id)
                    .listRowBackground(
                        SidebarRowBackground(
                            isSelected: selectedItemID == record.id,
                            baseFill: BonsaiWorldColors.canvas
                        )
                    )
                    .contextMenu {
                        Button("Edit…") {
                            presentEdit(record)
                        }
                        Button("Delete…", role: .destructive) {
                            pendingDeleteID = record.id
                        }
                    }
                }
            }
            .faloWarmContentList()
            .overlay {
                if records.isEmpty {
                    ContentUnavailableView(
                        "No \(selectedCategory.title)",
                        systemImage: "list.bullet",
                        description: Text("Add an item to get started.")
                    )
                }
            }

            Divider()

            HStack(spacing: FaloSpacing.small) {
                Button {
                    presentAdd()
                } label: {
                    Label("Add", systemImage: "plus")
                }

                Button {
                    if let record = selectedRecord {
                        presentEdit(record)
                    }
                } label: {
                    Label("Edit", systemImage: "pencil")
                }
                .disabled(selectedRecord == nil)

                Button(role: .destructive) {
                    if let id = selectedItemID {
                        pendingDeleteID = id
                    }
                } label: {
                    Label("Delete", systemImage: "trash")
                }
                .disabled(selectedItemID == nil)

                Spacer()

                Text("\(records.count) items")
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)
            .padding(.horizontal, FaloSpacing.medium)
            .padding(.vertical, FaloSpacing.small)
            .background(.bar)
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    presentAdd()
                } label: {
                    Label("Add", systemImage: "plus")
                }
                .help("Add \(selectedCategory.title)")

                Button {
                    if let record = selectedRecord {
                        presentEdit(record)
                    }
                } label: {
                    Label("Edit", systemImage: "pencil")
                }
                .disabled(selectedRecord == nil)
                .help("Edit selected item")

                Button {
                    if let id = selectedItemID {
                        pendingDeleteID = id
                    }
                } label: {
                    Label("Delete", systemImage: "trash")
                }
                .disabled(selectedItemID == nil)
                .help("Delete selected item")
            }
        }
    }

    private var locationInfoColumn: some View {
        Group {
            if let draft = selectedLocationDraft {
                ScrollView {
                    VStack(alignment: .leading, spacing: FaloSpacing.large) {
                        Text(draft.name)
                            .font(FaloTypography.sectionHeading)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                        VStack(alignment: .leading, spacing: FaloSpacing.small) {
                            infoRow("Setting", draft.environment.setting?.title)
                            infoRow("Humidity", draft.environment.humidity?.title)
                            infoRow("Shade Level", draft.environment.shadeLevel?.title)
                            infoRow("Wind Exposure", draft.environment.windExposure?.title)
                            infoRow("Rain Exposure", draft.environment.rainExposure?.title)
                            infoRow("Air Flow", draft.environment.airFlow?.title)
                            infoRow("Winter Protection", draft.environment.winterProtection?.title)
                            let watering = draft.environment.wateringMethods
                                .sorted { $0.title < $1.title }
                                .map(\.title)
                                .joined(separator: ", ")
                            infoRow("Watering Methods", watering.isEmpty ? nil : watering)
                            if !draft.locationDescription.isEmpty {
                                infoRow("Description", draft.locationDescription)
                            }
                            if !draft.notes.isEmpty {
                                infoRow("Notes", draft.notes)
                            }
                        }
                        .padding(FaloSpacing.medium)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            BonsaiWorldColors.raisedSurface,
                            in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
                        }
                    }
                    .padding(FaloSpacing.large)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                ContentUnavailableView(
                    "Select a Location",
                    systemImage: "mappin.and.ellipse"
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BonsaiWorldColors.canvas)
    }

    private var selectedLocationDraft: LocationReferenceDraft? {
        guard selectedCategory == .locations, let selectedItemID else { return nil }
        return manager.locationDraft(for: selectedItemID)
    }

    private func infoRow(_ label: String, _ value: String?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            Text((value?.isEmpty == false) ? (value ?? "Not set") : "Not set")
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Actions

    private func presentAdd() {
        if selectedCategory == .soilMixes {
            soilMixDraft = manager.blankSoilMixDraft()
        } else if selectedCategory == .workTypes {
            workTypeDraft = manager.blankWorkTypeDraft()
        } else if selectedCategory == .fertilizerTypes {
            fertilizerTypeDraft = manager.blankFertilizerTypeDraft()
        } else if selectedCategory == .locations {
            locationDraft = manager.blankLocationDraft(gardenID: profile.defaultGarden?.id)
        } else {
            editorDraft = .blank(
                sortOrder: manager.nextSortOrder(in: selectedCategory),
                parentID: nil
            )
        }
    }

    private func presentEdit(_ record: ReferenceDataRecord) {
        if selectedCategory == .soilMixes {
            soilMixDraft = manager.soilMixDraft(for: record.id)
        } else if selectedCategory == .workTypes {
            workTypeDraft = manager.workTypeDraft(for: record.id)
        } else if selectedCategory == .fertilizerTypes {
            fertilizerTypeDraft = manager.fertilizerTypeDraft(for: record.id)
        } else if selectedCategory == .locations {
            locationDraft = manager.locationDraft(for: record.id)
        } else {
            editorDraft = manager.draft(from: record)
        }
    }
}

#Preview {
    let store = ReferencePreviewData()
    return ReferenceDataManagerView()
        .environment(ReferenceDataManager(store: store))
        .environment(BotanicalService(store: store))
        .frame(width: 800, height: 560)
}
