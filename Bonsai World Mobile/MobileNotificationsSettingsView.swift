//
//  MobileNotificationsSettingsView.swift
//  Bonsai World
//
//  Settings → Notifications — Today / Overdue / Weather (local). Care dates in Settings → Care.
//

import SwiftUI
import UIKit

struct MobileNotificationsSettingsView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.openURL) private var openURL

    @State private var todayTasksEnabled = MobileTodayTasksNotifier.isTodayEnabled
    @State private var overdueEnabled = MobileTodayTasksNotifier.isOverdueEnabled
    @State private var weatherAlertsEnabled = MobileWeatherAlertsNotifier.isEnabled
    @State private var weather = MobileWeatherService()

    private var hasGardenPosition: Bool {
        let garden = library.defaultGarden
        return garden?.latitude != nil && garden?.longitude != nil
    }

    var body: some View {
        Form {
            Section {
                Toggle("Today Tasks at 07:00", isOn: $todayTasksEnabled)
                    .onChange(of: todayTasksEnabled) { _, newValue in
                        MobileTodayTasksNotifier.isTodayEnabled = newValue
                        library.refreshCareNotifications()
                    }
                Toggle("Overdue Care at 07:00", isOn: $overdueEnabled)
                    .onChange(of: overdueEnabled) { _, newValue in
                        MobileTodayTasksNotifier.isOverdueEnabled = newValue
                        library.refreshCareNotifications()
                    }
                Button("Open Notification Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
                .foregroundStyle(BonsaiWorldColors.accent)
            } header: {
                sectionTitle("Tasks")
            } footer: {
                Text("Local reminders on this iPhone. Today covers due tasks; Overdue covers care that can still be done late.")
                    .font(FaloTypography.caption)
            }

            Section {
                Toggle("Weather Care Alerts", isOn: $weatherAlertsEnabled)
                    .onChange(of: weatherAlertsEnabled) { _, newValue in
                        MobileWeatherAlertsNotifier.isEnabled = newValue
                        Task { await refreshWeatherAlerts() }
                    }
                if !hasGardenPosition {
                    Text("Set a Garden Position under Gardens → Edit Map so weather can load.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
            } header: {
                sectionTitle("Weather")
            } footer: {
                Text("Heat, frost, heavy rain, and strong wind. Morning note at 07:15, and a heads-up when you open the app if risks change.")
                    .font(FaloTypography.caption)
            }

            Section {
                Text("These preferences stay on this iPhone. No Mac or cloud push is required.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        }
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await refreshWeatherAlerts()
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(FaloTypography.sectionHeading)
            .foregroundStyle(BonsaiWorldColors.textPrimary)
            .textCase(nil)
    }

    private func refreshWeatherAlerts() async {
        let garden = library.defaultGarden
        await weather.refreshIfNeeded(latitude: garden?.latitude, longitude: garden?.longitude)
        let risks: [String]
        if let snapshot = weather.snapshot {
            risks = WeatherRiskAssessment.todaysRisks(for: snapshot)
        } else {
            risks = []
        }
        MobileWeatherAlertsNotifier.sync(
            risks: risks,
            hasGardenPosition: hasGardenPosition
        )
    }
}
