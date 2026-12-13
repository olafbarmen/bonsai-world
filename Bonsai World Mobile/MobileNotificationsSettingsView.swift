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
    @State private var seasonalAlerts = MobileNotificationPreferences.delivery(for: .seasonalAlerts)
    @State private var workTypeModes: [UUID: NotificationDeliveryMode] = {
        Dictionary(
            uniqueKeysWithValues: MobileNotificationPreferences.workTypesForSettings.map {
                ($0.id, MobileNotificationPreferences.delivery(forWorkTypeID: $0.id))
            }
        )
    }()
    @State private var weather = MobileWeatherService()
    @State private var digestSlots = CareDigestSlotStore.slots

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
                ForEach(digestSlots) { slot in
                    HStack {
                        DatePicker(
                            "Digest time",
                            selection: slotTimeBinding(slot),
                            displayedComponents: .hourAndMinute
                        )
                        .labelsHidden()
                        Spacer(minLength: 0)
                        if digestSlots.count > 0 {
                            Button(role: .destructive) {
                                CareDigestSlotStore.remove(slot)
                                digestSlots = CareDigestSlotStore.slots
                                library.refreshCareNotifications()
                            } label: {
                                Image(systemName: "minus.circle.fill")
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel("Remove \(slot.displayLabel)")
                        }
                    }
                }
                if digestSlots.count < CareDigestSlot.maxCount {
                    Button("Add time") {
                        digestSlots = CareDigestSlotStore.addSlot()
                        library.refreshCareNotifications()
                    }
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
                Text("iPhone and app: lock screen / Notification Center at your digest times when there is something to do (app can be closed), and Home → Alerts. Times use quarter hours. Empty list means no digest notifications. In app only: Alerts only.")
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
                Text("Heat, frost, heavy rain, and strong wind. iPhone and app: morning note at 07:15, and a heads-up when risks change — including when the app is closed, when iOS allows a background refresh.")
                    .font(FaloTypography.caption)
            }

            Section {
                deliveryPicker("Seasonal alerts", selection: $seasonalAlerts) { mode in
                    MobileNotificationPreferences.setDelivery(mode, for: .seasonalAlerts)
                    library.refreshCareNotifications()
                }
            } header: {
                sectionTitle("Seasonal")
            } footer: {
                Text("Species and Care Calendar tips on Home → Alerts. iPhone and app: morning note at 07:15 when something is active. Turn individual rows on or off under Preferences → Seasonal alerts.")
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
                Text("These preferences stay on this iPhone. Off · In app only · iPhone and app.")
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

    private func slotTimeBinding(_ slot: CareDigestSlot) -> Binding<Date> {
        Binding(
            get: {
                (digestSlots.first(where: { $0.id == slot.id }) ?? slot).date()
            },
            set: { newDate in
                let updated = CareDigestSlot.from(date: newDate)
                CareDigestSlotStore.replace(slot, with: updated)
                digestSlots = CareDigestSlotStore.slots
                library.refreshCareNotifications()
            }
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
