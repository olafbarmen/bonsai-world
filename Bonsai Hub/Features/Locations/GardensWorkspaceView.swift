//
//  GardensWorkspaceView.swift
//  Bonsai World
//
//  Garden → Gardens — master list (left). Detail is GardenDetailView.
//

import SwiftUI

struct GardensWorkspaceView: View {
    @Environment(AppState.self) private var appState
    @Environment(UserProfileStore.self) private var profile
    @Environment(ReferenceDataService.self) private var referenceData
    @State private var editorGarden: Garden?

    private var orderedGardens: [Garden] {
        _ = profile.revision
        return profile.gardens.sorted {
            if $0.isDefault != $1.isDefault { return $0.isDefault && !$1.isDefault }
            return $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    var body: some View {
        @Bindable var appState = appState

        Group {
            if orderedGardens.isEmpty {
                FeaturedEmptyState(
                    title: "No Gardens yet",
                    systemImage: "building.2",
                    description: "Use Context Tools → New Garden to add a site with address and map position."
                )
                .faloWorkspaceCanvas()
            } else {
                List(selection: $appState.selectedGardenID) {
                    ForEach(orderedGardens) { garden in
                        gardenRow(garden)
                            .tag(garden.id)
                            .listRowBackground(
                                SidebarRowBackground(
                                    isSelected: appState.selectedGardenID == garden.id,
                                    baseFill: BonsaiWorldColors.canvas
                                )
                            )
                    }
                }
                .faloWarmContentList()
            }
        }
        .bonsaiWorkspaceNavigationTitle(
            "Gardens",
            helpMessage: "Gardens are the properties where your trees live. Open a garden for its locations and notes. Context Tools has New Garden."
        )
        .navigationSplitViewColumnWidth(min: 220, ideal: 300)
        .onAppear { ensureDefaultSelection() }
        .onChange(of: appState.selectedSection) { _, section in
            if section == .locationsGardens {
                ensureDefaultSelection()
            }
        }
        .onChange(of: profile.revision) { _, _ in
            ensureDefaultSelection()
        }
        .onAppear { consumeWantsNewGarden() }
        .onChange(of: appState.wantsNewGarden) { _, wants in
            guard wants else { return }
            consumeWantsNewGarden()
        }
        .sheet(item: $editorGarden) { garden in
            GardenEditorSheet(garden: garden)
                .onDisappear {
                    if profile.garden(id: garden.id) != nil {
                        appState.selectedGardenID = garden.id
                    }
                    ensureDefaultSelection()
                }
        }
    }

    private func gardenRow(_ garden: Garden) -> some View {
        let locationCount = referenceData.locations.filter { $0.gardenID == garden.id }.count
        return VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            HStack(spacing: FaloSpacing.xSmall) {
                Text(garden.name)
                    .font(FaloTypography.body)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                if garden.isDefault {
                    Text("Default")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
            }
            Text(locationCaption(locationCount))
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            let place = [garden.city, garden.country].filter { !$0.isEmpty }.joined(separator: ", ")
            if !place.isEmpty {
                Text(place)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
            }
        }
        .padding(.vertical, FaloSpacing.xSmall)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func locationCaption(_ count: Int) -> String {
        if count == 0 { return "Empty" }
        return count == 1 ? "1 Location" : "\(count) Locations"
    }

    private func ensureDefaultSelection() {
        let ids = Set(orderedGardens.map(\.id))
        if let selected = appState.selectedGardenID, ids.contains(selected) {
            return
        }
        let next = profile.defaultGarden?.id ?? orderedGardens.first?.id
        guard appState.selectedGardenID != next else { return }
        appState.selectedGardenID = next
    }

    private func consumeWantsNewGarden() {
        guard appState.wantsNewGarden else { return }
        editorGarden = profile.blankGardenDraft()
        appState.wantsNewGarden = false
    }
}
