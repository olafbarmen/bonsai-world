//
//  MobileAppearanceSettingsView.swift
//  Bonsai World
//
//  Settings → Appearance — Theme (Light / Dark). Same labels as Mac.
//

import SwiftUI

struct MobileAppearanceSettingsView: View {
    @Bindable private var preferences = MobileRegionalPreferences.shared

    var body: some View {
        Form {
            Section {
                Picker("Theme", selection: $preferences.theme) {
                    ForEach(AppTheme.allCases) { theme in
                        Text(theme.menuTitle).tag(theme)
                    }
                }
                .accessibilityLabel("Theme")
            } header: {
                Text("Theme")
            } footer: {
                Text("Dark uses a forest-green menu with light text. Cards stay light.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        }
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Appearance")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        MobileAppearanceSettingsView()
    }
}
