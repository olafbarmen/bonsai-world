//
//  NotificationsSettingsView.swift
//  Bonsai World
//
//  Settings → Notifications. Today / Overdue / Weather (local). Care dates in Settings → Care.
//

import AppKit
import SwiftUI

struct NotificationsSettingsView: View {
    @Environment(CareNotificationService.self) private var careNotificationService
    @Environment(WeatherService.self) private var weatherService
    @Environment(UserProfileStore.self) private var userProfile

    @State private var todayTasksEnabled = MacCareNotificationPreferences.isTodayEnabled
    @State private var overdueEnabled = MacCareNotificationPreferences.isOverdueEnabled
    @State private var weatherAlertsEnabled = MacWeatherAlertsNotifier.isEnabled

    private var hasGardenPosition: Bool {
        let garden = userProfile.defaultGarden
        return garden?.latitude != nil && garden?.longitude != nil
    }

    var body: some View {
        Form {
            Section {
                Toggle("Today Tasks at 07:00", isOn: $todayTasksEnabled)
                    .onChange(of: todayTasksEnabled) { _, newValue in
                        MacCareNotificationPreferences.isTodayEnabled = newValue
                        careNotificationService.refresh()
                    }
                Toggle("Overdue Care at 07:00", isOn: $overdueEnabled)
                    .onChange(of: overdueEnabled) { _, newValue in
                        MacCareNotificationPreferences.isOverdueEnabled = newValue
                        careNotificationService.refresh()
                    }
                Button("Open Notification Settings") {
                    openSystemNotificationSettings()
                }
            } header: {
                Text("Tasks")
            } footer: {
                Text("Local reminders on this Mac. Today covers due tasks; Overdue covers care that can still be done late.")
                    .font(FaloTypography.caption)
            }

            Section {
                Toggle("Weather Care Alerts", isOn: $weatherAlertsEnabled)
                    .onChange(of: weatherAlertsEnabled) { _, newValue in
                        MacWeatherAlertsNotifier.isEnabled = newValue
                        syncWeatherAlerts()
                    }
                if !hasGardenPosition {
                    Text("Set a Garden Position under Gardens → Edit Map so weather can load.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
            } header: {
                Text("Weather")
            } footer: {
                Text("Heat, frost, heavy rain, and strong wind. Morning note at 07:15, and a heads-up when you open the app if risks change.")
                    .font(FaloTypography.caption)
            }

            Section {
                Text("These preferences stay on this Mac. No iPhone or cloud push is required.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        }
        .formStyle(.grouped)
        .faloScrollSurface()
        .bonsaiWorkspaceNavigationTitle("Notifications")
        .onAppear {
            syncWeatherAlerts()
        }
    }

    private func syncWeatherAlerts() {
        let risks: [String]
        if let snapshot = weatherService.snapshot {
            risks = WeatherRiskAssessment.todaysRisks(for: snapshot)
        } else {
            risks = []
        }
        MacWeatherAlertsNotifier.sync(
            risks: risks,
            hasGardenPosition: hasGardenPosition
        )
    }

    private func openSystemNotificationSettings() {
        let candidates = [
            "x-apple.systempreferences:com.apple.Notifications-Settings.extension",
            "x-apple.systempreferences:com.apple.preference.notifications",
        ]
        for string in candidates {
            if let url = URL(string: string), NSWorkspace.shared.open(url) {
                return
            }
        }
    }
}

#Preview {
    NotificationsSettingsView()
}
