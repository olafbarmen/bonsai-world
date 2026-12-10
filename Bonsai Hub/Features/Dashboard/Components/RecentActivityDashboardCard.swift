//
//  RecentActivityDashboardCard.swift
//  Bonsai World
//
//  Dashboard → Recent activity — meaningful actions (not autosave).
//  Preview rows; tap card opens the full list (max 100).
//

import SwiftUI

struct RecentActivityDashboardCard: View {
    var prominence: DashboardCardProminence = .secondary
    var fillsRowHeight: Bool = false

    @Environment(AppState.self) private var appState
    private var store: LibraryActivityStore { .shared }

    @State private var isListPresented = false
    @State private var expandedEventID: UUID?

    var body: some View {
        let preview = store.previewEvents
        DashboardCard(
            id: .recentWork,
            prominence: prominence,
            fillsRowHeight: fillsRowHeight,
            compact: true,
            titleOverride: "Recent activity"
        ) {
            if preview.isEmpty {
                DashboardEmptyMessage(text: "No recent activity")
            } else {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    ForEach(preview.prefix(10)) { event in
                        activityRow(event, expandsInPlace: false)
                    }
                    DashboardCardTapButton {
                        isListPresented = true
                    } label: {
                        Text(store.events.count > 10 ? "View all" : "Open list")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.accent)
                    }
                }
            }
        }
        .sheet(isPresented: $isListPresented) {
            RecentActivityListSheet()
        }
    }

    @ViewBuilder
    private func activityRow(_ event: LibraryActivityEvent, expandsInPlace: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            DashboardCardTapButton {
                if event.hasExpandableDetail, expandsInPlace {
                    expandedEventID = expandedEventID == event.id ? nil : event.id
                } else if let treeID = event.relatedTreeIDs.first, event.relatedTreeIDs.count == 1 {
                    appState.showTreeFromMap(treeID: treeID)
                } else if event.hasExpandableDetail {
                    isListPresented = true
                }
            } label: {
                DashboardMetricRow(
                    title: event.title,
                    detail: [event.detail, relativeDay(event.createdAt)]
                        .compactMap { $0 }
                        .filter { !$0.isEmpty }
                        .joined(separator: " · "),
                    compact: true
                )
            }
            if expandsInPlace, expandedEventID == event.id, !event.relatedNames.isEmpty {
                Text(event.relatedNames.joined(separator: ", "))
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .padding(.leading, FaloSpacing.small)
            }
        }
    }

    private func relativeDay(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return "Today" }
        if Calendar.current.isDateInYesterday(date) { return "Yesterday" }
        return date.formatted(date: .abbreviated, time: .shortened)
    }
}

struct RecentActivityListSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState
    private var store: LibraryActivityStore { .shared }
    @State private var expandedEventID: UUID?

    var body: some View {
        NavigationStack {
            Group {
                if store.events.isEmpty {
                    ContentUnavailableView(
                        "No recent activity",
                        systemImage: "clock",
                        description: Text("Completed care, new trees, and other meaningful changes appear here.")
                    )
                } else {
                    List {
                        ForEach(store.events) { event in
                            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                                Button {
                                    if event.hasExpandableDetail {
                                        expandedEventID = expandedEventID == event.id ? nil : event.id
                                    } else if let treeID = event.relatedTreeIDs.first {
                                        dismiss()
                                        appState.showTreeFromMap(treeID: treeID)
                                    }
                                } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(event.title)
                                            .font(FaloTypography.body)
                                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                                        HStack(spacing: FaloSpacing.xSmall) {
                                            if let detail = event.detail, !detail.isEmpty {
                                                Text(detail)
                                            }
                                            Text(event.createdAt.formatted(date: .abbreviated, time: .shortened))
                                        }
                                        .font(FaloTypography.caption)
                                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .buttonStyle(.plain)

                                if expandedEventID == event.id, !event.relatedNames.isEmpty {
                                    ForEach(Array(event.relatedNames.enumerated()), id: \.offset) { index, name in
                                        Button {
                                            if index < event.relatedTreeIDs.count {
                                                let treeID = event.relatedTreeIDs[index]
                                                dismiss()
                                                appState.showTreeFromMap(treeID: treeID)
                                            }
                                        } label: {
                                            Text(name)
                                                .font(FaloTypography.caption)
                                                .foregroundStyle(BonsaiWorldColors.accent)
                                        }
                                        .buttonStyle(.plain)
                                        .disabled(index >= event.relatedTreeIDs.count)
                                    }
                                    .padding(.leading, FaloSpacing.small)
                                }
                            }
                            .listRowBackground(BonsaiWorldColors.canvas)
                        }
                    }
                    .faloWarmContentList()
                }
            }
            .navigationTitle("Recent activity")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .frame(minWidth: 420, minHeight: 480)
    }
}
