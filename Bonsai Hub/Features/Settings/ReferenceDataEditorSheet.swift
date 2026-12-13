//
//  ReferenceDataEditorSheet.swift
//  Bonsai World
//
//  Add / Edit sheet for a flat Reference Data item (Name, Sort Order, Active).
//  Tool Types also pick a Tool Group and optional search aliases.
//

import SwiftUI

struct ReferenceDataEditorSheet: View {
    @Environment(ReferenceDataManager.self) private var manager
    @Environment(\.dismiss) private var dismiss

    let category: ReferenceDataCategory
    let initialDraft: ReferenceDataDraft

    @State private var draft: ReferenceDataDraft

    init(category: ReferenceDataCategory, draft: ReferenceDataDraft) {
        self.category = category
        self.initialDraft = draft
        _draft = State(initialValue: draft)
    }

    private var trimmedName: String {
        draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        guard !trimmedName.isEmpty else { return false }
        if category == .tools {
            return draft.parentID != nil
        }
        return true
    }

    private var toolGroups: [ToolGroup] {
        manager.records(in: .toolGroups)
            .compactMap { record in
                ToolGroup(
                    id: record.id,
                    name: record.name,
                    sortOrder: record.sortOrder,
                    isActive: record.isActive
                )
            }
            .filter(\.isActive)
            .sorted { $0.sortOrder < $1.sortOrder }
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $draft.name)

                if category == .tools {
                    Picker("Tool Group", selection: Binding(
                        get: { draft.parentID },
                        set: { draft.parentID = $0 }
                    )) {
                        Text("Select group").tag(Optional<UUID>.none)
                        ForEach(toolGroups) { group in
                            Text(group.name).tag(Optional(group.id))
                        }
                    }
                    TextField(
                        "Search aliases",
                        text: Binding(
                            get: { draft.searchAliases ?? "" },
                            set: { draft.searchAliases = $0 }
                        ),
                        axis: .vertical
                    )
                    .lineLimit(2...4)
                    .help("Comma-separated alternate names for search")
                }

                TextField(
                    "Sort Order",
                    value: $draft.sortOrder,
                    format: .number
                )

                Toggle("Active", isOn: $draft.isActive)
            }
            .formStyle(.grouped)
            .faloScrollSurface()
            .navigationTitle(initialDraft.isNew ? "New \(category.title)" : "Edit \(category.title)")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard canSave else { return }
                        var toSave = draft
                        toSave.name = trimmedName
                        if category == .tools {
                            toSave.searchAliases = (draft.searchAliases ?? "")
                                .trimmingCharacters(in: .whitespacesAndNewlines)
                        }
                        if manager.save(toSave, in: category) {
                            dismiss()
                        }
                    }
                    .disabled(!canSave)
                }
            }
        }
        .frame(minWidth: 420, minHeight: category == .tools ? 360 : 280)
    }
}
