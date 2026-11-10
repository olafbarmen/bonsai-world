//
//  CarePlacementView.swift
//  Bonsai World
//
//  Care → Placement — gap advice (AJ1) + missing Location list + Work/Task actions.
//

import SwiftUI

struct CarePlacementView: View {
    @Environment(AppState.self) private var appState
    @Environment(TreeService.self) private var treeService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(WorkService.self) private var workService
    @Environment(ImageService.self) private var imageService
    @Environment(GrowingIntelligenceService.self) private var growingIntelligence
    @Environment(WinterCareService.self) private var winterCare
    @Environment(SpringCareService.self) private var springCare
    @Environment(WeatherService.self) private var weatherService

    @State private var registerTreeID: UUID?
    @State private var isRegisterPresented = false
    @State private var isPickTreePresented = false
    @State private var isAddTaskPresented = false
    /// Selected Placement Gap rows (season moves only — same multi-select pattern as Tasks / Winter Care).
    @State private var selectedGapIDs: Set<String> = []
    @State private var statusMessage: String?

    private var treesMissingLocation: [Tree] {
        treeService.trees
            .filter(\.isInCare)
            .filter { referenceData.location(id: $0.locationID) == nil }
            .sorted {
                TreePresentation.title(for: $0).localizedCaseInsensitiveCompare(
                    TreePresentation.title(for: $1)
                ) == .orderedAscending
            }
    }

    private var inCareTrees: [Tree] {
        treeService.trees
            .filter(\.isInCare)
            .sorted {
                TreePresentation.title(for: $0).localizedCaseInsensitiveCompare(
                    TreePresentation.title(for: $1)
                ) == .orderedAscending
            }
    }

    private var placementAdvice: PlacementAdvice {
        growingIntelligence.placementAdvice(
            winterCareActive: winterCare.isWinterCareActive(snapshot: weatherService.snapshot),
            springCareActive: springCare.isSpringCareActive()
        )
    }

    private var placementWorkTypeID: UUID? {
        workService.preferredPlacementWorkTypeID()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.xxLarge + FaloSpacing.large) {
                CarePageIntro(pageKey: "placement", helpBody: CarePageHelp.placement)
                headerActions
                adviceCard

                CareTwoColumnLayout {
                    missingLocationCard
                } secondary: {
                    recentCard
                }
            }
            .padding(FaloSpacing.xLarge)
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .faloScrollSurface()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .faloWorkspaceCanvas()
        .sheet(isPresented: $isRegisterPresented) {
            if let treeID = registerTreeID {
                NavigationStack {
                    AddWorkSheet(
                        treeID: treeID,
                        initialWorkTypeID: placementWorkTypeID
                    )
                }
            }
        }
        .onChange(of: isRegisterPresented) { _, presented in
            if !presented { registerTreeID = nil }
        }
        .sheet(isPresented: $isPickTreePresented) {
            NavigationStack { treePicker }
        }
        .sheet(isPresented: $isAddTaskPresented) {
            NavigationStack {
                AddTaskSheet(preselectedWorkTypeID: placementWorkTypeID)
            }
        }
    }

    private var headerActions: some View {
        HStack(alignment: .top) {
            Text("Placement gaps from strategy, season, and Location. Select season gaps and set Season in bulk (same as Tasks), or Open a tree. Winter/Spring Care checklists handle move steps. Add Task / Register use Seasonal Work Types.")
                .font(FaloTypography.body)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: FaloSpacing.small) {
                Button("Add Task…") {
                    isAddTaskPresented = true
                }
                .disabled(placementWorkTypeID == nil)
                .help(
                    placementWorkTypeID == nil
                        ? "Add a Seasonal Work Type in Reference Data."
                        : "Create a Task or Schedule (same as Tasks → Add Task)"
                )

                Button("Register Placement Work…") {
                    isPickTreePresented = true
                }
                .disabled(inCareTrees.isEmpty || placementWorkTypeID == nil)
                .help(
                    placementWorkTypeID == nil
                        ? "Add a Seasonal Work Type in Reference Data."
                        : "Choose a tree, then register placement-related Work"
                )
            }
        }
    }

    private var seasonGapItems: [PlacementAdviceItem] {
        placementAdvice.items.filter {
            $0.kind == .shouldMoveToWinter || $0.kind == .shouldMoveToSummer
        }
    }

    private var seasonGapSelectableIDs: Set<String> {
        Set(seasonGapItems.map(\.id))
    }

    private var selectedSeasonGapCount: Int {
        selectedGapIDs.intersection(seasonGapSelectableIDs).count
    }

    private var selectedWinterTreeIDs: [UUID] {
        seasonGapItems
            .filter { $0.kind == .shouldMoveToWinter && selectedGapIDs.contains($0.id) }
            .map(\.treeID)
    }

    private var selectedSummerTreeIDs: [UUID] {
        seasonGapItems
            .filter { $0.kind == .shouldMoveToSummer && selectedGapIDs.contains($0.id) }
            .map(\.treeID)
    }

    private var adviceCard: some View {
        let advice = placementAdvice
        return DetailCard(title: "Placement Gaps") {
            if !advice.hasContent {
                Text("No placement gaps right now. Missing Location, and Seasonal trees on the wrong season during Winter or Spring Care, show here.")
                    .font(FaloCardTypography.fieldValue)
                    .foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                    if !seasonGapItems.isEmpty {
                        seasonBulkBar
                    }
                    if let statusMessage {
                        Text(statusMessage)
                            .font(FaloTypography.caption)
                            .foregroundStyle(.secondary)
                    }
                    VStack(spacing: 0) {
                        ForEach(Array(advice.items.enumerated()), id: \.element.id) { index, item in
                            adviceRow(item)
                            if index < advice.items.count - 1 {
                                Divider()
                            }
                        }
                    }
                }
                .onChange(of: advice.items.map(\.id)) { _, validIDs in
                    selectedGapIDs = selectedGapIDs.intersection(Set(validIDs))
                }
            }
        }
    }

    private var seasonBulkBar: some View {
        HStack(spacing: FaloSpacing.medium) {
            Button(
                selectedSeasonGapCount == seasonGapItems.count && !seasonGapItems.isEmpty
                    ? "Deselect All"
                    : "Select All"
            ) {
                if selectedSeasonGapCount == seasonGapItems.count {
                    selectedGapIDs = []
                } else {
                    selectedGapIDs = seasonGapSelectableIDs
                }
            }
            .buttonStyle(.borderless)

            Spacer(minLength: 0)

            Button("Set Season to Winter for selected\(selectedWinterTreeIDs.isEmpty ? "" : " (\(selectedWinterTreeIDs.count))")") {
                setSeasonForSelected(.winter)
            }
            .disabled(selectedWinterTreeIDs.isEmpty)
            .help("Sets Season to Winter for selected Summer gaps (same as on the tree). Standing now follows Winter Location.")

            Button("Set Season to Summer for selected\(selectedSummerTreeIDs.isEmpty ? "" : " (\(selectedSummerTreeIDs.count))")") {
                setSeasonForSelected(.summer)
            }
            .disabled(selectedSummerTreeIDs.isEmpty)
            .help("Sets Season to Summer for selected Winter gaps (same as on the tree). Standing now follows Home.")
        }
    }

    @ViewBuilder
    private func adviceRow(_ item: PlacementAdviceItem) -> some View {
        let isSeasonGap = item.kind == .shouldMoveToWinter || item.kind == .shouldMoveToSummer
        let isSelected = selectedGapIDs.contains(item.id)

        HStack(alignment: .top, spacing: FaloSpacing.medium) {
            if isSeasonGap {
                Button {
                    if isSelected {
                        selectedGapIDs.remove(item.id)
                    } else {
                        selectedGapIDs.insert(item.id)
                    }
                } label: {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(isSelected ? BonsaiWorldColors.sidebarAccent : .secondary)
                        .padding(.top, 2)
                }
                .buttonStyle(.plain)
                .help("Select for bulk Season change")
            } else {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(BonsaiWorldColors.statusAttention)
                    .padding(.top, 2)
            }

            if isSeasonGap {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(BonsaiWorldColors.statusAttention)
                    .padding(.top, 2)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(item.treeTitle)
                    .font(FaloCardTypography.fieldValue)
                    .lineLimit(1)
                Text(item.line)
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button("Open") {
                appState.showTreeFromMap(treeID: item.treeID)
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, FaloSpacing.xSmall)
    }

    private func setSeasonForSelected(_ season: TreeSeasonPlacement) {
        let ids = season == .winter ? selectedWinterTreeIDs : selectedSummerTreeIDs
        guard !ids.isEmpty else { return }
        let snapshot = weatherService.snapshot
        var changed = 0
        for treeID in ids {
            do {
                try winterCare.setSeasonPlacement(season, for: treeID, snapshot: snapshot)
                changed += 1
            } catch {
                statusMessage = error.localizedDescription
                return
            }
        }
        selectedGapIDs = []
        let seasonTitle = season.title
        statusMessage =
            "Set Season to \(seasonTitle) for \(changed) tree\(changed == 1 ? "" : "s")."
    }

    private var missingLocationCard: some View {
        DetailCard(title: "Missing Location") {
            if treesMissingLocation.isEmpty {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text("Every In Care tree has a Location.")
                        .font(FaloCardTypography.fieldValue)
                        .foregroundStyle(.secondary)
                    Text("Trees whose Location is missing or no longer in the catalog appear here.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(.tertiary)
                }
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(treesMissingLocation.enumerated()), id: \.element.id) { index, tree in
                        missingRow(tree)
                        if index < treesMissingLocation.count - 1 {
                            Divider()
                        }
                    }
                }
            }
        }
    }

    private var recentCard: some View {
        let records = recentPlacementWork()
        return DetailCard(title: "Recent Placement Work") {
            if records.isEmpty {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text("No placement-related Work yet.")
                        .font(FaloCardTypography.fieldValue)
                        .foregroundStyle(.secondary)
                    Text("Return Outdoors, Shade, Move, and Heat Work Types appear here.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(.tertiary)
                }
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(records.enumerated()), id: \.element.id) { index, record in
                        recentRow(record)
                        if index < records.count - 1 {
                            Divider()
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func missingRow(_ tree: Tree) -> some View {
        HStack(alignment: .center, spacing: FaloSpacing.medium) {
            TreeListThumbnail(imageID: tree.listImageID, imageService: imageService)

            VStack(alignment: .leading, spacing: 2) {
                Text(TreePresentation.title(for: tree))
                    .font(FaloCardTypography.fieldValue)
                    .lineLimit(1)
                Text("No Location assigned")
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button("Register") {
                presentRegister(for: tree.id)
            }
            .disabled(placementWorkTypeID == nil)

            Button("Open") {
                appState.showTreeFromMap(treeID: tree.id)
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, FaloSpacing.xSmall)
    }

    @ViewBuilder
    private func recentRow(_ record: WorkRecord) -> some View {
        let treeID = record.treeIDs.first
        let tree = treeID.flatMap { treeService.getTree(id: $0) }
        HStack(alignment: .center, spacing: FaloSpacing.medium) {
            TreeListThumbnail(imageID: tree?.listImageID, imageService: imageService)

            VStack(alignment: .leading, spacing: 2) {
                Text(tree.map { TreePresentation.title(for: $0) } ?? "Unknown Tree")
                    .font(FaloCardTypography.fieldValue)
                    .lineLimit(1)
                Text(workService.workType(id: record.workTypeID)?.name ?? "Placement")
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
                Text(record.performedAt.formatted(date: .abbreviated, time: .omitted))
                    .font(FaloTypography.caption)
                    .foregroundStyle(.tertiary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let treeID {
                Button("Open") {
                    appState.showTreeFromMap(treeID: treeID)
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(.vertical, FaloSpacing.xSmall)
    }

    private var treePicker: some View {
        List {
            ForEach(inCareTrees) { tree in
                Button {
                    isPickTreePresented = false
                    presentRegister(for: tree.id)
                } label: {
                    HStack(spacing: FaloSpacing.medium) {
                        TreeListThumbnail(imageID: tree.listImageID, imageService: imageService)
                        Text(TreePresentation.title(for: tree))
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .navigationTitle("Choose Tree")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { isPickTreePresented = false }
            }
        }
        .frame(minWidth: 360, minHeight: 420)
    }

    private func presentRegister(for treeID: UUID) {
        registerTreeID = treeID
        isRegisterPresented = true
    }

    private func recentPlacementWork(limit: Int = 25) -> [WorkRecord] {
        let matchingIDs = Set(
            workService.workTypes(in: .seasonal)
                .filter { nameSuggestsPlacement($0.name) }
                .map(\.id)
        )
        let now = Date.now
        return Array(
            workService.recentRecords(limit: 200)
                .filter { $0.performedAt <= now && matchingIDs.contains($0.workTypeID) }
                .prefix(limit)
        )
    }

    private func nameSuggestsPlacement(_ name: String) -> Bool {
        let lowered = name.lowercased()
        return lowered.contains("return")
            || lowered.contains("shade")
            || lowered.contains("move")
            || lowered.contains("heat")
            || lowered.contains("placement")
    }
}
