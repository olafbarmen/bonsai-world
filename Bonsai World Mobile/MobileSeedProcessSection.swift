//
//  MobileSeedProcessSection.swift
//  Bonsai World
//
//  Catalog process for a seed batch — Mac Seed Batch detail right panel (compact).
//

import SwiftUI

struct MobileSeedProcessSection: View {
    let profile: SpeciesStratificationProfile

    var body: some View {
        Section {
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
        } header: {
            Text("Recommended process")
        } footer: {
            Text("From Settings → Bonsai Knowledge → Seed Stratification.")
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
