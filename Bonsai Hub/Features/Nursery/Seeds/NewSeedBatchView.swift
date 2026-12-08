//
//  NewSeedBatchView.swift
//  Bonsai World
//

import SwiftUI

struct NewSeedBatchView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(SeedBatchService.self) private var seedBatchService
    @Environment(SeedStratificationCatalogService.self) private var catalog
    @Environment(TreeService.self) private var treeService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(AppState.self) private var appState

    @State private var search = ""
    @State private var selectedSpeciesID: UUID?
    @State private var nickname = ""
    @State private var seedCount = "50"
    @State private var source = ""
    @State private var seedYear = Calendar.current.component(.year, from: Date())
    @State private var locationID: UUID?
    @State private var notes = ""
    @State private var errorMessage: String?

    private var matches: [SeedSpeciesChoice] {
        let trees = treeService.trees.map {
            (
                scientificName: $0.botanicalName,
                commonName: $0.nickname,
                speciesID: $0.speciesID
            )
        }
        return SeedSpeciesSearch.matches(
            search: search,
            catalogProfiles: catalog.profiles,
            treeBotanicals: trees
        )
    }

    private var selectedChoice: SeedSpeciesChoice? {
        guard let selectedSpeciesID else { return nil }
        return matches.first { $0.speciesID == selectedSpeciesID }
            ?? catalog.profile(speciesID: selectedSpeciesID).map {
                SeedSpeciesChoice(
                    speciesID: $0.speciesID,
                    scientificName: $0.scientificName,
                    commonName: $0.commonName,
                    hasCatalogProfile: true
                )
            }
    }

    private var selectedProfile: SpeciesStratificationProfile? {
        guard let selectedSpeciesID else { return nil }
        return catalog.profile(speciesID: selectedSpeciesID)
            ?? selectedChoice.flatMap { catalog.profile(matchingScientificName: $0.scientificName) }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Species") {
                    TextField("Search botanical or common name", text: $search)
                        .onChange(of: search) { _, _ in
                            if let selected = selectedChoice,
                               !matches.contains(where: { $0.speciesID == selected.speciesID }) {
                                selectedSpeciesID = nil
                            }
                        }
                    if search.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 {
                        Text("Type at least 2 characters. Search uses the stratification catalog and species from Trees.")
                            .foregroundStyle(.secondary)
                    } else if matches.isEmpty {
                        Text("No matching species in the catalog or Trees.")
                            .foregroundStyle(.secondary)
                    } else {
                        Picker("Species", selection: $selectedSpeciesID) {
                            Text("Select").tag(UUID?.none)
                            ForEach(matches) { choice in
                                Text(choice.pickerLabel)
                                    .tag(Optional(choice.speciesID))
                            }
                        }
                    }
                }
                if let selectedProfile {
                    Section("Recommended process") {
                        Text(selectedProfile.treatmentType.title)
                            .foregroundStyle(.secondary)
                        ForEach(selectedProfile.treatmentPhasesForStart) { step in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(step.type.title)
                                if step.isOptional {
                                    Text("optional")
                                        .foregroundStyle(.secondary)
                                }
                                if let days = step.durationLabel {
                                    Text("Advised: \(days)")
                                        .foregroundStyle(.secondary)
                                }
                                if let temp = step.temperatureLabel {
                                    Text(temp)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .font(.caption)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                } else if selectedChoice != nil {
                    Section {
                        Text("No stratification profile in the catalog for this species yet. You can still create the batch.")
                            .foregroundStyle(.secondary)
                    }
                }
                Section("Batch") {
                    TextField("Nickname", text: $nickname)
                        .help("Optional personal name for this batch — same role as Tree Nickname")
                    TextField("Number of seeds", text: $seedCount)
                    TextField("Source", text: $source)
                    TextField("Seed year", value: $seedYear, format: .number.grouping(.never))
                    Picker("Location", selection: $locationID) {
                        Text("None").tag(UUID?.none)
                        ForEach(referenceData.locations) { location in
                            Text(location.name).tag(Optional(location.id))
                        }
                    }
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("New Seed Batch")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { create() }
                        .disabled(selectedChoice == nil)
                }
            }
            .alert("Could Not Create Batch", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
        .frame(minWidth: 480, minHeight: 420)
    }

    private func create() {
        guard let choice = selectedChoice else { return }
        guard let count = Int(seedCount.trimmingCharacters(in: .whitespacesAndNewlines)), count > 0 else {
            errorMessage = "Enter a valid seed count."
            return
        }
        do {
            let batch = try seedBatchService.createBatch(
                SeedBatchCreateDraft(
                    speciesID: choice.speciesID,
                    botanicalName: choice.scientificName,
                    commonName: choice.commonName,
                    nickname: nickname,
                    initialSeedCount: count,
                    source: source,
                    collectionDate: nil,
                    acquisitionDate: .now,
                    seedYear: seedYear,
                    locationID: locationID,
                    notes: notes
                )
            )
            appState.selectedSeedBatchID = batch.id
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
