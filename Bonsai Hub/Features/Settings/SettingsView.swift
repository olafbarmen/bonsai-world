//
//  SettingsView.swift
//  Bonsai World
//
//  My World content column — Personal through System.
//

import SwiftUI

struct SettingsView: View {
    @Environment(AppState.self) private var appState

    private var appVersionLine: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
        return "Version \(version) (\(build))"
    }

    var body: some View {
        @Bindable var appState = appState

        List(selection: $appState.selectedSettingsPane) {
            Section("Personal") {
                settingsRow(.gettingStarted)
                settingsRow(.macAndIPhone)
                settingsRow(.sendFeedback)
                settingsRow(.userProfile)
            }
            Section("Appearance") {
                settingsRow(.appearance)
            }
            Section("Preferences") {
                settingsRow(.regionalSettings)
                settingsRow(.notifications)
                settingsRow(.care)
                settingsRow(.seasonalAlerts)
                // Experience + Social deferred — see Documentation/Project/DeferredSettingsFeatures.md
            }
            Section("Catalog") {
                settingsRow(.referenceData)
                settingsRow(.potBrandsAndMakers)
                settingsRow(.seedStratificationKnowledge)
                settingsRow(.bonsAIAddOn)
            }
            Section("Library") {
                settingsRow(.libraryManagement)
            }
            Section("System") {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text("Bonsai World")
                        .font(FaloTypography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Text(appVersionLine)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
                .accessibilityElement(children: .combine)
                .listRowBackground(
                    SidebarRowBackground(
                        isSelected: false,
                        baseFill: BonsaiWorldColors.canvas
                    )
                )
            }
        }
        .faloWarmContentList()
        .bonsaiWorkspaceNavigationTitle("My World")
        .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 260)
    }

    private func settingsRow(_ pane: SettingsPane) -> some View {
        Label(pane.title, systemImage: pane.systemImage)
            .foregroundStyle(BonsaiWorldColors.textPrimary)
            .tag(pane)
            .listRowBackground(
                SidebarRowBackground(
                    isSelected: appState.selectedSettingsPane == pane,
                    baseFill: BonsaiWorldColors.canvas
                )
            )
    }
}

#Preview {
    SettingsView()
        .environment(AppState())
}
