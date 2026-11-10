//
//  MobileSettingsView.swift
//  Bonsai World
//
//  Settings hub — same sections and destinations as Mac SettingsView.
//

import SwiftUI

struct MobileSettingsView: View {
    @Environment(\.dismiss) private var dismiss

    private var appVersionLine: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
        return "Version \(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Account") {
                    settingsLink("User Profile") {
                        MobileUserProfileSettingsView()
                    }
                }

                Section("Preferences") {
                    settingsLink("Regional Settings") {
                        MobileRegionalSettingsView()
                    }
                    settingsLink("Appearance") {
                        MobileAppearanceSettingsView()
                    }
                    // Experience + Social deferred —
                    // Documentation/Project/DeferredSettingsFeatures.md
                    settingsLink("Notifications") {
                        MobileNotificationsSettingsView()
                    }
                    settingsLink("Care") {
                        MobileCareSettingsView()
                    }
                }

                Section("Data") {
                    settingsLink("Reference Data") {
                        MobileReferenceDataSettingsView()
                    }
                }

                Section("Inventory") {
                    settingsLink("Pot Brands & Makers") {
                        MobilePotBrandsAndMakersView()
                    }
                }

                Section("Bonsai Knowledge") {
                    settingsLink("Seed Stratification") {
                        MobileSeedStratificationSettingsView()
                    }
                }

                Section("Library") {
                    settingsLink("Library Management") {
                        MobileLibraryManagementView()
                    }
                    settingsLink("Getting Started") {
                        MobileGettingStartedView()
                    }
                }

                Section("About") {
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
                }
            }
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
        }
        .tint(BonsaiWorldColors.accent)
        .preferredColorScheme(.light)
    }

    private func settingsLink<Destination: View>(
        _ title: String,
        @ViewBuilder destination: () -> Destination
    ) -> some View {
        NavigationLink(title) {
            destination()
        }
        .font(FaloTypography.caption)
        .foregroundStyle(BonsaiWorldColors.textPrimary)
        .accessibilityLabel(title)
    }
}

#Preview {
    MobileSettingsView()
        .environment(DemoLibrary.preview)
}
