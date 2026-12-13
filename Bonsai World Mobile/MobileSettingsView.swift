//
//  MobileSettingsView.swift
//  Bonsai World
//
//  My World hub — same sections and destinations as Mac SettingsView.
//

import SwiftUI

struct MobileSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openMobileSearch) private var openMobileSearch

    private var appVersionLine: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
        return "Version \(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Personal") {
                    Button {
                        openMobileSearch()
                    } label: {
                        Text("Search")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(BonsaiWorldColors.surface)
                    .accessibilityLabel("Search")
                    .accessibilityHint("Opens the Search tab")

                    settingsLink("Welcome to Bonsai World") {
                        MobileGettingStartedView()
                    }
                    settingsLink("Mac and iPhone") {
                        MobileMacAndIPhoneView()
                    }
                    settingsLink("Send feedback") {
                        MobileFeedbackView()
                    }
                    settingsLink("User Profile") {
                        MobileUserProfileSettingsView()
                    }
                }

                Section("Appearance") {
                    settingsLink("Appearance") {
                        MobileAppearanceSettingsView()
                    }
                }

                Section("Preferences") {
                    settingsLink("Regional Settings") {
                        MobileRegionalSettingsView()
                    }
                    // Experience + Social deferred —
                    // Documentation/Project/DeferredSettingsFeatures.md
                    settingsLink("Notifications") {
                        MobileNotificationsSettingsView()
                    }
                    settingsLink("Care") {
                        MobileCareSettingsView()
                    }
                    settingsLink("Seasonal alerts") {
                        MobileSeasonalAlertsSettingsView()
                    }
                }

                Section("Catalog") {
                    settingsLink("Reference Data") {
                        MobileReferenceDataSettingsView()
                    }
                    settingsLink("Pot Brands & Makers") {
                        MobilePotBrandsAndMakersView()
                    }
                    settingsLink("Seed Stratification") {
                        MobileSeedStratificationSettingsView()
                    }
                    settingsLink("API Add-on") {
                        MobileBonsAIAddOnSettingsView()
                    }
                }

                Section("Library") {
                    settingsLink("Library Management") {
                        MobileLibraryManagementView()
                    }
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
                }
            }
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .navigationTitle("My World")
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
        NavigationLink {
            destination()
        } label: {
            Text(title)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
        }
        .listRowBackground(BonsaiWorldColors.surface)
    }
}

#Preview {
    MobileSettingsView()
}
