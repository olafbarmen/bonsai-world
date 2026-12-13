//
//  SoilStockDetailView.swift
//  Bonsai World
//

import SwiftUI

struct SoilStockDetailView: View {
    @Environment(AppState.self) private var appState
    @Environment(SoilStockService.self) private var soilStock
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(ImageImportService.self) private var imageImportService

    @State private var draft: SoilStockItem?
    @State private var errorMessage: String?
    @State private var selectedPhotoID: UUID?

    private var item: SoilStockItem? {
        guard let id = appState.selectedSoilStockID else { return nil }
        return soilStock.item(id: id)
    }

    private var isEditing: Bool { appState.soilStockDetailInteractionMode.isEditing }

    var body: some View {
        Group {
            if let item {
                content(for: item)
            } else {
                ContentUnavailableView(
                    "Select a material",
                    systemImage: "square.stack.3d.up",
                    description: Text("Choose a soil stock line from the list.")
                )
            }
        }
        .onChange(of: appState.selectedSoilStockID) { _, _ in
            draft = nil
            selectedPhotoID = nil
            appState.soilStockDetailInteractionMode = .viewing
        }
        .onChange(of: appState.pendingSoilStockQuickAction) { _, request in
            guard let request else { return }
            handle(request.command)
            appState.clearPendingSoilStockQuickAction()
        }
        .alert("Could Not Update Stock", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    @ViewBuilder
    private func content(for item: SoilStockItem) -> some View {
        let name = referenceData.soilComponent(id: item.componentID)?.name ?? "Unknown material"
        let displayed = draft ?? item

        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                identity(name: name, item: displayed, liveItem: item)
                inventory(displayed)
                purchase(displayed)
                properties(displayed)
                history(item)
            }
            .padding(FaloSpacing.medium)
        }
        .faloScrollSurface()
        .navigationTitle(name)
    }

    @ViewBuilder
    private func identity(name: String, item: SoilStockItem, liveItem: SoilStockItem) -> some View {
        DetailCard(title: "Identity") {
            PotIdentityPhotosSection(
                imageIDs: liveItem.imageIDs,
                primaryImageID: liveItem.primaryImageID,
                selectedImageID: $selectedPhotoID,
                onAddImage: { addImage(to: liveItem) },
                onDropImageFiles: { sources in
                    Task { await importDroppedImages(sources, to: liveItem) }
                },
                onSetPrimary: { id in try? soilStock.setPrimaryImage(itemID: liveItem.id, imageID: id) },
                onRemove: { id in
                    try? soilStock.removeImage(itemID: liveItem.id, imageID: id)
                    if selectedPhotoID == id {
                        selectedPhotoID = soilStock.item(id: liveItem.id)?.listImageID
                    }
                }
            )

            DetailLabeledRow(label: "Material", value: name)
            if isEditing, var draft {
                DetailEditableTextRow(
                    label: "Brand",
                    text: Binding(
                        get: { draft.brand },
                        set: { draft.brand = $0; self.draft = draft }
                    )
                )
                DetailEditableTextRow(
                    label: "Supplier",
                    text: Binding(
                        get: { draft.supplier },
                        set: { draft.supplier = $0; self.draft = draft }
                    )
                )
                DetailEditableTextRow(
                    label: "Notes",
                    text: Binding(
                        get: { draft.notes },
                        set: { draft.notes = $0; self.draft = draft }
                    )
                )
            } else {
                DetailLabeledRow(label: "Grain size", value: item.grainSize.displayTitle)
                DetailLabeledRow(label: "Brand", value: item.brand)
                DetailLabeledRow(label: "Supplier", value: item.supplier)
                DetailLabeledRow(label: "Notes", value: item.notes)
            }
        }
    }

    @ViewBuilder
    private func inventory(_ item: SoilStockItem) -> some View {
        DetailCard(title: "Inventory") {
            if isEditing, var draft {
                DetailEditableNumberRow(
                    label: "Bag size (L)",
                    value: Binding(
                        get: { draft.bagSizeLiters },
                        set: { draft.bagSizeLiters = $0; self.draft = draft }
                    )
                )
                DetailEditableNumberRow(
                    label: "Bags",
                    value: Binding(
                        get: { draft.bagCount },
                        set: { draft.bagCount = $0; self.draft = draft }
                    )
                )
                DetailEditableNumberRow(
                    label: "Open bag remaining (L)",
                    value: Binding(
                        get: { draft.openBagRemainingLiters },
                        set: { draft.openBagRemainingLiters = $0; self.draft = draft }
                    ),
                    help: "Optional — liters left in an opened bag"
                )
                DetailEditableNumberRow(
                    label: "Minimum stock (L)",
                    value: Binding(
                        get: { draft.minimumStockLiters },
                        set: { draft.minimumStockLiters = $0; self.draft = draft }
                    ),
                    help: "Low-stock warning when estimated volume falls below this"
                )
                Text("Estimated \(SoilVolumeFormat.liters(draft.estimatedVolumeLiters))")
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
            } else {
                DetailLabeledRow(label: "Bags", value: SoilVolumeFormat.bags(item.bagCount))
                DetailLabeledRow(label: "Bag size", value: "\(SoilVolumeFormat.liters(item.bagSizeLiters)) / bag")
                if item.openBagRemainingLiters > 0 {
                    DetailLabeledRow(label: "Open bag", value: SoilVolumeFormat.liters(item.openBagRemainingLiters))
                }
                DetailLabeledRow(label: "Estimated", value: SoilVolumeFormat.liters(item.estimatedVolumeLiters))
                DetailLabeledRow(
                    label: "Last actual count",
                    value: item.lastActualVolumeLiters.map(SoilVolumeFormat.liters) ?? ""
                )
                DetailLabeledRow(
                    label: "Last stocktake",
                    value: item.lastStocktakeDate.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? ""
                )
                DetailLabeledRow(label: "Minimum stock", value: SoilVolumeFormat.liters(item.minimumStockLiters))
                DetailLabeledRow(label: "Status", value: item.stockStatusTitle)
            }
        }
    }

    @ViewBuilder
    private func purchase(_ item: SoilStockItem) -> some View {
        DetailCard(title: "Purchase information") {
            if isEditing, var draft {
                DetailEditableTextRow(
                    label: "Batch / reference",
                    text: Binding(
                        get: { draft.batchReference },
                        set: { draft.batchReference = $0; self.draft = draft }
                    )
                )
                DetailEditableNumberRow(
                    label: "Price per bag",
                    value: Binding(
                        get: { draft.purchasePricePerBag ?? 0 },
                        set: { draft.purchasePricePerBag = $0 == 0 ? nil : $0; self.draft = draft }
                    )
                )
            } else {
                DetailLabeledRow(label: "Supplier", value: item.supplier)
                DetailLabeledRow(
                    label: "Price per bag",
                    value: item.purchasePricePerBag.map { $0.formatted(.number.precision(.fractionLength(0...2))) } ?? ""
                )
                DetailLabeledRow(
                    label: "Purchase date",
                    value: item.purchaseDate.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? ""
                )
                DetailLabeledRow(label: "Batch", value: item.batchReference)
            }
        }
    }

    @ViewBuilder
    private func properties(_ item: SoilStockItem) -> some View {
        DetailCard(title: "Properties") {
            if isEditing, var draft {
                Picker("Grain size", selection: Binding(
                    get: { draft.grainSize.band },
                    set: { draft.grainSize.applyBand($0); self.draft = draft }
                )) {
                    ForEach(SoilGrainSizeBand.allCases) { band in
                        Text(band.title).tag(band)
                    }
                }
                if draft.grainSize.band == .custom {
                    DetailEditableNumberRow(
                        label: "Min mm",
                        value: Binding(
                            get: { draft.grainSize.minimumMillimetres },
                            set: { draft.grainSize.minimumMillimetres = $0; self.draft = draft }
                        )
                    )
                    DetailEditableNumberRow(
                        label: "Max mm",
                        value: Binding(
                            get: { draft.grainSize.maximumMillimetres },
                            set: { draft.grainSize.maximumMillimetres = $0; self.draft = draft }
                        )
                    )
                }
                DetailEditableTextRow(
                    label: "Particle notes",
                    text: Binding(
                        get: { draft.grainSize.particleNotes },
                        set: { draft.grainSize.particleNotes = $0; self.draft = draft }
                    )
                )
            } else {
                DetailLabeledRow(label: "Grain size", value: item.grainSize.displayTitle)
                DetailLabeledRow(label: "Particle notes", value: item.grainSize.particleNotes)
            }
        }
    }

    @ViewBuilder
    private func history(_ item: SoilStockItem) -> some View {
        DetailCard(title: "Stocktake history") {
            if item.stocktakes.isEmpty {
                Text("No stocktakes recorded yet.")
                    .font(FaloTypography.body)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(item.stocktakes) { record in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(record.date.formatted(date: .abbreviated, time: .omitted))
                            .font(FaloCardTypography.fieldValue)
                        Text("Estimated \(SoilVolumeFormat.liters(record.estimatedVolumeLiters)) · Actual \(SoilVolumeFormat.liters(record.actualVolumeLiters)) · Difference \(SoilVolumeFormat.signedLiters(record.differenceLiters))")
                            .font(FaloTypography.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, FaloSpacing.xSmall)
                    Divider()
                }
            }
        }
    }

    private func addImage(to item: SoilStockItem) {
        Task {
            guard let asset = try? await imageImportService.importGalleryImageFromFinder() else { return }
            attach(asset, to: item)
        }
    }

    private func importDroppedImages(_ sources: [ImageDropSource], to item: SoilStockItem) async {
        var current = item
        for source in sources {
            guard let asset = try? await imageImportService.importImage(from: source, asPrimary: false) else { continue }
            attach(asset, to: current)
            current = soilStock.item(id: item.id) ?? current
        }
    }

    private func attach(_ asset: ImageAsset, to item: SoilStockItem) {
        if item.primaryImageID == nil {
            try? soilStock.setPrimaryImage(itemID: item.id, imageID: asset.id)
        } else {
            var updated = item
            if !updated.imageIDs.contains(asset.id) {
                updated.imageIDs.append(asset.id)
            }
            _ = try? soilStock.updateItem(updated)
        }
        selectedPhotoID = asset.id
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

    private func beginEditing(_ item: SoilStockItem) {
        draft = item
        appState.soilStockDetailInteractionMode = .editing
    }

    private func finishEditing() {
        guard let draft else {
            appState.soilStockDetailInteractionMode = .viewing
            return
        }
        do {
            _ = try soilStock.updateItem(draft)
            self.draft = nil
            appState.soilStockDetailInteractionMode = .viewing
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
