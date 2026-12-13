//
//  EditGreenhouseView.swift
//  Bonsai World
//
//  Edit Greenhouse — Mac detail edit fields.
//

import SwiftUI

struct EditGreenhouseView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    let greenhouseID: UUID

    @State private var draft: Greenhouse?
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Group {
                if let draft {
                    form(draft)
                } else {
                    ContentUnavailableView("Greenhouse not found", systemImage: "building.2")
                }
            }
            .navigationTitle("Edit Greenhouse")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(draft == nil)
                }
            }
            .onAppear {
                if draft == nil {
                    draft = library.greenhouse(id: greenhouseID)
                }
            }
            .alert("Could Not Update Greenhouse", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func form(_ item: Greenhouse) -> some View {
        Form {
            Section("Identity") {
                TextField("Name", text: binding(\.name))
                Picker("Garden", selection: binding(\.gardenID)) {
                    ForEach(library.orderedGardens) { garden in
                        Text(garden.name).tag(garden.id)
                    }
                }
                Picker("Form", selection: binding(\.form)) {
                    ForEach(GreenhouseForm.allCases) { form in
                        Text(form.title).tag(form)
                    }
                }
                Toggle("Active", isOn: binding(\.isActive))
            }

            Section("Construction") {
                Picker("Frame", selection: binding(\.frameMaterial)) {
                    Text("Not set").tag(Optional<GreenhouseFrameMaterial>.none)
                    ForEach(GreenhouseFrameMaterial.allCases) { material in
                        Text(material.title).tag(Optional(material))
                    }
                }
                Picker("Glazing", selection: binding(\.glazing)) {
                    Text("Not set").tag(Optional<GreenhouseGlazing>.none)
                    ForEach(GreenhouseGlazing.allCases) { glazing in
                        Text(glazing.title).tag(Optional(glazing))
                    }
                }
                TextField("Thickness (mm)", value: binding(\.glazingThicknessMillimetres), format: .number)
                    .keyboardType(.numberPad)
                TextField("Construction notes", text: binding(\.constructionNotes), axis: .vertical)
                    .lineLimit(2...4)
            }

            Section("Systems") {
                Toggle("Auto watering", isOn: binding(\.hasAutoWatering))
                if draft?.hasAutoWatering == true {
                    TextField("Watering notes", text: binding(\.autoWateringNotes))
                }
                Toggle("Power", isOn: binding(\.hasPower))
                Toggle("Lighting", isOn: binding(\.hasLighting))
                Toggle("Heating", isOn: binding(\.hasHeating))
            }

            Section("Care") {
                Toggle("Snow load check", isOn: binding(\.needsSnowCheck))
                Toggle("Wash after winter", isOn: binding(\.needsWashAfterWinter))
                TextField("Temperature notes", text: binding(\.temperatureCheckNotes), axis: .vertical)
                    .lineLimit(2...3)
            }

            Section("Economy") {
                Picker("Origin", selection: binding(\.origin)) {
                    ForEach(GreenhouseOrigin.allCases) { origin in
                        Text(origin.title).tag(origin)
                    }
                }
                TextField("Cost", value: binding(\.cost), format: .number)
                    .keyboardType(.decimalPad)
                TextField("Brand", text: binding(\.brand))
                TextField("Supplier", text: binding(\.supplierName))
                TextField("Supplier contact", text: binding(\.supplierContact), axis: .vertical)
                    .lineLimit(2...3)
            }

            Section("Notes") {
                TextField("Notes", text: binding(\.notes), axis: .vertical)
                    .lineLimit(2...4)
            }
        }
    }

    private func binding<T>(_ keyPath: WritableKeyPath<Greenhouse, T>) -> Binding<T> {
        Binding(
            get: { draft![keyPath: keyPath] },
            set: { draft?[keyPath: keyPath] = $0 }
        )
    }

    private func save() {
        guard let draft else { return }
        do {
            try library.updateGreenhouse(draft)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
