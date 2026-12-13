//
//  AddInventoryStockView.swift
//  Bonsai World
//
//  Add Wire / Tool / Chemical / Consumable / Fertilizer stock line.
//

import SwiftUI

struct AddInventoryStockView: View {
    let kind: InventoryStockKind

    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState
    @Environment(AppSettings.self) private var appSettings
    @Environment(InventoryStockService.self) private var inventoryStock
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(ReferenceDataManager.self) private var referenceDataManager

    @Environment(ImageImportService.self) private var imageImportService

    @State private var draft = NewInventoryStockDraft()
    @State private var toolGroupID: UUID?
    @State private var selectedImageID: UUID?
    @State private var errorMessage: String?
    @State private var newFertilizerDraft: FertilizerTypeDraft?
    @State private var didRestoreFormDraft = false
    @State private var draftSaveTask: Task<Void, Never>?

    private var formDraftKey: String { "add-inventory-stock-\(kind.rawValue)" }

    private var catalogOptions: [(id: UUID, name: String)] {
        switch kind {
        case .wire:
            return referenceData.wire.filter(\.isActive).sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }.map { ($0.id, $0.name) }
        case .tool:
            return []
        case .chemical:
            return referenceData.chemicals.filter(\.isActive).sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }.map { ($0.id, $0.name) }
        case .fertilizer:
            return referenceData.fertilizerTypes.filter(\.isActive).sorted {
                $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending
            }.map { ($0.id, $0.displayName) }
        case .consumable:
            return referenceData.consumables.filter(\.isActive).sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }.map { ($0.id, $0.name) }
        }
    }

    private var priceLabel: String {
        if kind == .fertilizer {
            let unit = draft.fertilizerQuantityUnit ?? .kg
            return "\(unit.priceFieldLabel) (\(appSettings.currency.code))"
        }
        return "\(kind.unitPriceFieldLabel) (\(appSettings.currency.code))"
    }

    private var canSave: Bool {
        let quantityOK = draft.quantity >= 0
        if kind == .wire {
            return draft.catalogItemID != nil && draft.wireRollSize != nil && quantityOK
        }
        if kind == .fertilizer {
            return draft.catalogItemID != nil && draft.fertilizerQuantityUnit != nil && quantityOK
        }
        if kind.usesCatalog {
            return draft.catalogItemID != nil && quantityOK
        }
        return !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && quantityOK
    }

    var body: some View {
        NavigationStack {
            Form {
                if kind == .tool {
                    Section {
                        ToolStockCatalogFields(
                            catalogItemID: $draft.catalogItemID,
                            brand: $draft.brand,
                            toolGroupID: $toolGroupID,
                            toolGroups: referenceData.toolGroups,
                            tools: referenceData.tools,
                            toolBrands: referenceData.toolBrands
                        )
                        if referenceData.tools.isEmpty {
                            Text(kind.catalogEmptyHint)
                                .font(FaloTypography.caption)
                                .foregroundStyle(.secondary)
                        }
                    } header: {
                        Text("Catalog")
                    } footer: {
                        Text("Groups, types, and brands come from Settings → Reference Data. This sheet only records stock.")
                    }
                } else if kind.usesCatalog {
                    Section {
                        HStack {
                            Picker("Type", selection: $draft.catalogItemID) {
                                Text("Select from catalog").tag(Optional<UUID>.none)
                                ForEach(catalogOptions, id: \.id) { option in
                                    Text(option.name).tag(Optional(option.id))
                                }
                            }
                            if kind == .fertilizer {
                                Button {
                                    newFertilizerDraft = referenceDataManager.blankFertilizerTypeDraft()
                                } label: {
                                    Image(systemName: "plus.circle")
                                }
                                .buttonStyle(.borderless)
                                .help("Add a new fertilizer product")
                            }
                        }
                        if catalogOptions.isEmpty {
                            Text(kind.catalogEmptyHint)
                                .font(FaloTypography.caption)
                                .foregroundStyle(.secondary)
                        }
                    } header: {
                        Text("Catalog")
                    } footer: {
                        Text("Types are the Settings database. This sheet only records stock.")
                    }
                } else {
                    Section("Identity") {
                        TextField("Name", text: $draft.name)
                        Text(kind.catalogEmptyHint)
                            .font(FaloTypography.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    if kind == .wire {
                        Picker("Roll size", selection: $draft.wireRollSize) {
                            ForEach(InventoryWireRollSize.allCases) { size in
                                Text(size.title).tag(Optional(size))
                            }
                        }
                        TextField("Rolls", value: $draft.quantity, format: .number)
                        TextField("Minimum rolls", value: $draft.minimumQuantity, format: .number)
                    } else if kind == .fertilizer {
                        Picker("Unit", selection: $draft.fertilizerQuantityUnit) {
                            ForEach(InventoryFertilizerQuantityUnit.allCases) { unit in
                                Text(unit.title).tag(Optional(unit))
                            }
                        }
                        TextField("Quantity", value: $draft.quantity, format: .number)
                        TextField("Minimum quantity", value: $draft.minimumQuantity, format: .number)
                    } else {
                        TextField("Quantity", value: $draft.quantity, format: .number)
                        TextField("Minimum quantity", value: $draft.minimumQuantity, format: .number)
                    }
                    TextField(priceLabel, value: $draft.unitPrice, format: .number)
                } header: {
                    Text("Quantity")
                } footer: {
                    if kind == .wire {
                        Text("One stock line is one roll size. Add another line for the same type if you keep more than one size.")
                    } else if kind == .fertilizer {
                        Text("Choose kg, L, or pack for this line. Price is for that unit.")
                    }
                }

                StockDraftPhotosSection(
                    primaryImageID: $draft.primaryImageID,
                    imageIDs: $draft.imageIDs,
                    selectedImageID: $selectedImageID,
                    onAddImage: addImage,
                    onDropImageFiles: { sources in
                        Task { await importDroppedImages(sources) }
                    }
                )

                Section("Optional") {
                    if kind != .tool {
                        TextField("Brand", text: $draft.brand)
                    }
                    TextField("Supplier", text: $draft.supplier)
                    TextField("Notes", text: $draft.notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .formStyle(.grouped)
            .faloScrollSurface()
            .navigationTitle(kind.addButtonTitle)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        clearFormDraft()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { save() }
                        .disabled(!canSave)
                }
            }
            .sheet(item: $newFertilizerDraft) { fertilizerDraft in
                FertilizerTypeEditorSheet(draft: fertilizerDraft) { created in
                    draft.catalogItemID = created.id
                }
            }
            .alert("Could Not Add Stock", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
            .onAppear {
                if !didRestoreFormDraft {
                    restoreFormDraftIfNeeded()
                    didRestoreFormDraft = true
                }
                applyKindDefaultsIfNeeded()
            }
            .onChange(of: draft) { _, _ in scheduleFormDraftSave() }
            .saveWhenLibraryCloses { flushFormDraftNow() }
        }
        .frame(minWidth: 420, minHeight: 480)
    }

    private func addImage() {
        Task {
            guard let asset = try? await imageImportService.importGalleryImageFromFinder() else { return }
            attach(asset)
        }
    }

    private func importDroppedImages(_ sources: [ImageDropSource]) async {
        for source in sources {
            guard let asset = try? await imageImportService.importImage(from: source, asPrimary: false) else { continue }
            attach(asset)
        }
    }

    private func attach(_ asset: ImageAsset) {
        if !draft.imageIDs.contains(asset.id) {
            draft.imageIDs.append(asset.id)
        }
        if draft.primaryImageID == nil {
            draft.primaryImageID = asset.id
        }
        selectedImageID = asset.id
    }

    private func save() {
        do {
            let created = try inventoryStock.addItem(kind: kind, from: draft)
            clearFormDraft()
            appState.selectedInventoryStockID = created.id
            appState.dismissInventoryStockEditor()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func applyKindDefaultsIfNeeded() {
        if kind == .wire, draft.wireRollSize == nil {
            draft.wireRollSize = .grams100
        }
        if kind == .fertilizer, draft.fertilizerQuantityUnit == nil {
            draft.fertilizerQuantityUnit = .kg
        }
    }

    private func scheduleFormDraftSave() {
        draftSaveTask?.cancel()
        draftSaveTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 800_000_000)
            guard !Task.isCancelled else { return }
            FormDraftStore.save(makeFormDraftPayload(), key: formDraftKey)
        }
    }

    private func flushFormDraftNow() {
        draftSaveTask?.cancel()
        draftSaveTask = nil
        FormDraftStore.save(makeFormDraftPayload(), key: formDraftKey)
    }

    private func clearFormDraft() {
        draftSaveTask?.cancel()
        FormDraftStore.clear(key: formDraftKey)
    }

    private func makeFormDraftPayload() -> AddInventoryStockFormDraftPayload {
        AddInventoryStockFormDraftPayload(
            catalogItemID: draft.catalogItemID,
            name: draft.name,
            brand: draft.brand,
            supplier: draft.supplier,
            notes: draft.notes,
            quantity: draft.quantity,
            minimumQuantity: draft.minimumQuantity,
            wireRollSizeRaw: draft.wireRollSize?.rawValue,
            fertilizerQuantityUnitRaw: draft.fertilizerQuantityUnit?.rawValue,
            unitPrice: draft.unitPrice,
            primaryImageID: draft.primaryImageID,
            imageIDs: draft.imageIDs
        )
    }

    private func restoreFormDraftIfNeeded() {
        guard let saved = FormDraftStore.load(AddInventoryStockFormDraftPayload.self, key: formDraftKey) else {
            return
        }
        draft.catalogItemID = saved.catalogItemID
        draft.name = saved.name
        draft.brand = saved.brand
        draft.supplier = saved.supplier
        draft.notes = saved.notes
        draft.quantity = saved.quantity
        draft.minimumQuantity = saved.minimumQuantity
        if let raw = saved.wireRollSizeRaw {
            draft.wireRollSize = InventoryWireRollSize(rawValue: raw)
        }
        if let raw = saved.fertilizerQuantityUnitRaw {
            draft.fertilizerQuantityUnit = InventoryFertilizerQuantityUnit(rawValue: raw)
        }
        draft.unitPrice = saved.unitPrice
        draft.primaryImageID = saved.primaryImageID
        draft.imageIDs = saved.imageIDs
        selectedImageID = saved.primaryImageID ?? saved.imageIDs.first
        if kind == .tool {
            toolGroupID = ToolStockCatalogFields.groupID(
                forCatalogItemID: draft.catalogItemID,
                tools: referenceData.tools
            )
        }
    }
}
