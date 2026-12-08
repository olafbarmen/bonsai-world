//
//  NewDisplayTableView.swift
//  Bonsai World
//
//  Add Table sheet — exhibition / display table.
//

import SwiftUI

struct NewDisplayTableView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState
    @Environment(AppSettings.self) private var appSettings
    @Environment(DisplayTableService.self) private var displayTableService
    @Environment(ImageImportService.self) private var imageImportService

    @State private var name = ""
    @State private var tableType = ""
    @State private var maker = ""
    @State private var countryOrigin = ""
    @State private var madeYearText = ""

    @State private var isPhysicalExpanded = true
    @State private var lengthMillimetres: Int?
    @State private var widthMillimetres: Int?
    @State private var heightMillimetres: Int?
    @State private var color = ""
    @State private var woodSpecies = ""
    @State private var finish = ""
    @State private var shape = ""
    @State private var condition = ""
    @State private var weightGramsText = ""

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

    var body: some View {
        NavigationStack {
            Form {
                Section("Identity") {
                    TextField("Name", text: $name)
                        .help("Optional label, e.g. \"Dark Keyaki display #1\"")
                    TextField("Type", text: $tableType)
                        .help("e.g. Display, Accent, Shohin stand")
                    TextField("Maker", text: $maker)
                    TextField("Country / Origin", text: $countryOrigin)
                    TextField("Made Year", text: $madeYearText)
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
                    dimensionField(title: "Length", dimension: .potLength, value: $lengthMillimetres)
                    dimensionField(title: "Width", dimension: .potWidth, value: $widthMillimetres)
                    dimensionField(title: "Height", dimension: .potHeight, value: $heightMillimetres)
                    Picker("Colour", selection: $color) {
                        Text("Select Colour").tag("")
                        ForEach(PotColorPalette.pickerOptions(includingCurrent: color), id: \.self) { name in
                            Text(name).tag(name)
                        }
                    }
                    TextField("Wood species", text: $woodSpecies)
                        .help("e.g. Keyaki, Rosewood, Zelkova")
                    TextField("Finish", text: $finish)
                        .help("e.g. Lacquer, Oil, Natural")
                    TextField("Shape", text: $shape)
                    TextField("Condition", text: $condition)
                    TextField("Weight (g)", text: $weightGramsText)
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
            .navigationTitle("New Table")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                        appState.dismissDisplayTableEditor()
                    }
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

    private func handleSave() {
        let draft = NewDisplayTableDraft(
            name: name,
            tableType: tableType,
            maker: maker,
            countryOrigin: countryOrigin,
            madeYear: Int(madeYearText.trimmingCharacters(in: .whitespacesAndNewlines)),
            lengthMillimetres: lengthMillimetres,
            widthMillimetres: widthMillimetres,
            heightMillimetres: heightMillimetres,
            color: color,
            woodSpecies: woodSpecies,
            finish: finish,
            shape: shape,
            condition: condition,
            weightGrams: Int(weightGramsText.trimmingCharacters(in: .whitespacesAndNewlines)),
            purchaseDate: hasPurchaseDate ? purchaseDate : nil,
            purchasePrice: hasPurchaseDate ? CurrencyFormatting.parseAmount(purchasePriceText) : nil,
            purchaseSellerName: hasPurchaseDate ? purchaseSellerName : "",
            purchaseNotes: hasPurchaseDate ? purchaseNotes : "",
            notes: notes
        )
        guard let created = try? displayTableService.createTable(fromDraft: draft) else { return }
        attachDraftPhotos(to: created.id)
        dismiss()
        appState.dismissDisplayTableEditor()
        appState.selectedDisplayTableID = created.id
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

    private func attachDraftPhotos(to tableID: UUID) {
        guard !imageIDs.isEmpty else { return }
        guard var table = displayTableService.getDisplayTable(id: tableID) else { return }
        table.imageIDs = imageIDs
        table.primaryImageID = primaryImageID ?? imageIDs.first
        _ = try? displayTableService.updateTable(table)
    }
}
