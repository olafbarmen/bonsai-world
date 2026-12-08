//
//  GrowingSection.swift
//  Bonsai World
//
//  Tree Detail — Growing card (situation + health in grower order).
//  Home / Winter Locations; Standing now follows Season for seasonal trees.
//  Trees never store coordinates — Location owns the map position.
//

import SwiftUI

struct GrowingSection: View {
    @Binding var styleID: UUID?
    /// Standing now — read-only in the editor; updated when Home / Winter / Season change.
    @Binding var locationID: UUID?
    @Binding var homeLocationID: UUID?
    @Binding var winterLocationID: UUID?
    @Binding var healthStatus: TreeHealthStatus
    @Binding var healthCause: String
    @Binding var lastRepottedDate: Date?
    @Binding var repottingIntervalYears: Int?
    @Binding var placementStrategy: TreePlacementStrategy
    @Binding var seasonPlacement: TreeSeasonPlacement
    @Binding var treeStageID: UUID?
    @Binding var sizeClassID: UUID?
    @Binding var lightConditionID: UUID?
    @Binding var soilMixID: UUID?

    let styles: [DetailPickerOption]
    /// Active Locations from Reference Data (alternative picker).
    let locations: [DetailPickerOption]
    let treeStages: [DetailPickerOption]
    let sizeClasses: [DetailPickerOption]
    let lightConditions: [DetailPickerOption]
    let soilMixes: [DetailPickerOption]
    /// Resolved Soil Mix for composition disclosure (includes inactive).
    let selectedSoilMix: SoilMix?
    /// Component display names keyed by Soil Component id.
    let soilComponentNames: [UUID: String]

    var isEditing: Bool

    @Environment(UserProfileStore.self) private var profile
    @Environment(ReferenceDataService.self) private var referenceData

    @State private var placementGardenID: UUID?
    @State private var isMapPickerPresented = false
    @State private var mapPickerTarget: PlacementMapTarget = .home
    @State private var isSoilMixExpanded = false

    private enum PlacementMapTarget {
        case home
        case winter
    }

    private var resolvedGardenID: UUID? {
        _ = profile.revision
        if let placementGardenID { return placementGardenID }
        if let homeLocationID, let gardenID = referenceData.location(id: homeLocationID)?.gardenID {
            return gardenID
        }
        if let locationID, let gardenID = referenceData.location(id: locationID)?.gardenID {
            return gardenID
        }
        return profile.defaultGarden?.id
    }

    private var locationsForSelectedGarden: [DetailPickerOption] {
        guard let gardenID = resolvedGardenID else { return locations }
        let ids = Set(
            referenceData.locations
                .filter { $0.gardenID == gardenID }
                .map(\.id)
        )
        let filtered = locations.filter { ids.contains($0.id) }
        return filtered.isEmpty ? locations : filtered
    }

    private var standingNowDisplayName: String {
        displayName(for: locationID)
    }

    private var homeDisplayName: String {
        displayName(for: homeLocationID)
    }

    private var winterDisplayName: String {
        displayName(for: winterLocationID)
    }

    private var gardenDisplayName: String {
        guard let id = resolvedGardenID else { return "" }
        return profile.garden(id: id)?.name ?? ""
    }

    var body: some View {
        DetailCard(title: "Growing") {
            if isEditing {
                DetailOptionPickerRow(
                    label: "Style",
                    selection: $styleID,
                    placeholder: "Select Style",
                    options: styles
                )
                placementStrategyPicker
                if placementStrategy.offersWinterPlace {
                    seasonPlacementPicker
                }
                homePlacementBlock
                if placementStrategy.offersWinterPlace {
                    winterPlacementBlock
                }
                standingNowRow
                healthPicker
                DetailEditableTextRow(label: "Cause", text: $healthCause)
                repottingPlanBlock
                DetailOptionPickerRow(
                    label: "Tree Stage",
                    selection: $treeStageID,
                    placeholder: "Select Tree Stage",
                    options: treeStages
                )
                DetailOptionPickerRow(
                    label: "Size Class",
                    selection: $sizeClassID,
                    placeholder: "Select Size Class",
                    options: sizeClasses
                )
                DetailOptionPickerRow(
                    label: "Light",
                    selection: $lightConditionID,
                    placeholder: "Select Light Condition",
                    options: lightConditions
                )
                soilMixBlock
            } else {
                DetailLabeledRow(
                    label: "Style",
                    value: DetailOptionPickerRow.displayName(for: styleID, in: styles)
                )
                DetailLabeledRow(label: "Garden", value: gardenDisplayName)
                DetailLabeledRow(
                    label: "Standing now",
                    value: standingNowDisplayName,
                    infoHelp: Self.standingNowInfoHelp
                )
                DetailLabeledRow(label: "Home", value: homeDisplayName)
                if placementStrategy.offersWinterPlace {
                    DetailLabeledRow(label: "Winter", value: winterDisplayName)
                }
                DetailLabeledRow(label: "Health", value: healthStatus.title)
                DetailLabeledRow(
                    label: "Cause",
                    value: healthCause.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? FaloDisplayValue.empty
                        : healthCause
                )
                DetailLabeledRow(label: "Last repotted", value: lastRepottedDisplay)
                DetailLabeledRow(label: "Repot every", value: repottingIntervalDisplay)
                DetailLabeledRow(label: "Placement strategy", value: placementStrategy.title)
                if placementStrategy.offersWinterPlace {
                    DetailLabeledRow(label: "Season", value: seasonPlacement.title)
                }
                DetailLabeledRow(
                    label: "Tree Stage",
                    value: DetailOptionPickerRow.displayName(for: treeStageID, in: treeStages)
                )
                DetailLabeledRow(
                    label: "Size Class",
                    value: DetailOptionPickerRow.displayName(for: sizeClassID, in: sizeClasses)
                )
                DetailLabeledRow(
                    label: "Light",
                    value: DetailOptionPickerRow.displayName(for: lightConditionID, in: lightConditions)
                )
                soilMixBlock
            }
        }
        .onAppear {
            Task { @MainActor in
                syncPlacementGardenFromSelection()
            }
        }
        .onChange(of: homeLocationID) { _, _ in
            Task { @MainActor in
                syncPlacementGardenFromSelection()
            }
        }
        .onChange(of: winterLocationID) { _, _ in
            Task { @MainActor in
                syncPlacementGardenFromSelection()
            }
        }
        .onChange(of: soilMixID) { _, _ in
            isSoilMixExpanded = false
        }
        .sheet(isPresented: $isMapPickerPresented) {
            if let gardenID = resolvedGardenID {
                TreeLocationMapPickerSheet(
                    gardenID: gardenID,
                    locationID: mapBinding(for: mapPickerTarget)
                )
            }
        }
    }

    private var lastRepottedDisplay: String {
        guard let lastRepottedDate else { return "—" }
        return lastRepottedDate.formatted(date: .abbreviated, time: .omitted)
    }

    private var repottingIntervalDisplay: String {
        guard let repottingIntervalYears else { return "—" }
        return repottingIntervalYears == 1 ? "1 year" : "\(repottingIntervalYears) years"
    }

    @ViewBuilder
    private var healthPicker: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text("Health")
                .font(FaloTypography.caption)
                .foregroundStyle(.secondary)

            Picker("Health", selection: $healthStatus) {
                ForEach(TreeHealthStatus.allCases) { status in
                    Text(status.title).tag(status)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var repottingPlanBlock: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text("Repotting")
                .font(FaloTypography.caption)
                .foregroundStyle(.secondary)
            Text("Set last repotted and how often. The app then plans the next Task in March–May.")
                .font(FaloTypography.caption)
                .foregroundStyle(.tertiary)

            Toggle(
                "Last repotted known",
                isOn: Binding(
                    get: { lastRepottedDate != nil },
                    set: { isOn in
                        if isOn {
                            lastRepottedDate = lastRepottedDate ?? .now
                        } else {
                            lastRepottedDate = nil
                        }
                    }
                )
            )
            if lastRepottedDate != nil {
                DatePicker(
                    "Last repotted",
                    selection: Binding(
                        get: { lastRepottedDate ?? .now },
                        set: { lastRepottedDate = $0 }
                    ),
                    displayedComponents: .date
                )
            }

            Toggle(
                "Plan next repot",
                isOn: Binding(
                    get: { repottingIntervalYears != nil },
                    set: { isOn in
                        if isOn {
                            repottingIntervalYears = repottingIntervalYears ?? 3
                        } else {
                            repottingIntervalYears = nil
                        }
                    }
                )
            )
            if let years = repottingIntervalYears {
                Stepper(value: Binding(
                    get: { years },
                    set: { repottingIntervalYears = $0 }
                ), in: 1...20) {
                    Text(years == 1 ? "Every 1 year" : "Every \(years) years")
                }
            }
        }
    }

    @ViewBuilder
    private var placementStrategyPicker: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text("Placement strategy")
                .font(FaloTypography.caption)
                .foregroundStyle(.secondary)

            Picker("Placement strategy", selection: $placementStrategy) {
                ForEach(TreePlacementStrategy.allCases) { strategy in
                    Text(strategy.title).tag(strategy)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .frame(maxWidth: .infinity, alignment: .leading)
            .help("Always indoors stays at Home. Always outdoors stays at Home when Winter is empty, and follows Season when Winter is set. Seasonal moves Standing now between Home and Winter.")
        }
    }

    @ViewBuilder
    private var seasonPlacementPicker: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text("Season")
                .font(FaloTypography.caption)
                .foregroundStyle(.secondary)

            Picker("Season", selection: $seasonPlacement) {
                ForEach(TreeSeasonPlacement.allCases) { season in
                    Text(season.title).tag(season)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .frame(maxWidth: .infinity, alignment: .leading)
            .help("Sets Standing now to Home (summer) or Winter. Set Winter first when moving to winter.")
        }
    }

    private static let standingNowInfoHelp =
        "Where the tree stands right now. Seasonal trees follow Season. Always outdoors follows Season when Winter is set, and stays at Home when Winter is empty. Always indoors stays at Home."

    @ViewBuilder
    private var standingNowRow: some View {
        HStack(alignment: .firstTextBaseline, spacing: FaloSpacing.medium) {
            HStack(alignment: .firstTextBaseline, spacing: FaloSpacing.xSmall) {
                Text("Standing now")
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
                DetailFieldInfoButton(help: Self.standingNowInfoHelp)
            }
            Spacer(minLength: 0)
            Text(
                standingNowDisplayName.isEmpty
                    ? FaloDisplayValue.empty
                    : standingNowDisplayName
            )
            .font(FaloTypography.body)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, FaloSpacing.xSmall)
    }

    @ViewBuilder
    private var homePlacementBlock: some View {
        placementLocationRow(
            title: "Home",
            help: "Usual / summer place. Always indoors stays here. Always outdoors stays here when Winter is empty.",
            selection: $homeLocationID,
            mapTarget: .home
        )
    }

    @ViewBuilder
    private var winterPlacementBlock: some View {
        placementLocationRow(
            title: "Winter",
            help: "Where this tree overwinters — greenhouse, balcony, wall, etc.",
            selection: $winterLocationID,
            mapTarget: .winter
        )
    }

    /// One list picker + Map on the same row. Garden follows the chosen Location.
    @ViewBuilder
    private func placementLocationRow(
        title: String,
        help: String,
        selection: Binding<UUID?>,
        mapTarget: PlacementMapTarget
    ) -> some View {
        HStack(alignment: .bottom, spacing: FaloSpacing.medium) {
            // Popover list — menu pickers inside Tree Detail ScrollView cannot scroll back up on Mac.
            DetailScrollableOptionPickerRow(
                label: title,
                selection: selection,
                placeholder: "Select Location",
                options: locationsForSelectedGarden
            )
            .help(help)

            Button("Select on Map") {
                syncPlacementGardenFromSelection()
                mapPickerTarget = mapTarget
                isMapPickerPresented = true
            }
            .disabled(resolvedGardenID == nil)
            .help("Choose \(title) on the Garden map.")
            .padding(.bottom, 2)
        }
        .padding(.vertical, FaloSpacing.xSmall)
    }

    @ViewBuilder
    private var soilMixBlock: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            if isEditing {
                DetailOptionPickerRow(
                    label: "Soil Mix",
                    selection: $soilMixID,
                    placeholder: "Select Soil Mix",
                    options: soilMixes
                )
            } else {
                DetailLabeledRow(
                    label: "Soil Mix",
                    value: selectedSoilMix?.name
                        ?? DetailOptionPickerRow.displayName(for: soilMixID, in: soilMixes)
                )
            }

            if let mix = selectedSoilMix, !mix.parts.isEmpty {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isSoilMixExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: FaloSpacing.xSmall) {
                        Image(systemName: isSoilMixExpanded ? "chevron.down" : "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(isSoilMixExpanded ? "Hide composition" : "Show composition")
                            .font(FaloTypography.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
                .padding(.leading, FaloSpacing.xSmall)

                if isSoilMixExpanded {
                    VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                        ForEach(mix.parts) { part in
                            Text(compositionLine(for: part))
                                .font(FaloTypography.body)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.leading, FaloSpacing.medium)
                    .padding(.bottom, FaloSpacing.xSmall)
                }
            }
        }
    }

    private func displayName(for id: UUID?) -> String {
        guard let id else { return "" }
        if let name = referenceData.location(id: id)?.name {
            return name
        }
        return DetailOptionPickerRow.displayName(for: id, in: locations)
    }

    private func mapBinding(for target: PlacementMapTarget) -> Binding<UUID?> {
        switch target {
        case .home: $homeLocationID
        case .winter: $winterLocationID
        }
    }

    /// Garden filter follows Home, then Winter, then Standing now, then default garden.
    private func syncPlacementGardenFromSelection() {
        if let homeLocationID, let gardenID = referenceData.location(id: homeLocationID)?.gardenID {
            placementGardenID = gardenID
        } else if let winterLocationID, let gardenID = referenceData.location(id: winterLocationID)?.gardenID {
            placementGardenID = gardenID
        } else if let locationID, let gardenID = referenceData.location(id: locationID)?.gardenID {
            placementGardenID = gardenID
        } else if placementGardenID == nil {
            placementGardenID = profile.defaultGarden?.id
        }
    }

    private func compositionLine(for part: SoilMixPart) -> String {
        let freeName = part.componentName.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = freeName.isEmpty
            ? (soilComponentNames[part.componentID] ?? "Unknown component")
            : freeName
        return "\(part.percentage)% \(name)"
    }
}
