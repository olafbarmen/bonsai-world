//
//  MobileTodayTasksNotifier.swift
//  Bonsai World
//
//  Local 07:00 reminders for Today Tasks and Overdue care when delivery is On phone.
//

import Foundation
import UserNotifications

enum MobileTodayTasksNotifier {
    static let todayRequestID = "bonsai.world.today.tasks.0700"
    static let overdueRequestID = "bonsai.world.overdue.tasks.0700"

    /// Back-compat for older call sites.
    static var isTodayEnabled: Bool {
        get { MobileNotificationPreferences.delivery(for: .todayTasks).showsOnPhone }
        set {
            MobileNotificationPreferences.setDelivery(
                newValue ? .onPhone : .off,
                for: .todayTasks
            )
        }
    }

    static var isOverdueEnabled: Bool {
        get { MobileNotificationPreferences.delivery(for: .overdueCare).showsOnPhone }
        set {
            MobileNotificationPreferences.setDelivery(
                newValue ? .onPhone : .off,
                for: .overdueCare
            )
        }
    }

    static var isEnabled: Bool {
        get { isTodayEnabled }
        set { isTodayEnabled = newValue }
    }

    /// Request permission (if needed) and schedule or clear the daily 07:00 notifications.
    static func sync(todayCount: Int, overdueCount: Int = 0) {
        let center = UNUserNotificationCenter.current()
        let todayOnPhone = MobileNotificationPreferences.delivery(for: .todayTasks).showsOnPhone
        let overdueOnPhone = MobileNotificationPreferences.delivery(for: .overdueCare).showsOnPhone
        let needsAuth = todayOnPhone || overdueOnPhone

        guard needsAuth else {
            center.removePendingNotificationRequests(withIdentifiers: [todayRequestID, overdueRequestID])
            return
        }

        center.getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                    guard granted else { return }
                    applySchedule(
                        todayCount: todayCount,
                        overdueCount: overdueCount,
                        todayOnPhone: todayOnPhone,
                        overdueOnPhone: overdueOnPhone,
                        center: center
                    )
                }
            case .authorized, .provisional, .ephemeral:
                applySchedule(
                    todayCount: todayCount,
                    overdueCount: overdueCount,
                    todayOnPhone: todayOnPhone,
                    overdueOnPhone: overdueOnPhone,
                    center: center
                )
            case .denied:
                center.removePendingNotificationRequests(withIdentifiers: [todayRequestID, overdueRequestID])
            @unknown default:
                break
            }
        }
    }

    private static func applySchedule(
        todayCount: Int,
        overdueCount: Int,
        todayOnPhone: Bool,
        overdueOnPhone: Bool,
        center: UNUserNotificationCenter
    ) {
        center.removePendingNotificationRequests(withIdentifiers: [todayRequestID, overdueRequestID])

        var date = DateComponents()
        date.hour = 7
        date.minute = 0

        if todayOnPhone, todayCount > 0 {
            let content = UNMutableNotificationContent()
            content.title = "Today's Tasks"
            content.body = todayCount == 1
                ? "1 task is due today."
                : "\(todayCount) tasks are due today."
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
            center.add(UNNotificationRequest(identifier: todayRequestID, content: content, trigger: trigger))
        }

        if overdueOnPhone, overdueCount > 0 {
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
