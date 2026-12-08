//
//  MobilePotBrandsAndMakersView.swift
//  Bonsai World
//
//  Settings → Pot Brands & Makers — Mac titles; Brand/Maker for New Pot pickers.
//

import SwiftUI

struct MobilePotBrandsAndMakersView: View {
    @Environment(DemoLibrary.self) private var library

    @State private var isNewBrandPresented = false
    @State private var editingBrand: PotBrand?
    @State private var editingMaker: PotMaker?
    @State private var newMakerBrandID: UUID?
    @State private var isNewMakerPresented = false
    @State private var brandPendingDeleteID: UUID?
    @State private var makerPendingDeleteID: UUID?

    private var sortedBrands: [PotBrand] { library.orderedPotBrands }

    private var independentMakers: [PotMaker] { library.independentPotMakers() }

    private var catalogIsEmpty: Bool {
        sortedBrands.isEmpty && independentMakers.isEmpty
    }

    var body: some View {
        List {
            ForEach(sortedBrands) { brand in
                Section {
                    brandRow(brand)
                    ForEach(library.potMakers(forBrandID: brand.id)) { maker in
                        makerRow(maker)
                    }
                    Button {
                        newMakerBrandID = brand.id
                        isNewMakerPresented = true
                    } label: {
                        Label("Add Maker / Potter", systemImage: "plus")
                    }
                    .listRowBackground(BonsaiWorldColors.surface)
                } header: {
                    Text(brand.country.isEmpty ? brand.name : "\(brand.country) · \(brand.name)")
                }
            }

            Section {
                ForEach(independentMakers) { maker in
                    makerRow(maker)
                }
                Button {
                    newMakerBrandID = nil
                    isNewMakerPresented = true
                } label: {
                    Label("Add Independent Maker / Potter", systemImage: "plus")
                }
                .listRowBackground(BonsaiWorldColors.surface)
            } header: {
                Text("Independent Makers / Potters")
            } footer: {
                Text("Makers without a documented Brand / Kiln relationship.")
                    .font(FaloTypography.caption)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Pot Brands & Makers")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isNewBrandPresented = true
                } label: {
                    Label("New Brand / Kiln", systemImage: "plus")
                }
                .accessibilityLabel("New Brand / Kiln")
            }
        }
        .overlay {
            if catalogIsEmpty {
                ContentUnavailableView(
                    "No Pot Brands Yet",
                    systemImage: "seal",
                    description: Text("Add manufacturers, studios, and kilns — or independent makers when no Brand / Kiln is documented.")
                )
            }
        }
        .sheet(isPresented: $isNewBrandPresented) {
            MobilePotBrandEditorSheet(draft: PotBrandDraft.blank(sortOrder: (library.potBrands.map(\.sortOrder).max() ?? 0) + 1))
        }
        .sheet(item: $editingBrand) { brand in
            MobilePotBrandEditorSheet(draft: PotBrandDraft.from(brand))
        }
        .sheet(isPresented: $isNewMakerPresented) {
            MobilePotMakerEditorSheet(
                draft: PotMakerDraft.blank(brandID: newMakerBrandID, sortOrder: (library.potMakers.map(\.sortOrder).max() ?? 0) + 1)
            )
        }
        .sheet(item: $editingMaker) { maker in
            MobilePotMakerEditorSheet(draft: PotMakerDraft.from(maker))
        }
        .confirmationDialog(
            "Delete this Brand?",
            isPresented: Binding(
                get: { brandPendingDeleteID != nil },
                set: { if !$0 { brandPendingDeleteID = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let id = brandPendingDeleteID {
                    library.deletePotBrand(id: id)
                }
                brandPendingDeleteID = nil
            }
            Button("Cancel", role: .cancel) { brandPendingDeleteID = nil }
        } message: {
            Text("This removes the Brand record. Only available when no Pot or Maker references it.")
        }
        .confirmationDialog(
            "Delete this Maker?",
            isPresented: Binding(
                get: { makerPendingDeleteID != nil },
                set: { if !$0 { makerPendingDeleteID = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let id = makerPendingDeleteID {
                    library.deletePotMaker(id: id)
                }
                makerPendingDeleteID = nil
            }
            Button("Cancel", role: .cancel) { makerPendingDeleteID = nil }
        } message: {
            Text("This removes the Maker record. Only available when no Pot references it.")
        }
    }

    private func brandRow(_ brand: PotBrand) -> some View {
        Button {
            editingBrand = brand
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: FaloSpacing.xSmall) {
                    Text(brand.name)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Text(brand.kind.title)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                    if brand.isSystemSeed {
                        Text("Seed")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                    if !brand.isActive {
                        Text("Archived")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                }
                if !brand.originText.isEmpty {
                    Text(brand.originText)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .listRowBackground(BonsaiWorldColors.surface)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("Delete", role: .destructive) {
                brandPendingDeleteID = brand.id
            }
            .disabled(
                library.pots.contains(where: { $0.brandID == brand.id })
                    || library.potMakers.contains(where: { $0.brandID == brand.id })
            )
        }
    }

    private func makerRow(_ maker: PotMaker) -> some View {
        Button {
            editingMaker = maker
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(maker.name)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                HStack(spacing: FaloSpacing.xSmall) {
                    if maker.makerType != .unknown {
                        Text(maker.makerType.title)
                    }
                    if !maker.generation.isEmpty {
                        Text(maker.generation)
                    }
                    if maker.isSystemSeed {
                        Text("· Seed")
                    }
                    if !maker.isActive {
                        Text("Archived")
                    }
                }
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, FaloSpacing.large)
        }
        .listRowBackground(BonsaiWorldColors.surface)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("Delete", role: .destructive) {
                makerPendingDeleteID = maker.id
            }
            .disabled(library.pots.contains(where: { $0.makerID == maker.id }))
        }
    }
}

struct MobilePotBrandEditorSheet: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State var draft: PotBrandDraft

    private var canSave: Bool {
        !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Identity") {
                    TextField("Name", text: $draft.name)
                    Picker("Kind", selection: $draft.kind) {
                        ForEach(PotBrandKind.allCases, id: \.self) { kind in
                            Text(kind.title).tag(kind)
                        }
                    }
                    TextField("Country", text: $draft.country)
                    TextField("Origin / Region", text: $draft.originText)
                    Toggle("Active", isOn: $draft.isActive)
                }
                Section("Notes") {
                    TextField("Notes", text: $draft.notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .navigationTitle(draft.isNew ? "New Brand / Kiln" : "Edit Brand / Kiln")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
        }
    }

    private func save() {
        if let entityID = draft.entityID, var brand = library.potBrand(id: entityID) {
            brand.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
            brand.kind = draft.kind
            brand.country = draft.country.trimmingCharacters(in: .whitespacesAndNewlines)
            brand.originText = draft.originText.trimmingCharacters(in: .whitespacesAndNewlines)
            brand.notes = draft.notes.trimmingCharacters(in: .whitespacesAndNewlines)
            brand.isActive = draft.isActive
            library.updatePotBrand(brand)
        } else {
            _ = library.addPotBrand(
                name: draft.name,
                kind: draft.kind,
                country: draft.country,
                originText: draft.originText,
                notes: draft.notes
            )
        }
        dismiss()
    }
}

struct MobilePotMakerEditorSheet: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State var draft: PotMakerDraft

    private var canSave: Bool {
        !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Identity") {
                    TextField("Name", text: $draft.name)
                    Picker("Brand / Kiln", selection: $draft.brandID) {
                        Text("Independent").tag(Optional<UUID>.none)
                        ForEach(library.activePotBrands) { brand in
                            Text(brand.name).tag(Optional(brand.id))
                        }
                    }
                    Picker("Maker type", selection: $draft.makerType) {
                        ForEach(PotMakerType.allCases, id: \.self) { type in
                            Text(type.title).tag(type)
                        }
                    }
                    TextField("Generation", text: $draft.generation)
                    Toggle("Active", isOn: $draft.isActive)
                }
                Section("Notes") {
                    TextField("Notes", text: $draft.notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .navigationTitle(draft.isNew ? "New Maker / Potter" : "Edit Maker / Potter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
        }
    }

    private func save() {
        if let entityID = draft.entityID, var maker = library.potMaker(id: entityID) {
            maker.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
            maker.brandID = draft.brandID
            maker.makerType = draft.makerType
            maker.generation = draft.generation.trimmingCharacters(in: .whitespacesAndNewlines)
            maker.notes = draft.notes.trimmingCharacters(in: .whitespacesAndNewlines)
            maker.isActive = draft.isActive
            library.updatePotMaker(maker)
        } else {
            _ = library.addPotMaker(
                name: draft.name,
                brandID: draft.brandID,
                makerType: draft.makerType,
                generation: draft.generation,
                notes: draft.notes
            )
        }
        dismiss()
    }
}

#Preview {
    NavigationStack {
        MobilePotBrandsAndMakersView()
    }
    .environment(DemoLibrary.preview)
}
