//
//  NewNurseryPropagationView.swift
//  Bonsai World
//
//  Field New Cutting / New Air Layer — Mac NewNurseryPropagationProjectView titles.
//

import SwiftUI

struct NewNurseryPropagationView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    let kind: NurseryPropagationKind
    var onCreated: (UUID) -> Void

    @State private var botanicalName = ""
    @State private var commonName = ""
    @State private var quantity = "1"
    @State private var parentTreeID: UUID?
    @State private var locationID: UUID?
    @State private var notes = ""
    @State private var cuttingTakenAt = Date.now
    @State private var cuttingWoodMaturity: NurseryCuttingWoodMaturity?
    @State private var cuttingBaseTechnique: NurseryCuttingBaseTechnique?
    @State private var cuttingStructure: NurseryCuttingStructure?
    @State private var airLayerStartedAt = Date.now
    @State private var airLayerMethod: NurseryAirLayerMethod? = .completeRing
    @State private var errorMessage: String?

    private var motherTrees: [Tree] {
        library.myTrees.sorted {
            MobileTreePresentation.title(for: $0)
                .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
        }
    }

    private var canCreate: Bool {
        if kind == .airLayer {
            return parentTreeID != nil
        }
        return !botanicalName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || parentTreeID != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                if kind == .airLayer {
                    Section {
                        Picker("Mother plant", selection: $parentTreeID) {
                            Text("Select mother plant").tag(Optional<UUID>.none)
                            ForEach(motherTrees) { tree in
                                Text(MobileTreePresentation.title(for: tree))
                                    .tag(Optional(tree.id))
                            }
                        }
                        .accessibilityLabel("Mother plant")
                        Text("Required. Fills identity from the library tree.")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    } header: {
                        Text("Mother plant")
                    }
                } else {
                    Section("Identity") {
                        Picker("Mother plant", selection: $parentTreeID) {
                            Text("None").tag(Optional<UUID>.none)
                            ForEach(motherTrees) { tree in
                                Text(MobileTreePresentation.title(for: tree))
                                    .tag(Optional(tree.id))
                            }
                        }
                        .accessibilityLabel("Mother plant")
                        TextField("Botanical name", text: $botanicalName)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .accessibilityLabel("Botanical name")
                        TextField("Common name / label", text: $commonName)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .accessibilityLabel("Common name / label")
                    }
                }

                Section(kind.projectNoun) {
                    TextField("Quantity", text: $quantity)
                        .keyboardType(.numberPad)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Quantity")
                    Picker("Location", selection: $locationID) {
                        Text("None").tag(Optional<UUID>.none)
                        ForEach(library.orderedLocations) { location in
                            Text(location.name).tag(Optional(location.id))
                        }
                    }
                    .accessibilityLabel("Location")
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Notes")
                }

                if kind == .cutting {
                    Section("Technique") {
                        DatePicker("Taken", selection: $cuttingTakenAt, displayedComponents: .date)
                        Picker("Wood maturity", selection: $cuttingWoodMaturity) {
                            Text("Not set").tag(Optional<NurseryCuttingWoodMaturity>.none)
                            ForEach(NurseryCuttingWoodMaturity.allCases) { value in
                                Text(value.title).tag(Optional(value))
                            }
                        }
                        Picker("Base technique", selection: $cuttingBaseTechnique) {
                            Text("Not set").tag(Optional<NurseryCuttingBaseTechnique>.none)
                            ForEach(NurseryCuttingBaseTechnique.allCases) { value in
                                Text(value.title).tag(Optional(value))
                            }
                        }
                        Picker("Structure", selection: $cuttingStructure) {
                            Text("Not set").tag(Optional<NurseryCuttingStructure>.none)
                            ForEach(NurseryCuttingStructure.allCases) { value in
                                Text(value.title).tag(Optional(value))
                            }
                        }
                    }
                } else {
                    Section("Technique") {
                        DatePicker("Started", selection: $airLayerStartedAt, displayedComponents: .date)
                        Picker("Method", selection: $airLayerMethod) {
                            ForEach(NurseryAirLayerMethod.allCases) { value in
                                Text(value.title).tag(Optional(value))
                            }
                        }
                    }
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("New \(kind.singularTitle)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { create() }
                        .fontWeight(.semibold)
                        .disabled(!canCreate)
                }
            }
            .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
            .onChange(of: parentTreeID) { _, newValue in
                applyParentTree(newValue)
            }
        }
    }

    private func applyParentTree(_ id: UUID?) {
        guard let id, let tree = library.tree(id: id) else { return }
        botanicalName = tree.botanicalName
        if commonName.isEmpty {
            commonName = tree.bonsaiName
        }
    }

    private func create() {
        errorMessage = nil
        let qty = Int(quantity.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 1
        var botanical = botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
        if botanical.isEmpty, let parentTreeID, let tree = library.tree(id: parentTreeID) {
            botanical = tree.botanicalName
        }
        guard let project = library.addNurseryPropagationProject(
            kind: kind,
            botanicalName: botanical,
            commonName: commonName,
            parentTreeID: parentTreeID,
            quantity: qty,
            locationID: locationID,
            notes: notes,
            cuttingTakenAt: kind == .cutting ? cuttingTakenAt : nil,
            cuttingWoodMaturity: kind == .cutting ? cuttingWoodMaturity : nil,
            cuttingBaseTechnique: kind == .cutting ? cuttingBaseTechnique : nil,
            cuttingStructure: kind == .cutting ? cuttingStructure : nil,
            airLayerStartedAt: kind == .airLayer ? airLayerStartedAt : nil,
            airLayerMethod: kind == .airLayer ? airLayerMethod : nil
        ) else {
            errorMessage = kind == .airLayer
                ? "Choose a mother plant."
                : "Enter a botanical name."
            return
        }
        onCreated(project.id)
        dismiss()
    }
}

#Preview {
    NewNurseryPropagationView(kind: .cutting, onCreated: { _ in })
        .environment(DemoLibrary.preview)
}
