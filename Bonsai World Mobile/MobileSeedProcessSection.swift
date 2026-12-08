//
//  MobileSeedProcessSection.swift
//  Bonsai World
//
//  Catalog process for a seed batch — Mac Seed Batch detail right panel (compact).
//

import SwiftUI

struct MobileSeedProcessSection: View {
    let profile: SpeciesStratificationProfile
    /// When false, omit the outer Section chrome (embed inside DisclosureGroup).
    var showsHeader: Bool = true

    var body: some View {
        if showsHeader {
            Section {
                processRows
            } header: {
                Text("Recommended process")
            } footer: {
                Text("From Settings → Bonsai Knowledge → Seed Stratification.")
            }
        } else {
            processRows
        }
    }

    @ViewBuilder
    private var processRows: some View {
        labeled("Treatment", profile.treatmentType.title)
        if profile.soakingRequired || profile.soakStep != nil {
            labeled(
                "Soaking",
                profile.soakStep?.isOptional == true ? "Recommended (optional)" : "Recommended"
            )
        }
        if let warm = profile.warmStep {
            if let days = warm.durationLabel {
                labeled("Warm stratification", days)
            } else if let temp = warm.temperatureLabel {
                labeled("Warm stratification", temp)
            } else {
                labeled("Warm stratification", "See sequence")
            }
        }
        if let cold = profile.coldStep {
            if let days = cold.durationLabel {
                labeled("Cold stratification", days)
            } else if let temp = cold.temperatureLabel {
                labeled("Cold stratification", temp)
            } else {
                labeled("Cold stratification", "See sequence")
            }
        }
        labeled("Confidence", profile.confidenceLevel.title)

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

/// Catalog guidance only — botanical / common / nickname live in Identity.
struct MobileSeedSpeciesDetails: View {
    let profile: SpeciesStratificationProfile
    /// When true, only nested disclosures (no outer Section / bonsai relevance block).
    var embedsDisclosuresOnly: Bool = false

    var body: some View {
        if embedsDisclosuresOnly {
            disclosureStack
        } else {
            if !profile.bonsaiRelevance.isEmpty {
                Section {
                    Text(profile.bonsaiRelevance)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                } header: {
                    Text("Bonsai relevance")
                }
                .listRowBackground(BonsaiWorldColors.surface)
            }
            disclosureStack
        }
    }

    @ViewBuilder
    private var disclosureStack: some View {
        speciesDisclosure("Treatment details") {
            labeled("Treatment required", profile.treatmentRequired ? "Yes" : "No")
            labeled("Scarification", profile.scarificationRequired ? "May be required" : "Not indicated as required")
            labeled("Soaking", profile.soakingRequired ? "May help" : "Not indicated as required")
            labeled("Difficulty", profile.difficulty.title)
        }
        speciesDisclosure("Why this treatment?") {
            Text(profile.whyThisTreatment)
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
        }
        speciesDisclosure("Monitoring") {
            Text(profile.monitoringNotes)
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
        }
        speciesDisclosure("Germination") {
            if let range = SpeciesStratificationProfile.temperatureRangeLabel(
                min: profile.germinationTemperatureMin,
                max: profile.germinationTemperatureMax
            ) {
                labeled("Germination temperature", range)
            }
            if !profile.sowingDepthGuidance.isEmpty {
                Text(profile.sowingDepthGuidance)
                    .font(FaloTypography.body)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
            }
        }
        speciesDisclosure("Sources") {
            if profile.sources.isEmpty {
                Text("No sources attached — treat values as unverified.")
                    .font(FaloTypography.body)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            } else {
                ForEach(profile.sources) { source in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(source.displayLine)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                        Text(source.sourceType.title)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                }
            }
        }
        speciesDisclosure("Notes") {
            Text(profile.notes.isEmpty ? "—" : profile.notes)
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
        }
    }

    @ViewBuilder
    private func speciesDisclosure<Content: View>(
        _ title: String,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        if embedsDisclosuresOnly {
            DisclosureGroup(title) {
                VStack(alignment: .leading, spacing: FaloSpacing.small) {
                    content()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, FaloSpacing.xSmall)
            }
            .font(FaloTypography.caption.weight(.semibold))
        } else {
            Section {
                DisclosureGroup(title) {
                    VStack(alignment: .leading, spacing: FaloSpacing.small) {
                        content()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, FaloSpacing.xSmall)
                }
                .font(FaloTypography.caption.weight(.semibold))
            }
            .listRowBackground(BonsaiWorldColors.surface)
        }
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
