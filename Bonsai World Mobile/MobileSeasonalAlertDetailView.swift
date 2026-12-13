//
//  MobileSeasonalAlertDetailView.swift
//  Bonsai World
//
//  Alerts → seasonal alert — Handbook primary, Seasonal alerts settings,
//  Dismiss for this season, Show trees (opens Trees).
//

import SwiftUI

/// Resolves a seasonal alert id from Alerts navigation.
struct MobileSeasonalAlertDetailLoader: View {
    @Environment(DemoLibrary.self) private var library
    let alertID: String

    private var alert: SeasonalAlertActive? {
        guard let definition = SeasonalAlertCatalog.definition(
            id: alertID,
            custom: SeasonalAlertPreferences.customAlerts
        ) else { return nil }
        let count = SeasonalAlertCatalog.matchingTreeCount(
            trees: library.trees,
            group: definition.group
        )
        return SeasonalAlertActive(definition: definition, treeCount: max(count, 0))
    }

    var body: some View {
        if let alert {
            MobileSeasonalAlertDetailView(alert: alert)
        } else {
            ContentUnavailableView(
                "Alert not found",
                systemImage: "leaf.circle",
                description: Text("This seasonal alert is no longer available.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(BonsaiWorldColors.canvas)
            .navigationTitle("Seasonal alert")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct MobileSeasonalAlertDetailView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.appendMobileRoute) private var appendMobileRoute
    @Environment(\.openMobileTree) private var openMobileTree
    @Environment(\.dismiss) private var dismiss

    let alert: SeasonalAlertActive

    @State private var showsTrees = false

    private var matchingTrees: [Tree] {
        library.trees
            .filter { $0.isInCare && SeasonalAlertCatalog.matches($0, group: alert.definition.group) }
            .sorted {
                MobileTreePresentation.title(for: $0)
                    .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
            }
    }

    var body: some View {
        ScrollView {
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
                }

                VStack(spacing: FaloSpacing.small) {
                    if let route = handbookRoute {
                        Button {
                            appendMobileRoute(route)
                        } label: {
                            Label("Open in Handbook", systemImage: "book")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(BonsaiWorldColors.accent)
                        .controlSize(.large)
                    }

                    Button {
                        appendMobileRoute(.seasonalAlertsSettings)
                    } label: {
                        Label("Seasonal alerts", systemImage: "calendar.badge.exclamationmark")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)

                    Button {
                        SeasonalAlertPreferences.dismissForCurrentPhase(alert.definition.id)
                        dismiss()
                    } label: {
                        Label("Dismiss for this season", systemImage: "checkmark.circle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)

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
                    }
                }

                if showsTrees {
                    VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                        ForEach(matchingTrees) { tree in
                            Button {
                                openMobileTree(tree.id)
                            } label: {
                                HStack(spacing: FaloSpacing.medium) {
                                    MobileTreeImage(tree: tree, style: .treeList)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(MobileTreePresentation.title(for: tree))
                                            .font(FaloTypography.caption.weight(.semibold))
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
                                .background(
                                    BonsaiWorldColors.surface,
                                    in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(FaloSpacing.large)
        }
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Seasonal alert")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var handbookRoute: MobileRoute? {
        guard let topic = alert.definition.handbookTopic else { return nil }
        switch topic {
        case .pruning(let id): return .handbookLesson(.pruning, id)
        case .wiring(let id): return .handbookLesson(.wiring, id)
        case .seasonalCare(let id): return .handbookLesson(.seasonalCare, id)
        case .treeHealth(let id): return .handbookLesson(.treeHealth, id)
        case .repotting(let id): return .handbookLesson(.repotting, id)
        default: return nil
        }
    }
}
