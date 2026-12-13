//
//  MobileSeasonalAlertsNotifier.swift
//  Bonsai World
//
//  Local morning note when seasonal alerts are active (species / phase tips).
//

import Foundation
import UserNotifications

enum MobileSeasonalAlertsNotifier {
    static let morningRequestID = "bonsai.world.seasonal.alerts.0715"
    private static let lastFingerprintKey = "bonsai.world.seasonal.alerts.lastFingerprint"
    private static let lastPromptDayKey = "bonsai.world.seasonal.alerts.lastPromptDay"

    static func sync(titles: [String]) {
        let center = UNUserNotificationCenter.current()
        let cleaned = titles
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let onPhone = MobileNotificationPreferences.delivery(for: .seasonalAlerts).showsOnPhone
        guard onPhone else {
            center.removePendingNotificationRequests(withIdentifiers: [morningRequestID])
            return
        }

        center.getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                    guard granted else { return }
                    applySchedule(titles: cleaned, center: center)
                }
            case .authorized, .provisional, .ephemeral:
                applySchedule(titles: cleaned, center: center)
            case .denied:
                center.removePendingNotificationRequests(withIdentifiers: [morningRequestID])
            @unknown default:
                break
            }
        }
    }

    private static func applySchedule(titles: [String], center: UNUserNotificationCenter) {
        center.removePendingNotificationRequests(withIdentifiers: [morningRequestID])
        guard !titles.isEmpty else { return }

        let body = seasonalBody(for: titles)
        let fingerprint = titles.joined(separator: "|")

        let morning = UNMutableNotificationContent()
        morning.title = "Seasonal alerts"
        morning.body = body
        morning.sound = .default
        var morningDate = DateComponents()
        morningDate.hour = 7
        morningDate.minute = 15
        let morningTrigger = UNCalendarNotificationTrigger(dateMatching: morningDate, repeats: true)
        center.add(
            UNNotificationRequest(identifier: morningRequestID, content: morning, trigger: morningTrigger)
        )

        let dayKey = dayStamp(Date())
        let lastDay = UserDefaults.standard.string(forKey: lastPromptDayKey)
        let lastFingerprint = UserDefaults.standard.string(forKey: lastFingerprintKey)
        let alreadyPromptedToday = lastDay == dayKey && lastFingerprint == fingerprint
        guard !alreadyPromptedToday else { return }

        let hour = Calendar.current.component(.hour, from: .now)
        guard hour != 7 else {
            UserDefaults.standard.set(dayKey, forKey: lastPromptDayKey)
            UserDefaults.standard.set(fingerprint, forKey: lastFingerprintKey)
            return
        }

        let soon = UNMutableNotificationContent()
        soon.title = "Seasonal alerts"
        soon.body = body
        soon.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
        let soonID = "bonsai.world.seasonal.alerts.soon.\(dayKey)"
        center.add(UNNotificationRequest(identifier: soonID, content: soon, trigger: trigger))
        UserDefaults.standard.set(dayKey, forKey: lastPromptDayKey)
        UserDefaults.standard.set(fingerprint, forKey: lastFingerprintKey)
    }

    private static func seasonalBody(for titles: [String]) -> String {
        if titles.count == 1 { return titles[0] }
        let first = titles[0]
        let extra = titles.count - 1
        return extra == 1
            ? "\(first) (+1 more seasonal tip)"
            : "\(first) (+\(extra) more seasonal tips)"
    }

    private static func dayStamp(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}
