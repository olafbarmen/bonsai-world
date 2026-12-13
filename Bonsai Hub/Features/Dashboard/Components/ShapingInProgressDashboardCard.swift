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
                            DashboardShapingTreeRow(tree: tree)
                        }
                    }
                }
            }
        }
    }
}

/// Thumbnail + name — shared by Shaping popovers and the Trees in Progress card.
struct DashboardShapingTreeRow: View {
    let tree: Tree

    @Environment(ImageService.self) private var imageService

    private let thumbWidth: CGFloat = 40
    private let thumbHeight: CGFloat = 48

    var body: some View {
        HStack(alignment: .center, spacing: FaloSpacing.small) {
            if tree.listImageID != nil {
                TreeListThumbnail(
                    imageID: tree.listImageID,
                    imageService: imageService,
                    width: thumbWidth,
                    height: thumbHeight
                )
            } else {
                RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous)
                    .fill(BonsaiWorldColors.surface)
                    .frame(width: thumbWidth, height: thumbHeight)
                    .overlay {
                        RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous)
                            .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
                    }
                    .accessibilityHidden(true)
            }

            Text(tree.bonsaiName)
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, FaloSpacing.xSmall)
    }
}

enum DashboardShapingTrees {
    /// Trees in care with content in Shaping areas or Vision (not Overview notes).
    static func matching(_ trees: [Tree]) -> [Tree] {
        trees
            .filter { tree in
                hasShapingWork(tree)
            }
            .sorted { $0.bonsaiName.localizedStandardCompare($1.bonsaiName) == .orderedAscending }
    }

    static func hasShapingWork(_ tree: Tree) -> Bool {
        if tree.shaping?.areas.values.contains(where: \.hasContent) == true {
            return true
        }
        return tree.vision?.hasContent == true
    }
}
