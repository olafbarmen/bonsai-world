//
//  GreenhouseListView.swift
//  Bonsai World
//
//  Garden → Greenhouses — master list.
//

import SwiftUI

struct GreenhouseListView: View {
    @Environment(AppState.self) private var appState
    @Environment(GreenhouseService.self) private var greenhouseService
    @Environment(UserProfileStore.self) private var profile
    @Environment(TreeService.self) private var treeService

    @State private var showNewSheet = false

    private var ordered: [Greenhouse] {
        _ = greenhouseService.greenhouses
        return greenhouseService.greenhouses
            .filter(\.isActive)
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        @Bindable var appState = appState

        Group {
            if ordered.isEmpty {
                FeaturedEmptyState(
                    title: "No Greenhouses yet",
                    systemImage: "building.2",
                    description: "Add a glass house, wall greenhouse, tunnel, cold frame, or heat tent. Each one becomes a Location so trees can stand there."
                )
                .faloWorkspaceCanvas()
            } else {
                List(selection: $appState.selectedGreenhouseID) {
                    ForEach(ordered) { greenhouse in
                        greenhouseRow(greenhouse)
                            .tag(greenhouse.id)
                            .listRowBackground(
                                SidebarRowBackground(
                                    isSelected: appState.selectedGreenhouseID == greenhouse.id,
                                    baseFill: BonsaiWorldColors.canvas
                                )
                            )
                    }
                }
                .faloWarmContentList()
            }
        }
        .bonsaiWorkspaceNavigationTitle(
            "Greenhouses",
            helpMessage: "Structures in the garden — glass houses, tunnels, cold frames, and heat tents. Opening one shows trees that stand there. Context Tools has Add Greenhouse."
        )
        .navigationSplitViewColumnWidth(min: 220, ideal: 300)
        .onAppear {
            _ = greenhouseService.adoptExistingGreenhouseLocationsIfNeeded()
            ensureDefaultSelection()
        }
        .onChange(of: appState.selectedSection) { _, section in
            if section == .locationsGreenhouses {
                _ = greenhouseService.adoptExistingGreenhouseLocationsIfNeeded()
                ensureDefaultSelection()
            }
        }
        .onChange(of: greenhouseService.greenhouses.map(\.id)) { _, _ in
            ensureDefaultSelection()
        }
        .onAppear { consumeWantsNew() }
        .onChange(of: appState.wantsNewGreenhouse) { _, wants in
            guard wants else { return }
            consumeWantsNew()
        }
        .sheet(isPresented: $showNewSheet) {
            NewGreenhouseView()
        }
    }

    @ViewBuilder
    private func greenhouseRow(_ greenhouse: Greenhouse) -> some View {
        let treeCount = treeService.trees(at: greenhouse.locationID).count
        let gardenName = profile.garden(id: greenhouse.gardenID)?.name
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text(greenhouse.name)
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            HStack(spacing: FaloSpacing.small) {
                Text(greenhouse.form.title)
                if let gardenName, !gardenName.isEmpty {
                    Text("·")
                    Text(gardenName)
                }
                Text("·")
                Text(treeCount == 1 ? "1 tree" : "\(treeCount) trees")
            }
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.textSecondary)
        }
        .padding(.vertical, FaloSpacing.xSmall)
    }

    private func ensureDefaultSelection() {
        guard appState.selectedSection == .locationsGreenhouses else { return }
        if let selected = appState.selectedGreenhouseID,
           ordered.contains(where: { $0.id == selected }) {
            return
        }
        appState.selectedGreenhouseID = ordered.first?.id
    }

    private func consumeWantsNew() {
        guard appState.wantsNewGreenhouse else { return }
        appState.wantsNewGreenhouse = false
        showNewSheet = true
    }
}
