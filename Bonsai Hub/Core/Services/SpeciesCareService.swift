//
//  SpeciesCareService.swift
//  Bonsai World
//
//  One pending task per tree per job, inside the garden's year.
//  Does not move a due date the grower has postponed.
//

import Foundation
import Observation

@Observable
@MainActor
final class SpeciesCareService {
    private let treeService: TreeService
    private let taskService: TaskService

    init(treeService: TreeService, taskService: TaskService) {
        self.treeService = treeService
        self.taskService = taskService
    }

    func sync(
        hemisphere: GardenHemisphere?,
        season: GardenSeason?,
        now: Date = .now,
        calendar: Calendar = .current
    ) throws {
        for tree in treeService.trees where tree.isInCare {
            guard let job = SpeciesCareJob.job(
                speciesID: tree.speciesID,
                cultivarID: tree.cultivarID,
                botanicalName: tree.botanicalName
            ),
            taskService.workType(id: job.workTypeID) != nil
            else { continue }

            let key = job.systemKind.rawValue
            if !CareAutomationStore.isOn(key) {
                let ids = taskService.tasks.filter {
                    $0.status == .pending && $0.systemKind == job.systemKind && $0.treeIDs.contains(tree.id)
                }.map(\.id)
                for id in ids {
                    try taskService.deleteTask(id: id)
                }
                continue
            }

            if let due = CareAutomationStore.manualDueDate(key: key, now: now, calendar: calendar) {
                try applyManualSpeciesDue(job: job, treeID: tree.id, due: due, calendar: calendar)
                continue
            }

            guard let hemisphere, let season, season != .tropical,
                  let window = SpeciesCareCalendar.activeWindow(
                    job: job,
                    on: now,
                    hemisphere: hemisphere,
                    season: season,
                    calendar: calendar
                  )
            else { continue }

            let related = taskService.tasks.filter {
                $0.systemKind == job.systemKind && $0.treeIDs.contains(tree.id)
            }
            let pending = related.first { $0.status == .pending }
            let covered = related.contains { window.covers($0.dueDate, calendar: calendar) }
            switch SpeciesCareCalendar.action(
                now: now,
                window: window,
                pendingDue: pending?.dueDate,
                covered: covered,
                calendar: calendar
            ) {
            case .none:
                break
            case .retire:
                guard var task = pending else { break }
                task.status = .cancelled
                _ = try taskService.updateTask(task)
            case .create(let due):
                _ = try taskService.createTask(
                    title: job.title,
                    workTypeID: job.workTypeID,
                    treeIDs: [tree.id],
                    systemKind: job.systemKind,
                    dueDate: due,
                    notes: job.notes
                )
            }
        }
    }

    private func applyManualSpeciesDue(
        job: SpeciesCareJob,
        treeID: UUID,
        due: Date,
        calendar: Calendar
    ) throws {
        let related = taskService.tasks.filter {
            $0.systemKind == job.systemKind && $0.treeIDs.contains(treeID)
        }
        if var pending = related.first(where: { $0.status == .pending }) {
            guard !calendar.isDate(pending.dueDate, inSameDayAs: due) else { return }
            pending.dueDate = due
            pending.modifiedDate = .now
            _ = try taskService.updateTask(pending)
            return
        }
        let covered = related.contains { calendar.isDate($0.dueDate, inSameDayAs: due) }
        guard !covered else { return }
        _ = try taskService.createTask(
            title: job.title,
            workTypeID: job.workTypeID,
            treeIDs: [treeID],
            systemKind: job.systemKind,
            dueDate: due,
            notes: job.notes
        )
    }
}
