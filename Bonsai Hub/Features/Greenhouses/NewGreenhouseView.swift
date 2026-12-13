//
//  NewGreenhouseView.swift
//  Bonsai World
//
//  Add Greenhouse — creates Location automatically.
//

import SwiftUI

struct NewGreenhouseView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState
    @Environment(AppSettings.self) private var appSettings
    @Environment(GreenhouseService.self) private var greenhouseService
    @Environment(UserProfileStore.self) private var profile

    @State private var draft = NewGreenhouseDraft()
    @State private var errorMessage: String?

    private var gardens: [Garden] {
        _ = profile.revision
        return profile.gardens.filter(\.isActive).sorted {
            if $0.isDefault != $1.isDefault { return $0.isDefault && !$1.isDefault }
            return $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    private var canSave: Bool {
        !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && draft.gardenID != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Identity") {
                    TextField("Name", text: $draft.name)
                    Picker("Garden", selection: $draft.gardenID) {
                        Text("Select garden").tag(Optional<UUID>.none)
                        ForEach(gardens) { garden in
                            Text(garden.name).tag(Optional(garden.id))
                        }
                    }
                    Picker("Form", selection: $draft.form) {
                        ForEach(GreenhouseForm.allCases) { form in
                            Text(form.title).tag(form)
                        }
                    }
                    .onChange(of: draft.form) { _, form in
                        if form == .heatTent {
                            draft.hasHeating = true
                        }
                    }
                }

                Section("Construction") {
                    Picker("Frame", selection: $draft.frameMaterial) {
                        Text("Not set").tag(Optional<GreenhouseFrameMaterial>.none)
                        ForEach(GreenhouseFrameMaterial.allCases) { material in
                            Text(material.title).tag(Optional(material))
                        }
                    }
                    Picker("Glazing", selection: $draft.glazing) {
                        Text("Not set").tag(Optional<GreenhouseGlazing>.none)
                        ForEach(GreenhouseGlazing.allCases) { glazing in
                            Text(glazing.title).tag(Optional(glazing))
                        }
                    }
                    TextField(
                        "Glazing thickness (mm)",
                        value: $draft.glazingThicknessMillimetres,
                        format: .number
                    )
                    TextField("Construction notes", text: $draft.constructionNotes, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Systems") {
                    Toggle("Auto watering", isOn: $draft.hasAutoWatering)
                    if draft.hasAutoWatering {
                        TextField("Watering notes", text: $draft.autoWateringNotes)
                    }
                    Toggle("Power", isOn: $draft.hasPower)
                    Toggle("Lighting", isOn: $draft.hasLighting)
                    Toggle("Heating", isOn: $draft.hasHeating)
                }

                Section("Care") {
                    Toggle("Snow load check", isOn: $draft.needsSnowCheck)
                    Toggle("Wash after winter", isOn: $draft.needsWashAfterWinter)
                    TextField("Temperature check notes", text: $draft.temperatureCheckNotes, axis: .vertical)
                        .lineLimit(2...3)
                }

                Section("Economy") {
                    Picker("Origin", selection: $draft.origin) {
                        ForEach(GreenhouseOrigin.allCases) { origin in
                            Text(origin.title).tag(origin)
                        }
                    }
                    TextField(
                        "Cost (\(appSettings.currency.code))",
                        value: $draft.cost,
                        format: .number
                    )
                    TextField("Brand", text: $draft.brand)
                    TextField("Supplier", text: $draft.supplierName)
                    TextField("Supplier contact", text: $draft.supplierContact, axis: .vertical)
                        .lineLimit(2...3)
                }

                Section("Notes") {
                    TextField("Notes", text: $draft.notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .formStyle(.grouped)
            .faloScrollSurface()
            .navigationTitle("Add Greenhouse")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { save() }
                        .disabled(!canSave)
                }
            }
            .onAppear {
                if draft.gardenID == nil {
                    draft.gardenID = profile.defaultGarden?.id ?? gardens.first?.id
                }
            }
            .alert("Could Not Add Greenhouse", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
        .frame(minWidth: 480, minHeight: 560)
    }

    private func save() {
        do {
            let created = try greenhouseService.create(from: draft)
            appState.selectedGreenhouseID = created.id
            appState.selectSection(.locationsGreenhouses)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
