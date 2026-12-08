//
//  NewSeedBatchView.swift
//  Bonsai World
//
//  Field New Seed Batch — same species sources as Mac (catalog + Trees).
//

import SwiftUI

struct NewSeedBatchView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    var onCreated: (UUID) -> Void

    @State private var search = ""
    @State private var selectedSpeciesID: UUID?
    @State private var nickname: String = ""
    @State private var seedCount = "50"
    @State private var source = ""
    @State private var seedYear = Calendar.current.component(.year, from: Date())
    @State private var locationID: UUID?
    @State private var notes = ""

    private var matches: [SeedSpeciesChoice] {
        let trees = library.trees.map {
            (
                scientificName: $0.botanicalName,
                commonName: $0.nickname,
                speciesID: $0.speciesID
            )
        }
        return SeedSpeciesSearch.matches(
            search: search,
            catalogProfiles: SeedStratificationCatalogData.all,
            treeBotanicals: trees
        )
    }

    private var selectedChoice: SeedSpeciesChoice? {
        guard let selectedSpeciesID else { return nil }
        if let hit = matches.first(where: { $0.speciesID == selectedSpeciesID }) {
            return hit
        }
        return library.stratificationProfile(speciesID: selectedSpeciesID).map {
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
        return library.stratificationProfile(speciesID: selectedSpeciesID)
            ?? selectedChoice.flatMap { library.stratificationProfile(matchingScientificName: $0.scientificName) }
    }

    private var canSave: Bool {
        selectedChoice != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Search botanical or common name", text: $search)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Search species")
                        .onChange(of: search) { _, _ in
                            if let selected = selectedChoice,
                               !matches.contains(where: { $0.speciesID == selected.speciesID }) {
                                selectedSpeciesID = nil
                            }
                        }

                    if search.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 {
                        Text("Type at least 2 characters. Search uses the stratification catalog and species from Trees.")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    } else if matches.isEmpty {
                        Text("No matching species in the catalog or Trees.")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    } else {
                        Picker("Species", selection: $selectedSpeciesID) {
                            Text("Select").tag(Optional<UUID>.none)
                            ForEach(matches) { choice in
                                Text(choice.pickerLabel)
                                    .tag(Optional(choice.speciesID))
                            }
                        }
                        .accessibilityLabel("Species")
                    }

                } header: {
                    Text("Species")
                }

                if let selectedProfile {
                    Section {
                        Text(selectedProfile.treatmentType.title)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        ForEach(selectedProfile.treatmentPhasesForStart) { step in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(step.type.title)
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                                if step.isOptional {
                                    Text("optional")
                                        .font(FaloTypography.caption)
                                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                                }
                                if let days = step.durationLabel {
                                    Text("Advised: \(days)")
                                        .font(FaloTypography.caption)
                                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                                }
                                if let temp = step.temperatureLabel {
                                    Text(temp)
                                        .font(FaloTypography.caption)
                                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityElement(children: .combine)
                        }
                    } header: {
                        Text("Recommended process")
                    }
                } else if selectedChoice != nil {
                    Section {
                        Text("No stratification profile in the catalog for this species yet. You can still create the batch.")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                }

                Section {
                    TextField("Nickname", text: $nickname)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Nickname")
                    TextField("Number of seeds", text: $seedCount)
                        .keyboardType(.numberPad)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Number of seeds")
                    TextField("Source", text: $source)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Source")
                    TextField("Seed year", value: $seedYear, format: .number.grouping(.never))
                        .keyboardType(.numberPad)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Seed year")
                    Picker("Location", selection: $locationID) {
                        Text("None").tag(Optional<UUID>.none)
                        ForEach(library.orderedLocations) { location in
                            Text(location.name).tag(Optional(location.id))
                        }
                    }
                    .accessibilityLabel("Location")
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Notes")
                } header: {
                    Text("Batch")
                }
            }
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("New Seed Batch")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
            .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
        }
    }

    private func save() {
        guard let choice = selectedChoice else { return }
        let count = Int(seedCount.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        guard let batch = library.addSeedBatch(
            name: choice.scientificName,
            species: choice.commonName,
            nickname: nickname,
            speciesID: choice.speciesID,
            initialSeedCount: max(0, count),
            source: source,
            seedYear: seedYear,
            locationID: locationID,
            notes: notes
        ) else { return }
        onCreated(batch.id)
        dismiss()
    }
}

#Preview {
    NewSeedBatchView(onCreated: { _ in })
        .environment(DemoLibrary.preview)
}
