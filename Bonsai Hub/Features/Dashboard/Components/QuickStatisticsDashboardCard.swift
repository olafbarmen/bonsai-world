//
//  QuickStatisticsDashboardCard.swift
//  Bonsai World
//
//  Dashboard Quick Statistics — same live counts and destinations as the Stat Strip.
//

import SwiftUI

struct QuickStatisticsDashboardCard: View {
    var prominence: DashboardCardProminence = .secondary
    var fillsRowHeight: Bool = false

    @Environment(TreeService.self) private var treeService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(PotService.self) private var potService
    @Environment(AppState.self) private var appState
    @State private var showsShapingTrees = false

    private var metrics: [DashboardCollectionSummary.Metric] {
        DashboardCollectionSummary.heroMetrics(
            trees: treeService.trees,
            treeStages: referenceData.treeStages,
            acquisitionMethods: referenceData.acquisitionMethods,
            disposalMethods: referenceData.disposalMethods
        )
    }

    private var shapingTrees: [Tree] {
        DashboardShapingTrees.matching(treeService.treesInCare)
    }

    private var rows: [(title: String, value: String, image: String, action: () -> Void)] {
        [
            (
                "My Trees",
                value(for: "inCare"),
                "leaf",
                { appState.selectSection(.gardenTrees) }
            ),
            (
                "Pots",
                potService.pots.count.formatted(.number),
                "shippingbox",
                { appState.selectSection(.inventoryPots) }
            ),
            (
                "Yamadori trees",
                value(for: "yamadori"),
                "mountain.2",
                { appState.selectSection(.nurseryYamadori) }
            ),
            (
                "Shaping",
                shapingTrees.count.formatted(.number),
                "pencil.and.outline",
                { showsShapingTrees = true }
            )
        ]
    }

    var body: some View {
        DashboardCard(id: .quickStatistics, prominence: prominence, fillsRowHeight: fillsRowHeight, compact: true) {
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    DashboardCardTapButton(action: row.action) {
                        DashboardMetricRow(
                            title: row.title,
                            value: row.value,
                            systemImage: row.image,
                            compact: true
                        )
                    }
                }
            }
            .popover(isPresented: $showsShapingTrees, arrowEdge: .trailing) {
                shapingTreeList
            }
        }
    }

    private var shapingTreeList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                if shapingTrees.isEmpty {
                    Text("No filled fields")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else {
                    ForEach(shapingTrees) { tree in
                        Button {
                            showsShapingTrees = false
                            appState.showTreeShaping(treeID: tree.id)
                        } label: {
                            DashboardShapingTreeRow(tree: tree)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(FaloSpacing.medium)
        }
        .frame(minWidth: 240, maxHeight: 320)
    }

    private func value(for id: String) -> String {
        let count = metrics.first(where: { $0.id == id })?.count ?? 0
        return count.formatted(.number)
    }
}
