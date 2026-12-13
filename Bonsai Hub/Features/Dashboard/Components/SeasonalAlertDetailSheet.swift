//
//  SeasonalAlertDetailSheet.swift
//  Bonsai World
//
//  Dashboard seasonal alert — Handbook primary, Seasonal alerts secondary,
//  Show trees expands the matching list (opens Trees → Overview).
//

import SwiftUI

struct SeasonalAlertDetailSheet: View {
    @Environment(TreeService.self) private var treeService
    @Environment(ImageService.self) private var imageService

    let alert: SeasonalAlertActive
    var onOpenHandbook: () -> Void
    var onOpenSettings: () -> Void
    var onOpenTree: (UUID) -> Void
    /// Dismiss for this Care Calendar month — returns automatically next season.
    var onDismissForPhase: () -> Void
    var onDismiss: () -> Void

    @State private var showsTrees = false

    private var matchingTrees: [Tree] {
        treeService.trees
            .filter { $0.isInCare && SeasonalAlertCatalog.matches($0, group: alert.definition.group) }
            .sorted { $0.bonsaiName.localizedStandardCompare($1.bonsaiName) == .orderedAscending }
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: FaloSpacing.large) {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text(alert.title)
                        .font(FaloTypography.headline)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Text("\(matchingTrees.count) matching tree\(matchingTrees.count == 1 ? "" : "s") · \(alert.definition.group.title)")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                    Text(alert.definition.phaseLabel)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                }

                if !alert.tip.isEmpty {
                    Text(alert.tip)
                        .font(FaloTypography.body)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                VStack(spacing: FaloSpacing.small) {
                    if alert.definition.handbookTopic != nil {
                        Button {
                            onOpenHandbook()
                        } label: {
                            Label("Open in Handbook", systemImage: "book")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(BonsaiWorldColors.accent)
                        .controlSize(.large)
                    }

                    Button {
                        onOpenSettings()
                    } label: {
                        Label("Seasonal alerts", systemImage: "calendar.badge.exclamationmark")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)

                    Button {
                        onDismissForPhase()
                    } label: {
                        Label("Dismiss for this season", systemImage: "checkmark.circle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .help("Hides this alert until the same season next year.")

                    if !matchingTrees.isEmpty {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                showsTrees.toggle()
                            }
                        } label: {
                            Label(
                                showsTrees ? "Hide trees" : "Show trees",
                                systemImage: showsTrees ? "chevron.up" : "chevron.down"
                            )
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                        .accessibilityLabel(showsTrees ? "Hide trees" : "Show trees")
                    }
                }

                if showsTrees {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                            ForEach(matchingTrees) { tree in
                                Button {
                                    onOpenTree(tree.id)
                                } label: {
                                    HStack(spacing: FaloSpacing.medium) {
                                        TreeListThumbnail(
                                            imageID: tree.listImageID,
                                            imageService: imageService
                                        )
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(TreePresentation.registryName(for: tree))
                                                .font(FaloTypography.body.weight(.semibold))
                                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                                                .lineLimit(1)
                                            let botanical = tree.botanicalName
                                                .trimmingCharacters(in: .whitespacesAndNewlines)
                                            if !botanical.isEmpty {
                                                Text(botanical)
                                                    .font(FaloTypography.caption)
                                                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                                                    .lineLimit(1)
                                            }
                                        }
                                        Spacer(minLength: 0)
                                        Image(systemName: "chevron.right")
                                            .font(FaloTypography.caption)
                                            .foregroundStyle(BonsaiWorldColors.textTertiary)
                                    }
                                    .padding(FaloSpacing.small)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(
                                        BonsaiWorldColors.raisedSurface,
                                        in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                                    )
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(TreePresentation.registryName(for: tree))
                                .accessibilityHint("Opens tree in Trees")
                            }
                        }
                    }
                    .frame(maxHeight: 280)
                }

                Spacer(minLength: 0)
            }
            .padding(FaloSpacing.large)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .faloWorkspaceCanvas()
            .navigationTitle("Seasonal alert")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { onDismiss() }
                }
            }
        }
        .frame(minWidth: 420, minHeight: showsTrees ? 520 : 360)
    }
}
