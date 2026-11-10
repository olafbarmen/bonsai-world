//
//  TreeUpcomingTasksSection.swift
//  Bonsai World
//
//  Tree Detail — Tasks card in the notes column. Overdue first (care that can
//  still be done late), then Upcoming. Missed watering never appears under
//  Overdue (`expiresIfMissed`). Compact rows; tap opens TaskDetailSheet.
//

import SwiftUI

struct TreeUpcomingTasksSection: View {
    let treeID: UUID
    /// Card title — Overview uses "Next Work"; Edit / legacy uses "Tasks".
    var title: String = "Tasks"
    /// When false, overdue occurrences are omitted (shown under Overview "Now").
    var includesOverdue: Bool = true
    /// Overview View Mode uses Dashboard-matching raised chrome.
    var usesDashboardChrome: Bool = false
    var fillsRowHeight: Bool = false
    /// When false, task list only (embedded in ExpandableSection).
    var showsCardChrome: Bool = true

    @Environment(TaskService.self) private var taskService
    @Environment(WinterCareService.self) private var winterCare
    @Environment(FertilizerBagsService.self) private var fertilizerBags
    @Environment(WeatherService.self) private var weatherService
    @State private var detailOccurrence: TaskOccurrence?
    @State private var completingTask: CareTask?
    @State private var completingShapingTask: CareTask?
    @State private var errorMessage: String?
    @State private var isWateringExpanded = false

    private var overdue: [TaskOccurrence] {
        guard includesOverdue else { return [] }
        return taskService.pendingOccurrences(due: .overdue)
            .filter { $0.treeID == treeID }
            .sorted { $0.dueDate < $1.dueDate }
    }

    private var upcoming: [TaskOccurrence] {
        let overdueIDs = Set(
            taskService.pendingOccurrences(due: .overdue)
                .filter { $0.treeID == treeID }
                .map(\.id)
        )
        return taskService.pendingOccurrences(forTree: treeID)
            .filter { !overdueIDs.contains($0.id) }
            .sorted { $0.dueDate < $1.dueDate }
    }

    private var upcomingWatering: [TaskOccurrence] {
        upcoming.filter { taskService.expiresIfMissed(workTypeID: $0.workTypeID) }
    }

    private var upcomingOther: [TaskOccurrence] {
        upcoming.filter { !taskService.expiresIfMissed(workTypeID: $0.workTypeID) }
    }

    var body: some View {
        Group {
            if !showsCardChrome {
                tasksBody
            } else if usesDashboardChrome {
                TreeOverviewModuleCard(title: title, fillsRowHeight: fillsRowHeight) { tasksBody }
            } else {
                DetailCard(title: title) { tasksBody }
            }
        }
        .sheet(item: $detailOccurrence) { occurrence in
            TaskDetailSheet(occurrence: occurrence, onComplete: { attemptComplete(occurrence) })
        }
        .sheet(item: $completingTask) { task in
            if let taskTreeID = task.treeIDs.first {
                AddWorkSheet(treeID: taskTreeID, initialWorkTypeID: task.workTypeID, scheduleID: task.id) { record in
                    _ = try? taskService.completeTask(task, resultingWorkRecordID: record.id)
                }
            }
        }
        .sheet(item: $completingShapingTask) { task in
            ShapingTaskCompletionSheet(task: task, treeID: treeID) {}
        }
        .alert(
            "Couldn't Complete Task",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: { isPresented in if !isPresented { errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    @ViewBuilder
    private var tasksBody: some View {
        if overdue.isEmpty, upcoming.isEmpty {
            Text("Nothing planned.")
                .font(usesDashboardChrome ? FaloTypography.body : FaloCardTypography.fieldValue)
                .foregroundStyle(usesDashboardChrome ? BonsaiWorldColors.textSecondary : .secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                if !overdue.isEmpty {
                    taskGroup(title: "Overdue", occurrences: overdue, emphasize: true)
                }
                if !upcomingOther.isEmpty || !upcomingWatering.isEmpty {
                    VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                        if includesOverdue {
                            Text("UPCOMING")
                                .font(FaloCardTypography.sectionTitle)
                                .tracking(FaloCardTypography.sectionTitleTracking)
                                .foregroundStyle(.secondary)
                        }

                        if !upcomingOther.isEmpty {
                            occurrenceStack(upcomingOther, emphasize: false)
                        }

                        if !upcomingWatering.isEmpty {
                            DisclosureGroup(isExpanded: $isWateringExpanded) {
                                occurrenceStack(upcomingWatering, emphasize: false)
                            } label: {
                                HStack(spacing: FaloSpacing.xSmall) {
                                    Text("Watering")
                                        .font(FaloCardTypography.fieldValue)
                                    Text("\(upcomingWatering.count)")
                                        .font(FaloTypography.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .tint(.secondary)
                        }
                    }
                }
            }
        }
    }

    private func taskGroup(title: String, occurrences: [TaskOccurrence], emphasize: Bool) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text(title.uppercased())
                .font(FaloCardTypography.sectionTitle)
                .tracking(FaloCardTypography.sectionTitleTracking)
                .foregroundStyle(emphasize ? BonsaiWorldColors.statusAttention : .secondary)

            VStack(spacing: 0) {
                occurrenceStack(occurrences, emphasize: emphasize)
            }
        }
    }

    private func occurrenceStack(_ occurrences: [TaskOccurrence], emphasize: Bool) -> some View {
        VStack(spacing: 0) {
            ForEach(occurrences) { occurrence in
                TreeTaskRow(
                    occurrence: occurrence,
                    emphasizeDate: emphasize,
                    potTitle: plannedPotTitle(for: occurrence),
                    onTap: { detailOccurrence = occurrence }
                )
                if occurrence.id != occurrences.last?.id {
                    Divider()
                }
            }
        }
    }

    private func plannedPotTitle(for occurrence: TaskOccurrence) -> String? {
        guard let pot = taskService.plannedPot(for: occurrence) else { return nil }
        let trimmed = pot.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Untitled Pot" : trimmed
    }

    private func attemptComplete(_ occurrence: TaskOccurrence) {
        if case .task(let task) = occurrence.source, task.shapingAreaID != nil {
            completingShapingTask = task
            return
        }
        if case .task(let task) = occurrence.source,
           task.systemKind == .winterCare,
           let treeID = occurrence.treeID {
            do {
                try winterCare.markAllStepsDone(for: treeID, snapshot: weatherService.snapshot)
            } catch {
                errorMessage = error.localizedDescription
            }
            return
        }
        if case .task(let task) = occurrence.source,
           task.systemKind == .fertilizerBags,
           let treeID = occurrence.treeID {
            do {
                try fertilizerBags.markBagsReplaced(for: treeID)
            } catch {
                errorMessage = error.localizedDescription
            }
            return
        }
        guard occurrence.isInstant else {
            if case .task(let task) = occurrence.source {
                completingTask = task
            }
            return
        }
        do {
            _ = try taskService.completeOccurrenceInstantly(occurrence)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct TreeTaskRow: View {
    let occurrence: TaskOccurrence
    let emphasizeDate: Bool
    var potTitle: String? = nil
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .firstTextBaseline, spacing: FaloSpacing.small) {
                if occurrence.isRecurring {
                    Image(systemName: "repeat")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(occurrence.title)
                        .font(FaloCardTypography.fieldValue)
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    if let potTitle {
                        Text(potTitle)
                            .font(FaloTypography.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(occurrence.dueDate, style: .date)
                    .font(FaloTypography.caption)
                    .foregroundStyle(emphasizeDate ? BonsaiWorldColors.statusAttention : .secondary)
                    .lineLimit(1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, FaloSpacing.xSmall)
    }
}
