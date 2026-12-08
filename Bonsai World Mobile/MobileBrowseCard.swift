//
//  MobileBrowseCard.swift
//  Bonsai World
//
//  List card used by the pages that follow My Trees:
//  photo, name, lines, chevron, raised surface.
//

import SwiftUI

struct MobileBrowseCard: View {
    let title: String
    var subtitle: String = ""
    var detail: String = ""
    var imageID: UUID? = nil
    var placeholderSystemImage: String = "leaf.fill"

    var body: some View {
        HStack(alignment: .center, spacing: FaloSpacing.small) {
            photo
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(FaloTypography.body.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(1)
                }
                if !detail.isEmpty {
                    Text(detail)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                        .lineLimit(2)
                }
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(BonsaiWorldColors.textTertiary)
        }
        .padding(.horizontal, FaloSpacing.small)
        .padding(.vertical, 6)
        .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous)
                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
        }
    }

    @ViewBuilder
    private var photo: some View {
        if let imageID {
            MobileAssetImage(imageID: imageID)
                .frame(width: 73, height: 73)
        } else {
            Image(systemName: placeholderSystemImage)
                .font(.system(size: 22))
                .foregroundStyle(BonsaiWorldColors.textTertiary)
                .frame(width: 73, height: 73)
                .background(BonsaiWorldColors.surface)
                .clipShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                        .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
                }
                .accessibilityLabel("No photo")
        }
    }
}

extension View {
    /// Same row air as My Trees, so the card ring is visible on every side.
    func mobileTreeListRow() -> some View {
        buttonStyle(.plain)
            .listRowInsets(EdgeInsets(top: 2, leading: 16, bottom: 2, trailing: 16))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}
