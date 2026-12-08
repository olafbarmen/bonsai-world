//
//  MobileTodayTasksNotifier.swift
//  Bonsai World
//
//  Local 07:00 reminders for Today Tasks and Overdue care.
//  Grower can disable each kind in Settings → Notifications.
//

import Foundation
import UserNotifications

enum MobileTodayTasksNotifier {
    static let todayRequestID = "bonsai.world.today.tasks.0700"
    static let overdueRequestID = "bonsai.world.overdue.tasks.0700"

    private static let todayEnabledKey = "bonsai.world.today.tasks.enabled"
    private static let overdueEnabledKey = "bonsai.world.overdue.tasks.enabled"

    /// Grower preference. Default on.
    static var isTodayEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: todayEnabledKey) == nil { return true }
            return UserDefaults.standard.bool(forKey: todayEnabledKey)
        }
        set { UserDefaults.standard.set(newValue, forKey: todayEnabledKey) }
    }

    /// Grower preference. Default on.
    static var isOverdueEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: overdueEnabledKey) == nil { return true }
            return UserDefaults.standard.bool(forKey: overdueEnabledKey)
        }
        set { UserDefaults.standard.set(newValue, forKey: overdueEnabledKey) }
    }

    /// Back-compat for Settings that still read the old name.
    static var isEnabled: Bool {
        get { isTodayEnabled }
        set { isTodayEnabled = newValue }
    }

    /// Request permission (if needed) and schedule or clear the daily 07:00 notifications.
    static func sync(todayCount: Int, overdueCount: Int = 0) {
        let center = UNUserNotificationCenter.current()
        let needsAuth = isTodayEnabled || isOverdueEnabled

        guard needsAuth else {
            center.removePendingNotificationRequests(withIdentifiers: [todayRequestID, overdueRequestID])
            return
        }

        center.getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                    guard granted else { return }
                    applySchedule(todayCount: todayCount, overdueCount: overdueCount, center: center)
                }
            case .authorized, .provisional, .ephemeral:
                applySchedule(todayCount: todayCount, overdueCount: overdueCount, center: center)
            case .denied:
                center.removePendingNotificationRequests(withIdentifiers: [todayRequestID, overdueRequestID])
            @unknown default:
                break
            }
        }
    }

    private static func applySchedule(todayCount: Int, overdueCount: Int, center: UNUserNotificationCenter) {
        center.removePendingNotificationRequests(withIdentifiers: [todayRequestID, overdueRequestID])

        var date = DateComponents()
        date.hour = 7
        date.minute = 0

        if isTodayEnabled, todayCount > 0 {
            let content = UNMutableNotificationContent()
            content.title = "Today's Tasks"
            content.body = todayCount == 1
                ? "1 task is due today."
                : "\(todayCount) tasks are due today."
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
            center.add(UNNotificationRequest(identifier: todayRequestID, content: content, trigger: trigger))
        }

        if isOverdueEnabled, overdueCount > 0 {
            let content = UNMutableNotificationContent()
            content.title = "Overdue Care"
            content.body = overdueCount == 1
                ? "1 task is overdue and still needs doing."
                : "\(overdueCount) tasks are overdue and still need doing."
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
            center.add(UNNotificationRequest(identifier: overdueRequestID, content: content, trigger: trigger))
        }
    }
}
