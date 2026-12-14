//
//  TelldusSensorWrap.swift
//  Bonsai World
//
//  Left-to-right wrap: next row only after the current row is full.
//

import SwiftUI

struct TelldusSensorWrap: Layout {
    var spacing: CGFloat = FaloSpacing.small

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = rows(proposal: proposal, subviews: subviews)
        let width = proposal.width ?? rows.map(\.width).max() ?? 0
        let height = rows.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(0, rows.count - 1))
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = rows(proposal: ProposedViewSize(width: bounds.width, height: proposal.height), subviews: subviews)
        var y = bounds.minY
        var index = 0
        for row in rows {
            var x = bounds.minX
            for _ in 0..<row.count {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(
                    at: CGPoint(x: x, y: y),
                    proposal: ProposedViewSize(width: size.width, height: row.height)
                )
                x += size.width + spacing
                index += 1
            }
            y += row.height + spacing
        }
    }

    private func rows(proposal: ProposedViewSize, subviews: Subviews) -> [Row] {
        let limit = proposal.width ?? .infinity
        var rows: [Row] = []
        var current = Row()
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            let extra = current.count == 0 ? size.width : current.width + spacing + size.width
            if current.count > 0, extra > limit {
                rows.append(current)
                current = Row()
            }
            current.count += 1
            current.width = current.count == 1 ? size.width : current.width + spacing + size.width
            current.height = max(current.height, size.height)
        }
        if current.count > 0 { rows.append(current) }
        return rows
    }

    private struct Row {
        var count = 0
        var width: CGFloat = 0
        var height: CGFloat = 0
    }
}

/// Two equal columns, no chrome. Next pair starts a new row.
struct GardenSensorTwoColumn: Layout {
    var spacing: CGFloat = FaloSpacing.small
    var rowSpacing: CGFloat = FaloSpacing.large

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let proposed = proposal.width ?? 0
        if !proposed.isFinite || proposed < 280 {
            return stackedSize(proposal: proposal, subviews: subviews)
        }
        let width = proposed
        let columnWidth = columnWidth(in: width)
        let rows = rowCount(subviews.count)
        var height: CGFloat = 0
        for row in 0..<rows {
            let first = subviews[row * 2].sizeThatFits(ProposedViewSize(width: columnWidth, height: nil)).height
            let second: CGFloat
            if row * 2 + 1 < subviews.count {
                second = subviews[row * 2 + 1].sizeThatFits(ProposedViewSize(width: columnWidth, height: nil)).height
            } else {
                second = 0
            }
            height += max(first, second)
            if row < rows - 1 { height += rowSpacing }
        }
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        if bounds.width < 280 {
            placeStacked(in: bounds, subviews: subviews)
            return
        }
        let columnWidth = columnWidth(in: bounds.width)
        let rows = rowCount(subviews.count)
        var y = bounds.minY
        for row in 0..<rows {
            let leftIndex = row * 2
            let leftHeight = subviews[leftIndex].sizeThatFits(ProposedViewSize(width: columnWidth, height: nil)).height
            var rowHeight = leftHeight
            if leftIndex + 1 < subviews.count {
                rowHeight = max(
                    rowHeight,
                    subviews[leftIndex + 1].sizeThatFits(ProposedViewSize(width: columnWidth, height: nil)).height
                )
            }
            let cell = ProposedViewSize(width: columnWidth, height: rowHeight)
            subviews[leftIndex].place(at: CGPoint(x: bounds.minX, y: y), proposal: cell)
            if leftIndex + 1 < subviews.count {
                subviews[leftIndex + 1].place(
                    at: CGPoint(x: bounds.minX + columnWidth + spacing, y: y),
                    proposal: cell
                )
            }
            y += rowHeight + rowSpacing
        }
    }

    private func stackedSize(proposal: ProposedViewSize, subviews: Subviews) -> CGSize {
        let childWidth = (proposal.width ?? 0).isFinite && (proposal.width ?? 0) > 0 ? proposal.width : nil
        var height: CGFloat = 0
        var maxWidth: CGFloat = 0
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(ProposedViewSize(width: childWidth, height: nil))
            maxWidth = max(maxWidth, size.width)
            height += size.height
            if index < subviews.count - 1 { height += rowSpacing }
        }
        let width = childWidth ?? maxWidth
        return CGSize(width: width, height: height)
    }

    private func placeStacked(in bounds: CGRect, subviews: Subviews) {
        var y = bounds.minY
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
            subviews[index].place(
                at: CGPoint(x: bounds.minX, y: y),
                proposal: ProposedViewSize(width: bounds.width, height: size.height)
            )
            y += size.height + rowSpacing
        }
    }

    private func columnWidth(in total: CGFloat) -> CGFloat {
        max(0, (total - spacing) / 2)
    }

    private func rowCount(_ count: Int) -> Int {
        (count + 1) / 2
    }
}
