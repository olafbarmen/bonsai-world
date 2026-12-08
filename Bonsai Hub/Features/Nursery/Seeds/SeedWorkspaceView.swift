//
//  SeedWorkspaceView.swift
//  Bonsai World
//
//  Nursery → Seeds — list on top, detail below (Trees rhythm).
//  Seed Work = active batches; Overview = all batches.
//

import SwiftUI

enum SeedWorkspaceTab: String, CaseIterable, Identifiable, Hashable, Sendable {
    case seedWork
    case overview

    var id: Self { self }

    var title: String {
        switch self {
        case .seedWork: "Seed Work"
        case .overview: "Overview"
        }
    }

    var listScope: SeedBatchListScope {
        switch self {
        case .seedWork: .active
        case .overview: .all
        }
    }
}

struct SeedWorkspaceView: View {
    @Binding var selectedTab: SeedWorkspaceTab

    @Environment(AppState.self) private var appState
    @Environment(SeedBatchService.self) private var seedBatchService

    @State private var isCreatePresented = false

    var body: some View {
        Group {
            if let batchID = appState.openedSeedBatchID,
               seedBatchService.batch(id: batchID) != nil {
                SeedBatchDetailView(batchID: batchID)
            } else {
                seedListAndDetail
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .faloWorkspaceCanvas()
        .bonsaiWorkspaceNavigationTitle(
            "Seeds",
            helpMessage: "Seed batches and stages. Open a batch for process, photos and notes. Context Tools has New Seed Batch and stage actions.",
            onBack: appState.openedSeedBatchID == nil ? nil : { appState.showCurrentList() }
        )
        .sheet(isPresented: $isCreatePresented) {
            NewSeedBatchView()
        }
        .onAppear { consumeWantsNewSeedBatch() }
        .onChange(of: appState.wantsNewSeedBatch) { _, wants in
            guard wants else { return }
            consumeWantsNewSeedBatch()
        }
    }

    private var seedListAndDetail: some View {
        VStack(spacing: 0) {
            Picker("Seeds", selection: $selectedTab) {
                ForEach(SeedWorkspaceTab.allCases) { tab in
                    Text(tab.title).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(FaloSpacing.medium)

            Divider()

            HSplitView {
                SeedBatchListView(scope: selectedTab.listScope)
                    .frame(minWidth: 320, idealWidth: 420, maxWidth: 520)
                    .frame(maxHeight: .infinity)

                seedDetailPane
                    .frame(minWidth: 420, maxWidth: .infinity, maxHeight: .infinity)
                    .faloWorkspaceCanvas()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private var seedDetailPane: some View {
        if let batchID = appState.selectedSeedBatchID,
           seedBatchService.batch(id: batchID) != nil {
            SeedBatchDetailView(batchID: batchID)
        } else {
            ContentUnavailableView(
                "Select a Seed Batch",
                systemImage: "leaf.circle",
                description: Text("Choose a row in the list to see details. Double-click to open.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func consumeWantsNewSeedBatch() {
        guard appState.wantsNewSeedBatch else { return }
        isCreatePresented = true
        appState.wantsNewSeedBatch = false
    }
}
