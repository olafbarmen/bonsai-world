//
//  ShapingInProgressDashboardCard.swift
//  Bonsai World
//
//  Trees with at least one filled Shaping field. Tap opens that tree's Shaping page.
//

import SwiftUI

struct ShapingInProgressDashboardCard: View {
    var prominence: DashboardCardProminence = .secondary
    var fillsRowHeight: Bool = false

    @Environment(TreeService.self) private var treeService
    @Environment(AppState.self) private var appState

    private var trees: [Tree] {
        DashboardShapingTrees.matching(treeService.treesInCare)
    }

    var body: some View {
        DashboardCard(id: .shapingInProgress, prominence: prominence, fillsRowHeight: fillsRowHeight, compact: true) {
            if trees.isEmpty {
                DashboardEmptyMessage(text: "No filled fields")
            } else {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    ForEach(trees) { tree in
                        DashboardCardTapButton {
                            appState.showTreeShaping(treeID: tree.id)
                        } label: {
                            DashboardMetricRow(
                                title: tree.bonsaiName,
                                compact: true
                            )
                        }
                    }
                }
            }
        }
    }
}

enum DashboardShapingTrees {
    /// Trees in care with at least one Shaping field filled in.
    static func matching(_ trees: [Tree]) -> [Tree] {
        trees
            .filter { tree in
                tree.shaping?.areas.values.contains(where: \.hasFilledField) == true
            }
            .sorted { $0.bonsaiName.localizedStandardCompare($1.bonsaiName) == .orderedAscending }
    }
}
