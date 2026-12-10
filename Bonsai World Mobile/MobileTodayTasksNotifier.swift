//
//  MobileTodayTasksNotifier.swift
//  Bonsai World
//
//  Local digests for Today Tasks and Overdue care when delivery is iPhone and app.
//  Slots come from ``CareDigestSlotStore`` (quarter hours; add/remove). Skips a
//  slot when the count is zero (I2).
//

import Foundation
import UserNotifications

enum MobileTodayTasksNotifier {
    private static let todayPrefix = "bonsai.world.today.tasks."
    private static let overduePrefix = "bonsai.world.overdue.tasks."

    private static func todayID(_ slot: CareDigestSlot) -> String {
        todayPrefix + slot.id
    }

    private static func overdueID(_ slot: CareDigestSlot) -> String {
        overduePrefix + slot.id
    }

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

    /// Request permission (if needed) and schedule or clear the daily digests.
    static func sync(todayCount: Int, overdueCount: Int = 0) {
        let center = UNUserNotificationCenter.current()
        let todayOnPhone = MobileNotificationPreferences.delivery(for: .todayTasks).showsOnPhone
        let overdueOnPhone = MobileNotificationPreferences.delivery(for: .overdueCare).showsOnPhone
        let needsAuth = todayOnPhone || overdueOnPhone

        guard needsAuth else {
            clearDigestRequests(on: center)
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
                clearDigestRequests(on: center)
            @unknown default:
                break
            }
        }
    }

    private static func clearDigestRequests(on center: UNUserNotificationCenter) {
        center.getPendingNotificationRequests { pending in
            let ids = pending
                .map(\.identifier)
                .filter {
                    $0.hasPrefix(todayPrefix) || $0.hasPrefix(overduePrefix)
                }
            if !ids.isEmpty {
                center.removePendingNotificationRequests(withIdentifiers: ids)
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
        center.getPendingNotificationRequests { pending in
            let stale = pending
                .map(\.identifier)
                .filter {
                    $0.hasPrefix(todayPrefix) || $0.hasPrefix(overduePrefix)
                }
            if !stale.isEmpty {
                center.removePendingNotificationRequests(withIdentifiers: stale)
            }

            let slots = CareDigestSlotStore.slots
            for slot in slots {
                var date = DateComponents()
                date.hour = slot.hour
                date.minute = slot.minute

                if todayOnPhone, todayCount > 0 {
                    let content = UNMutableNotificationContent()
                    content.title = "Today's Tasks"
                    content.body = todayCount == 1
                        ? "1 task is due today."
                        : "\(todayCount) tasks are due today."
                    content.sound = .default
                    let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
                    center.add(
                        UNNotificationRequest(
                            identifier: todayID(slot),
                            content: content,
                            trigger: trigger
                        )
                    )
                }

                if overdueOnPhone, overdueCount > 0 {
                    let content = UNMutableNotificationContent()
                    content.title = "Overdue Care"
                    content.body = overdueCount == 1
                        ? "1 task is overdue and still needs doing."
                        : "\(overdueCount) tasks are overdue and still need doing."
                    content.sound = .default
                    let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
                    center.add(
                        UNNotificationRequest(
                            identifier: overdueID(slot),
                            content: content,
                            trigger: trigger
                        )
                    )
                }
            }
        }
    }
}
