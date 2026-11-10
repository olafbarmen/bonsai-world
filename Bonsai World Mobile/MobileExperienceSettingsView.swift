//
//  MobileExperienceSettingsView.swift
//  Bonsai World
//
//  Settings → Experience — Essentials / Practice / Complete (Mac parity).
//

import SwiftUI

struct MobileExperienceSettingsView: View {
    @Bindable private var prefs = MobileRegionalPreferences.shared

    var body: some View {
        Form {
            Section {
                Picker("Edition", selection: $prefs.experienceEdition) {
                    ForEach(ExperienceEdition.allCases) { edition in
                        Text(edition.menuTitle).tag(edition)
                    }
                }
                .pickerStyle(.inline)

                Text(prefs.experienceEdition.help)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            } header: {
                Text("Experience")
            } footer: {
                Text("One library for every edition. Switching only changes which tools and details you see — never your data. Full menu planning matrix lives on Mac Settings → Experience.")
                    .font(FaloTypography.caption)
            }
        }
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Experience")
        .navigationBarTitleDisplayMode(.inline)
    }
}
