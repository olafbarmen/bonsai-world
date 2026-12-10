//
//  CareNotificationService.swift
//  Bonsai World
//
//  Rebuilds the care-notification plan from TaskService whenever occurrences
//  change, then hands it to a platform scheduler. Views never talk to
//  UserNotifications directly.
//

import Foundation
import Observation

@Observable
@MainActor
final class CareNotificationService {
    private let taskService: TaskService
    private let scheduler: any CareNotificationScheduling

    init(taskService: TaskService, scheduler: any CareNotificationScheduling) {
        self.taskService = taskService
        self.scheduler = scheduler
    }

    func refresh() {
        taskService.pruneExpiredMissedOneOffTasks()
        _ = taskService.revision
        let todayOnMac = MacNotificationPreferences.delivery(for: .todayTasks).showsOnMac
        let overdueOnMac = MacNotificationPreferences.delivery(for: .overdueCare).showsOnMac
        let todayCount = todayOnMac
            ? notificationOccurrences(due: .today).count
            : 0
        let overdueCount = overdueOnMac
            ? notificationOccurrences(due: .overdue).count
            : 0
        scheduler.apply(
            CareNotificationPlanner.plan(todayCount: todayCount, overdueCount: overdueCount)
        )
    }

    /// Occurrences that may appear in Mac digests (work type + Care system delivery).
    func notificationOccurrences(due horizon: TasksHorizon) -> [TaskOccurrence] {
        taskService.pendingOccurrences(due: horizon).filter { allowsMacDigest($0) }
    }

    /// Occurrences that may appear in Dashboard → Alerts for overdue-style rows.
    func inAppOccurrences(due horizon: TasksHorizon) -> [TaskOccurrence] {
        taskService.pendingOccurrences(due: horizon).filter { allowsInAppAlert($0) }
    }

    private func allowsMacDigest(_ occurrence: TaskOccurrence) -> Bool {
        let workMode = MacNotificationPreferences.delivery(forWorkTypeID: occurrence.workTypeID)
        guard workMode.showsOnMac else { return false }
        if let kind = systemKind(for: occurrence) {
            return MacNotificationPreferences.delivery(forSystemKind: kind).showsOnMac
        }
        if occurrence.isGreenhouseSpringCheck {
            return MacNotificationPreferences.delivery(for: .greenhouseCheck).showsOnMac
        }
        return true
    }

    private func allowsInAppAlert(_ occurrence: TaskOccurrence) -> Bool {
        let workMode = MacNotificationPreferences.delivery(forWorkTypeID: occurrence.workTypeID)
        guard workMode.showsInApp else { return false }
        if let kind = systemKind(for: occurrence) {
            return MacNotificationPreferences.delivery(forSystemKind: kind).showsInApp
        }
        if occurrence.isGreenhouseSpringCheck {
            return MacNotificationPreferences.delivery(for: .greenhouseCheck).showsInApp
        }
        return true
    }

    private func systemKind(for occurrence: TaskOccurrence) -> CareTaskSystemKind? {
        if case .task(let task) = occurrence.source {
            return task.systemKind
        }
        return nil
    }
}
