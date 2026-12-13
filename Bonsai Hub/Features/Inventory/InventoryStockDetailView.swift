//
//  InventoryStockDetailView.swift
//  Bonsai World
//

import SwiftUI

struct InventoryStockDetailView: View {
    let kind: InventoryStockKind

    @Environment(AppState.self) private var appState
    @Environment(AppSettings.self) private var appSettings
    @Environment(InventoryStockService.self) private var inventoryStock
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(ImageImportService.self) private var imageImportService

    @State private var draft: InventoryStockItem?
    @State private var toolGroupID: UUID?
    @State private var errorMessage: String?
    @State private var selectedPhotoID: UUID?

    private var item: InventoryStockItem? {
        guard let id = appState.selectedInventoryStockID,
              let item = inventoryStock.item(id: id),
              item.kind == kind
        else { return nil }
        return item
    }

    private var isEditing: Bool { appState.inventoryStockDetailInteractionMode.isEditing }

    var body: some View {
        Group {
            if let item {
                content(for: item)
            } else {
                ContentUnavailableView(
                    "Select an item",
                    systemImage: kind.systemImage,
                    description: Text("Choose a stock line from the list.")
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BonsaiWorldColors.canvas)
        .onAppear {
            consumePendingEdit()
        }
        .onChange(of: appState.selectedInventoryStockID) { _, _ in
            draft = nil
            selectedPhotoID = nil
            appState.inventoryStockDetailInteractionMode = .viewing
            consumePendingEdit()
        }
        .onChange(of: appState.pendingInventoryStockEditID) { _, _ in
            consumePendingEdit()
        }
        .onChange(of: appState.pendingInventoryStockQuickAction) { _, request in
            guard let request else { return }
            handle(request.command)
            appState.clearPendingInventoryStockQuickAction()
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
            "Delete stock line?",
            isPresented: Binding(
                get: { appState.wantsConfirmDeleteInventoryStock },
                set: { appState.wantsConfirmDeleteInventoryStock = $0 }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                confirmDelete()
            }
            Button("Cancel", role: .cancel) {
                appState.wantsConfirmDeleteInventoryStock = false
            }
        } message: {
            Text("Removes this line from inventory. Photos stay in the library.")
        }
    }

    private var catalogTypeOptions: [(id: UUID, name: String)] {
        switch kind {
        case .wire:
            return referenceData.wire.filter(\.isActive).sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }.map { ($0.id, $0.name) }
        case .tool:
            return referenceData.tools.filter(\.isActive).sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }.map { ($0.id, $0.name) }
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

    @ViewBuilder
    private func content(for item: InventoryStockItem) -> some View {
        let displayed = draft ?? item
        let title = InventoryStockPresentation.title(for: displayed, referenceData: referenceData)

        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                identity(title: title, item: displayed, liveItem: item)
                inventory(displayed)
            }
            .padding(FaloSpacing.medium)
        }
        .faloScrollSurface()
        .navigationTitle(title)
    }

    @ViewBuilder
    private func identity(title: String, item: InventoryStockItem, liveItem: InventoryStockItem) -> some View {
        DetailCard(title: "Identity") {
            PotIdentityPhotosSection(
                imageIDs: liveItem.imageIDs,
                primaryImageID: liveItem.primaryImageID,
                selectedImageID: $selectedPhotoID,
                onAddImage: { addImage(to: liveItem) },
                onDropImageFiles: { sources in
                    Task { await importDroppedImages(sources, to: liveItem) }
                },
                onSetPrimary: { id in try? inventoryStock.setPrimaryImage(itemID: liveItem.id, imageID: id) },
                onRemove: { id in
                    try? inventoryStock.removeImage(itemID: liveItem.id, imageID: id)
                    if selectedPhotoID == id {
                        selectedPhotoID = inventoryStock.item(id: liveItem.id)?.listImageID
                    }
                }
            )

            if isEditing, var draft {
                if kind == .tool {
                    ToolStockCatalogFields(
                        catalogItemID: Binding(
                            get: { draft.catalogItemID },
                            set: { draft.catalogItemID = $0; self.draft = draft }
                        ),
                        brand: Binding(
                            get: { draft.brand },
                            set: { draft.brand = $0; self.draft = draft }
                        ),
                        toolGroupID: $toolGroupID,
                        toolGroups: referenceData.toolGroups,
                        tools: referenceData.tools,
                        toolBrands: referenceData.toolBrands
                    )
                } else if kind.usesCatalog {
                    Picker("Type", selection: Binding(
                        get: { draft.catalogItemID },
                        set: { draft.catalogItemID = $0; self.draft = draft }
                    )) {
                        Text("Select from catalog").tag(Optional<UUID>.none)
                        ForEach(catalogTypeOptions, id: \.id) { option in
                            Text(option.name).tag(Optional(option.id))
                        }
                    }
                } else {
                    TextField("Name", text: Binding(
                        get: { draft.name },
                        set: { draft.name = $0; self.draft = draft }
                    ))
                }
                if kind != .tool {
                    TextField("Brand (optional)", text: Binding(
                        get: { draft.brand },
                        set: { draft.brand = $0; self.draft = draft }
                    ))
                }
                TextField("Supplier (optional)", text: Binding(
                    get: { draft.supplier },
                    set: { draft.supplier = $0; self.draft = draft }
                ))
                TextField("Notes", text: Binding(
                    get: { draft.notes },
                    set: { draft.notes = $0; self.draft = draft }
                ), axis: .vertical)
                .lineLimit(2...5)
            } else {
                if kind == .tool {
                    DetailLabeledRow(label: "Tool Group", value: toolGroupName(for: item))
                    DetailLabeledRow(label: "Type", value: title)
                } else {
                    DetailLabeledRow(label: kind.usesCatalog ? "Type" : "Name", value: title)
                }
                DetailLabeledRow(label: "Brand", value: item.brand)
                DetailLabeledRow(label: "Supplier", value: item.supplier)
                DetailLabeledRow(label: "Notes", value: item.notes)
            }
        }
    }

    @ViewBuilder
    private func inventory(_ item: InventoryStockItem) -> some View {
        DetailCard(title: "Inventory") {
            if isEditing, var draft {
                if kind == .wire {
                    inventoryLabeledPicker("Roll size") {
                        Picker("Roll size", selection: Binding(
                            get: { draft.wireRollSize },
                            set: { draft.wireRollSize = $0; self.draft = draft }
                        )) {
                            ForEach(InventoryWireRollSize.allCases) { size in
                                Text(size.title).tag(Optional(size))
                            }
                        }
                        .labelsHidden()
                    }
                    DetailEditableNumberRow(
                        label: "Rolls",
                        value: Binding(
                            get: { draft.quantity },
                            set: { draft.quantity = $0; self.draft = draft }
                        ),
                        help: "How many rolls you have of this size"
                    )
                    DetailEditableNumberRow(
                        label: "Minimum rolls",
                        value: Binding(
                            get: { draft.minimumQuantity },
                            set: { draft.minimumQuantity = $0; self.draft = draft }
                        ),
                        help: "Low-stock warning when rolls fall below this"
                    )
                } else if kind == .fertilizer {
                    inventoryLabeledPicker("Unit") {
                        Picker("Unit", selection: Binding(
                            get: { draft.fertilizerQuantityUnit },
                            set: { draft.fertilizerQuantityUnit = $0; self.draft = draft }
                        )) {
                            ForEach(InventoryFertilizerQuantityUnit.allCases) { unit in
                                Text(unit.title).tag(Optional(unit))
                            }
                        }
                        .labelsHidden()
                    }
                    DetailEditableNumberRow(
                        label: "Quantity",
                        value: Binding(
                            get: { draft.quantity },
                            set: { draft.quantity = $0; self.draft = draft }
                        ),
                        help: "Total amount you have in the unit above (e.g. 5 for a 5 kg bag)"
                    )
                    DetailEditableNumberRow(
                        label: "Minimum quantity",
                        value: Binding(
                            get: { draft.minimumQuantity },
                            set: { draft.minimumQuantity = $0; self.draft = draft }
                        ),
                        help: "Low-stock warning when quantity falls below this"
                    )
                } else {
                    DetailEditableNumberRow(
                        label: "Quantity",
                        value: Binding(
                            get: { draft.quantity },
                            set: { draft.quantity = $0; self.draft = draft }
                        )
                    )
                    DetailEditableNumberRow(
                        label: "Minimum quantity",
                        value: Binding(
                            get: { draft.minimumQuantity },
                            set: { draft.minimumQuantity = $0; self.draft = draft }
                        ),
                        help: "Low-stock warning when quantity falls below this"
                    )
                }
                DetailEditableNumberRow(
                    label: "\(draft.resolvedUnitPriceFieldLabel) (\(appSettings.currency.code))",
                    value: Binding(
                        get: { draft.unitPrice ?? 0 },
                        set: { draft.unitPrice = $0 == 0 ? nil : $0; self.draft = draft }
                    ),
                    help: "Optional unit price for stock value"
                )
            } else if kind == .wire {
                DetailLabeledRow(label: "Roll size", value: item.wireRollSize?.title ?? "")
                DetailLabeledRow(
                    label: "Rolls",
                    value: item.quantity.formatted(.number.precision(.fractionLength(0...2)))
                )
                DetailLabeledRow(
                    label: "Minimum rolls",
                    value: item.minimumQuantity.formatted(.number.precision(.fractionLength(0...2)))
                )
                DetailLabeledRow(
                    label: item.resolvedUnitPriceFieldLabel,
                    value: formattedPrice(item.unitPrice)
                )
                DetailLabeledRow(label: "Line value", value: formattedPrice(item.stockValue))
                DetailLabeledRow(label: "Status", value: item.stockStatusTitle)
            } else if kind == .fertilizer {
                DetailLabeledRow(label: "Unit", value: item.fertilizerQuantityUnit?.title ?? "")
                DetailLabeledRow(
                    label: "Quantity",
                    value: item.quantity.formatted(.number.precision(.fractionLength(0...2)))
                )
                DetailLabeledRow(
                    label: "Minimum",
                    value: item.minimumQuantity.formatted(.number.precision(.fractionLength(0...2)))
                )
                DetailLabeledRow(
                    label: item.resolvedUnitPriceFieldLabel,
                    value: formattedPrice(item.unitPrice)
                )
                DetailLabeledRow(label: "Line value", value: formattedPrice(item.stockValue))
                DetailLabeledRow(label: "Status", value: item.stockStatusTitle)
            } else {
                DetailLabeledRow(
                    label: "Quantity",
                    value: item.quantity.formatted(.number.precision(.fractionLength(0...2)))
                )
                DetailLabeledRow(
                    label: "Minimum",
                    value: item.minimumQuantity.formatted(.number.precision(.fractionLength(0...2)))
                )
                DetailLabeledRow(
                    label: item.resolvedUnitPriceFieldLabel,
                    value: formattedPrice(item.unitPrice)
                )
                DetailLabeledRow(label: "Line value", value: formattedPrice(item.stockValue))
                DetailLabeledRow(label: "Status", value: item.stockStatusTitle)
            }
        }
    }

    private func formattedPrice(_ amount: Double?) -> String {
        guard let amount else { return "" }
        return CurrencyFormatting.string(Decimal(amount), currency: appSettings.currency)
    }

    private func addImage(to item: InventoryStockItem) {
        Task {
            guard let asset = try? await imageImportService.importGalleryImageFromFinder() else { return }
            attach(asset, to: item)
        }
    }

    private func importDroppedImages(_ sources: [ImageDropSource], to item: InventoryStockItem) async {
        var current = item
        for source in sources {
            guard let asset = try? await imageImportService.importImage(from: source, asPrimary: false) else { continue }
            attach(asset, to: current)
            current = inventoryStock.item(id: item.id) ?? current
        }
    }

    private func attach(_ asset: ImageAsset, to item: InventoryStockItem) {
        if item.primaryImageID == nil {
            try? inventoryStock.setPrimaryImage(itemID: item.id, imageID: asset.id)
        } else {
            var updated = item
            if !updated.imageIDs.contains(asset.id) {
                updated.imageIDs.append(asset.id)
            }
            _ = try? inventoryStock.updateItem(updated)
        }
        selectedPhotoID = asset.id
    }

    private func inventoryLabeledPicker<Content: View>(
        _ label: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text(label)
                .font(FaloCardTypography.fieldLabel)
                .foregroundStyle(.secondary)
            content()
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }

    private func consumePendingEdit() {
        guard let pending = appState.pendingInventoryStockEditID,
              let item,
              item.id == pending
        else { return }
        beginEditing(item)
        appState.clearPendingInventoryStockEdit()
    }

    private func handle(_ command: StockDetailQuickActionCommand) {
        switch command {
        case .edit:
            guard let item else { return }
            beginEditing(item)
        case .finish:
            finishEditing()
        }
    }

    private func beginEditing(_ item: InventoryStockItem) {
        draft = item
        if kind == .tool {
            toolGroupID = ToolStockCatalogFields.groupID(
                forCatalogItemID: item.catalogItemID,
                tools: referenceData.tools
            )
        }
        appState.inventoryStockDetailInteractionMode = .editing
    }

    private func toolGroupName(for item: InventoryStockItem) -> String {
        guard let catalogID = item.catalogItemID,
              let tool = referenceData.tool(id: catalogID),
              let groupID = tool.groupID,
              let group = referenceData.toolGroup(id: groupID)
        else { return "" }
        return group.name
    }

    private func finishEditing() {
        guard let draft else {
            appState.inventoryStockDetailInteractionMode = .viewing
            return
        }
        do {
            _ = try inventoryStock.updateItem(draft)
            self.draft = nil
            appState.inventoryStockDetailInteractionMode = .viewing
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func confirmDelete() {
        guard let id = appState.selectedInventoryStockID else {
            appState.wantsConfirmDeleteInventoryStock = false
            return
        }
        do {
            try inventoryStock.deleteItem(id: id)
            draft = nil
            selectedPhotoID = nil
            appState.selectedInventoryStockID = nil
            appState.pendingInventoryStockEditID = nil
            appState.inventoryStockDetailInteractionMode = .viewing
            appState.wantsConfirmDeleteInventoryStock = false
        } catch {
            appState.wantsConfirmDeleteInventoryStock = false
            errorMessage = error.localizedDescription
        }
    }
}
