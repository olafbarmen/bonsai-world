//
//  MobileReferenceDataSettingsView.swift
//  Bonsai World
//
//  Settings → Reference Data — Mac category groups; standalone editable lists.
//

import SwiftUI

struct MobileReferenceDataSettingsView: View {
    @Environment(DemoLibrary.self) private var library

    var body: some View {
        List {
            ForEach(ReferenceDataCategoryGroup.allCases) { group in
                Section(group.title) {
                    ForEach(group.categories) { category in
                        destination(for: category)
                    }
                }
            }
        }
        .navigationTitle("Reference Data")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func destination(for category: ReferenceDataCategory) -> some View {
        switch category {
        case .soilMixes:
            NavigationLink("Soil Mixes") {
                MobileSoilMixesSettingsView()
            }
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.textPrimary)
            .accessibilityLabel("Soil Mixes")

        case .locations:
            NavigationLink("Locations") {
                LocationListView()
            }
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.textPrimary)
            .accessibilityLabel("Locations")

        case .botanicalLibrary:
            NavigationLink("Botanical Library") {
                MobileBotanicalLibraryView()
            }
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.textPrimary)
            .accessibilityLabel("Botanical Library")

        default:
            NavigationLink(category.title) {
                MobileReferenceDataCategoryView(category: category)
            }
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.textPrimary)
            .accessibilityLabel(category.title)
        }
    }
}

struct MobileReferenceDataCategoryView: View {
    @Environment(DemoLibrary.self) private var library

    let category: ReferenceDataCategory

    @State private var editorDraft: ReferenceDataDraft?
    @State private var pendingDeleteID: UUID?

    private var records: [ReferenceDataRecord] {
        library.referenceRecords(in: category)
    }

    var body: some View {
        List {
            if records.isEmpty {
                Text("No items yet. Tap + to add.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            } else {
                ForEach(records) { record in
                    Button {
                        editorDraft = draft(from: record)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(record.name)
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                                if let subtitle = record.subtitle, !subtitle.isEmpty {
                                    Text(subtitle)
                                        .font(FaloTypography.caption)
                                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                                }
                            }
                            Spacer()
                            if !record.isActive {
                                Text("Inactive")
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(BonsaiWorldColors.textTertiary)
                            }
                        }
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button("Delete", role: .destructive) {
                            pendingDeleteID = record.id
                        }
                        Button(record.isActive ? "Deactivate" : "Activate") {
                            library.setReferenceActive(
                                id: record.id,
                                in: category,
                                isActive: !record.isActive
                            )
                        }
                    }
                }
            }
        }
        .navigationTitle(category.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    editorDraft = ReferenceDataDraft.blank(
                        sortOrder: library.nextReferenceSortOrder(in: category)
                    )
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add \(category.title)")
            }
        }
        .sheet(item: $editorDraft) { draft in
            MobileReferenceDataEditorSheet(category: category, draft: draft)
        }
        .confirmationDialog(
            "Delete \(category.title)?",
            isPresented: Binding(
                get: { pendingDeleteID != nil },
                set: { if !$0 { pendingDeleteID = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let id = pendingDeleteID {
                    library.deleteReferenceItem(id: id, in: category)
                }
                pendingDeleteID = nil
            }
            Button("Cancel", role: .cancel) {
                pendingDeleteID = nil
            }
        }
    }

    private func draft(from record: ReferenceDataRecord) -> ReferenceDataDraft {
        var name = record.name
        if category == .fertilizerTypes,
           let item = library.referenceCatalog.fertilizerTypes.first(where: { $0.id == record.id }) {
            name = item.name
        }
        return ReferenceDataDraft(
            id: UUID(),
            entityID: record.id,
            name: name,
            sortOrder: record.sortOrder,
            isActive: record.isActive,
            parentID: record.parentID
        )
    }
}

private struct MobileReferenceDataEditorSheet: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    let category: ReferenceDataCategory
    @State private var draft: ReferenceDataDraft

    init(category: ReferenceDataCategory, draft: ReferenceDataDraft) {
        self.category = category
        _draft = State(initialValue: draft)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $draft.name)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Name")
                    if category == .tools {
                        Picker("Group", selection: $draft.parentID) {
                            Text("None").tag(Optional<UUID>.none)
                            ForEach(library.referenceCatalog.toolGroups.filter(\.isActive).sorted { $0.sortOrder < $1.sortOrder }) { group in
                                Text(group.name).tag(Optional(group.id))
                            }
                        }
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Group")
                        TextField("Aliases (comma-separated)", text: Binding(
                            get: { draft.searchAliases ?? "" },
                            set: { draft.searchAliases = $0 }
                        ))
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Aliases")
                    }
                    Toggle("Active", isOn: $draft.isActive)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Active")
                } footer: {
                    Text("Saved in this library on the device (and iCloud Drive when that location is selected).")
                        .font(FaloTypography.caption)
                }
            }
            .navigationTitle(draft.isNew ? "Add \(category.title)" : "Edit \(category.title)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if library.saveReferenceDraft(draft, in: category) {
                            dismiss()
                        }
                    }
                    .fontWeight(.semibold)
                    .disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        MobileReferenceDataSettingsView()
    }
    .environment(DemoLibrary.preview)
}
