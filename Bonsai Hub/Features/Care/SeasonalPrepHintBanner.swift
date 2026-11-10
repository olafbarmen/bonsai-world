//
//  SeasonalPrepHintBanner.swift
//  Bonsai World
//
//  Short hint when an annual seasonal prep Task is due (Care Seasonal /
//  Inventory lists). Completing happens in Tasks.
//

import SwiftUI

struct SeasonalPrepHintBanner: View {
    let tasks: [CareTask]

    @Environment(AppState.self) private var appState

    var body: some View {
        if !tasks.isEmpty {
            VStack(alignment: .leading, spacing: FaloSpacing.small) {
                ForEach(tasks) { task in
                    HStack(alignment: .firstTextBaseline, spacing: FaloSpacing.medium) {
                        Image(systemName: "exclamationmark.triangle")
                            .foregroundStyle(BonsaiWorldColors.statusWarning)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(task.title)
                                .font(FaloTypography.body)
                            Text("Due \(task.dueDate.formatted(date: .abbreviated, time: .omitted)). Complete in Tasks.")
                                .font(FaloTypography.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        Button("Open Tasks") {
                            appState.selectSection(
                                task.dueDate < Calendar.current.startOfDay(for: .now)
                                    ? .tasksOverdue
                                    : .tasksToday
                            )
                            if task.dueDate >= Calendar.current.startOfDay(for: .now) {
                                appState.tasksHorizon = .today
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
            }
            .padding(FaloSpacing.medium)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                    .fill(BonsaiWorldColors.statusTintFill(BonsaiWorldColors.statusWarning))
            )
            .overlay(
                RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                    .strokeBorder(BonsaiWorldColors.statusTintStroke(BonsaiWorldColors.statusWarning))
            )
        }
    }
}
