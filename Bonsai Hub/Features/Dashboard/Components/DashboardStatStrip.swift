//
//  DashboardStatStrip.swift
//  Bonsai World
//
//  Four live metrics. The Shaping tile lists trees with a filled field.
//

import SwiftUI

struct DashboardStatStrip: View {
    @Environment(TreeService.self) private var treeService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(AppState.self) private var appState
    @Environment(\.faloAdaptiveContentWidth) private var contentWidth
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

    /// Same set as Garden → Trees with Development filter (excludes Yamadori nursery).
    private var developmentTreesCount: Int {
        let stageIDs = DashboardCollectionSummary.developmentStageIDs(in: referenceData.treeStages)
        return DashboardCollectionSummary.gardenTreesInCare(from: treeService.trees)
            .filter { DashboardCollectionSummary.isDevelopmentTree($0, developmentStageIDs: stageIDs) }
            .count
    }

    var body: some View {
        let gap = DashboardSpacing.cardGap
        let tileWidth = FaloGridMetrics.columnWidth(columns: 4, in: contentWidth, gap: gap)

        HStack(alignment: .top, spacing: gap) {
            FaloStatCard(
                title: "My Trees",
                value: value(for: "inCare"),
                subtitle: "In care",
                systemImage: "leaf",
                action: { appState.selectSection(.gardenTrees) }
            )
            .frame(width: tileWidth, alignment: .leading)
            FaloStatCard(
                title: "Development Trees",
                value: developmentTreesCount.formatted(.number),
                subtitle: "Tree Stage",
                systemImage: "leaf.arrow.circlepath",
                action: { appState.openGardenTrees(filter: .developmentStage) }
            )
            .frame(width: tileWidth, alignment: .leading)
            FaloStatCard(
                title: "Yamadori trees",
                value: value(for: "yamadori"),
                subtitle: "In care",
                systemImage: "mountain.2",
                action: { appState.selectSection(.nurseryYamadori) }
            )
            .frame(width: tileWidth, alignment: .leading)
            FaloStatCard(
                title: "Shaping",
                value: shapingTrees.count.formatted(.number),
                subtitle: "Trees",
                systemImage: "pencil.and.outline",
                action: { showsShapingTrees = true }
            )
            .frame(width: tileWidth, alignment: .leading)
            .popover(isPresented: $showsShapingTrees, arrowEdge: .bottom) {
                shapingTreeList
            }
        }
        .frame(width: contentWidth, alignment: .topLeading)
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
                            Text(tree.bonsaiName)
                                .font(FaloTypography.body)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                                .frame(maxWidth: .infinity, alignment: .leading)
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
