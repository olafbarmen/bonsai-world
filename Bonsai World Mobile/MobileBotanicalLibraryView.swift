//
//  MobileBotanicalLibraryView.swift
//  Bonsai World
//
//  Settings → Reference Data → Botanical Library
//  Mac parity: Genus → Species → Cultivars → Detail (session catalog via BotanicalService).
//

import SwiftUI

struct MobileBotanicalLibraryView: View {
    @Environment(DemoLibrary.self) private var library
    @State private var botanical = BotanicalService()
    @State private var editorDraft: BotanicalDraft?
    @State private var pendingDelete: BotanicalSelection?

    private var genera: [Genus] {
        _ = botanical.revision
        return botanical.genera()
    }

    var body: some View {
        List {
            if genera.isEmpty {
                Text("No Genera. Tap + to add.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            } else {
                ForEach(genera) { genus in
                    NavigationLink {
                        MobileBotanicalSpeciesListView(
                            botanical: botanical,
                            genusID: genus.id
                        )
                    } label: {
                        botanicalRow(
                            title: genus.name,
                            subtitle: speciesSubtitle(for: genus.id),
                            isActive: genus.isActive
                        )
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button("Delete", role: .destructive) {
                            pendingDelete = BotanicalSelection(id: genus.id, kind: .genus)
                        }
                        Button("Edit") {
                            editorDraft = botanical.draftForEdit(
                                BotanicalSelection(id: genus.id, kind: .genus)
                            )
                        }
                        Button(genus.isActive ? "Deactivate" : "Activate") {
                            botanical.setActive(
                                BotanicalSelection(id: genus.id, kind: .genus),
                                isActive: !genus.isActive
                            )
                        }
                    }
                }
            }
        }
        .navigationTitle("Botanical Library")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if let loaded = library.loadBotanicalCatalogFromStore() {
                botanical.replaceCatalog(loaded)
            }
            botanical.setPersistHandler {
                library.saveBotanicalCatalogToStore(botanical.makeLibraryCatalog())
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    editorDraft = botanical.draftForAdd(context: BotanicalLibraryContext())
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add Genus")
            }
        }
        .sheet(item: $editorDraft) { draft in
            MobileBotanicalEditorSheet(draft: draft, botanical: botanical)
        }
        .confirmationDialog(
            deleteTitle,
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let pendingDelete {
                    botanical.delete(pendingDelete)
                }
                pendingDelete = nil
            }
            Button("Cancel", role: .cancel) {
                pendingDelete = nil
            }
        } message: {
            Text(deleteMessage)
        }
    }

    private func speciesSubtitle(for genusID: UUID) -> String {
        let count = botanical.species(forGenusID: genusID).count
        return count == 1 ? "1 Species" : "\(count) Species"
    }

    private var deleteTitle: String {
        guard let pending = pendingDelete else { return "Delete?" }
        return "Delete \(pending.kind.title)?"
    }

    private var deleteMessage: String {
        guard let pending = pendingDelete else {
            return "This item will be removed."
        }
        switch pending.kind {
        case .genus:
            let name = botanical.genusName(id: pending.id) ?? "This Genus"
            return "“\(name)” and all Species and Cultivars under it will be removed from this session."
        case .species:
            let name = botanical.species(id: pending.id).map { botanical.speciesColumnLabel($0) } ?? "This Species"
            return "“\(name)” and all Cultivars under it will be removed from this session."
        case .cultivar:
            let name = botanical.cultivar(id: pending.id)?.name ?? "This Cultivar"
            return "“\(name)” will be removed from this session."
        }
    }
}

// MARK: - Species (under Genus)

struct MobileBotanicalSpeciesListView: View {
    @Bindable var botanical: BotanicalService
    let genusID: UUID

    @State private var editorDraft: BotanicalDraft?
    @State private var pendingDelete: BotanicalSelection?

    private var genus: Genus? {
        _ = botanical.revision
        return botanical.genus(id: genusID)
    }

    private var species: [Species] {
        _ = botanical.revision
        return botanical.species(forGenusID: genusID)
    }

    private var addContext: BotanicalLibraryContext {
        var context = BotanicalLibraryContext()
        context.selectGenus(genusID)
        return context
    }

    var body: some View {
        List {
            if species.isEmpty {
                Text("No Species. Tap + to add.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            } else {
                ForEach(species) { item in
                    NavigationLink {
                        MobileBotanicalCultivarListView(
                            botanical: botanical,
                            genusID: genusID,
                            speciesID: item.id
                        )
                    } label: {
                        botanicalRow(
                            title: botanical.speciesColumnLabel(item),
                            subtitle: item.name,
                            isActive: item.isActive
                        )
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button("Delete", role: .destructive) {
                            pendingDelete = BotanicalSelection(id: item.id, kind: .species)
                        }
                        Button("Edit") {
                            editorDraft = botanical.draftForEdit(
                                BotanicalSelection(id: item.id, kind: .species)
                            )
                        }
                        Button(item.isActive ? "Deactivate" : "Activate") {
                            botanical.setActive(
                                BotanicalSelection(id: item.id, kind: .species),
                                isActive: !item.isActive
                            )
                        }
                    }
                }
            }
        }
        .navigationTitle(genus?.name ?? "Species")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    editorDraft = botanical.draftForAdd(context: addContext)
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add Species")
            }
        }
        .sheet(item: $editorDraft) { draft in
            MobileBotanicalEditorSheet(draft: draft, botanical: botanical)
        }
        .confirmationDialog(
            "Delete Species?",
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let pendingDelete {
                    botanical.delete(pendingDelete)
                }
                pendingDelete = nil
            }
            Button("Cancel", role: .cancel) {
                pendingDelete = nil
            }
        } message: {
            Text("This Species and all Cultivars under it will be removed from this session.")
        }
    }
}

// MARK: - Cultivars (under Species)

struct MobileBotanicalCultivarListView: View {
    @Bindable var botanical: BotanicalService
    let genusID: UUID
    let speciesID: UUID

    @State private var editorDraft: BotanicalDraft?
    @State private var pendingDelete: BotanicalSelection?

    private var species: Species? {
        _ = botanical.revision
        return botanical.species(id: speciesID)
    }

    private var cultivars: [Cultivar] {
        _ = botanical.revision
        return botanical.cultivars(forSpeciesID: speciesID)
    }

    private var addContext: BotanicalLibraryContext {
        var context = BotanicalLibraryContext()
        context.selectGenus(genusID)
        context.selectSpecies(speciesID)
        return context
    }

    var body: some View {
        List {
            Section {
                if let species {
                    LabeledContent("Binomial", value: species.name)
                    LabeledContent("Status", value: species.isActive ? "Active" : "Inactive")
                }
            }

            Section("Cultivars") {
                if cultivars.isEmpty {
                    Text("No Cultivars. Tap + to add.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else {
                    ForEach(cultivars) { item in
                        NavigationLink {
                            MobileBotanicalCultivarDetailView(
                                botanical: botanical,
                                cultivarID: item.id
                            )
                        } label: {
                            botanicalRow(
                                title: item.name,
                                subtitle: nil,
                                isActive: item.isActive
                            )
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button("Delete", role: .destructive) {
                                pendingDelete = BotanicalSelection(id: item.id, kind: .cultivar)
                            }
                            Button("Edit") {
                                editorDraft = botanical.draftForEdit(
                                    BotanicalSelection(id: item.id, kind: .cultivar)
                                )
                            }
                            Button(item.isActive ? "Deactivate" : "Activate") {
                                botanical.setActive(
                                    BotanicalSelection(id: item.id, kind: .cultivar),
                                    isActive: !item.isActive
                                )
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(species.map { botanical.speciesColumnLabel($0) } ?? "Cultivars")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    editorDraft = botanical.draftForAdd(context: addContext)
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add Cultivar")
            }
        }
        .sheet(item: $editorDraft) { draft in
            MobileBotanicalEditorSheet(draft: draft, botanical: botanical)
        }
        .confirmationDialog(
            "Delete Cultivar?",
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let pendingDelete {
                    botanical.delete(pendingDelete)
                }
                pendingDelete = nil
            }
            Button("Cancel", role: .cancel) {
                pendingDelete = nil
            }
        } message: {
            Text("This Cultivar will be removed from this session.")
        }
    }
}

// MARK: - Cultivar detail

struct MobileBotanicalCultivarDetailView: View {
    @Bindable var botanical: BotanicalService
    let cultivarID: UUID

    @State private var editorDraft: BotanicalDraft?

    private var cultivar: Cultivar? {
        _ = botanical.revision
        return botanical.cultivar(id: cultivarID)
    }

    var body: some View {
        List {
            if let cultivar {
                let parentSpecies = botanical.species(id: cultivar.speciesID)
                let genusName = parentSpecies.flatMap { botanical.genusName(id: $0.genusID) }
                let speciesLabel = parentSpecies.map { botanical.speciesColumnLabel($0) }

                LabeledContent("Genus", value: FaloDisplayValue.text(genusName))
                LabeledContent("Species", value: FaloDisplayValue.text(speciesLabel))
                LabeledContent("Cultivar", value: cultivar.name)
                LabeledContent("Sort Order", value: "\(cultivar.sortOrder)")
                LabeledContent("Status", value: cultivar.isActive ? "Active" : "Inactive")
            } else {
                Text("Cultivar not found.")
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        }
        .navigationTitle(cultivar?.name ?? "Detail")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") {
                    editorDraft = botanical.draftForEdit(
                        BotanicalSelection(id: cultivarID, kind: .cultivar)
                    )
                }
                .disabled(cultivar == nil)
            }
        }
        .sheet(item: $editorDraft) { draft in
            MobileBotanicalEditorSheet(draft: draft, botanical: botanical)
        }
    }
}

// MARK: - Editor

struct MobileBotanicalEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let initialDraft: BotanicalDraft
    @Bindable var botanical: BotanicalService

    @State private var draft: BotanicalDraft

    init(draft: BotanicalDraft, botanical: BotanicalService) {
        self.initialDraft = draft
        self.botanical = botanical
        _draft = State(initialValue: draft)
    }

    private var trimmedName: String {
        draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        botanical.validate(draft) == nil
    }

    var body: some View {
        NavigationStack {
            Form {
                contextFields
                TextField(draft.kind.nameFieldLabel, text: $draft.name)
                TextField("Sort Order", value: $draft.sortOrder, format: .number)
                Toggle("Active", isOn: $draft.isActive)
            }
            .navigationTitle(initialDraft.isNew ? "New \(draft.kind.title)" : "Edit \(draft.kind.title)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        var toSave = draft
                        toSave.name = trimmedName
                        if botanical.save(toSave) {
                            dismiss()
                        }
                    }
                    .disabled(!canSave)
                }
            }
        }
    }

    @ViewBuilder
    private var contextFields: some View {
        switch draft.kind {
        case .genus:
            EmptyView()
        case .species:
            LabeledContent("Genus") {
                Text(FaloDisplayValue.text(draft.genusID.flatMap { botanical.genusName(id: $0) }))
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        case .cultivar:
            LabeledContent("Genus") {
                Text(FaloDisplayValue.text(draft.genusID.flatMap { botanical.genusName(id: $0) }))
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            LabeledContent("Species") {
                Text(speciesContextLabel)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        }
    }

    private var speciesContextLabel: String {
        guard let speciesID = draft.speciesID,
              let species = botanical.species(id: speciesID) else {
            return FaloDisplayValue.empty
        }
        return botanical.speciesColumnLabel(species)
    }
}

// MARK: - Shared row

@ViewBuilder
private func botanicalRow(title: String, subtitle: String?, isActive: Bool) -> some View {
    HStack {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        }
        Spacer()
        if !isActive {
            Text("Inactive")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textTertiary)
        }
    }
}
