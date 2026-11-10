//
//  TasksDashboardCard.swift
//  Bonsai World
//
//  Dashboard Tasks — exclusive horizons: Today (incl. overdue), This Week
//  (rest of week), Upcoming (after this week, next 60 days).
//

import SwiftUI

struct TasksDashboardCard: View {
    var prominence: DashboardCardProminence = .primary
    var fillsRowHeight: Bool = false

    @Environment(TaskService.self) private var taskService
    @Environment(AppState.self) private var appState

    private var counts: (today: Int, thisWeek: Int, upcoming: Int) {
        taskService.dashboardExclusiveTaskCounts()
    }

    private var overdueCount: Int {
        taskService.pendingOccurrences(due: .overdue).count
    }

    var body: some View {
        let counts = self.counts
        let rows: [(title: String, value: Int, route: AppRoute)] = [
            ("Today", counts.today, todayRoute),
            ("This Week", counts.thisWeek, .tasksThisWeek),
            ("Upcoming", counts.upcoming, .tasksThisMonth)
        ]

        DashboardCard(id: .tasks, prominence: prominence, fillsRowHeight: fillsRowHeight, compact: true) {
            if counts.today == 0, counts.thisWeek == 0, counts.upcoming == 0 {
                DashboardCardTapButton {
                    appState.selectSection(.tasksToday)
                } label: {
                    DashboardEmptyMessage(text: "No tasks in the next 60 days")
                }
            } else {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    ForEach(rows, id: \.title) { row in
                        DashboardCardTapButton {
                            if row.route == .tasksToday {
                                appState.tasksHorizon = .today
                            }
                            appState.selectSection(row.route)
                        } label: {
                            DashboardMetricRow(
                                title: row.title,
                                value: "\(row.value)",
                                compact: true
                            )
                        }
                    }
                }
            }
        }
    }

    /// Prefer Overdue when anything is late — Today row includes overdue in the count.
    private var todayRoute: AppRoute {
        overdueCount > 0 ? .tasksOverdue : .tasksToday
    }
}
