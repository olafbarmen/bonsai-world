//
//  MobileSeedStratificationSettingsView.swift
//  Bonsai World
//
//  Settings → Bonsai Knowledge → Seed Stratification — Mac catalog browse.
//  Uses SeedStratificationCatalogData directly (Mac Observable service stays Mac-only).
//

import SwiftUI

struct MobileSeedStratificationSettingsView: View {
    @State private var searchText = ""

    private var allProfiles: [SpeciesStratificationProfile] {
        SeedStratificationCatalogData.all
    }

    private var matches: [SpeciesStratificationProfile] {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if trimmed.count >= 2 {
            return allProfiles.filter { $0.searchText.contains(trimmed) }
        }
        return allProfiles
    }

    var body: some View {
        List {
            Section {
                Text("\(allProfiles.count) species · single source of truth")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }

            Section {
                ForEach(matches) { profile in
                    NavigationLink {
                        MobileSpeciesStratificationProfileDetailView(profile: profile)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(profile.scientificName)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                            Text(profile.commonName)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                            Text("\(profile.treatmentType.title) · \(profile.confidenceLevel.title)")
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textTertiary)
                        }
                    }
                }
            }
        }
        .searchable(text: $searchText, prompt: "Search species")
        .navigationTitle("Seed Stratification")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct MobileSpeciesStratificationProfileDetailView: View {
    let profile: SpeciesStratificationProfile

    var body: some View {
        List {
            Section("Summary") {
                labeled("Treatment", profile.treatmentType.title)
                labeled("Dormancy", profile.dormancyType.title)
                if profile.soakingRequired || profile.soakStep != nil {
                    labeled(
                        "Soaking",
                        profile.soakStep?.isOptional == true ? "Recommended (optional)" : "Recommended"
                    )
                }
                if let warm = profile.warmStep {
                    if let temp = warm.temperatureLabel {
                        labeled("Warm temperature", temp)
                    }
                    if let days = warm.durationLabel {
                        labeled("Warm duration", days)
                    } else if profile.treatmentType == .warmThenCold
                                || profile.treatmentType == .warmStratification
                                || profile.treatmentType == .variable {
                        labeled("Warm duration", "Variable / see sequence")
                    }
                }
                if let cold = profile.coldStep {
                    if let temp = cold.temperatureLabel {
                        labeled("Cold temperature", temp)
                    }
                    if let days = cold.durationLabel {
                        labeled("Cold duration", days)
                    } else {
                        labeled("Cold duration", "Variable")
                    }
                }
                labeled("Moisture", profile.moistureRequirement.title)
                labeled("Confidence", profile.confidenceLevel.title)
            }

            Section("Treatment sequence") {
                ForEach(profile.processSequence) { phase in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(phase.type.title)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                            if phase.isOptional {
                                Text("optional")
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                            }
                        }
                        if let temp = phase.temperatureLabel {
                            Text(temp)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                        }
                        if let days = phase.durationLabel {
                            Text(days)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                        }
                        if !phase.notes.isEmpty {
                            Text(phase.notes)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }

            if !profile.whyThisTreatment.isEmpty {
                Section("Why this treatment?") {
                    Text(profile.whyThisTreatment)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }
            }

            if !profile.monitoringNotes.isEmpty {
                Section("Monitoring") {
                    Text(profile.monitoringNotes)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }
            }

            Section("Details") {
                labeled("Scarification", profile.scarificationRequired ? "May be required" : "Not indicated")
                labeled("Soaking", profile.soakingRequired ? "May help" : "Not indicated")
                labeled("Difficulty", profile.difficulty.title)
            }
        }
        .navigationTitle(profile.scientificName)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func labeled(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            Spacer()
            Text(value)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .multilineTextAlignment(.trailing)
        }
    }
}

#Preview {
    NavigationStack {
        MobileSeedStratificationSettingsView()
    }
}
