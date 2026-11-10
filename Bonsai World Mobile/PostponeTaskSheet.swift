//
//  PostponeTaskSheet.swift
//  Bonsai World
//
//  Moves one Task or Schedule occurrence due date (Mac Postpone labels).
//

import SwiftUI

enum MobileTaskPostpone {
    static let amounts = 1...7

    enum Unit: String, CaseIterable, Identifiable, Sendable {
        case days
        case weeks
        case months

        var id: Self { self }

        var title: String {
            switch self {
            case .days: "Days"
            case .weeks: "Weeks"
            case .months: "Months"
            }
        }

        var component: Calendar.Component {
            switch self {
            case .days: .day
            case .weeks: .weekOfYear
            case .months: .month
            }
        }
    }

    /// Earliest allowed new due date (today).
    static func earliestDue(now: Date = .now, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: now)
    }

    /// Pushes the later of the current due date and today. Count is kept inside 1...7.
    static func date(
        from due: Date,
        now: Date = .now,
        count: Int,
        unit: Unit,
        calendar: Calendar = .current
    ) -> Date {
        let clamped = min(amounts.upperBound, max(amounts.lowerBound, count))
        let base = max(calendar.startOfDay(for: due), calendar.startOfDay(for: now))
        return calendar.date(byAdding: unit.component, value: clamped, to: base) ?? base
    }
}

struct PostponeTaskSheet: View {
    let item: DemoLibrary.MobileTaskItem
    var onFinished: () -> Void = {}

    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State private var count = 1
    @State private var unit: MobileTaskPostpone.Unit = .days
    @State private var dueDate = MobileTaskPostpone.earliestDue()

    private var earliestDue: Date { MobileTaskPostpone.earliestDue() }

    private var title: String {
        let trimmed = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        return CanonicalWorkTypeID.name(for: item.workTypeID)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(title)
                        .font(FaloTypography.caption.weight(.semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Text("This time only. Repeating rules (for example every few years) stay the same.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }

                Section("Postpone") {
                    Picker("Amount", selection: $count) {
                        ForEach(Array(MobileTaskPostpone.amounts), id: \.self) { value in
                            Text("\(value)").tag(value)
                        }
                    }
                    .accessibilityLabel("Amount")

                    Picker("By", selection: $unit) {
                        ForEach(MobileTaskPostpone.Unit.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityLabel("By")

                    DatePicker(
                        "New due date",
                        selection: $dueDate,
                        in: earliestDue...,
                        displayedComponents: .date
                    )
                    .accessibilityLabel("New due date")
                }
            }
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .navigationTitle("Postpone")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                }
            }
            .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
            .onAppear { applyRelativePostpone() }
            .onChange(of: count) { _, _ in applyRelativePostpone() }
            .onChange(of: unit) { _, _ in applyRelativePostpone() }
        }
    }

    private func applyRelativePostpone() {
        dueDate = MobileTaskPostpone.date(from: item.dueDate, count: count, unit: unit)
    }

    private func save() {
        let due = max(Calendar.current.startOfDay(for: dueDate), earliestDue)
        library.postponeOccurrence(item, to: due)
        onFinished()
        dismiss()
    }
}

#Preview {
    PostponeTaskSheet(
        item: DemoLibrary.MobileTaskItem(
            id: "preview",
            source: .task(UUID()),
            title: "Water",
            workTypeID: CanonicalWorkTypeID.watering,
            treeID: UUID(),
            dueDate: .now,
            isInstant: true
        )
    )
    .environment(DemoLibrary.preview)
}
