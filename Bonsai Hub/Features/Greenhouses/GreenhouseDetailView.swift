//
//  GreenhouseDetailView.swift
//  Bonsai World
//
//  Greenhouse detail — structure, care, economy, and trees standing here.
//

import SwiftUI

struct GreenhouseDetailView: View {
    @Environment(AppState.self) private var appState
    @Environment(AppSettings.self) private var appSettings
    @Environment(GreenhouseService.self) private var greenhouseService
    @Environment(ReferenceDataManager.self) private var referenceDataManager
    @Environment(UserProfileStore.self) private var profile
    @Environment(TreeService.self) private var treeService
    @Environment(ImageService.self) private var imageService

    @State private var draft: Greenhouse?
    @State private var errorMessage: String?
    @State private var wantsDeleteConfirm = false

    private var greenhouse: Greenhouse? {
        guard let id = appState.selectedGreenhouseID else { return nil }
        return greenhouseService.greenhouse(id: id)
    }

    private var isEditing: Bool { draft != nil }

    var body: some View {
        Group {
            if let greenhouse {
                content(for: greenhouse)
            } else {
                ContentUnavailableView(
                    "Select a Greenhouse",
                    systemImage: "building.2",
                    description: Text("Choose a greenhouse from the list.")
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .faloWorkspaceCanvas()
        .alert("Could Not Update Greenhouse", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
        .confirmationDialog(
            "Delete greenhouse?",
            isPresented: $wantsDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) { confirmDelete() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Removes the greenhouse and its Location. Trees must be moved first.")
        }
        .onChange(of: appState.selectedGreenhouseID) { _, _ in
            draft = nil
        }
        .onChange(of: appState.wantsEditGreenhouse) { _, wants in
            guard wants, let greenhouse else { return }
            appState.wantsEditGreenhouse = false
            draft = greenhouse
        }
        .onChange(of: appState.wantsDeleteGreenhouse) { _, wants in
            guard wants else { return }
            appState.wantsDeleteGreenhouse = false
            wantsDeleteConfirm = true
        }
    }

    @ViewBuilder
    private func content(for item: Greenhouse) -> some View {
        let displayed = draft ?? item
        let trees = treeService.trees(at: displayed.locationID)
        let gardenName = profile.garden(id: displayed.gardenID)?.name
        let springYear = referenceDataManager.location(id: displayed.locationID)?.greenhouseSpringCheckYear
        let yearNow = Calendar.current.component(.year, from: .now)

        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.large) {
                DetailHeader(
                    title: displayed.name,
                    subtitle: displayed.form.title,
                    onEdit: isEditing ? nil : { draft = item }
                )

                identityCard(displayed, gardenName: gardenName, treeCount: trees.count)
                constructionCard(displayed)
                systemsCard(displayed)
                careCard(displayed, springYear: springYear, yearNow: yearNow)
                economyCard(displayed)
                notesCard(displayed)
                treesHereCard(trees)
            }
            .padding(FaloSpacing.medium)
            .frame(maxWidth: 720, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .faloScrollSurface()
        .bonsaiWorkspaceNavigationTitle("Greenhouse")
        .toolbar {
            if isEditing {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { draft = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveEdits() }
                }
            }
        }
    }

    @ViewBuilder
    private func identityCard(_ item: Greenhouse, gardenName: String?, treeCount: Int) -> some View {
        DetailCard(title: "Identity") {
            if isEditing, var draft {
                TextField("Name", text: Binding(
                    get: { draft.name },
                    set: { draft.name = $0; self.draft = draft }
                ))
                Picker("Garden", selection: Binding(
                    get: { draft.gardenID },
                    set: { draft.gardenID = $0; self.draft = draft }
                )) {
                    ForEach(profile.gardens.filter(\.isActive)) { garden in
                        Text(garden.name).tag(garden.id)
                    }
                }
                Picker("Form", selection: Binding(
                    get: { draft.form },
                    set: { draft.form = $0; self.draft = draft }
                )) {
                    ForEach(GreenhouseForm.allCases) { form in
                        Text(form.title).tag(form)
                    }
                }
                Toggle("Active", isOn: Binding(
                    get: { draft.isActive },
                    set: { draft.isActive = $0; self.draft = draft }
                ))
            } else {
                DetailLabeledRow(label: "Garden", value: gardenName ?? "")
                DetailLabeledRow(label: "Form", value: item.form.title)
                DetailLabeledRow(label: "Trees", value: treeCount == 1 ? "1 Tree" : "\(treeCount) Trees")
            }
        }
    }

    @ViewBuilder
    private func constructionCard(_ item: Greenhouse) -> some View {
        DetailCard(title: "Construction") {
            if isEditing, var draft {
                Picker("Frame", selection: Binding(
                    get: { draft.frameMaterial },
                    set: { draft.frameMaterial = $0; self.draft = draft }
                )) {
                    Text("Not set").tag(Optional<GreenhouseFrameMaterial>.none)
                    ForEach(GreenhouseFrameMaterial.allCases) { material in
                        Text(material.title).tag(Optional(material))
                    }
                }
                Picker("Glazing", selection: Binding(
                    get: { draft.glazing },
                    set: { draft.glazing = $0; self.draft = draft }
                )) {
                    Text("Not set").tag(Optional<GreenhouseGlazing>.none)
                    ForEach(GreenhouseGlazing.allCases) { glazing in
                        Text(glazing.title).tag(Optional(glazing))
                    }
                }
                TextField("Thickness (mm)", value: Binding(
                    get: { draft.glazingThicknessMillimetres },
                    set: { draft.glazingThicknessMillimetres = $0; self.draft = draft }
                ), format: .number)
                TextField("Construction notes", text: Binding(
                    get: { draft.constructionNotes },
                    set: { draft.constructionNotes = $0; self.draft = draft }
                ), axis: .vertical)
                .lineLimit(2...4)
            } else {
                DetailLabeledRow(label: "Frame", value: item.frameMaterial?.title ?? "")
                DetailLabeledRow(label: "Glazing", value: item.glazing?.title ?? "")
                DetailLabeledRow(
                    label: "Thickness",
                    value: item.glazingThicknessMillimetres.map { "\($0) mm" } ?? ""
                )
                DetailLabeledRow(label: "Notes", value: item.constructionNotes)
            }
        }
    }

    @ViewBuilder
    private func systemsCard(_ item: Greenhouse) -> some View {
        DetailCard(title: "Systems") {
            if isEditing, var draft {
                Toggle("Auto watering", isOn: Binding(
                    get: { draft.hasAutoWatering },
                    set: { draft.hasAutoWatering = $0; self.draft = draft }
                ))
                if draft.hasAutoWatering {
                    TextField("Watering notes", text: Binding(
                        get: { draft.autoWateringNotes },
                        set: { draft.autoWateringNotes = $0; self.draft = draft }
                    ))
                }
                Toggle("Power", isOn: Binding(
                    get: { draft.hasPower },
                    set: { draft.hasPower = $0; self.draft = draft }
                ))
                Toggle("Lighting", isOn: Binding(
                    get: { draft.hasLighting },
                    set: { draft.hasLighting = $0; self.draft = draft }
                ))
                Toggle("Heating", isOn: Binding(
                    get: { draft.hasHeating },
                    set: { draft.hasHeating = $0; self.draft = draft }
                ))
            } else {
                DetailLabeledRow(label: "Auto watering", value: yesNo(item.hasAutoWatering))
                if item.hasAutoWatering {
                    DetailLabeledRow(label: "Watering notes", value: item.autoWateringNotes)
                }
                DetailLabeledRow(label: "Power", value: yesNo(item.hasPower))
                DetailLabeledRow(label: "Lighting", value: yesNo(item.hasLighting))
                DetailLabeledRow(label: "Heating", value: yesNo(item.hasHeating))
            }
        }
    }

    @ViewBuilder
    private func careCard(_ item: Greenhouse, springYear: Int?, yearNow: Int) -> some View {
        DetailCard(title: "Care") {
            if isEditing, var draft {
                Toggle("Snow load check", isOn: Binding(
                    get: { draft.needsSnowCheck },
                    set: { draft.needsSnowCheck = $0; self.draft = draft }
                ))
                Toggle("Wash after winter", isOn: Binding(
                    get: { draft.needsWashAfterWinter },
                    set: { draft.needsWashAfterWinter = $0; self.draft = draft }
                ))
                TextField("Temperature notes", text: Binding(
                    get: { draft.temperatureCheckNotes },
                    set: { draft.temperatureCheckNotes = $0; self.draft = draft }
                ), axis: .vertical)
                .lineLimit(2...3)
            } else {
                DetailLabeledRow(label: "Snow check", value: yesNo(item.needsSnowCheck))
                DetailLabeledRow(
                    label: "Last snow check",
                    value: item.lastSnowCheckDate.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? ""
                )
                DetailLabeledRow(label: "Wash after winter", value: yesNo(item.needsWashAfterWinter))
                DetailLabeledRow(
                    label: "Last wash year",
                    value: item.lastWashYear.map(String.init) ?? ""
                )
                DetailLabeledRow(
                    label: "Spring heat / vent",
                    value: springYear.map { "Done \($0)" } ?? "Not done"
                )
                DetailLabeledRow(label: "Temperature notes", value: item.temperatureCheckNotes)

                if item.needsSnowCheck {
                    Button("Mark snow checked") {
                        try? greenhouseService.markSnowChecked(id: item.id)
                    }
                }
                if item.needsWashAfterWinter {
                    Button("Mark washed \(yearNow)") {
                        try? greenhouseService.markWashed(id: item.id, year: yearNow)
                    }
                }
                Button(springYear == yearNow ? "Spring check done" : "Mark spring check done") {
                    try? greenhouseService.markSpringCheckDone(id: item.id, year: yearNow)
                }
                .disabled(springYear == yearNow)
            }
        }
    }

    @ViewBuilder
    private func economyCard(_ item: Greenhouse) -> some View {
        DetailCard(title: "Economy") {
            if isEditing, var draft {
                Picker("Origin", selection: Binding(
                    get: { draft.origin },
                    set: { draft.origin = $0; self.draft = draft }
                )) {
                    ForEach(GreenhouseOrigin.allCases) { origin in
                        Text(origin.title).tag(origin)
                    }
                }
                TextField("Cost", value: Binding(
                    get: { draft.cost },
                    set: { draft.cost = $0; self.draft = draft }
                ), format: .number)
                TextField("Brand", text: Binding(
                    get: { draft.brand },
                    set: { draft.brand = $0; self.draft = draft }
                ))
                TextField("Supplier", text: Binding(
                    get: { draft.supplierName },
                    set: { draft.supplierName = $0; self.draft = draft }
                ))
                TextField("Supplier contact", text: Binding(
                    get: { draft.supplierContact },
                    set: { draft.supplierContact = $0; self.draft = draft }
                ), axis: .vertical)
                .lineLimit(2...3)
            } else {
                DetailLabeledRow(label: "Origin", value: item.origin.title)
                DetailLabeledRow(label: "Cost", value: formattedPrice(item.cost))
                DetailLabeledRow(label: "Brand", value: item.brand)
                DetailLabeledRow(label: "Supplier", value: item.supplierName)
                DetailLabeledRow(label: "Contact", value: item.supplierContact)
            }
        }
    }

    @ViewBuilder
    private func notesCard(_ item: Greenhouse) -> some View {
        DetailCard(title: "Notes") {
            if isEditing, var draft {
                TextField("Notes", text: Binding(
                    get: { draft.notes },
                    set: { draft.notes = $0; self.draft = draft }
                ), axis: .vertical)
                .lineLimit(2...5)
            } else {
                DetailLabeledRow(label: "Notes", value: item.notes)
            }
        }
    }

    @ViewBuilder
    private func treesHereCard(_ trees: [Tree]) -> some View {
        DetailCard(title: trees.count == 1 ? "1 Tree Here" : "\(trees.count) Trees Here") {
            if trees.isEmpty {
                ContentUnavailableView(
                    "No Trees",
                    systemImage: "leaf",
                    description: Text("Assign a tree’s location to this greenhouse to see it here.")
                )
                .frame(minHeight: 120)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(trees.enumerated()), id: \.element.id) { index, tree in
                        Button {
                            appState.showTreeFromMap(treeID: tree.id)
                        } label: {
                            HStack(spacing: FaloSpacing.medium) {
                                TreeListThumbnail(imageID: tree.listImageID, imageService: imageService)
                                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                                    Text(TreePresentation.title(for: tree))
                                        .font(FaloTypography.body)
                                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                                    Text({
                                        let botanical = tree.botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
                                        return botanical.isEmpty ? FaloDisplayValue.empty : botanical
                                    }())
                                        .font(FaloTypography.caption)
                                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                                }
                                Spacer()
                            }
                            .padding(.vertical, FaloSpacing.small)
                        }
                        .buttonStyle(.plain)
                        if index < trees.count - 1 {
                            Divider()
                        }
                    }
                }
            }
        }
    }

    private func saveEdits() {
        guard let draft else { return }
        do {
            _ = try greenhouseService.update(draft)
            self.draft = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func confirmDelete() {
        guard let id = appState.selectedGreenhouseID else { return }
        do {
            try greenhouseService.delete(id: id)
            appState.selectedGreenhouseID = greenhouseService.greenhouses.first?.id
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func yesNo(_ value: Bool) -> String { value ? "Yes" : "No" }

    private func formattedPrice(_ amount: Double?) -> String {
        guard let amount else { return "" }
        return CurrencyFormatting.string(Decimal(amount), currency: appSettings.currency)
    }
}
