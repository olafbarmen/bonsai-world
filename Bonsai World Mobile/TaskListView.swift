//
//  TaskListView.swift
//  Bonsai World
//
//  Field Tasks — horizons + complete + Postpone (Mac labels).
//  Includes due Schedule occurrences (e.g. autoRepotting).
//

import SwiftUI

struct TaskListView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.openMobileTree) private var openMobileTree

    @State private var workSheet: WorkSheetRequest?
    @State private var postponeItem: DemoLibrary.MobileTaskItem?
    @State private var isShowingNewTask = false
    @State private var isShowingSchedules = false
    @State private var horizon: DemoLibrary.MobileTasksHorizon = .today

    private struct WorkSheetRequest: Identifiable {
        var id: String
        let treeID: UUID
        let workTypeID: UUID
        let completingTaskID: UUID?
        let completingScheduleID: UUID?
    }

    var body: some View {
        let items = library.pendingTasks(due: horizon)

        VStack(spacing: 0) {
            horizonPicker
            manageSchedulesRow
            if items.isEmpty {
                emptyState
            } else {
                taskList(items)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Tasks")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: FaloSpacing.small) {
                    MobileContextualHelpButton(
                        title: "Tasks",
                        message: "Due and planned work for your trees. Complete, postpone, or open the tree. Schedules keep recurring work on the calendar."
                    )
                    Button("New Task") { isShowingNewTask = true }
                        .accessibilityLabel("New Task")
                }
            }
        }
        .sheet(isPresented: $isShowingNewTask) {
            NewTaskView { _ in }
        }
        .sheet(isPresented: $isShowingSchedules) {
            MobileSchedulesListSheet()
        }
        .sheet(item: $workSheet) { request in
            AddWorkLogView(
                treeID: request.treeID,
                initialWorkTypeID: request.workTypeID,
                completingTaskID: request.completingTaskID,
                completingScheduleID: request.completingScheduleID
            )
        }
        .sheet(item: $postponeItem) { item in
            PostponeTaskSheet(item: item)
        }
    }

    private var horizonPicker: some View {
        HStack(spacing: FaloSpacing.small) {
            Picker("Horizon", selection: $horizon) {
                ForEach(DemoLibrary.MobileTasksHorizon.primaryPickerCases) { item in
                    Text(item.title).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .font(FaloTypography.caption)
            .labelsHidden()

            Menu {
                Button("This Year") { horizon = .thisYear }
                Button("Next Year") { horizon = .nextYear }
            } label: {
                HStack(spacing: 4) {
                    Text(horizon.isPrimaryPickerCase ? "More" : horizon.title)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                }
                .font(FaloTypography.caption)
                .foregroundStyle(
                    horizon.isPrimaryPickerCase
                        ? BonsaiWorldColors.textSecondary
                        : BonsaiWorldColors.accent
                )
            }
            .accessibilityLabel(horizon.isPrimaryPickerCase ? "More" : horizon.title)
        }
        .padding(.horizontal, FaloSpacing.medium)
        .padding(.vertical, FaloSpacing.small)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BonsaiWorldColors.canvas)
    }

    private var manageSchedulesRow: some View {
        Button {
            isShowingSchedules = true
        } label: {
            HStack(spacing: FaloSpacing.small) {
                Text("Manage Schedules")
                    .font(FaloTypography.caption)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(BonsaiWorldColors.accent)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, FaloSpacing.medium)
        .background(BonsaiWorldColors.canvas)
        .accessibilityLabel("Manage Schedules")
        .accessibilityHint("Opens recurring schedules")
    }

    /// Same two steps as Home and detail cards: a small section marker, then a 13 pt value on a surface card.
    private var emptyState: some View {
        VStack(alignment: .leading, spacing: FaloCardTypography.titleToContent) {
            sectionMarker(horizon.title)
            Text(emptyDescription)
                .font(FaloCardTypography.fieldValue)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(FaloSpacing.large)
                .background(
                    BonsaiWorldColors.surface,
                    in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                )
        }
        .padding(.horizontal, FaloSpacing.large)
        .padding(.top, FaloSpacing.small)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func sectionMarker(_ title: String) -> some View {
        Text(title.uppercased())
            .font(FaloCardTypography.sectionTitle)
            .tracking(FaloCardTypography.sectionTitleTracking)
            .foregroundStyle(BonsaiWorldColors.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var emptyDescription: String {
        switch horizon {
        case .overdue: "Nothing overdue."
        case .today: "Nothing due today."
        case .thisWeek: "Nothing due this week."
        case .thisMonth: "Nothing due this month."
        case .thisYear: "Nothing due this year."
        case .nextYear: "Nothing due next year."
        }
    }

    private func taskList(_ items: [DemoLibrary.MobileTaskItem]) -> some View {
        List {
            Section {
                ForEach(items) { item in
                    taskRow(item)
                }
            } header: {
                sectionMarker(horizon.title)
            } footer: {
                Text("Swipe left to complete. Swipe right for Postpone or Open Tree.")
                    .font(FaloTypography.caption)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
    }

    @ViewBuilder
    private func taskRow(_ item: DemoLibrary.MobileTaskItem) -> some View {
        let treeTitle = library.tree(id: item.treeID).map(MobileTreePresentation.title(for:)) ?? "Tree"
        let typeName = CanonicalWorkTypeID.name(for: item.workTypeID)
        let dueCaption = dueCaption(for: item.dueDate)
        let title = item.title.trimmingCharacters(in: .whitespacesAndNewlines)

        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            HStack(alignment: .top, spacing: FaloSpacing.medium) {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text(title.isEmpty ? typeName : title)
                        .font(FaloCardTypography.fieldValue)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Text(treeTitle)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                    Text(typeName)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                    Text(dueCaption)
                        .font(FaloTypography.caption)
                        .foregroundStyle(
                            dueCaption == "Overdue"
                                ? BonsaiWorldColors.statusAttention
                                : BonsaiWorldColors.textTertiary
                        )
                }
                Spacer(minLength: 0)
            }

            Button("Open Tree") {
                openMobileTree(item.treeID)
            }
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.accent)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
            .accessibilityLabel("Open Tree")
            .accessibilityHint("Opens this tree on Home")
        }
        .padding(.vertical, FaloSpacing.xSmall)
        .listRowBackground(BonsaiWorldColors.surface)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(title.isEmpty ? typeName : title), \(treeTitle), \(dueCaption)")
        .accessibilityHint("Swipe left to complete, swipe right to postpone or open tree")
        .swipeActions(edge: .leading, allowsFullSwipe: false) {
            Button("Postpone…") {
                postponeItem = item
            }
            .tint(BonsaiWorldColors.statusAttention)
            .accessibilityLabel("Postpone")

            Button("Open Tree") {
                openMobileTree(item.treeID)
            }
            .tint(BonsaiWorldColors.accent)
            .accessibilityLabel("Open Tree")
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button("Complete") {
                complete(item)
            }
            .tint(BonsaiWorldColors.accent)
            .accessibilityLabel("Complete \(title.isEmpty ? typeName : title)")
        }
    }

    private func dueCaption(for date: Date) -> String {
        let calendar = Calendar.current
        let dueDay = calendar.startOfDay(for: date)
        let today = calendar.startOfDay(for: .now)
        if dueDay < today { return "Overdue" }
        if dueDay == today { return "Today" }
        return date.formatted(date: .abbreviated, time: .omitted)
    }

    private func complete(_ item: DemoLibrary.MobileTaskItem) {
        if item.isInstant {
            _ = library.completeOccurrenceInstantly(item)
        } else {
            workSheet = WorkSheetRequest(
                id: item.id,
                treeID: item.treeID,
                workTypeID: item.workTypeID,
                completingTaskID: item.careTaskID,
                completingScheduleID: item.scheduleID
            )
        }
    }

}

/// Mac SchedulesListSheet — tap a row to edit; pause from the switch; delete by swipe.
private struct MobileSchedulesListSheet: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State private var editingScheduleID: UUID?

    private var schedules: [CareSchedule] { library.orderedCareSchedules }

    var body: some View {
        NavigationStack {
            Group {
                if schedules.isEmpty {
                    ContentUnavailableView(
                        "No Recurring Schedules",
                        systemImage: "repeat",
                        description: Text("Turn on Repeats when creating a Task to set one up.")
                    )
                } else {
                    List {
                        ForEach(schedules) { schedule in
                            scheduleRow(schedule)
                        }
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(BonsaiWorldColors.canvas)
            .navigationTitle("Recurring Schedules")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
            .sheet(isPresented: Binding(
                get: { editingScheduleID != nil },
                set: { if !$0 { editingScheduleID = nil } }
            )) {
                if let editingScheduleID {
                    MobileEditScheduleView(scheduleID: editingScheduleID)
                }
            }
        }
        .tint(BonsaiWorldColors.accent)
        .preferredColorScheme(.light)
    }

    private func scheduleRow(_ schedule: CareSchedule) -> some View {
        HStack(alignment: .top, spacing: FaloSpacing.medium) {
            Button {
                editingScheduleID = schedule.id
            } label: {
                HStack(alignment: .top, spacing: FaloSpacing.small) {
                    VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                        Text(schedule.title)
                            .font(FaloTypography.caption.weight(.semibold))
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                        Text("\(CanonicalWorkTypeID.name(for: schedule.workTypeID)) · \(targetSummary(schedule))")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                        Text(cadenceSummary(schedule))
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                        .padding(.top, 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Edit \(schedule.title)")
            .accessibilityHint("Opens schedule details")

            Toggle(
                "Active",
                isOn: Binding(
                    get: { schedule.isActive },
                    set: { library.setCareScheduleActive(id: schedule.id, isActive: $0) }
                )
            )
            .labelsHidden()
            .accessibilityLabel(schedule.isActive ? "Active" : "Paused")
        }
        .padding(.vertical, FaloSpacing.xSmall)
        .listRowBackground(BonsaiWorldColors.surface)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("Delete", role: .destructive) {
                library.deleteCareSchedule(id: schedule.id)
            }
            .accessibilityLabel("Delete \(schedule.title)")
        }
    }

    private func cadenceSummary(_ schedule: CareSchedule) -> String {
        if let window = schedule.seasonalWindow {
            return "\(schedule.recurrence.summary) · \(window.summary)"
        }
        return schedule.recurrence.summary
    }

    private func targetSummary(_ schedule: CareSchedule) -> String {
        switch schedule.target {
        case .trees(let ids):
            let names = ids.compactMap { library.tree(id: $0) }.map(MobileTreePresentation.title(for:)).sorted()
            return names.isEmpty ? "No trees" : names.joined(separator: ", ")
        case .location(let locationID):
            let name = library.location(id: locationID)?.name ?? "Unknown location"
            return "All trees at \(name)"
        case .genus(let genusID):
            let sample = library.myTrees.first { $0.genusID == genusID }?.botanicalName
                .split(separator: " ")
                .first
                .map(String.init)
            return sample.map { "All \($0)" } ?? "All trees in this genus"
        }
    }
}

/// Mac Edit Schedule — title, cadence, season, and notes. Work Type and target stay as created.
private struct MobileEditScheduleView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    let scheduleID: UUID

    private enum RepeatMode: String, CaseIterable, Identifiable {
        case interval
        case multipleTimesPerDay

        var id: Self { self }

        var title: String {
            switch self {
            case .interval: "Every…"
            case .multipleTimesPerDay: "Multiple times a day"
            }
        }
    }

    @State private var title = ""
    @State private var notes = ""
    @State private var repeatMode: RepeatMode = .interval
    @State private var recurrenceUnit: CareRecurrenceUnit = .day
    @State private var recurrenceInterval = 1
    @State private var selectedDayParts: Set<CareDayPart> = []
    @State private var hasSeasonalWindow = false
    @State private var seasonFromMonth = 1
    @State private var seasonToMonth = 12
    @State private var didLoad = false
    @State private var confirmDelete = false

    private var canSave: Bool {
        if repeatMode == .multipleTimesPerDay {
            return !selectedDayParts.isEmpty
        }
        return true
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Title") {
                    TextField("Task title", text: $title)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Task title")
                }

                Section("Scheduling") {
                    Picker("Repeat mode", selection: $repeatMode) {
                        ForEach(RepeatMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()

                    switch repeatMode {
                    case .interval:
                        Stepper(value: $recurrenceInterval, in: 1...99) {
                            Text("Every \(recurrenceInterval) \((recurrenceInterval == 1 ? recurrenceUnit.singular : recurrenceUnit.plural).lowercased())")
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                        }
                        Picker("Unit", selection: $recurrenceUnit) {
                            ForEach(CareRecurrenceUnit.allCases) { unit in
                                Text(unit.plural).tag(unit)
                            }
                        }
                        .labelsHidden()
                    case .multipleTimesPerDay:
                        Text("Which times of day?")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                        ForEach(CareDayPart.allCases) { part in
                            Toggle(part.title, isOn: Binding(
                                get: { selectedDayParts.contains(part) },
                                set: { isOn in
                                    if isOn {
                                        selectedDayParts.insert(part)
                                    } else {
                                        selectedDayParts.remove(part)
                                    }
                                }
                            ))
                            .font(FaloTypography.caption)
                        }
                    }

                    Toggle("Limit to a season", isOn: $hasSeasonalWindow)
                        .font(FaloTypography.caption)

                    if hasSeasonalWindow {
                        Picker("From", selection: $seasonFromMonth) {
                            ForEach(CareScheduleSeasonalWindow.allMonths, id: \.self) { month in
                                Text(CareScheduleSeasonalWindow.monthName(month)).tag(month)
                            }
                        }
                        .font(FaloTypography.caption)
                        Picker("To", selection: $seasonToMonth) {
                            ForEach(CareScheduleSeasonalWindow.allMonths, id: \.self) { month in
                                Text(CareScheduleSeasonalWindow.monthName(month)).tag(month)
                            }
                        }
                        .font(FaloTypography.caption)
                    }
                }

                Section("Notes") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 88)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Notes")
                }

                Section {
                    Button("Delete", role: .destructive) {
                        confirmDelete = true
                    }
                    .font(FaloTypography.caption)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                    .accessibilityLabel("Delete")
                }
            }
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Edit Schedule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
            .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
            .onAppear { loadIfNeeded() }
            .confirmationDialog(
                "Delete this schedule?",
                isPresented: $confirmDelete,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    library.deleteCareSchedule(id: scheduleID)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Future recurring occurrences will stop. Past Work stays in history.")
            }
        }
        .tint(BonsaiWorldColors.accent)
        .preferredColorScheme(.light)
    }

    private func loadIfNeeded() {
        guard !didLoad, let schedule = library.schedule(id: scheduleID) else { return }
        title = schedule.title
        notes = schedule.notes
        let parts = schedule.recurrence.dayParts
        repeatMode = parts.isEmpty ? .interval : .multipleTimesPerDay
        recurrenceUnit = schedule.recurrence.unit
        recurrenceInterval = schedule.recurrence.interval
        selectedDayParts = parts
        hasSeasonalWindow = schedule.seasonalWindow != nil
        seasonFromMonth = schedule.seasonalWindow?.fromMonth ?? 1
        seasonToMonth = schedule.seasonalWindow?.toMonth ?? 12
        didLoad = true
    }

    private func save() {
        let recurrence = repeatMode == .multipleTimesPerDay
            ? CareRecurrenceRule(unit: .day, interval: 1, dayParts: selectedDayParts)
            : CareRecurrenceRule(unit: recurrenceUnit, interval: recurrenceInterval)
        let window = hasSeasonalWindow
            ? CareScheduleSeasonalWindow(fromMonth: seasonFromMonth, toMonth: seasonToMonth)
            : nil
        library.updateCareSchedule(
            id: scheduleID,
            title: title,
            notes: notes,
            recurrence: recurrence,
            seasonalWindow: window
        )
        dismiss()
    }
}

#Preview {
    NavigationStack {
        TaskListView()
    }
    .environment(DemoLibrary.preview)
}
