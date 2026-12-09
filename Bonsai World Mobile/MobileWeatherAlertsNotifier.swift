//
//  MobileWeatherAlertsNotifier.swift
//  Bonsai World
//
//  Local weather-care alerts (heat, frost, heavy rain, strong wind).
//  Needs Garden Position so Open-Meteo can load. Device-only preference.
//

import Foundation
import UserNotifications

enum MobileWeatherAlertsNotifier {
    static let morningRequestID = "bonsai.world.weather.alerts.0715"
    private static let lastFingerprintKey = "bonsai.world.weather.alerts.lastFingerprint"
    private static let lastPromptDayKey = "bonsai.world.weather.alerts.lastPromptDay"

    /// Grower preference. Default on once Garden Position exists.
    /// Backed by ``MobileNotificationPreferences`` (On phone).
    static var isEnabled: Bool {
        get { MobileNotificationPreferences.delivery(for: .weatherCare).showsOnPhone }
        set {
            MobileNotificationPreferences.setDelivery(
                newValue ? .onPhone : .off,
                for: .weatherCare
            )
        }
    }

    /// Schedule morning digest and, when useful, a near-term heads-up from current risks.
    static func sync(risks: [String], hasGardenPosition: Bool) {
        let center = UNUserNotificationCenter.current()
        let cleaned = risks
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let onPhone = MobileNotificationPreferences.delivery(for: .weatherCare).showsOnPhone
        guard onPhone, hasGardenPosition else {
            center.removePendingNotificationRequests(withIdentifiers: [morningRequestID])
            return
        }

        center.getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                    guard granted else { return }
                    applySchedule(risks: cleaned, center: center)
                }
            case .authorized, .provisional, .ephemeral:
                applySchedule(risks: cleaned, center: center)
            case .denied:
                center.removePendingNotificationRequests(withIdentifiers: [morningRequestID])
            @unknown default:
                break
            }
        }
    }

    private static func applySchedule(risks: [String], center: UNUserNotificationCenter) {
        center.removePendingNotificationRequests(withIdentifiers: [morningRequestID])
        guard !risks.isEmpty else { return }

        let body = weatherBody(for: risks)
        let fingerprint = risks.joined(separator: "|")

        // Morning digest — updated whenever weather refresh finds risks.
        let morning = UNMutableNotificationContent()
        morning.title = "Weather Care"
        morning.body = body
        morning.sound = .default
        var morningDate = DateComponents()
        morningDate.hour = 7
        morningDate.minute = 15
        let morningTrigger = UNCalendarNotificationTrigger(dateMatching: morningDate, repeats: true)
        center.add(
            UNNotificationRequest(identifier: morningRequestID, content: morning, trigger: morningTrigger)
        )

        // One heads-up per day when risks change after the morning slot (e.g. open app afternoon).
        let dayKey = dayStamp(Date())
        let lastDay = UserDefaults.standard.string(forKey: lastPromptDayKey)
        let lastFingerprint = UserDefaults.standard.string(forKey: lastFingerprintKey)
        let alreadyPromptedToday = lastDay == dayKey && lastFingerprint == fingerprint
        guard !alreadyPromptedToday else { return }

        let hour = Calendar.current.component(.hour, from: .now)
        // Avoid double-firing right around the repeating 07:15 slot.
        guard hour != 7 else {
            UserDefaults.standard.set(dayKey, forKey: lastPromptDayKey)
            UserDefaults.standard.set(fingerprint, forKey: lastFingerprintKey)
            return
        }

        let soon = UNMutableNotificationContent()
        soon.title = "Weather Care"
        soon.body = body
        soon.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
        let soonID = "bonsai.world.weather.alerts.soon.\(dayKey)"
        center.add(UNNotificationRequest(identifier: soonID, content: soon, trigger: trigger))
        UserDefaults.standard.set(dayKey, forKey: lastPromptDayKey)
        UserDefaults.standard.set(fingerprint, forKey: lastFingerprintKey)
    }

    private static func weatherBody(for risks: [String]) -> String {
        if risks.count == 1 { return risks[0] }
        let first = risks[0]
        let extra = risks.count - 1
        return extra == 1
            ? "\(first) (+1 more weather note)"
            : "\(first) (+\(extra) more weather notes)"
    }

    private static func dayStamp(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}
