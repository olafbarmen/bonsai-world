//
//  MobileSocialSettingsView.swift
//  Bonsai World
//
//  Settings → Social — Mac parity (opt-in + share level legend).
//

import SwiftUI

struct MobileSocialSettingsView: View {
    @Bindable private var prefs = MobileRegionalPreferences.shared

    var body: some View {
        Form {
            Section {
                Toggle("Social", isOn: $prefs.isSocialEnabled)
            } header: {
                Text("Participation")
            } footer: {
                Text(
                    prefs.isSocialEnabled
                        ? "Social is on. Choose a share level on each Tree. Sharing stays in this library for now — network sharing comes later."
                        : "When Social is off, Trees are not offered for sharing — even if a share level is set."
                )
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            }

            Section("Share levels") {
                ForEach(SocialShareLevel.allCases) { level in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(level.title)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                        Text(level.detail)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Social")
        .navigationBarTitleDisplayMode(.inline)
    }
}
