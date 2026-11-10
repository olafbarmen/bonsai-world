//
//  NewTaskView.swift
//  Bonsai World
//
//  Field New Task — one Tree, Work Type, Due, Title (from Work Type), Notes.
//

import SwiftUI

struct NewTaskView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    var onCreated: (UUID) -> Void
    /// Prefill Work Type (Care → Add Task…).
    var initialWorkTypeID: UUID? = nil
    var initialNotes: String = ""
    var initialTreeID: UUID? = nil

    @State private var workTypeID: UUID = CanonicalWorkTypeID.watering
    @State private var treeID: UUID?
    @State private var dueDate: Date = .now
    @State private var title: String = ""
    @State private var notes: String = ""
    @State private var isRecurring = false
    @State private var repeatMode: RepeatMode = .interval
    @State private var recurrenceUnit: CareRecurrenceUnit = .week
    @State private var recurrenceInterval = 1
    @State private var selectedDayParts: Set<CareDayPart> = []
    @State private var hasSeasonalWindow = false
    @State private var seasonFromMonth = 3
    @State private var seasonToMonth = 5
    @State private var didLoadInitial = false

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

    private var treeOptions: [Tree] {
        library.myTrees.sorted {
            MobileTreePresentation.title(for: $0)
                .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
        }
    }

    private var canSave: Bool {
        guard treeID != nil else { return false }
        if isRecurring, repeatMode == .multipleTimesPerDay {
            return !selectedDayParts.isEmpty
        }
        return true
    }

    private var selectedTree: Tree? {
        guard let treeID else { return nil }
        return library.tree(id: treeID)
    }

    /// Bonsai name with number. Nickname never replaces it.
    private func treeListTitle(_ tree: Tree) -> String {
        let code = MobileTreePresentation.bonsaiNameLine(for: tree)
        if !code.isEmpty { return code }
        let botanical = MobileTreePresentation.botanicalLine(for: tree)
        if !botanical.isEmpty { return botanical }
        let nickname = tree.nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        return nickname.isEmpty ? "Untitled Tree" : nickname
    }

    private var selectedTreeRow: some View {
        HStack(spacing: FaloSpacing.medium) {
            Text("Tree")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            Spacer(minLength: FaloSpacing.small)
            if let tree = selectedTree {
                MobileTreeImage(tree: tree, style: .list)
                Text(treeListTitle(tree))
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
            } else {
                Text("Select Tree")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Work Type", selection: $workTypeID) {
                        ForEach(CanonicalWorkTypeID.catalog) { type in
                            Text(type.name).tag(type.id)
                        }
                    }
                    .onChange(of: workTypeID) { _, newValue in
                        title = CanonicalWorkTypeID.name(for: newValue)
                    }

                    NavigationLink {
                        NewTaskTreePicker(treeID: $treeID)
                    } label: {
                        selectedTreeRow
                    }

                    Toggle("Repeats", isOn: $isRecurring)
                        .font(FaloTypography.caption)

                    if isRecurring {
                        schedulingControls
                    } else {
                        DatePicker("Due", selection: $dueDate, displayedComponents: .date)

                        HStack(spacing: FaloSpacing.medium) {
                            Button("Today") {
                                dueDate = Calendar.current.startOfDay(for: .now)
                            }
                            .font(FaloTypography.caption.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .buttonStyle(.bordered)
                            .accessibilityLabel("Due today")

                            Button("Tomorrow") {
                                dueDate = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: .now)) ?? .now
                            }
                            .font(FaloTypography.caption.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .buttonStyle(.bordered)
                            .accessibilityLabel("Due tomorrow")
                        }
                    }

                    TextField("Task title", text: $title)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Task title")
                }

                Section("Notes") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 88)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Notes")
                }
            }
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(isRecurring ? "New Schedule" : "New Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isRecurring ? "Save Schedule" : "Save") { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
            .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
            .onAppear {
                guard !didLoadInitial else { return }
                if let initialWorkTypeID {
                    workTypeID = initialWorkTypeID
                } else if let remembered = Self.rememberedWorkTypeID {
                    workTypeID = remembered
                }
                title = CanonicalWorkTypeID.name(for: workTypeID)
                if !initialNotes.isEmpty {
                    notes = initialNotes
                }
                if treeID == nil {
                    if let initialTreeID,
                       treeOptions.contains(where: { $0.id == initialTreeID }) {
                        treeID = initialTreeID
                    } else if let rememberedTree = Self.rememberedTreeID,
                       treeOptions.contains(where: { $0.id == rememberedTree }) {
                        treeID = rememberedTree
                    } else {
                        treeID = treeOptions.first?.id
                    }
                }
                didLoadInitial = true
            }
        }
    }

    private static let rememberedWorkTypeKey = "bonsai.mobile.lastWorkTypeID"
    private static let rememberedTreeKey = "bonsai.mobile.lastTreeID"

    private static var rememberedWorkTypeID: UUID? {
        guard let raw = UserDefaults.standard.string(forKey: rememberedWorkTypeKey) else { return nil }
        return UUID(uuidString: raw)
    }

    private static func rememberWorkTypeID(_ id: UUID) {
        UserDefaults.standard.set(id.uuidString, forKey: rememberedWorkTypeKey)
    }

    private static var rememberedTreeID: UUID? {
        guard let raw = UserDefaults.standard.string(forKey: rememberedTreeKey) else { return nil }
        return UUID(uuidString: raw)
    }

    private static func rememberTreeID(_ id: UUID) {
        UserDefaults.standard.set(id.uuidString, forKey: rememberedTreeKey)
    }

    @ViewBuilder
    private var schedulingControls: some View {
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

    private func save() {
        guard let treeID else { return }
        Self.rememberWorkTypeID(workTypeID)
        Self.rememberTreeID(treeID)
        if isRecurring {
            let recurrence = repeatMode == .multipleTimesPerDay
                ? CareRecurrenceRule(unit: .day, interval: 1, dayParts: selectedDayParts)
                : CareRecurrenceRule(unit: recurrenceUnit, interval: recurrenceInterval)
            let window = hasSeasonalWindow
                ? CareScheduleSeasonalWindow(fromMonth: seasonFromMonth, toMonth: seasonToMonth)
                : nil
            guard let schedule = library.addSchedule(
                title: title,
                workTypeID: workTypeID,
                treeID: treeID,
                recurrence: recurrence,
                seasonalWindow: window,
                notes: notes
            ) else { return }
            onCreated(schedule.id)
        } else {
            guard let task = library.addTask(
                title: title,
                workTypeID: workTypeID,
                treeID: treeID,
                dueDate: dueDate,
                notes: notes
            ) else { return }
            onCreated(task.id)
        }
        dismiss()
    }
}

/// Tree choice for New Task. Same row as My Trees: photo and bonsai name with number.
private struct NewTaskTreePicker: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @Binding var treeID: UUID?
    @State private var searchText = ""

    private var trees: [Tree] {
        let needle = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let matched = library.myTrees.filter { tree in
            needle.isEmpty
                || tree.botanicalName.localizedStandardContains(needle)
                || tree.bonsaiName.localizedStandardContains(needle)
                || tree.nickname.localizedStandardContains(needle)
                || tree.notes.localizedStandardContains(needle)
        }
        return matched.sorted { lhs, rhs in
            let order = sortKey(lhs).localizedStandardCompare(sortKey(rhs))
            if order != .orderedSame { return order == .orderedAscending }
            return MobileTreePresentation.bonsaiNameLine(for: lhs)
                .localizedStandardCompare(MobileTreePresentation.bonsaiNameLine(for: rhs))
                == .orderedAscending
        }
    }

    private func sortKey(_ tree: Tree) -> String {
        let botanical = MobileTreePresentation.botanicalLine(for: tree)
        return botanical.isEmpty ? MobileTreePresentation.title(for: tree) : botanical
    }

    var body: some View {
        List {
            if library.myTrees.isEmpty {
                ContentUnavailableView {
                    Label("No trees", systemImage: "leaf")
                }
                .listRowBackground(Color.clear)
            } else if trees.isEmpty {
                Text("No trees")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .listRowBackground(BonsaiWorldColors.surface)
            } else {
                ForEach(trees) { tree in
                    Button {
                        treeID = tree.id
                        dismiss()
                    } label: {
                        HStack(alignment: .center, spacing: FaloSpacing.small) {
                            TreeRowView(tree: tree)
                            if tree.id == treeID {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(BonsaiWorldColors.accent)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    .listRowBackground(BonsaiWorldColors.surface)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Select Tree")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "Search")
    }
}

#Preview {
    NewTaskView(onCreated: { _ in })
        .environment(DemoLibrary.preview)
}
