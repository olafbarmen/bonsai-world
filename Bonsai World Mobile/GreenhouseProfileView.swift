//
//  GreenhouseProfileView.swift
//  Bonsai World
//
//  Greenhouse detail — Mac GreenhouseDetailView section order and labels.
//

import SwiftUI

struct GreenhouseProfileView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openMobileTree) private var openMobileTree

    let greenhouseID: UUID

    @State private var isEditing = false
    @State private var confirmDelete = false
    @State private var errorMessage: String?

    private var greenhouse: Greenhouse? { library.greenhouse(id: greenhouseID) }

    var body: some View {
        Group {
            if let greenhouse {
                profileList(greenhouse)
            } else {
                ContentUnavailableView("Greenhouse not found", systemImage: "building.2")
            }
        }
    }

    private func profileList(_ item: Greenhouse) -> some View {
        let treesHere = library.trees(at: item.locationID)
        let gardenName = library.gardenName(for: item.gardenID)
        let springYear = library.location(id: item.locationID)?.greenhouseSpringCheckYear
        let yearNow = Calendar.current.component(.year, from: .now)

        return List {
            Section {
                VStack(alignment: .leading, spacing: FaloSpacing.small) {
                    Text(item.name)
                        .font(FaloTypography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Text(item.form.title)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
                .padding(.vertical, FaloSpacing.small)
                .listRowBackground(BonsaiWorldColors.surface)
            }

            Section("Identity") {
                profileRow(label: "Garden", value: gardenName ?? "")
                profileRow(label: "Form", value: item.form.title)
                profileRow(label: "Trees", value: treesHere.count == 1 ? "1 Tree" : "\(treesHere.count) Trees")
            }

            Section("Construction") {
                profileRow(label: "Frame", value: item.frameMaterial?.title ?? "")
                profileRow(label: "Glazing", value: item.glazing?.title ?? "")
                profileRow(
                    label: "Thickness",
                    value: item.glazingThicknessMillimetres.map { "\($0) mm" } ?? ""
                )
                profileRow(label: "Notes", value: item.constructionNotes)
            }

            Section("Systems") {
                profileRow(label: "Auto watering", value: yesNo(item.hasAutoWatering))
                if item.hasAutoWatering {
                    profileRow(label: "Watering notes", value: item.autoWateringNotes)
                }
                profileRow(label: "Power", value: yesNo(item.hasPower))
                profileRow(label: "Lighting", value: yesNo(item.hasLighting))
                profileRow(label: "Heating", value: yesNo(item.hasHeating))
            }

            Section("Care") {
                profileRow(label: "Snow check", value: yesNo(item.needsSnowCheck))
                profileRow(
                    label: "Last snow check",
                    value: item.lastSnowCheckDate.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? ""
                )
                profileRow(label: "Wash after winter", value: yesNo(item.needsWashAfterWinter))
                profileRow(
                    label: "Last wash year",
                    value: item.lastWashYear.map(String.init) ?? ""
                )
                profileRow(
                    label: "Spring heat / vent",
                    value: springYear.map { "Done \($0)" } ?? "Not done"
                )
                profileRow(label: "Temperature notes", value: item.temperatureCheckNotes)

                if item.needsSnowCheck {
                    Button("Mark snow checked") {
                        try? library.markGreenhouseSnowChecked(id: item.id)
                    }
                }
                if item.needsWashAfterWinter {
                    Button("Mark washed \(yearNow)") {
                        try? library.markGreenhouseWashed(id: item.id, year: yearNow)
                    }
                }
                Button(springYear == yearNow ? "Spring check done" : "Mark spring check done") {
                    try? library.markGreenhouseSpringCheckDone(id: item.id, year: yearNow)
                }
                .disabled(springYear == yearNow)
            }

            Section("Economy") {
                profileRow(label: "Origin", value: item.origin.title)
                profileRow(
                    label: "Cost",
                    value: item.cost.map {
                        $0.formatted(.number.precision(.fractionLength(0...2)))
                    } ?? ""
                )
                profileRow(label: "Brand", value: item.brand)
                profileRow(label: "Supplier", value: item.supplierName)
                profileRow(label: "Contact", value: item.supplierContact)
            }

            Section("Notes") {
                profileRow(label: "Notes", value: item.notes)
            }

            Section(treesHere.count == 1 ? "1 Tree Here" : "\(treesHere.count) Trees Here") {
                if treesHere.isEmpty {
                    Text("No Trees")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                        .listRowBackground(BonsaiWorldColors.surface)
                } else {
                    ForEach(treesHere) { tree in
                        Button {
                            openMobileTree(tree.id)
                        } label: {
                            Text(tree.bonsaiName.isEmpty ? "Untitled Tree" : tree.bonsaiName)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .listRowBackground(BonsaiWorldColors.surface)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Greenhouse")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { isEditing = true }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Delete", role: .destructive) { confirmDelete = true }
            }
        }
        .sheet(isPresented: $isEditing) {
            EditGreenhouseView(greenhouseID: greenhouseID)
        }
        .confirmationDialog(
            "Delete greenhouse?",
            isPresented: $confirmDelete,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) { confirmDeleteAction() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Removes the greenhouse and its Location. Trees must be moved first.")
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

    private func profileRow(label: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            Spacer(minLength: FaloSpacing.small)
            Text(value.isEmpty ? "—" : value)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .multilineTextAlignment(.trailing)
        }
        .listRowBackground(BonsaiWorldColors.surface)
    }

    private func yesNo(_ value: Bool) -> String { value ? "Yes" : "No" }

    private func confirmDeleteAction() {
        do {
            try library.deleteGreenhouse(id: greenhouseID)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
