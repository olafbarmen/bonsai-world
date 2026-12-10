//
//  NotificationsSettingsView.swift
//  Bonsai World
//
//  My World → Notifications — Off / In app only / Mac and app (G4), Mac parity with iPhone.
//

import AppKit
import SwiftUI

struct NotificationsSettingsView: View {
    @Environment(CareNotificationService.self) private var careNotificationService
    @Environment(WeatherService.self) private var weatherService
    @Environment(UserProfileStore.self) private var userProfile

    @State private var todayTasks = MacNotificationPreferences.delivery(for: .todayTasks)
    @State private var overdueCare = MacNotificationPreferences.delivery(for: .overdueCare)
    @State private var weatherCare = MacNotificationPreferences.delivery(for: .weatherCare)
    @State private var winterCare = MacNotificationPreferences.delivery(for: .winterCare)
    @State private var springCare = MacNotificationPreferences.delivery(for: .springCare)
    @State private var greenhouseCheck = MacNotificationPreferences.delivery(for: .greenhouseCheck)
    @State private var fertilizerBags = MacNotificationPreferences.delivery(for: .fertilizerBags)
    @State private var workTypeModes: [UUID: MacNotificationDeliveryMode] = {
        Dictionary(
            uniqueKeysWithValues: MacNotificationPreferences.workTypesForSettings.map {
                ($0.id, MacNotificationPreferences.delivery(forWorkTypeID: $0.id))
            }
        )
    }()
    @State private var digestSlots = CareDigestSlotStore.slots

    private var hasGardenPosition: Bool {
        let garden = userProfile.defaultGarden
        return garden?.latitude != nil && garden?.longitude != nil
    }

    var body: some View {
        Form {
            Section {
                deliveryPicker("Today Tasks", selection: $todayTasks) { mode in
                    MacNotificationPreferences.setDelivery(mode, for: .todayTasks)
                    careNotificationService.refresh()
                }
                deliveryPicker("Overdue Care", selection: $overdueCare) { mode in
                    MacNotificationPreferences.setDelivery(mode, for: .overdueCare)
                    careNotificationService.refresh()
                }
                ForEach(digestSlots) { slot in
                    HStack {
                        DatePicker(
                            "Digest time",
                            selection: slotTimeBinding(slot),
                            displayedComponents: .hourAndMinute
                        )
                        .labelsHidden()
                        .frame(maxWidth: 120, alignment: .leading)
                        Spacer(minLength: 0)
                        Button(role: .destructive) {
                            CareDigestSlotStore.remove(slot)
                            digestSlots = CareDigestSlotStore.slots
                            careNotificationService.refresh()
                        } label: {
                            Image(systemName: "minus.circle.fill")
                        }
                        .buttonStyle(.borderless)
                        .help("Remove \(slot.displayLabel)")
                    }
                }
                if digestSlots.count < CareDigestSlot.maxCount {
                    Button("Add time") {
                        digestSlots = CareDigestSlotStore.addSlot()
                        careNotificationService.refresh()
                    }
                }
                Button("Open Notification Settings") {
                    openSystemNotificationSettings()
                }
            } header: {
                Text("Digests")
            } footer: {
                Text("Mac and app: Notification Center at your digest times when there is something to do, and Dashboard → Alerts. Times use quarter hours. Empty list means no digest notifications. In app only: Alerts only.")
                    .font(FaloTypography.caption)
            }

            Section {
                deliveryPicker("Weather Care", selection: $weatherCare) { mode in
                    MacNotificationPreferences.setDelivery(mode, for: .weatherCare)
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
                Text("Heat, frost, heavy rain, and strong wind. Mac and app: morning note at 07:15, and a heads-up when risks change.")
                    .font(FaloTypography.caption)
            }

            Section {
                deliveryPicker("Winter Care", selection: $winterCare) { mode in
                    MacNotificationPreferences.setDelivery(mode, for: .winterCare)
                    careNotificationService.refresh()
                }
                deliveryPicker("Spring Care", selection: $springCare) { mode in
                    MacNotificationPreferences.setDelivery(mode, for: .springCare)
                    careNotificationService.refresh()
                }
                deliveryPicker("Greenhouse check", selection: $greenhouseCheck) { mode in
                    MacNotificationPreferences.setDelivery(mode, for: .greenhouseCheck)
                    careNotificationService.refresh()
                }
                deliveryPicker("Fertilizer bags", selection: $fertilizerBags) { mode in
                    MacNotificationPreferences.setDelivery(mode, for: .fertilizerBags)
                    careNotificationService.refresh()
                }
            } header: {
                Text("Care system")
            } footer: {
                Text("Controls Dashboard → Alerts and whether these tasks count toward Mac digests. Change freely through the year.")
                    .font(FaloTypography.caption)
            }

            Section {
                ForEach(MacNotificationPreferences.workTypesForSettings) { item in
                    deliveryPicker(item.name, selection: workTypeBinding(item.id)) { mode in
                        MacNotificationPreferences.setDelivery(mode, forWorkTypeID: item.id)
                        careNotificationService.refresh()
                    }
                }
            } header: {
                Text("Work types")
            } footer: {
                Text("Mute a type (for example Watering in summer or on holiday) without turning off all care alerts.")
                    .font(FaloTypography.caption)
            }

            Section {
                Text("These preferences stay on this Mac. Off · In app only · Mac and app.")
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

    private func workTypeBinding(_ id: UUID) -> Binding<MacNotificationDeliveryMode> {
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
                careNotificationService.refresh()
            }
        )
    }

    private func deliveryPicker(
        _ title: String,
        selection: Binding<MacNotificationDeliveryMode>,
        onChange: @escaping (MacNotificationDeliveryMode) -> Void
    ) -> some View {
        Picker(title, selection: selection) {
            ForEach(MacNotificationDeliveryMode.allCases) { mode in
                Text(mode.title).tag(mode)
            }
        }
        .onChange(of: selection.wrappedValue) { _, newValue in
            onChange(newValue)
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
