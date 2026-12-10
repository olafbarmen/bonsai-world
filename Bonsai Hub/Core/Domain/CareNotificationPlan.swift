//
//  CareNotificationPlan.swift
//  Bonsai World
//
//  Platform-agnostic plan for care reminders. macOS schedules these as local
//  notifications today; the iPhone companion uses the same request shape
//  (UserNotifications now, remote push later if a server exists).
//
//  Digests at grower-chosen quarter-hour slots (default 07:00 · 12:00 · 16:00 · 20:00).
//

import Foundation

enum CareNotificationKind: String, Sendable, Hashable {
    case dailyDigest
    case overdueWarning
}

struct CareNotificationRequest: Identifiable, Hashable, Sendable {
    var id: String
    var kind: CareNotificationKind
    var fireDate: Date
    var title: String
    var body: String
}

enum CareNotificationPlanner {
    /// Builds the next fire for each digest slot from current Task counts.
    /// Call again whenever occurrences change so bodies stay accurate.
    static func plan(
        todayCount: Int,
        overdueCount: Int,
        slots: [CareDigestSlot] = CareDigestSlotStore.slots,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [CareNotificationRequest] {
        var requests: [CareNotificationRequest] = []

        for slot in slots {
            guard let fireDate = nextFireDate(slot: slot, now: now, calendar: calendar) else {
                continue
            }

            if todayCount > 0 {
                requests.append(
                    CareNotificationRequest(
                        id: "care.dailyDigest.\(slot.id)",
                        kind: .dailyDigest,
                        fireDate: fireDate,
                        title: "Today's tasks",
                        body: todayCount == 1
                            ? "1 task is due today."
                            : "\(todayCount) tasks are due today."
                    )
                )
            }

            if overdueCount > 0 {
                requests.append(
                    CareNotificationRequest(
                        id: "care.overdue.\(slot.id)",
                        kind: .overdueWarning,
                        fireDate: fireDate,
                        title: "Overdue care",
                        body: overdueCount == 1
                            ? "1 task is overdue and still needs doing."
                            : "\(overdueCount) tasks are overdue and still need doing."
                    )
                )
            }
        }

        return requests
    }

    static func nextFireDate(
        slot: CareDigestSlot,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> Date? {
        var components = calendar.dateComponents([.year, .month, .day], from: now)
        components.hour = slot.hour
        components.minute = slot.minute
        components.second = 0
        guard let todayFire = calendar.date(from: components) else { return nil }
        if todayFire > now { return todayFire }
        return calendar.date(byAdding: .day, value: 1, to: todayFire)
    }

    /// Back-compat for callers that still expect a single next 07:00.
    static func nextDailyFireDate(now: Date, calendar: Calendar) -> Date? {
        nextFireDate(slot: CareDigestSlot(hour: 7, minute: 0), now: now, calendar: calendar)
    }
}
