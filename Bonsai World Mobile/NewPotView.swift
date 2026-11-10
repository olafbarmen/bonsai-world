//
//  NewPotView.swift
//  Bonsai World
//
//  Field New Pot — Identity pickers match Mac (Pot Type, Brand / Kiln, Maker / Potter).
//

import SwiftUI

struct NewPotView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    var onCreated: (UUID) -> Void

    @State private var name = ""
    @State private var potTypeID: UUID?
    @State private var brandID: UUID?
    @State private var makerID: UUID?
    @State private var material = ""
    @State private var shape = ""
    @State private var notes = ""

    private var potTypes: [PotType] {
        PotTypePreviewData.all.filter(\.isActive).sorted { $0.sortOrder < $1.sortOrder }
    }

    private var makersForSelectedBrand: [PotMaker] {
        library.potMakersSelectable(forBrandID: brandID)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Name")

                    Picker("Pot Type", selection: $potTypeID) {
                        Text("Select Pot Type").tag(Optional<UUID>.none)
                        ForEach(potTypes) { type in
                            Text(type.name).tag(Optional(type.id))
                        }
                    }
                    .accessibilityLabel("Pot Type")

                    Picker("Brand / Kiln", selection: $brandID) {
                        Text("Unknown / Not Set").tag(Optional<UUID>.none)
                        ForEach(library.activePotBrands) { brand in
                            Text(brand.name).tag(Optional(brand.id))
                        }
                    }
                    .accessibilityLabel("Brand / Kiln")
                    .onChange(of: brandID) { _, newBrandID in
                        if let makerID,
                           let maker = library.potMaker(id: makerID),
                           let makerBrandID = maker.brandID,
                           makerBrandID != newBrandID {
                            self.makerID = nil
                        }
                    }

                    Picker("Maker / Potter", selection: $makerID) {
                        Text("Unknown / Not Set").tag(Optional<UUID>.none)
                        ForEach(makersForSelectedBrand) { maker in
                            Text(maker.name).tag(Optional(maker.id))
                        }
                    }
                    .accessibilityLabel("Maker / Potter")

                    if library.activePotBrands.isEmpty {
                        Text("No Brands yet. Add them in Settings → Pot Brands & Makers.")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }

                    TextField("Material", text: $material)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Material")
                    TextField("Shape", text: $shape)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Shape")
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Notes")
                } header: {
                    Text("Identity")
                } footer: {
                    Text("Brand / Kiln and Maker / Potter come from Settings → Pot Brands & Makers. Status starts as Available.")
                        .font(FaloTypography.caption)
                }
            }
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("New Pot")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                }
            }
            .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
        }
    }

    private func save() {
        guard let pot = library.addPot(
            name: name,
            potTypeID: potTypeID,
            brandID: brandID,
            makerID: makerID,
            material: material,
            shape: shape,
            notes: notes
        ) else { return }
        onCreated(pot.id)
        dismiss()
    }
}

#Preview {
    NewPotView(onCreated: { _ in })
        .environment(DemoLibrary.preview)
}
