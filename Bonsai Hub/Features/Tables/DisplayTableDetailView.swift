//
//  DisplayTableDetailView.swift
//  Bonsai World
//
//  Tables detail — Identity, Physical, Purchase, Current Use, History, Notes.
//

import SwiftUI

private struct DisplayTableAssignTarget: Identifiable, Hashable {
    let id: UUID
}

struct DisplayTableDetailView: View {
    @Environment(AppState.self) private var appState
    @Environment(AppSettings.self) private var appSettings
    @Environment(DisplayTableService.self) private var displayTableService
    @Environment(TreeService.self) private var treeService
    @Environment(ImageImportService.self) private var imageImportService

    @State private var draft: DisplayTableDetailDraft?
    @State private var assignTreeTarget: DisplayTableAssignTarget?
    @State private var statusChangeKind: PotStatusChangeKind?
    @State private var errorMessage: String?
    @State private var selectedPhotoID: UUID?

    private var table: DisplayTable? {
        guard let id = appState.selectedDisplayTableID else { return nil }
        return displayTableService.getDisplayTable(id: id)
    }

    private var isEditing: Bool { appState.displayTableDetailInteractionMode.isEditing }

    private var draftBinding: Binding<DisplayTableDetailDraft>? {
        guard draft != nil else { return nil }
        return Binding(
            get: { draft! },
            set: { draft = $0 }
        )
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .none
        return f
    }()

    var body: some View {
        Group {
            if let table {
                content(for: table)
            } else {
                ContentUnavailableView(
                    "Select a Table",
                    systemImage: "table.furniture",
                    description: Text("Choose a table from the list.")
                )
            }
        }
        .onChange(of: appState.selectedDisplayTableID) { _, _ in
            draft = nil
            selectedPhotoID = nil
        }
        .onChange(of: appState.pendingDisplayTableQuickAction) { _, request in
            guard let request else { return }
            handle(request.command)
            appState.clearPendingDisplayTableQuickAction()
        }
        .sheet(item: $assignTreeTarget) { target in
            DisplayTableAssignTreeSheet(tableID: target.id)
                .environment(treeService)
                .environment(displayTableService)
        }
        .sheet(item: $statusChangeKind) { kind in
            PotStatusChangeSheet(kind: kind) { date, detail, price, notes in
                guard let table else { return }
                performStatusChange(kind: kind, tableID: table.id, date: date, detail: detail, price: price, notes: notes)
            }
        }
        .alert("Could Not Update Table", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    @ViewBuilder
    private func content(for table: DisplayTable) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                identitySection(table)
                if table.role == .work || (isEditing && draft?.role == .work) {
                    workSection(table)
                }
                physicalSection(table)
                purchaseSection(table)
                currentUseSection(table)
                historySection(table)
                notesSection(table)
            }
            .padding(FaloSpacing.medium)
        }
        .faloScrollSurface()
        .navigationTitle(displayName(for: table))
    }

    private func identitySection(_ table: DisplayTable) -> some View {
        DetailCard(title: "Identity") {
            PotIdentityPhotosSection(
                imageIDs: table.imageIDs,
                primaryImageID: table.primaryImageID,
                selectedImageID: $selectedPhotoID,
                onAddImage: { addImage(to: table) },
                onDropImageFiles: { sources in
                    Task { await importDroppedImages(sources, to: table) }
                },
                onSetPrimary: { id in try? displayTableService.setPrimaryImage(tableID: table.id, imageID: id) },
                onRemove: { id in
                    try? displayTableService.removeImage(tableID: table.id, imageID: id)
                    selectedPhotoID = displayTableService.getDisplayTable(id: table.id)?.listImageID
                }
            )

            if isEditing, let binding = draftBinding {
                Picker("Role", selection: binding.role) {
                    ForEach(DisplayTableRole.allCases, id: \.self) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                DetailEditableTextRow(label: "Name", text: binding.name)
                if binding.role.wrappedValue == .work {
                    Picker("Kind", selection: binding.workKind) {
                        ForEach(DisplayTableWorkKind.allCases, id: \.self) { kind in
                            Text(kind.title).tag(kind)
                        }
                    }
                } else {
                    DetailEditableTextRow(label: "Type", text: binding.tableType)
                }
                DetailEditableTextRow(label: "Maker", text: binding.maker)
                DetailEditableTextRow(label: "Country / Origin", text: binding.countryOrigin)
                yearEditRow(label: "Made Year", value: binding.madeYear)
            } else {
                DetailLabeledRow(label: "Role", value: table.role.title)
                DetailLabeledRow(label: "Name", value: table.name)
                if table.role == .work {
                    DetailLabeledRow(label: "Kind", value: table.workKind.title)
                } else {
                    DetailLabeledRow(label: "Type", value: table.tableType)
                }
                DetailLabeledRow(label: "Maker", value: table.maker)
                DetailLabeledRow(label: "Country / Origin", value: table.countryOrigin)
                DetailLabeledRow(label: "Made Year", value: table.madeYear.map(String.init) ?? "")
            }
        }
    }

    private func workSection(_ table: DisplayTable) -> some View {
        DetailCard(title: "Work") {
            if isEditing, let binding = draftBinding, binding.role.wrappedValue == .work {
                DetailEditableTextRow(
                    label: "Capacity (kg)",
                    text: Binding(
                        get: { binding.capacityKilograms.wrappedValue.map(String.init) ?? "" },
                        set: { newValue in
                            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                            binding.capacityKilograms.wrappedValue = trimmed.isEmpty ? nil : Int(trimmed)
                        }
                    )
                )
                Toggle("Height adjustable", isOn: binding.heightAdjustable)
                if binding.heightAdjustable.wrappedValue {
                    dimensionEditRow(title: "Min height", dimension: .potHeight, value: binding.minHeightMillimetres)
                    dimensionEditRow(title: "Max height", dimension: .potHeight, value: binding.maxHeightMillimetres)
                }
            } else {
                DetailLabeledRow(
                    label: "Capacity",
                    value: table.capacityKilograms.map { "\($0) kg" } ?? ""
                )
                DetailLabeledRow(label: "Height adjustable", value: table.heightAdjustable ? "Yes" : "No")
                if table.heightAdjustable {
                    DetailLabeledRow(label: "Height range", value: workHeightRangeSummary(table))
                }
            }
        }
    }

    private func physicalSection(_ table: DisplayTable) -> some View {
        let showDisplayPhysical = (isEditing ? (draft?.role ?? table.role) : table.role) == .display
        return DetailCard(title: "Physical") {
            if isEditing, let binding = draftBinding {
                dimensionEditRow(title: "Length", dimension: .potLength, value: binding.lengthMillimetres)
                dimensionEditRow(title: "Width", dimension: .potWidth, value: binding.widthMillimetres)
                dimensionEditRow(title: "Height", dimension: .potHeight, value: binding.heightMillimetres)
                colourPicker(binding: binding.color)
                if showDisplayPhysical {
                    DetailEditableTextRow(label: "Wood species", text: binding.woodSpecies)
                    DetailEditableTextRow(label: "Finish", text: binding.finish)
                }
                DetailEditableTextRow(label: "Shape", text: binding.shape)
                DetailEditableTextRow(label: "Condition", text: binding.condition)
                if showDisplayPhysical {
                    DetailEditableTextRow(
                        label: "Weight (g)",
                        text: Binding(
                            get: { binding.weightGrams.wrappedValue.map(String.init) ?? "" },
                            set: { newValue in
                                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                                binding.weightGrams.wrappedValue = trimmed.isEmpty ? nil : Int(trimmed)
                            }
                        )
                    )
                }
            } else {
                DetailLabeledRow(label: "Dimensions", value: dimensionsSummary(table))
                DetailLabeledRow(label: "Colour", value: table.color)
                if showDisplayPhysical {
                    DetailLabeledRow(label: "Wood species", value: table.woodSpecies)
                    DetailLabeledRow(label: "Finish", value: table.finish)
                }
                DetailLabeledRow(label: "Shape", value: table.shape)
                DetailLabeledRow(label: "Condition", value: table.condition)
                if showDisplayPhysical {
                    DetailLabeledRow(
                        label: "Weight",
                        value: table.weightGrams.map { "\($0) g" } ?? ""
                    )
                }
            }
        }
    }

    private func purchaseSection(_ table: DisplayTable) -> some View {
        DetailCard(title: "Purchase") {
            if isEditing, let binding = draftBinding {
                DatePickerOptionalRow(label: "Purchase Date", date: binding.purchaseDate)
                DetailEditableTextRow(
                    label: "Purchase Price (\(appSettings.currency.code))",
                    text: Binding(
                        get: { CurrencyFormatting.editableNumericString(binding.purchasePrice.wrappedValue) },
                        set: { binding.purchasePrice.wrappedValue = CurrencyFormatting.parseAmount($0) }
                    )
                )
                DetailEditableTextRow(
                    label: "Current Value (\(appSettings.currency.code))",
                    text: Binding(
                        get: { CurrencyFormatting.editableNumericString(binding.currentValue.wrappedValue) },
                        set: { binding.currentValue.wrappedValue = CurrencyFormatting.parseAmount($0) }
                    )
                )
                DetailEditableTextRow(label: "Seller", text: binding.purchaseSellerName)
                DetailEditableTextRow(label: "Purchase Notes", text: binding.purchaseNotes)
            } else {
                DetailLabeledRow(label: "Purchase Date", value: table.purchaseDate.map(Self.dateFormatter.string(from:)) ?? "")
                DetailLabeledRow(
                    label: "Purchase Price",
                    value: CurrencyFormatting.string(table.purchasePrice, currency: appSettings.currency, empty: "")
                )
                DetailLabeledRow(
                    label: "Current Value",
                    value: CurrencyFormatting.string(table.currentValue, currency: appSettings.currency, empty: "")
                )
                DetailLabeledRow(label: "Seller", value: table.purchaseSellerName)
                DetailLabeledRow(label: "Purchase Notes", value: table.purchaseNotes)
            }
        }
    }

    private func currentUseSection(_ table: DisplayTable) -> some View {
        let isDisplay = table.role == .display
        return DetailCard(title: "Current Use") {
            DetailLabeledRow(label: "Status", value: table.status.title)

            if isDisplay {
                if let treeID = table.linkedTreeID, let tree = treeService.getTree(id: treeID) {
                    DetailLabeledRow(label: "Linked Tree", value: TreePresentation.registryName(for: tree))
                    if let subtitle = TreePresentation.registrySubtitle(for: tree) {
                        DetailLabeledRow(label: "Species", value: subtitle)
                    }
                    Button("Unlink from Tree") {
                        try? displayTableService.unassign(tableID: table.id)
                    }
                } else {
                    DetailLabeledRow(label: "Linked Tree", value: "")
                }
            }

            HStack(spacing: FaloSpacing.small) {
                switch table.status {
                case .available:
                    if isDisplay {
                        Button("Assign to Tree") { assignTreeTarget = DisplayTableAssignTarget(id: table.id) }
                    }
                    Button("Mark Sold") { statusChangeKind = .sold }
                    Button("Mark Broken") { statusChangeKind = .broken }
                    Button("Mark Retired") { statusChangeKind = .retired }
                case .inUse:
                    Button("Mark Sold") { statusChangeKind = .sold }
                    Button("Mark Broken") { statusChangeKind = .broken }
                    Button("Mark Retired") { statusChangeKind = .retired }
                case .sold, .broken, .retired:
                    Button("Return to Available") {
                        try? displayTableService.returnToAvailable(tableID: table.id)
                    }
                }
            }
            .buttonStyle(.bordered)

            if table.status == .sold {
                DetailLabeledRow(label: "Sale Date", value: table.saleDate.map(Self.dateFormatter.string(from:)) ?? "")
                DetailLabeledRow(label: "Sale Price", value: CurrencyFormatting.string(table.salePrice, currency: appSettings.currency, empty: ""))
                DetailLabeledRow(label: "Buyer", value: table.saleBuyerName)
            }
            if table.status == .broken {
                DetailLabeledRow(label: "Broken Date", value: table.brokenDate.map(Self.dateFormatter.string(from:)) ?? "")
                DetailLabeledRow(label: "Reason", value: table.brokenReason)
            }
            if table.status == .retired {
                DetailLabeledRow(label: "Retired Date", value: table.retiredDate.map(Self.dateFormatter.string(from:)) ?? "")
            }
        }
    }

    private func historySection(_ table: DisplayTable) -> some View {
        DetailCard(title: "History") {
            if table.history.isEmpty {
                Text("No history yet.")
                    .font(FaloCardTypography.fieldValue)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(table.history.sorted(by: { $0.date > $1.date })) { entry in
                    HStack {
                        Text(entry.kind.title)
                        Spacer()
                        Text(Self.dateFormatter.string(from: entry.date))
                            .foregroundStyle(.secondary)
                    }
                    .font(FaloCardTypography.fieldValue)
                    if !entry.note.isEmpty {
                        Text(entry.note)
                            .font(FaloTypography.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func notesSection(_ table: DisplayTable) -> some View {
        DetailCard(title: "Notes") {
            if isEditing, let binding = draftBinding {
                DetailEditableTextRow(label: "Notes", text: binding.notes)
            } else {
                DetailLabeledRow(label: "Notes", value: table.notes)
            }
        }
    }

    @ViewBuilder
    private func colourPicker(binding: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text("Colour")
                .font(FaloCardTypography.fieldLabel)
                .foregroundStyle(.secondary)
            Picker("Colour", selection: binding) {
                Text("Select Colour").tag("")
                ForEach(PotColorPalette.pickerOptions(includingCurrent: binding.wrappedValue), id: \.self) { name in
                    Text(name).tag(name)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .font(FaloCardTypography.fieldValue)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func yearEditRow(label: String, value: Binding<Int?>) -> some View {
        DetailEditableTextRow(
            label: label,
            text: Binding(
                get: { value.wrappedValue.map(String.init) ?? "" },
                set: { newValue in
                    let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                    if trimmed.isEmpty {
                        value.wrappedValue = nil
                    } else if let year = Int(trimmed) {
                        value.wrappedValue = year
                    }
                }
            )
        )
    }

    @ViewBuilder
    private func dimensionEditRow(title: String, dimension: MeasurementDimension, value: Binding<Int?>) -> some View {
        let system = appSettings.measurementSystem
        let unit = MeasurementService.unitLabel(dimension: dimension, system: system)
        let role = dimension.linearRole ?? .width
        DetailEditableTextRow(
            label: "\(title) (\(unit))",
            text: Binding(
                get: { MeasurementService.editableNumericString(millimetres: value.wrappedValue, role: role, system: system) },
                set: { value.wrappedValue = MeasurementService.millimetres(fromDisplayText: $0, role: role, system: system) }
            )
        )
    }

    private func dimensionsSummary(_ table: DisplayTable) -> String {
        let system = appSettings.measurementSystem
        let segments: [(String, Int?, MeasurementDimension)] = [
            ("L", table.lengthMillimetres, .potLength),
            ("W", table.widthMillimetres, .potWidth),
            ("H", table.heightMillimetres, .potHeight)
        ]
        let formatted = segments.compactMap { label, millimetres, dimension -> String? in
            guard millimetres != nil else { return nil }
            let value = MeasurementService.string(millimetres: millimetres, dimension: dimension, system: system, empty: "")
            guard !value.isEmpty else { return nil }
            return "\(label) \(value)"
        }
        return formatted.joined(separator: " · ")
    }

    private func displayName(for table: DisplayTable) -> String {
        let trimmed = table.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        if table.role == .work {
            return table.workKind.title
        }
        let type = table.tableType.trimmingCharacters(in: .whitespacesAndNewlines)
        if !type.isEmpty { return type }
        return "Untitled Table"
    }

    private func workHeightRangeSummary(_ table: DisplayTable) -> String {
        let system = appSettings.measurementSystem
        let min = MeasurementService.string(
            millimetres: table.minHeightMillimetres,
            dimension: .potHeight,
            system: system,
            empty: ""
        )
        let max = MeasurementService.string(
            millimetres: table.maxHeightMillimetres,
            dimension: .potHeight,
            system: system,
            empty: ""
        )
        if min.isEmpty, max.isEmpty { return "" }
        if min.isEmpty { return max }
        if max.isEmpty { return min }
        return "\(min) – \(max)"
    }

    private func beginEditing(_ table: DisplayTable) {
        draft = .from(table)
        appState.displayTableDetailInteractionMode = .editing
    }

    private func finishEditing(save: Bool) {
        defer {
            draft = nil
            appState.displayTableDetailInteractionMode = .viewing
        }
        guard save, let draft, let id = appState.selectedDisplayTableID else { return }
        do {
            try displayTableService.applyDetailDraft(id: id, draft: draft)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func handle(_ command: DisplayTableQuickActionCommand) {
        guard let table else { return }
        switch command {
        case .editTable:
            beginEditing(table)
        case .addImage:
            addImage(to: table)
        case .markSold:
            statusChangeKind = .sold
        case .markBroken:
            statusChangeKind = .broken
        case .markRetired:
            statusChangeKind = .retired
        case .returnToAvailable:
            try? displayTableService.returnToAvailable(tableID: table.id)
        case .deleteTable:
            do {
                try displayTableService.deleteTable(id: table.id)
                appState.selectedDisplayTableID = nil
                appState.displayTableDetailInteractionMode = .viewing
            } catch {
                errorMessage = error.localizedDescription
            }
        case .cancel:
            if isEditing {
                finishEditing(save: true)
            }
        }
    }

    private func performStatusChange(
        kind: PotStatusChangeKind,
        tableID: UUID,
        date: Date,
        detail: String,
        price: Decimal?,
        notes: String
    ) {
        do {
            switch kind {
            case .sold:
                try displayTableService.markSold(tableID: tableID, date: date, price: price, buyerName: detail, notes: notes)
            case .broken:
                try displayTableService.markBroken(tableID: tableID, date: date, reason: detail, notes: notes)
            case .retired:
                try displayTableService.markRetired(tableID: tableID, date: date, notes: notes)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func addImage(to table: DisplayTable) {
        Task {
            guard let asset = try? await imageImportService.importGalleryImageFromFinder() else { return }
            attach(asset, to: table)
        }
    }

    private func importDroppedImages(_ sources: [ImageDropSource], to table: DisplayTable) async {
        var current = table
        for source in sources {
            guard let asset = try? await imageImportService.importImage(from: source, asPrimary: false) else { continue }
            attach(asset, to: current)
            current = displayTableService.getDisplayTable(id: table.id) ?? current
        }
    }

    private func attach(_ asset: ImageAsset, to table: DisplayTable) {
        try? displayTableService.setPrimaryImage(tableID: table.id, imageID: asset.id)
        selectedPhotoID = asset.id
    }
}

private struct DatePickerOptionalRow: View {
    let label: String
    @Binding var date: Date?

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text(label)
                .font(FaloCardTypography.fieldLabel)
                .foregroundStyle(.secondary)
            HStack {
                Toggle(isOn: Binding(
                    get: { date != nil },
                    set: { date = $0 ? (date ?? .now) : nil }
                )) {
                    EmptyView()
                }
                .labelsHidden()
                .toggleStyle(.checkbox)

                if let unwrapped = date {
                    DatePicker(
                        label,
                        selection: Binding(get: { unwrapped }, set: { date = $0 }),
                        displayedComponents: .date
                    )
                    .labelsHidden()
                }
            }
        }
    }
}
