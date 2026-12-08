//
//  NewPotView.swift
//  Bonsai World
//
//  Add Pot sheet. Uses PotService for create; ReferenceDataService for Pot Type
//  and Brand/Maker pickers. Brand and Maker are never created here — Settings →
//  Pot Brands & Makers is the only place new Brand/Maker records are made, so this
//  sheet can never silently create a duplicate manufacturer record.
//

import SwiftUI

struct NewPotView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState
    @Environment(AppSettings.self) private var appSettings
    @Environment(PotService.self) private var potService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(ImageImportService.self) private var imageImportService

    @State private var name = ""
    @State private var potTypeID: UUID?
    @State private var brandID: UUID?
    @State private var makerID: UUID?
    @State private var countryOrigin = ""

    @State private var isPhysicalExpanded = false
    @State private var material = ""
    @State private var glaze = ""
    @State private var color = ""
    @State private var shape = ""
    @State private var lengthMillimetres: Int?
    @State private var widthMillimetres: Int?
    @State private var heightMillimetres: Int?
    @State private var diameterMillimetres: Int?
    @State private var condition = ""
    @State private var frostResistance: PotFrostResistance = .unknown

    @State private var isPurchaseExpanded = false
    @State private var purchaseDate = Date.now
    @State private var hasPurchaseDate = false
    @State private var purchasePriceText = ""
    @State private var purchaseSellerName = ""
    @State private var purchaseNotes = ""

    @State private var notes = ""
    @State private var primaryImageID: UUID?
    @State private var imageIDs: [UUID] = []
    @State private var selectedImageID: UUID?

    private var system: MeasurementSystem { appSettings.measurementSystem }

    private var makersForSelectedBrand: [PotMaker] {
        referenceData.potMakersSelectable(forBrandID: brandID)
    }

    private var catalogCountryOrigin: String {
        if let brand = brandID.flatMap({ referenceData.potBrand(id: $0) }) {
            let text = [brand.country, brand.originText].filter { !$0.isEmpty }.joined(separator: " · ")
            if !text.isEmpty { return text }
        }
        return makerID.flatMap { referenceData.potMaker(id: $0)?.country } ?? ""
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                        .help("Optional grower-facing label, e.g. \"Blue Yixing round #2\"")

                    Picker("Pot Type", selection: $potTypeID) {
                        Text("Select Pot Type").tag(Optional<UUID>.none)
                        ForEach(referenceData.potTypes) { type in
                            Text(type.name).tag(Optional(type.id))
                        }
                    }

                    TextField("Country / Origin", text: $countryOrigin)
                        .help("e.g. Japan. Fills from Brand / Maker when they have a country; you can still edit.")

                    Picker("Brand / Kiln", selection: $brandID) {
                        Text("Unknown / Not Set").tag(Optional<UUID>.none)
                        ForEach(referenceData.potBrands) { brand in
                            Text(brand.name).tag(Optional(brand.id))
                        }
                    }
                    .onChange(of: brandID) { _, newBrandID in
                        if let makerID,
                           let maker = referenceData.potMaker(id: makerID),
                           let makerBrandID = maker.brandID,
                           makerBrandID != newBrandID {
                            self.makerID = nil
                        }
                        applyCatalogCountryOriginIfUseful()
                    }

                    Picker("Maker / Potter", selection: $makerID) {
                        Text("Unknown / Not Set").tag(Optional<UUID>.none)
                        ForEach(makersForSelectedBrand) { maker in
                            Text(maker.name).tag(Optional(maker.id))
                        }
                    }
                    .onChange(of: makerID) { _, _ in
                        applyCatalogCountryOriginIfUseful()
                    }

                    if referenceData.potBrands.isEmpty {
                        Text("No Brands yet. Add them in Settings → Pot Brands & Makers.")
                            .font(FaloTypography.caption)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Identity")
                } footer: {
                    Text("Brand / Kiln and Maker / Potter come from Settings → Pot Brands & Makers. Country / Origin can be typed here; Brand / Maker fill it when they have a country.")
                        .font(FaloTypography.caption)
                }

                StockDraftPhotosSection(
                    primaryImageID: $primaryImageID,
                    imageIDs: $imageIDs,
                    selectedImageID: $selectedImageID,
                    onAddImage: addImage,
                    onDropImageFiles: { sources in
                        Task { await importDroppedImages(sources) }
                    }
                )

                DisclosureGroup("Physical", isExpanded: $isPhysicalExpanded) {
                    TextField("Material", text: $material)
                    TextField("Glaze", text: $glaze)
                    Picker("Pot Colour", selection: $color) {
                        Text("Select Pot Colour").tag("")
                        ForEach(PotColorPalette.pickerOptions(includingCurrent: color), id: \.self) { name in
                            Text(name).tag(name)
                        }
                    }
                    TextField("Shape", text: $shape)
                    dimensionField(title: "Length", dimension: .potLength, value: $lengthMillimetres)
                    dimensionField(title: "Width", dimension: .potWidth, value: $widthMillimetres)
                    dimensionField(title: "Height", dimension: .potHeight, value: $heightMillimetres)
                    dimensionField(title: "Diameter", dimension: .potDiameter, value: $diameterMillimetres)
                    TextField("Condition", text: $condition)
                    Picker("Frost resistance", selection: $frostResistance) {
                        ForEach(PotFrostResistance.allCases) { value in
                            Text(value.title).tag(value)
                        }
                    }
                }

                DisclosureGroup("Purchase", isExpanded: $isPurchaseExpanded) {
                    Toggle("Purchased", isOn: $hasPurchaseDate)
                    if hasPurchaseDate {
                        DatePicker("Purchase Date", selection: $purchaseDate, displayedComponents: .date)
                        TextField("Purchase Price (\(appSettings.currency.code))", text: $purchasePriceText)
                        TextField("Seller", text: $purchaseSellerName)
                        TextField("Purchase Notes", text: $purchaseNotes, axis: .vertical)
                            .lineLimit(2...4)
                    }
                }

                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .formStyle(.grouped)
            .faloScrollSurface()
            .navigationTitle("New Pot")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { handleCancel() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { handleSave() }
                }
            }
        }
        .frame(minWidth: 480, minHeight: 560)
    }

    @ViewBuilder
    private func dimensionField(
        title: String,
        dimension: MeasurementDimension,
        value: Binding<Int?>
    ) -> some View {
        let unit = MeasurementService.unitLabel(dimension: dimension, system: system)
        let role = dimension.linearRole ?? .width
        TextField(
            "\(title) (\(unit))",
            text: Binding(
                get: {
                    MeasurementService.editableNumericString(millimetres: value.wrappedValue, role: role, system: system)
                },
                set: {
                    value.wrappedValue = MeasurementService.millimetres(fromDisplayText: $0, role: role, system: system)
                }
            )
        )
    }

    /// Prefill Country / Origin from Brand / Maker when the field is still empty.
    private func applyCatalogCountryOriginIfUseful() {
        let fromCatalog = catalogCountryOrigin
        guard !fromCatalog.isEmpty else { return }
        let trimmed = countryOrigin.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || trimmed == fromCatalog {
            countryOrigin = fromCatalog
        }
    }

    private func handleCancel() {
        dismiss()
        appState.dismissPotEditor()
    }

    private func handleSave() {
        let draft = NewPotDraft(
            name: name,
            potTypeID: potTypeID,
            brandID: brandID,
            makerID: makerID,
            countryOrigin: countryOrigin,
            material: material,
            glaze: glaze,
            color: color,
            shape: shape,
            lengthMillimetres: lengthMillimetres,
            widthMillimetres: widthMillimetres,
            heightMillimetres: heightMillimetres,
            diameterMillimetres: diameterMillimetres,
            condition: condition,
            frostResistance: frostResistance,
            purchaseDate: hasPurchaseDate ? purchaseDate : nil,
            purchasePrice: hasPurchaseDate ? CurrencyFormatting.parseAmount(purchasePriceText) : nil,
            purchaseSellerName: hasPurchaseDate ? purchaseSellerName : "",
            purchaseNotes: hasPurchaseDate ? purchaseNotes : "",
            notes: notes
        )
        guard let created = try? potService.createPot(fromDraft: draft) else { return }
        attachDraftPhotos(to: created.id)
        dismiss()
        appState.dismissPotEditor()
        appState.selectedSection = .inventoryPots
        appState.selectedPotID = created.id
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
        if !imageIDs.contains(asset.id) {
            imageIDs.append(asset.id)
        }
        if primaryImageID == nil {
            primaryImageID = asset.id
        }
        selectedImageID = asset.id
    }

    private func attachDraftPhotos(to potID: UUID) {
        guard !imageIDs.isEmpty else { return }
        if let primary = primaryImageID ?? imageIDs.first {
            try? potService.setPrimaryImage(potID: potID, imageID: primary)
        }
        guard var pot = potService.getPot(id: potID) else { return }
        var changed = false
        for id in imageIDs where !pot.imageIDs.contains(id) {
            pot.imageIDs.append(id)
            changed = true
        }
        if changed {
            _ = try? potService.updatePot(pot)
        }
    }
}
