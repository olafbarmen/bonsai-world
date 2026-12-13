//
//  NewSoilStockView.swift
//  Bonsai World
//
//  Add Soil stock — Mac AddSoilStockView field labels.
//

import SwiftUI

struct NewSoilStockView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    var onCreated: ((UUID) -> Void)? = nil

    @State private var componentID: UUID?
    @State private var brand = ""
    @State private var supplier = ""
    @State private var notes = ""
    @State private var grainSize = SoilGrainSize()
    @State private var bagSizeLiters: Double = 14
    @State private var bagCount: Double = 1
    @State private var openBagRemainingLiters: Double = 0
    @State private var minimumStockLiters: Double = 0
    @State private var purchasePricePerBag: Double = 0
    @State private var batchReference = ""
    @State private var errorMessage: String?

    private var catalog: [SoilComponent] {
        library.referenceCatalog.soilComponents
            .filter(\.isActive)
            .sorted {
                if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
                return $0.name.localizedStandardCompare($1.name) == .orderedAscending
            }
    }

    private var estimated: Double {
        max(0, bagCount) * max(0, bagSizeLiters) + max(0, openBagRemainingLiters)
    }

    private var canSave: Bool {
        componentID != nil && bagSizeLiters > 0 && bagCount >= 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Material", selection: $componentID) {
                        Text("Select material").tag(Optional<UUID>.none)
                        ForEach(catalog) { component in
                            Text(component.name).tag(Optional(component.id))
                        }
                    }
                    if catalog.isEmpty {
                        Text("Add soil types in Settings → Reference Data → Soil Components.")
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Catalog")
                }

                Section("Grain size") {
                    Picker("Grain size", selection: $grainSize.band) {
                        ForEach(SoilGrainSizeBand.allCases) { band in
                            Text(band.title).tag(band)
                        }
                    }
                    .onChange(of: grainSize.band) { _, band in
                        grainSize.applyBand(band)
                    }
                    if grainSize.band == .custom {
                        LabeledContent("Minimum mm") {
                            TextField("Minimum mm", value: $grainSize.minimumMillimetres, format: .number)
                                .multilineTextAlignment(.trailing)
                                .keyboardType(.decimalPad)
                        }
                        LabeledContent("Maximum mm") {
                            TextField("Maximum mm", value: $grainSize.maximumMillimetres, format: .number)
                                .multilineTextAlignment(.trailing)
                                .keyboardType(.decimalPad)
                        }
                    }
                    TextField("Particle notes (optional)", text: $grainSize.particleNotes)
                }

                Section("Bags") {
                    LabeledContent("Bag size (L)") {
                        TextField("Bag size (L)", value: $bagSizeLiters, format: .number)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                    }
                    LabeledContent("Number of bags") {
                        TextField("Number of bags", value: $bagCount, format: .number)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                    }
                    LabeledContent("Open bag remaining (L)") {
                        TextField("Open bag remaining (L)", value: $openBagRemainingLiters, format: .number)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                    }
                    Text("Estimated \(estimated.formatted(.number.precision(.fractionLength(0...1)))) L")
                        .foregroundStyle(.secondary)
                    LabeledContent("Minimum stock (L)") {
                        TextField("Minimum stock (L)", value: $minimumStockLiters, format: .number)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                    }
                }

                Section("Optional") {
                    TextField("Brand", text: $brand)
                    TextField("Supplier", text: $supplier)
                    TextField("Batch / reference", text: $batchReference)
                    LabeledContent("Price per bag") {
                        TextField("Price per bag", value: $purchasePricePerBag, format: .number)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                    }
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("Add Soil")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { save() }
                        .disabled(!canSave)
                }
            }
            .alert("Could Not Add Soil", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func save() {
        guard let componentID else {
            errorMessage = MobileSoilStockError.missingComponent.localizedDescription
            return
        }
        let item = SoilStockItem(
            componentID: componentID,
            brand: brand,
            supplier: supplier,
            batchReference: batchReference,
            notes: notes,
            grainSize: grainSize,
            bagSizeLiters: bagSizeLiters,
            bagCount: bagCount,
            openBagRemainingLiters: openBagRemainingLiters,
            minimumStockLiters: minimumStockLiters,
            purchasePricePerBag: purchasePricePerBag == 0 ? nil : purchasePricePerBag
        )
        do {
            let created = try library.addSoilStockItem(item)
            onCreated?(created.id)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
