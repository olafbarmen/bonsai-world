//
//  SoilStockProfileView.swift
//  Bonsai World
//
//  Edit Soil stock — permanent labels (Mac Edit Soil parity).
//

import SwiftUI

struct SoilStockProfileView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    let itemID: UUID

    @State private var draft: SoilStockItem?
    @State private var errorMessage: String?
    @State private var confirmDelete = false
    @State private var didLoad = false

    private var liveItem: SoilStockItem? { library.soilStockItem(id: itemID) }

    var body: some View {
        Group {
            if draft != nil || liveItem != nil {
                form
            } else {
                ContentUnavailableView("Soil stock not found", systemImage: "square.stack.3d.up")
            }
        }
        .onAppear { loadIfNeeded() }
    }

    private var form: some View {
        Form {
            Section("Identity") {
                LabeledContent("Material") {
                    Text(library.soilComponentName(for: draft?.componentID ?? liveItem!.componentID))
                }
                TextField("Brand", text: brandBinding)
                TextField("Supplier", text: supplierBinding)
                TextField("Notes", text: notesBinding, axis: .vertical)
                    .lineLimit(2...5)
            }

            Section("Inventory") {
                LabeledContent("Bag size (L)") {
                    TextField("Bag size (L)", value: bagSizeBinding, format: .number)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.decimalPad)
                }
                LabeledContent("Bags") {
                    TextField("Bags", value: bagCountBinding, format: .number)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.decimalPad)
                }
                LabeledContent("Open bag remaining (L)") {
                    TextField("Open bag remaining (L)", value: openBagBinding, format: .number)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.decimalPad)
                }
                LabeledContent("Minimum stock (L)") {
                    TextField("Minimum stock (L)", value: minimumBinding, format: .number)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.decimalPad)
                }
                if let draft {
                    Text("Estimated \(draft.estimatedVolumeLiters.formatted(.number.precision(.fractionLength(0...1)))) L")
                        .foregroundStyle(.secondary)
                }
            }

            Section("Purchase information") {
                TextField("Batch / reference", text: batchBinding)
                LabeledContent("Price per bag") {
                    TextField("Price per bag", value: priceBinding, format: .number)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.decimalPad)
                }
            }

            Section("Properties") {
                if draft != nil {
                    Picker("Grain size", selection: grainBandBinding) {
                        ForEach(SoilGrainSizeBand.allCases) { band in
                            Text(band.title).tag(band)
                        }
                    }
                    TextField("Particle notes", text: particleNotesBinding)
                }
            }

            Section {
                Button("Delete", role: .destructive) { confirmDelete = true }
            }
        }
        .navigationTitle(
            library.soilComponentName(for: draft?.componentID ?? liveItem?.componentID ?? UUID())
        )
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
            }
        }
        .alert("Could Not Update Stock", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
        .confirmationDialog(
            "Delete this soil stock line?",
            isPresented: $confirmDelete,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                library.deleteSoilStockItem(id: itemID)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var brandBinding: Binding<String> {
        Binding(get: { draft?.brand ?? "" }, set: { draft?.brand = $0 })
    }

    private var supplierBinding: Binding<String> {
        Binding(get: { draft?.supplier ?? "" }, set: { draft?.supplier = $0 })
    }

    private var notesBinding: Binding<String> {
        Binding(get: { draft?.notes ?? "" }, set: { draft?.notes = $0 })
    }

    private var batchBinding: Binding<String> {
        Binding(get: { draft?.batchReference ?? "" }, set: { draft?.batchReference = $0 })
    }

    private var bagSizeBinding: Binding<Double> {
        Binding(get: { draft?.bagSizeLiters ?? 0 }, set: { draft?.bagSizeLiters = $0 })
    }

    private var bagCountBinding: Binding<Double> {
        Binding(get: { draft?.bagCount ?? 0 }, set: { draft?.bagCount = $0 })
    }

    private var openBagBinding: Binding<Double> {
        Binding(get: { draft?.openBagRemainingLiters ?? 0 }, set: { draft?.openBagRemainingLiters = $0 })
    }

    private var minimumBinding: Binding<Double> {
        Binding(get: { draft?.minimumStockLiters ?? 0 }, set: { draft?.minimumStockLiters = $0 })
    }

    private var priceBinding: Binding<Double> {
        Binding(
            get: { draft?.purchasePricePerBag ?? 0 },
            set: { draft?.purchasePricePerBag = $0 == 0 ? nil : $0 }
        )
    }

    private var grainBandBinding: Binding<SoilGrainSizeBand> {
        Binding(
            get: { draft?.grainSize.band ?? .from2to4mm },
            set: { band in
                draft?.grainSize.applyBand(band)
            }
        )
    }

    private var particleNotesBinding: Binding<String> {
        Binding(
            get: { draft?.grainSize.particleNotes ?? "" },
            set: { draft?.grainSize.particleNotes = $0 }
        )
    }

    private func loadIfNeeded() {
        guard !didLoad, let liveItem else { return }
        draft = liveItem
        didLoad = true
    }

    private func save() {
        guard let draft else { return }
        do {
            try library.updateSoilStockItem(draft)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
