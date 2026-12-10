//
//  MobileRecentActivityListView.swift
//  Bonsai World
//
//  Full Recent activity list from Home (max 100). Batch rows expand for names.
//

import SwiftUI

struct MobileRecentActivityListView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openMobileTree) private var openMobileTree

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
                                        openMobileTree(treeID)
                                    }
                                } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(event.title)
                                            .font(FaloTypography.body)
                                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                                        HStack {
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

                                if expandedEventID == event.id {
                                    ForEach(Array(event.relatedNames.enumerated()), id: \.offset) { index, name in
                                        Button {
                                            if index < event.relatedTreeIDs.count {
                                                let treeID = event.relatedTreeIDs[index]
                                                dismiss()
                                                openMobileTree(treeID)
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
                    .scrollContentBackground(.hidden)
                    .background(BonsaiWorldColors.canvas)
                }
            }
            .navigationTitle("Recent activity")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
