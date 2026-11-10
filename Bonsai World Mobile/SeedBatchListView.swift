//
//  SeedBatchListView.swift
//  Bonsai World
//
//  Field Seeds — Mac Seed Work / Overview tabs.
//

import SwiftUI

private enum MobileSeedWorkspaceTab: String, CaseIterable, Identifiable, Hashable {
    case seedWork
    case overview

    var id: Self { self }

    var title: String {
        switch self {
        case .seedWork: "Seed Work"
        case .overview: "Overview"
        }
    }
}

struct SeedBatchListView: View {
    @Environment(DemoLibrary.self) private var library

    var onCreatedBatch: ((UUID) -> Void)? = nil

    @State private var selectedTab: MobileSeedWorkspaceTab = .seedWork
    @State private var isShowingNew = false
    @State private var pendingCreatedID: UUID?
    @State private var batchPendingDelete: UUID?
    @State private var confirmDelete = false

    private var activeBatches: [SeedBatch] {
        library.orderedSeedBatches.filter(\.stage.isActive)
    }

    private var activeOrderedForWork: [SeedBatch] {
        let order: [SeedBatchStage] = [
            .planned, .stratifying, .readyToSow, .sown, .germinating, .seedling, .developing
        ]
        return activeBatches.sorted { lhs, rhs in
            let li = order.firstIndex(of: lhs.stage) ?? order.count
            let ri = order.firstIndex(of: rhs.stage) ?? order.count
            if li != ri { return li < ri }
            return lhs.displayTitle.localizedCaseInsensitiveCompare(rhs.displayTitle) == .orderedAscending
        }
    }

    var body: some View {
        Group {
            if library.orderedSeedBatches.isEmpty {
                ContentUnavailableView {
                    Label("Empty", systemImage: "leaf.arrow.circlepath")
                } description: {
                    Text("Add a seed batch to track stratification.")
                } actions: {
                    Button("New Seed Batch") {
                        isShowingNew = true
                    }
                    .accessibilityLabel("New Seed Batch")
                }
            } else {
                VStack(spacing: 0) {
                    Picker("Seeds", selection: $selectedTab) {
                        ForEach(MobileSeedWorkspaceTab.allCases) { tab in
                            Text(tab.title).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, FaloSpacing.medium)
                    .padding(.vertical, FaloSpacing.small)
                    .accessibilityLabel("Seeds")

                    tabContent
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Seeds")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("New Seed Batch") {
                    isShowingNew = true
                }
                .accessibilityLabel("New Seed Batch")
            }
        }
        .sheet(isPresented: $isShowingNew, onDismiss: {
            if let id = pendingCreatedID {
                pendingCreatedID = nil
                onCreatedBatch?(id)
            }
        }) {
            NewSeedBatchView { id in
                pendingCreatedID = id
            }
        }
        .confirmationDialog(
            "Delete this seed batch?",
            isPresented: $confirmDelete,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let id = batchPendingDelete {
                    library.deleteSeedBatch(id: id)
                }
                batchPendingDelete = nil
            }
            Button("Cancel", role: .cancel) {
                batchPendingDelete = nil
            }
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .seedWork:
            seedWorkList
        case .overview:
            overviewList
        }
    }

    private var seedWorkList: some View {
        List {
            Section("Due Today") {
                let due = library.seedBatchesDueToday()
                if due.isEmpty {
                    Text("Nothing due today.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .listRowBackground(BonsaiWorldColors.surface)
                } else {
                    ForEach(due) { batch in
                        batchLink(batch)
                    }
                }
            }

            Section("Upcoming") {
                let upcoming = library.seedBatchesUpcoming()
                if upcoming.isEmpty {
                    Text("No upcoming phase ends.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .listRowBackground(BonsaiWorldColors.surface)
                } else {
                    ForEach(upcoming) { batch in
                        batchLink(batch)
                    }
                }
            }

            Section("Active Batches") {
                if activeOrderedForWork.isEmpty {
                    Text("No active seed batches.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .listRowBackground(BonsaiWorldColors.surface)
                } else {
                    ForEach(activeOrderedForWork) { batch in
                        batchLink(batch)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
    }

    private var overviewList: some View {
        List {
            ForEach(library.orderedSeedBatches) { batch in
                batchLink(batch)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button("Delete", role: .destructive) {
                            batchPendingDelete = batch.id
                            confirmDelete = true
                        }
                    }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
    }

    private func batchLink(_ batch: SeedBatch) -> some View {
        NavigationLink(value: MobileRoute.seedBatch(batch.id)) {
            batchRow(batch)
        }
        .listRowBackground(BonsaiWorldColors.surface)
        .accessibilityLabel(batch.displayTitle)
    }

    private func batchRow(_ batch: SeedBatch) -> some View {
        HStack(alignment: .center, spacing: FaloSpacing.medium) {
            if let imageID = batch.primaryImageID ?? batch.imageIDs.first {
                MobileAssetImage(imageID: imageID)
            }
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                Text(batch.displayTitle)
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                Text("\(batch.batchCode) · \(batch.stage.title)")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                if let phase = batch.currentPhase, batch.stage == .stratifying {
                    Text(phaseProgress(phase))
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                }
                if let mixName = soilMixName(for: batch) {
                    Text(mixName)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                }
            }
        }
        .padding(.vertical, FaloSpacing.xSmall)
        .accessibilityElement(children: .combine)
    }

    private func phaseProgress(_ phase: SeedBatchTreatmentPhase) -> String {
        guard let start = phase.startedAt, let days = phase.selectedDurationDays else {
            return phase.phaseType.title
        }
        let elapsed = Calendar.current.dateComponents([.day], from: start, to: .now).day ?? 0
        return "\(phase.phaseType.title) · Day \(max(elapsed, 0)) / \(days)"
    }

    private func soilMixName(for batch: SeedBatch) -> String? {
        guard let mixID = batch.soilMixID,
              let name = library.soilMix(id: mixID)?.name.trimmingCharacters(in: .whitespacesAndNewlines),
              !name.isEmpty
        else { return nil }
        return name
    }
}

#Preview {
    NavigationStack {
        SeedBatchListView()
    }
    .environment(DemoLibrary.preview)
}
