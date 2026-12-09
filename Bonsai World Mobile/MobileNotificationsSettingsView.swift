//
//  MobileNotificationsSettingsView.swift
//  Bonsai World
//
//  My World → Notifications — per-element Off / In app only / On phone (G4).
//

import SwiftUI
import UIKit

struct MobileNotificationsSettingsView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.openURL) private var openURL

    @State private var todayTasks = MobileNotificationPreferences.delivery(for: .todayTasks)
    @State private var overdueCare = MobileNotificationPreferences.delivery(for: .overdueCare)
    @State private var weatherCare = MobileNotificationPreferences.delivery(for: .weatherCare)
    @State private var winterCare = MobileNotificationPreferences.delivery(for: .winterCare)
    @State private var springCare = MobileNotificationPreferences.delivery(for: .springCare)
    @State private var greenhouseCheck = MobileNotificationPreferences.delivery(for: .greenhouseCheck)
    @State private var fertilizerBags = MobileNotificationPreferences.delivery(for: .fertilizerBags)
    @State private var workTypeModes: [UUID: NotificationDeliveryMode] = {
        Dictionary(
            uniqueKeysWithValues: MobileNotificationPreferences.workTypesForSettings.map {
                ($0.id, MobileNotificationPreferences.delivery(forWorkTypeID: $0.id))
            }
        )
    }()
    @State private var weather = MobileWeatherService()

    private var hasGardenPosition: Bool {
        let garden = library.defaultGarden
        return garden?.latitude != nil && garden?.longitude != nil
    }

    var body: some View {
        Form {
            Section {
                deliveryPicker("Today Tasks", selection: $todayTasks) { mode in
                    MobileNotificationPreferences.setDelivery(mode, for: .todayTasks)
                    library.refreshCareNotifications()
                }
                deliveryPicker("Overdue Care", selection: $overdueCare) { mode in
                    MobileNotificationPreferences.setDelivery(mode, for: .overdueCare)
                    library.refreshCareNotifications()
                }
                Button("Open Notification Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
                .foregroundStyle(BonsaiWorldColors.accent)
            } header: {
                sectionTitle("Digests")
            } footer: {
                Text("On phone uses the lock screen and Notification Center at 07:00, even when Bonsai World is closed. In app only keeps the row on Home → Alerts.")
                    .font(FaloTypography.caption)
            }

            Section {
                deliveryPicker("Weather Care", selection: $weatherCare) { mode in
                    MobileNotificationPreferences.setDelivery(mode, for: .weatherCare)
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
                Text("Heat, frost, heavy rain, and strong wind. On phone: morning note at 07:15, and a heads-up when risks change.")
                    .font(FaloTypography.caption)
            }

            Section {
                deliveryPicker("Winter Care", selection: $winterCare) { mode in
                    MobileNotificationPreferences.setDelivery(mode, for: .winterCare)
                    library.refreshCareNotifications()
                }
                deliveryPicker("Spring Care", selection: $springCare) { mode in
                    MobileNotificationPreferences.setDelivery(mode, for: .springCare)
                    library.refreshCareNotifications()
                }
                deliveryPicker("Greenhouse check", selection: $greenhouseCheck) { mode in
                    MobileNotificationPreferences.setDelivery(mode, for: .greenhouseCheck)
                    library.refreshCareNotifications()
                }
                deliveryPicker("Fertilizer bags", selection: $fertilizerBags) { mode in
                    MobileNotificationPreferences.setDelivery(mode, for: .fertilizerBags)
                    library.refreshCareNotifications()
                }
            } header: {
                sectionTitle("Care system")
            } footer: {
                Text("Controls Home → Alerts and whether these tasks count toward phone digests. Change freely through the year.")
                    .font(FaloTypography.caption)
            }

            Section {
                ForEach(MobileNotificationPreferences.workTypesForSettings) { item in
                    deliveryPicker(item.name, selection: workTypeBinding(item.id)) { mode in
                        MobileNotificationPreferences.setDelivery(mode, forWorkTypeID: item.id)
                        library.refreshCareNotifications()
                    }
                }
            } header: {
                sectionTitle("Work types")
            } footer: {
                Text("Mute a type (for example Watering in summer or on holiday) without turning off all care alerts.")
                    .font(FaloTypography.caption)
            }

            Section {
                Text("These preferences stay on this iPhone. Off · In app only · On phone (app can be closed).")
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

    private func workTypeBinding(_ id: UUID) -> Binding<NotificationDeliveryMode> {
        Binding(
            get: { workTypeModes[id] ?? .onPhone },
            set: { workTypeModes[id] = $0 }
        )
    }

    private func deliveryPicker(
        _ title: String,
        selection: Binding<NotificationDeliveryMode>,
        onChange: @escaping (NotificationDeliveryMode) -> Void
    ) -> some View {
        Picker(title, selection: selection) {
            ForEach(NotificationDeliveryMode.allCases) { mode in
                Text(mode.title).tag(mode)
            }
        }
        .onChange(of: selection.wrappedValue) { _, newValue in
            onChange(newValue)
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
