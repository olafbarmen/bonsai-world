//
//  SeasonalPrepService.swift
//  Bonsai World
//
//  Annual library prep reminders (soil/pots, fertilizer, mesh/tie-wire,
//  winter protection, spring wire check). Due dates follow Care Calendar
//  season + hemisphere shift from a northern temperate base.
//

import Foundation
import Observation

@Observable
@MainActor
final class SeasonalPrepService {
    private let taskService: TaskService
    private let workService: WorkService
    private let referenceData: ReferenceDataService

    /// How many days before the due date the Task appears (matches Dashboard Upcoming).
    static let leadDays = 60
    /// How many days after the due date a missed reminder stays before waiting for next year.
    static let graceDays = 45

    init(taskService: TaskService, workService: WorkService, referenceData: ReferenceDataService) {
        self.taskService = taskService
        self.workService = workService
        self.referenceData = referenceData
    }

    // MARK: - Catalog

    struct Reminder: Identifiable, Hashable, Sendable {
        var id: CareTaskLibraryInventoryKind { kind }
        let kind: CareTaskLibraryInventoryKind
        let title: String
        let notes: String
        /// Northern temperate month / day before climate shift.
        let temperateMonth: Int
        let temperateDay: Int
        /// Skip on tropical gardens (no dormancy prep).
        let skipWhenTropical: Bool
    }

    static let reminders: [Reminder] = [
        Reminder(
            kind: .seasonalSoilAndPots,
            title: "Check soil and pots",
            notes: "Confirm you have enough bonsai soil and pots before repotting season. Inventory → Soil and Inventory → Pots.",
            temperateMonth: 2,
            temperateDay: 15,
            skipWhenTropical: false
        ),
        Reminder(
            kind: .seasonalMeshAndTieWire,
            title: "Check mesh and tie-wire",
            notes: "Confirm drainage mesh and tie-down wire for repotting. Inventory → Wire and Inventory → Consumables.",
            temperateMonth: 2,
            temperateDay: 15,
            skipWhenTropical: false
        ),
        Reminder(
            kind: .seasonalFertilizer,
            title: "Check fertilizer stock",
            notes: "Confirm fertilizer stock before spring feeding. Inventory → Fertilizers.",
            temperateMonth: 4,
            temperateDay: 1,
            skipWhenTropical: false
        ),
        Reminder(
            kind: .seasonalWinterProtection,
            title: "Check winter protection",
            notes: "Confirm frost cloth, winter placement, and protection gear before cold weather. Care → Winter Care when active.",
            temperateMonth: 9,
            temperateDay: 15,
            skipWhenTropical: true
        ),
        Reminder(
            kind: .seasonalSpringWireCheck,
            title: "Check wire on trees",
            notes: "Inspect wired trees for biting as spring growth thickens. Remove or adjust wire that marks bark.",
            temperateMonth: 4,
            temperateDay: 15,
            skipWhenTropical: false
        ),
    ]

    static func reminder(for kind: CareTaskLibraryInventoryKind) -> Reminder? {
        reminders.first { $0.kind == kind }
    }

    // MARK: - Pending queries (Care / Inventory hints)

    func pendingPrepTasks() -> [CareTask] {
        taskService.pendingTasks
            .filter { $0.libraryInventoryKind?.isSeasonalPrep == true }
            .sorted { $0.dueDate < $1.dueDate }
    }

    func pendingTask(for kind: CareTaskLibraryInventoryKind) -> CareTask? {
        pendingPrepTasks().first { $0.libraryInventoryKind == kind }
    }

    // MARK: - Sync

    func sync(
        hemisphere: GardenHemisphere?,
        season: GardenSeason?,
        now: Date = .now,
        calendar: Calendar = .current
    ) throws {
        let resolvedHemisphere = hemisphere ?? .northern
        let resolvedSeason = season ?? .temperate

        for reminder in Self.reminders {
            try syncReminder(
                reminder,
                hemisphere: resolvedHemisphere,
                season: resolvedSeason,
                now: now,
                calendar: calendar
            )
        }
    }

    private func syncReminder(
        _ reminder: Reminder,
        hemisphere: GardenHemisphere,
        season: GardenSeason,
        now: Date,
        calendar: Calendar
    ) throws {
        let pending = taskService.pendingTasks.filter { $0.libraryInventoryKind == reminder.kind }

        guard CareAutomationStore.isOn(reminder.kind.rawValue) else {
            for task in pending {
                try? taskService.deleteTask(id: task.id)
            }
            return
        }

        let dated = Reminder(
            kind: reminder.kind,
            title: reminder.title,
            notes: reminder.notes,
            temperateMonth: CareAutomationStore.month(reminder.kind.rawValue, default: reminder.temperateMonth),
            temperateDay: CareAutomationStore.day(reminder.kind.rawValue, default: reminder.temperateDay),
            skipWhenTropical: reminder.skipWhenTropical
        )

        if dated.skipWhenTropical, season == .tropical {
            for task in pending {
                try? taskService.deleteTask(id: task.id)
            }
            return
        }

        guard let due = nextDueDate(
            for: dated,
            hemisphere: hemisphere,
            season: season,
            now: now,
            calendar: calendar
        ) else {
            for task in pending {
                try? taskService.deleteTask(id: task.id)
            }
            return
        }

        guard let windowStart = calendar.date(byAdding: .day, value: -Self.leadDays, to: due),
              let windowEnd = calendar.date(byAdding: .day, value: Self.graceDays, to: due),
              now >= windowStart,
              now <= windowEnd
        else {
            for task in pending {
                try? taskService.deleteTask(id: task.id)
            }
            return
        }

        if let existing = pending.first {
            if !calendar.isDate(existing.dueDate, inSameDayAs: due)
                || existing.title != reminder.title
                || existing.notes != reminder.notes
            {
                var updated = existing
                updated.dueDate = due
                updated.title = reminder.title
                updated.notes = reminder.notes
                _ = try taskService.updateTask(updated)
            }
            for extra in pending.dropFirst() {
                try? taskService.deleteTask(id: extra.id)
            }
            return
        }

        guard let workTypeID = workTypeID(for: reminder) else { return }
        _ = try taskService.createTask(
            title: reminder.title,
            workTypeID: workTypeID,
            libraryInventoryKind: reminder.kind,
            dueDate: due,
            notes: reminder.notes
        )
    }

    /// Next due that still needs attention: this year's date if not completed in-cycle, else next year.
    func nextDueDate(
        for reminder: Reminder,
        hemisphere: GardenHemisphere,
        season: GardenSeason,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> Date? {
        let year = calendar.component(.year, from: now)
        guard let dueThisYear = CareCalendarKnowledge.localDate(
            temperateMonth: reminder.temperateMonth,
            day: reminder.temperateDay,
            year: year,
            hemisphere: hemisphere,
            season: season,
            calendar: calendar
        ) else { return nil }

        if hasCompleted(kind: reminder.kind, forDue: dueThisYear, calendar: calendar) {
            return CareCalendarKnowledge.localDate(
                temperateMonth: reminder.temperateMonth,
                day: reminder.temperateDay,
                year: year + 1,
                hemisphere: hemisphere,
                season: season,
                calendar: calendar
            )
        }

        // Missed this year's window → aim at next year (surfaced only inside lead/grace).
        if let windowEnd = calendar.date(byAdding: .day, value: Self.graceDays, to: dueThisYear),
           now > windowEnd
        {
            return CareCalendarKnowledge.localDate(
                temperateMonth: reminder.temperateMonth,
                day: reminder.temperateDay,
                year: year + 1,
                hemisphere: hemisphere,
                season: season,
                calendar: calendar
            )
        }

        return dueThisYear
    }

    private func hasCompleted(
        kind: CareTaskLibraryInventoryKind,
        forDue due: Date,
        calendar: Calendar
    ) -> Bool {
        guard let cycleStart = calendar.date(byAdding: .day, value: -Self.leadDays, to: due) else {
            return false
        }
        return taskService.tasks.contains { task in
            task.libraryInventoryKind == kind
                && task.status == .completed
                && (task.completedAt ?? task.modifiedDate) >= cycleStart
        }
    }

    private func workTypeID(for reminder: Reminder) -> UUID? {
        let preferredName: String
        switch reminder.kind {
        case .seasonalWinterProtection:
            preferredName = "Winter Preparation"
        case .seasonalSpringWireCheck:
            preferredName = "Observation"
        case .seasonalSoilAndPots, .seasonalFertilizer, .seasonalMeshAndTieWire, .soilStocktake:
            preferredName = "Collection Review"
        }
        if let id = referenceData.workTypes.first(where: { $0.name == preferredName })?.id {
            return id
        }
        return workService.preferredWorkTypeID(in: .seasonal)
            ?? workService.preferredWorkTypeID(in: .other)
            ?? referenceData.workTypes.first?.id
    }
}
