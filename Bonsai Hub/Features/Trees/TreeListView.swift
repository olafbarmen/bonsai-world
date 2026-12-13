//
//  TreeListView.swift
//  Bonsai World
//
//  Compact collection data grid for medium/large tree libraries.
//  Full-width rows — columns expand to fill available space.
//  Visibility/order driven by TreeListColumnConfiguration (Settings later).
//  Selection drives Tree Detail in the lower workspace pane.
//

import SwiftUI

/// Which tree population a list presents.
enum TreeListScope: Hashable, Sendable {
    case garden
    case yamadoriNursery
    case yamadoriTransferred

    var navigationTitle: String {
        switch self {
        case .garden: "Trees"
        case .yamadoriNursery: "Yamadori Trees"
        case .yamadoriTransferred: "Transferred Trees"
        }
    }

    var inCareSectionTitle: String {
        switch self {
        case .garden: "My Trees"
        case .yamadoriNursery: "Yamadori Trees"
        case .yamadoriTransferred: "Transferred Trees"
        }
    }

    var formerSectionTitle: String? {
        switch self {
        case .garden: "Former Trees"
        case .yamadoriNursery: "Former Yamadori Trees"
        case .yamadoriTransferred: nil
        }
    }

    var formerSectionSubtitle: String? {
        switch self {
        case .garden: "Sold, gifted, died, or lost — history kept"
        case .yamadoriNursery: "Disposed before moving to My Trees"
        case .yamadoriTransferred: nil
        }
    }

    var emptyInCareMessage: String {
        switch self {
        case .garden: "No trees in My Trees."
        case .yamadoriNursery: "No Yamadori Trees yet. Mark a Find as Collected to add one."
        case .yamadoriTransferred: "No transferred Yamadori trees yet."
        }
    }

    var emptyStateTitle: String {
        switch self {
        case .garden: "No Trees"
        case .yamadoriNursery: "No Yamadori Trees"
        case .yamadoriTransferred: "No Transferred Trees"
        }
    }

    var emptyStateDescription: String {
        switch self {
        case .garden: "Use Add Tree in Context Tools to add your first tree."
        case .yamadoriNursery: "Collect a Find to register it as a Yamadori Tree."
        case .yamadoriTransferred: "Move a Yamadori Tree to My Trees to see it here."
        }
    }
}

private struct TreeListNavigationChrome: ViewModifier {
    var embedded: Bool
    var title: String

    func body(content: Content) -> some View {
        if embedded {
            content
        } else {
            content.bonsaiWorkspaceNavigationTitle(title)
        }
    }
}

struct TreeListView: View {
    var scope: TreeListScope = .garden
    var embedded: Bool = false

    @Environment(AppState.self) private var appState
    @Environment(TreeService.self) private var treeService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(TreeListColumnConfiguration.self) private var columnConfiguration
    @Environment(ImageService.self) private var imageService
    @Environment(PotService.self) private var potService
    @Environment(WorkService.self) private var workService
    @Environment(YamadoriService.self) private var yamadoriService

    /// Must be `@State` value (not a class) so header sort redraws the rows.
    @State private var sortOrder: [KeyPathComparator<TreeListRow>] = []
    /// Separate selections per Table — sharing one Binding across My Trees + Former Trees can hang SwiftUI.
    @State private var inCareSelection: Set<Tree.ID> = []
    @State private var formerSelection: Set<Tree.ID> = []
    /// True while syncing Table selection from AppState (ignore Table → AppState echoes).
    @State private var isApplyingExternalSelection = false
    /// After first appear sync — ignore the Table’s initial empty selection bind.
    @State private var hasCompletedInitialSelectionSync = false
    /// One list at a time — Former Trees no longer shares a split with My Trees.
    @State private var listPopulation: TreeListPopulation = .myTrees
    /// Filters the visible table (bonsai name, botanical name, nickname).
    @State private var searchText = ""
    /// Column + Genus AND filters (toolbar Filter menu).
    @State private var columnFilters = TreeListColumnFilters()

    private enum TreeListPopulation: Hashable {
        case myTrees
        case formerTrees
    }

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var hasActiveSearch: Bool {
        !trimmedSearch.isEmpty
    }

    private var hasActiveColumnFilters: Bool {
        columnFilters.isActive
    }

    private var hasActiveListRefinement: Bool {
        hasActiveSearch || hasActiveColumnFilters
    }

    private var listRefinementEmptyMessage: String {
        if hasActiveSearch, hasActiveColumnFilters {
            return "Nothing matches this search and filter."
        }
        if hasActiveSearch {
            return "Nothing matches “\(trimmedSearch)”."
        }
        return "Nothing matches this filter."
    }

    var body: some View {
        Group {
            if scopedInCareTrees.isEmpty, scopedFormerTrees.isEmpty {
                VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                    if showsOverviewFilterChip {
                        overviewFilterChipBar
                    }
                    emptyState
                }
            } else {
                listsScroll
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .faloWorkspaceCanvas()
        .modifier(TreeListNavigationChrome(embedded: embedded, title: scope.navigationTitle))
        .onChange(of: appState.treesOverviewFilter) { _, filter in
            if filter != .none {
                listPopulation = .myTrees
            }
        }
    }

    private var showsOverviewFilterChip: Bool {
        scope == .garden && appState.treesOverviewFilter != .none
    }

    private var canShowFormerPopulation: Bool {
        scope.formerSectionTitle != nil && appState.treesOverviewFilter == .none
    }

    private var overviewFilterChipBar: some View {
        FilterChipBar {
            FilterChip(
                title: appState.treesOverviewFilter.chipTitle ?? "Filter",
                isSelected: true,
                systemImage: appState.treesOverviewFilter.chipSystemImage
            ) {
                appState.clearTreesOverviewFilter()
            }
        }
        .padding(.horizontal, FaloSpacing.small)
    }

    /// Same rhythm as Species Library — lupp + plain field above the table, Filter beside Search.
    private var listSearchField: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            HStack(spacing: FaloSpacing.small) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
                    .accessibilityHidden(true)
                TextField("Search", text: $searchText)
                    .textFieldStyle(.plain)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityLabel("Search")
                if hasActiveSearch {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(BonsaiWorldColors.textTertiary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear search")
                }

                listFilterMenu
            }

            if hasActiveColumnFilters {
                columnFilterChipBar
            }
        }
        .padding(.horizontal, FaloSpacing.xLarge)
        .padding(.bottom, FaloSpacing.medium)
    }

    private var listFilterMenu: some View {
        Menu {
            columnFilterMenus
            Divider()
            Button("Clear Filters") {
                columnFilters.clear()
            }
            .disabled(!hasActiveColumnFilters)
        } label: {
            Label("Filter", systemImage: "line.3.horizontal.decrease.circle")
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .accessibilityLabel("Filter")
        .help("Filter by Genus and list columns")
    }

    @ViewBuilder
    private var columnFilterMenus: some View {
        filterIDMenu(
            title: "Genus",
            selection: $columnFilters.genusID,
            options: filterGenusOptions
        )
        filterStringMenu(
            title: "Botanical Name",
            selection: $columnFilters.botanicalName,
            options: filterBotanicalNameOptions
        )
        if scope == .yamadoriNursery || scope == .yamadoriTransferred {
            filterStringMenu(
                title: "Trip",
                selection: $columnFilters.tripName,
                options: filterTripNameOptions
            )
        }
        filterIntMenu(
            title: "Age",
            selection: $columnFilters.ageYears,
            options: filterAgeOptions,
            label: { "\($0)" }
        )
        filterIDMenu(
            title: "Style",
            selection: $columnFilters.styleID,
            options: filterStyleOptions
        )
        filterIDMenu(
            title: "Tree Stage",
            selection: $columnFilters.treeStageID,
            options: filterTreeStageOptions
        )
        filterIDMenu(
            title: "Location",
            selection: $columnFilters.locationID,
            options: filterLocationOptions
        )
        filterStringMenu(
            title: "Pot",
            selection: $columnFilters.potName,
            options: filterPotNameOptions
        )
        filterIntMenu(
            title: "Acquisition",
            selection: $columnFilters.acquisitionYear,
            options: filterAcquisitionYearOptions,
            label: { "\($0)" }
        )
        filterIntMenu(
            title: "Last Repot",
            selection: $columnFilters.lastRepotYear,
            options: filterLastRepotYearOptions,
            label: { "\($0)" }
        )
    }

    private var columnFilterChipBar: some View {
        FilterChipBar {
            if let genusID = columnFilters.genusID,
               let name = referenceData.genus(id: genusID)?.name {
                FilterChip(title: "Genus: \(name)", isSelected: true) {
                    columnFilters.genusID = nil
                }
            }
            if let botanicalName = columnFilters.botanicalName {
                FilterChip(title: "Botanical Name: \(botanicalName)", isSelected: true) {
                    columnFilters.botanicalName = nil
                }
            }
            if let tripName = columnFilters.tripName {
                FilterChip(title: "Trip: \(tripName)", isSelected: true) {
                    columnFilters.tripName = nil
                }
            }
            if let ageYears = columnFilters.ageYears {
                FilterChip(title: "Age: \(ageYears)", isSelected: true) {
                    columnFilters.ageYears = nil
                }
            }
            if let styleID = columnFilters.styleID,
               let name = referenceData.style(id: styleID)?.name {
                FilterChip(title: "Style: \(name)", isSelected: true) {
                    columnFilters.styleID = nil
                }
            }
            if let treeStageID = columnFilters.treeStageID,
               let name = referenceData.treeStage(id: treeStageID)?.name {
                FilterChip(title: "Tree Stage: \(name)", isSelected: true) {
                    columnFilters.treeStageID = nil
                }
            }
            if let locationID = columnFilters.locationID,
               let name = referenceData.location(id: locationID)?.name {
                FilterChip(title: "Location: \(name)", isSelected: true) {
                    columnFilters.locationID = nil
                }
            }
            if let potName = columnFilters.potName {
                FilterChip(title: "Pot: \(potName)", isSelected: true) {
                    columnFilters.potName = nil
                }
            }
            if let year = columnFilters.acquisitionYear {
                FilterChip(title: "Acquisition: \(year)", isSelected: true) {
                    columnFilters.acquisitionYear = nil
                }
            }
            if let year = columnFilters.lastRepotYear {
                FilterChip(title: "Last Repot: \(year)", isSelected: true) {
                    columnFilters.lastRepotYear = nil
                }
            }
        }
        .padding(.horizontal, -FaloSpacing.small)
    }

    private func filterIDMenu(
        title: String,
        selection: Binding<UUID?>,
        options: [(id: UUID, name: String)]
    ) -> some View {
        Menu(title) {
            Button {
                selection.wrappedValue = nil
            } label: {
                filterChoiceLabel("Any", isSelected: selection.wrappedValue == nil)
            }
            if !options.isEmpty {
                Divider()
                ForEach(options, id: \.id) { option in
                    Button {
                        selection.wrappedValue = option.id
                    } label: {
                        filterChoiceLabel(option.name, isSelected: selection.wrappedValue == option.id)
                    }
                }
            }
        }
    }

    private func filterStringMenu(
        title: String,
        selection: Binding<String?>,
        options: [String]
    ) -> some View {
        Menu(title) {
            Button {
                selection.wrappedValue = nil
            } label: {
                filterChoiceLabel("Any", isSelected: selection.wrappedValue == nil)
            }
            if !options.isEmpty {
                Divider()
                ForEach(options, id: \.self) { option in
                    Button {
                        selection.wrappedValue = option
                    } label: {
                        filterChoiceLabel(option, isSelected: selection.wrappedValue == option)
                    }
                }
            }
        }
    }

    private func filterIntMenu(
        title: String,
        selection: Binding<Int?>,
        options: [Int],
        label: @escaping (Int) -> String
    ) -> some View {
        Menu(title) {
            Button {
                selection.wrappedValue = nil
            } label: {
                filterChoiceLabel("Any", isSelected: selection.wrappedValue == nil)
            }
            if !options.isEmpty {
                Divider()
                ForEach(options, id: \.self) { option in
                    Button {
                        selection.wrappedValue = option
                    } label: {
                        filterChoiceLabel(label(option), isSelected: selection.wrappedValue == option)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func filterChoiceLabel(_ title: String, isSelected: Bool) -> some View {
        if isSelected {
            Label(title, systemImage: "checkmark")
        } else {
            Text(title)
        }
    }

    /// Trees in the active population before Search / column filters — option lists stay stable.
    private var filterSourceTrees: [Tree] {
        if canShowFormerPopulation, listPopulation == .formerTrees {
            return scopedFormerTrees
        }
        return scopedInCareTrees
    }

    private var filterGenusOptions: [(id: UUID, name: String)] {
        uniqueNamedOptions(ids: filterSourceTrees.compactMap(\.genusID)) { id in
            referenceData.genus(id: id)?.name
        }
    }

    private var filterBotanicalNameOptions: [String] {
        Array(
            Set(
                filterSourceTrees
                    .map { $0.botanicalName.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
            )
        )
        .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    private var filterTripNameOptions: [String] {
        Array(
            Set(
                filterSourceTrees
                    .map { listTripTitle(for: $0).trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty && $0 != FaloDisplayValue.empty }
            )
        )
        .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    private var filterAgeOptions: [Int] {
        Array(Set(filterSourceTrees.compactMap { $0.ageInWholeYears() })).sorted()
    }

    private var filterStyleOptions: [(id: UUID, name: String)] {
        uniqueNamedOptions(ids: filterSourceTrees.compactMap(\.styleID)) { id in
            referenceData.style(id: id)?.name
        }
    }

    private var filterTreeStageOptions: [(id: UUID, name: String)] {
        uniqueNamedOptions(ids: filterSourceTrees.compactMap(\.treeStageID)) { id in
            referenceData.treeStage(id: id)?.name
        }
    }

    private var filterLocationOptions: [(id: UUID, name: String)] {
        uniqueNamedOptions(ids: filterSourceTrees.map(\.locationID)) { id in
            referenceData.location(id: id)?.name
        }
    }

    private var filterPotNameOptions: [String] {
        Array(
            Set(
                filterSourceTrees.compactMap { tree -> String? in
                    let name = TreeListRow.resolvePotName(
                        tree: tree,
                        referenceData: referenceData,
                        potService: potService
                    )
                    let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    return (trimmed.isEmpty || trimmed == FaloDisplayValue.empty) ? nil : trimmed
                }
            )
        )
        .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    private var filterAcquisitionYearOptions: [Int] {
        Array(
            Set(
                filterSourceTrees.compactMap { tree -> Int? in
                    tree.acquisitionDate.map { Calendar.current.component(.year, from: $0) }
                }
            )
        )
        .sorted(by: >)
    }

    private var filterLastRepotYearOptions: [Int] {
        Array(
            Set(
                filterSourceTrees.compactMap { tree -> Int? in
                    TreeListRow.resolveLastRepotDate(tree: tree, workService: workService)
                        .map { Calendar.current.component(.year, from: $0) }
                }
            )
        )
        .sorted(by: >)
    }

    private func uniqueNamedOptions(
        ids: [UUID],
        name: (UUID) -> String?
    ) -> [(id: UUID, name: String)] {
        var seen = Set<UUID>()
        var options: [(id: UUID, name: String)] = []
        for id in ids where seen.insert(id).inserted {
            let trimmed = name(id)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !trimmed.isEmpty else { continue }
            options.append((id, trimmed))
        }
        return options.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Same chrome as Tree Detail Overview/Shaping (label + fixed-width segments).
    private var populationPicker: some View {
        WorkspaceSegmentPickerChrome(
            title: scope.navigationTitle,
            selection: $listPopulation,
            options: populationPickerOptions
        )
    }

    private var populationPickerOptions: [(label: String, value: TreeListPopulation)] {
        var options: [(label: String, value: TreeListPopulation)] = [
            (scope.inCareSectionTitle, .myTrees),
        ]
        if let formerTitle = scope.formerSectionTitle {
            options.append((formerTitle, .formerTrees))
        }
        return options
    }

    /// Each Table scrolls itself (no outer ScrollView + scrollDisabled — that hid the first row).
    /// Garden uses Settings column prefs. Yamadori scopes insert Trip after Botanical Name.
    private var visibleColumnsForTable: [TreeListColumnID] {
        var ids = columnConfiguration.visibleColumnIDs.filter { $0 != .trip }
        if scope == .yamadoriNursery || scope == .yamadoriTransferred {
            if let botanical = ids.firstIndex(of: .botanicalName) {
                ids.insert(.trip, at: botanical + 1)
            } else {
                ids.insert(.trip, at: 0)
            }
        }
        return ids
    }

    private var listsScroll: some View {
        let minWidth = Self.tableMinimumWidth(for: visibleColumnsForTable)
        let showingFormer = canShowFormerPopulation && listPopulation == .formerTrees

        return VStack(alignment: .leading, spacing: 0) {
            if showsOverviewFilterChip {
                overviewFilterChipBar
                    .padding(.top, FaloSpacing.small)
            }
            if canShowFormerPopulation {
                populationPicker
            } else {
                // Workspace title is omitted when the segment row carries "Trees".
                Text(scope.navigationTitle)
                    .font(.headline)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, FaloSpacing.xLarge)
                    .padding(.top, FaloSpacing.medium)
                    .padding(.bottom, FaloSpacing.medium)
                    .accessibilityAddTraits(.isHeader)
            }

            listSearchField

            if showingFormer {
                listBlock(
                    title: scope.formerSectionTitle ?? "Former Trees",
                    subtitle: scope.formerSectionSubtitle,
                    rows: sortedFormerRows,
                    selection: $formerSelection,
                    emptyMessage: hasActiveListRefinement
                        ? listRefinementEmptyMessage
                        : "No former trees yet."
                )
            } else {
                listBlock(
                    title: scope.inCareSectionTitle,
                    subtitle: nil,
                    rows: sortedInCareRows,
                    selection: $inCareSelection,
                    emptyMessage: hasActiveListRefinement
                        ? listRefinementEmptyMessage
                        : (appState.selectedSection == .shaping
                            ? "No trees with shaping yet. Open a tree under Trees → Shaping and add Vision or fill an area."
                            : scope.emptyInCareMessage)
                )
            }
        }
        // Pin header to the top of the VSplit list pane; only the table grows.
        .frame(minWidth: minWidth, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .faloScrollSurface()
        .onAppear {
            syncTableSelectionFromAppState()
            hasCompletedInitialSelectionSync = true
            treeService.pruneOrphanGalleryImages(
                isCatalogued: imageService.isCatalogued,
                catalogIsReady: imageService.isCatalogReadyForOrphanPrune
            )
        }
        .onChange(of: imageService.catalogRevision) { _, _ in
            treeService.pruneOrphanGalleryImages(
                isCatalogued: imageService.isCatalogued,
                catalogIsReady: imageService.isCatalogReadyForOrphanPrune
            )
        }
        .onChange(of: appState.selectedTreeID) { _, _ in
            syncTableSelectionFromAppState()
        }
        .onChange(of: listPopulation) { _, population in
            adoptListPopulation(population)
        }
        .onChange(of: inCareSelection) { _, newValue in
            handleTableSelectionChange(newValue, clearing: $formerSelection)
        }
        .onChange(of: formerSelection) { _, newValue in
            handleTableSelectionChange(newValue, clearing: $inCareSelection)
        }
    }

    @ViewBuilder
    private func listBlock(
        title: String,
        subtitle: String?,
        rows: [TreeListRow],
        selection: Binding<Set<Tree.ID>>,
        emptyMessage: String? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            if !canShowFormerPopulation {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(FaloTypography.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    if let subtitle {
                        Text(subtitle)
                            .font(FaloTypography.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding(.horizontal, FaloSpacing.medium)
                .padding(.top, FaloSpacing.small)
                .accessibilityAddTraits(.isHeader)
            } else if let subtitle, listPopulation == .formerTrees {
                Text(subtitle)
                    .font(FaloTypography.caption)
                    .foregroundStyle(.tertiary)
                    .padding(.horizontal, FaloSpacing.medium)
                    .padding(.top, FaloSpacing.xSmall)
            }

            if rows.isEmpty, let emptyMessage {
                Text(emptyMessage)
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, FaloSpacing.medium)
                    .padding(.bottom, FaloSpacing.small)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else if !rows.isEmpty {
                treesTable(rows, selection: selection)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private static func tableMinimumWidth(for columns: [TreeListColumnID]) -> CGFloat {
        columns.reduce(CGFloat(24)) { $0 + $1.minimumWidth }
    }

    private func treesTable(
        _ rows: [TreeListRow],
        selection: Binding<Set<Tree.ID>>
    ) -> some View {
        let visibleColumns = visibleColumnsForTable
        return Table(rows, selection: selection, sortOrder: $sortOrder) {
            // Indexed optionals (not ForEach) so column order follows configuration
            // without TableColumnBuilder / ForEach overload ambiguity.
            tableColumn(at: 0, visibleColumns: visibleColumns)
            tableColumn(at: 1, visibleColumns: visibleColumns)
            tableColumn(at: 2, visibleColumns: visibleColumns)
            tableColumn(at: 3, visibleColumns: visibleColumns)
            tableColumn(at: 4, visibleColumns: visibleColumns)
            tableColumn(at: 5, visibleColumns: visibleColumns)
            tableColumn(at: 6, visibleColumns: visibleColumns)
            tableColumn(at: 7, visibleColumns: visibleColumns)
            tableColumn(at: 8, visibleColumns: visibleColumns)
        }
        // CF1 — system selection + system zebra only (no custom row chrome).
        .tableStyle(.inset(alternatesRowBackgrounds: true))
        .environment(imageService)
        .contextMenu(forSelectionType: Tree.ID.self) { selection in
            if selection.count == 1, let id = selection.first,
               let tree = treeService.getTree(id: id) {
                treeContextMenu(for: tree)
            }
        } primaryAction: { selection in
            // Double-click opens Tree Workspace (Blueprint §5.2.2).
            openTreeWorkspace(for: selection)
        }
    }

    @ViewBuilder
    private func treeContextMenu(for tree: Tree) -> some View {
        Button("Open Tree Workspace") {
            openTreeWorkspace(for: [tree.id])
        }
        if tree.isInCare {
            Button("Edit Tree") {
                performTreeQuickAction(.editTree, treeID: tree.id)
            }
            Button("Duplicate Tree Info") {
                performTreeQuickAction(.duplicateTree, treeID: tree.id)
            }
        }
        if !tree.isInCare {
            Button("Edit Disposal") {
                performTreeQuickAction(.editTree, treeID: tree.id)
            }
            Button("Return to My Trees") {
                performTreeQuickAction(.returnToCare, treeID: tree.id)
            }
        }
        if treeService.isFavoriteTree(tree.id) {
            Button("Remove from Favorite Trees") {
                appState.selectedTreeID = tree.id
                treeService.setFavoriteTree(tree.id, isFavorite: false)
            }
        } else {
            Button("Add to Favorite Trees") {
                appState.selectedTreeID = tree.id
                treeService.setFavoriteTree(tree.id, isFavorite: true)
            }
        }
        if tree.isInCare {
            Divider()
            Button("Add Work") {
                performTreeQuickAction(.addActivity, treeID: tree.id)
            }
            Button("Add Measurement") {
                performTreeQuickAction(.addMeasurement, treeID: tree.id)
            }
            Button("Add Photo") {
                performTreeQuickAction(.addImage, treeID: tree.id)
            }
            Button("Add Journal") {
                performTreeQuickAction(.addJournal, treeID: tree.id)
            }
        }
        Divider()
        Button("View Tree History") {
            performTreeQuickAction(.viewTreeHistory, treeID: tree.id)
        }
        Button("Show on Map") {
            performTreeQuickAction(.showOnMap, treeID: tree.id)
        }
        Button("View Photos") {
            performTreeQuickAction(.viewImages, treeID: tree.id)
        }
        Divider()
        Button("Delete Tree", role: .destructive) {
            performTreeQuickAction(.deleteTree, treeID: tree.id)
        }
    }

    /// Selects the tree, then the same Quick Action path as the sidebar.
    private func performTreeQuickAction(_ command: TreeQuickActionCommand, treeID: UUID) {
        appState.selectedTreeID = treeID
        appState.requestTreeQuickAction(command)
    }

    /// Opens the Tree in this window. Back returns to the list.
    private func openTreeWorkspace(for treeIDs: Set<Tree.ID>) {
        guard treeIDs.count == 1, let treeID = treeIDs.first else { return }
        appState.openTreeInPlace(treeID: treeID)
    }

    /// One slot per possible column; empty when fewer columns are visible.
    @TableColumnBuilder<TreeListRow, KeyPathComparator<TreeListRow>>
    private func tableColumn(
        at index: Int,
        visibleColumns: [TreeListColumnID]
    ) -> some TableColumnContent<TreeListRow, KeyPathComparator<TreeListRow>> {
        if index < visibleColumns.count {
            sortableColumn(visibleColumns[index])
        }
    }

    private func handleTableSelectionChange(
        _ newValue: Set<Tree.ID>,
        clearing other: Binding<Set<Tree.ID>>
    ) {
        guard !isApplyingExternalSelection else { return }
        if let id = newValue.first {
            if !other.wrappedValue.isEmpty {
                isApplyingExternalSelection = true
                other.wrappedValue = []
                isApplyingExternalSelection = false
            }
            Task { @MainActor in
                if appState.selectedSection == .shaping {
                    appState.treeDetailSegment = .shaping
                }
                guard appState.selectedTreeID != id else { return }
                appState.selectedTreeID = id
            }
            return
        }
        // Cleared by user (not by selecting the other table).
        // Ignore the Table’s initial empty bind before the first AppState sync.
        guard hasCompletedInitialSelectionSync else { return }
        guard other.wrappedValue.isEmpty else { return }
        Task { @MainActor in
            guard appState.selectedTreeID != nil else { return }
            appState.selectedTreeID = nil
        }
    }

    /// The segment the grower tapped wins. A tree from the other list is closed
    /// so selection sync does not snap the segment back.
    private func adoptListPopulation(_ population: TreeListPopulation) {
        switch population {
        case .myTrees:
            if !formerSelection.isEmpty { formerSelection = [] }
            if let id = appState.selectedTreeID,
               scopedFormerTrees.contains(where: { $0.id == id }) {
                appState.selectedTreeID = nil
            }
        case .formerTrees:
            if !inCareSelection.isEmpty { inCareSelection = [] }
            if let id = appState.selectedTreeID,
               scopedInCareTrees.contains(where: { $0.id == id }) {
                appState.selectedTreeID = nil
            }
        }
    }

    private func syncTableSelectionFromAppState() {
        isApplyingExternalSelection = true
        defer { isApplyingExternalSelection = false }

        guard let id = appState.selectedTreeID else {
            if !inCareSelection.isEmpty { inCareSelection = [] }
            if !formerSelection.isEmpty { formerSelection = [] }
            return
        }

        if scopedInCareTrees.contains(where: { $0.id == id }) {
            if canShowFormerPopulation, listPopulation != .myTrees {
                listPopulation = .myTrees
            }
            let next = Set([id])
            if inCareSelection != next { inCareSelection = next }
            if !formerSelection.isEmpty { formerSelection = [] }
        } else if scopedFormerTrees.contains(where: { $0.id == id }) {
            if canShowFormerPopulation, listPopulation != .formerTrees {
                listPopulation = .formerTrees
            }
            let next = Set([id])
            if formerSelection != next { formerSelection = next }
            if !inCareSelection.isEmpty { inCareSelection = [] }
        } else {
            if !inCareSelection.isEmpty { inCareSelection = [] }
            if !formerSelection.isEmpty { formerSelection = [] }
        }
    }

    @TableColumnBuilder<TreeListRow, KeyPathComparator<TreeListRow>>
    private func sortableColumn(_ columnID: TreeListColumnID) -> some TableColumnContent<TreeListRow, KeyPathComparator<TreeListRow>> {
        switch columnID {
        case .botanicalName:
            TableColumn(columnID.title, value: \TreeListRow.botanicalName, comparator: .localizedStandard) { row in
                columnCell(columnID, row: row)
            }
            .width(min: columnID.minimumWidth, max: .infinity)
        case .trip:
            TableColumn(columnID.title, value: \TreeListRow.tripName, comparator: .localizedStandard) { row in
                columnCell(columnID, row: row)
            }
            .width(min: columnID.minimumWidth, max: .infinity)
        case .style:
            TableColumn(columnID.title, value: \TreeListRow.styleName, comparator: .localizedStandard) { row in
                columnCell(columnID, row: row)
            }
            .width(min: columnID.minimumWidth, max: .infinity)
        case .treeStatus:
            TableColumn(columnID.title, value: \TreeListRow.treeStageName, comparator: .localizedStandard) { row in
                columnCell(columnID, row: row)
            }
            .width(min: columnID.minimumWidth, max: .infinity)
        case .location:
            TableColumn(columnID.title, value: \TreeListRow.locationName, comparator: .localizedStandard) { row in
                columnCell(columnID, row: row)
            }
            .width(min: columnID.minimumWidth, max: .infinity)
        case .pot:
            TableColumn(columnID.title, value: \TreeListRow.potName, comparator: .localizedStandard) { row in
                columnCell(columnID, row: row)
            }
            .width(min: columnID.minimumWidth, max: .infinity)
        case .age:
            TableColumn(columnID.title, value: \TreeListRow.ageYears) { row in
                columnCell(columnID, row: row)
            }
            .width(min: columnID.minimumWidth, max: .infinity)
        case .acquisition:
            TableColumn(columnID.title, value: \TreeListRow.acquisitionYear) { row in
                columnCell(columnID, row: row)
            }
            .width(min: columnID.minimumWidth, max: .infinity)
        case .lastRepot:
            TableColumn(columnID.title, value: \TreeListRow.lastRepotLabel, comparator: .localizedStandard) { row in
                columnCell(columnID, row: row)
            }
            .width(min: columnID.minimumWidth, max: .infinity)
        }
    }

    @ViewBuilder
    private func columnCell(_ columnID: TreeListColumnID, row: TreeListRow) -> some View {
        if columnID == .pot {
            Text(row.potName)
                .font(FaloTypography.body)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .opacity(row.tree.isInCare ? 1 : 0.72)
        } else if columnID == .age {
            Text(row.ageLabel)
                .font(FaloTypography.body)
                .monospacedDigit()
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .opacity(row.tree.isInCare ? 1 : 0.72)
                .accessibilityLabel(row.ageLabel == FaloDisplayValue.empty
                    ? "Age, none recorded"
                    : "Age, \(row.ageLabel) years")
        } else if columnID == .lastRepot {
            Text(row.lastRepotLabel)
                .font(FaloTypography.body)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .opacity(row.tree.isInCare ? 1 : 0.72)
                .accessibilityLabel(row.lastRepotLabel == FaloDisplayValue.empty
                    ? "Last Repot, none recorded"
                    : "Last Repot, \(row.lastRepotLabel)")
        } else if columnID == .trip {
            Text(row.tripName)
                .font(FaloTypography.body)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .opacity(row.tree.isInCare ? 1 : 0.72)
        } else {
            TreeListColumnCell(
                columnID: columnID,
                tree: row.tree,
                referenceData: referenceData,
                imageService: imageService
            )
            .opacity(row.tree.isInCare ? 1 : 0.72)
        }
    }

    private func listTripTitle(for tree: Tree) -> String {
        guard let findID = tree.sourceYamadoriID,
              let find = yamadoriService.getFind(id: findID),
              let trip = yamadoriService.getYamadori(id: find.yamadoriID)
        else { return FaloDisplayValue.empty }
        let trimmed = trip.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        if !trip.locationDescription.isEmpty { return trip.locationDescription }
        return FaloDisplayValue.empty
    }

    private var inCareRows: [TreeListRow] {
        _ = workService.revision
        return scopedInCareTrees
            .filter(treeMatchesSearch)
            .map {
                TreeListRow(
                    tree: $0,
                    referenceData: referenceData,
                    potService: potService,
                    workService: workService,
                    tripName: listTripTitle(for: $0)
                )
            }
            .filter(rowMatchesColumnFilters)
    }

    private var formerRows: [TreeListRow] {
        _ = workService.revision
        return scopedFormerTrees
            .filter(treeMatchesSearch)
            .map {
                TreeListRow(
                    tree: $0,
                    referenceData: referenceData,
                    potService: potService,
                    workService: workService,
                    tripName: listTripTitle(for: $0)
                )
            }
            .filter(rowMatchesColumnFilters)
    }

    private func rowMatchesColumnFilters(_ row: TreeListRow) -> Bool {
        TreeListColumnFilterMatching.matches(
            tree: row.tree,
            tripName: row.tripName,
            potName: row.potName,
            lastRepotDate: row.lastRepotDate,
            filters: columnFilters
        )
    }

    private func treeMatchesSearch(_ tree: Tree) -> Bool {
        guard hasActiveSearch else { return true }
        let needle = trimmedSearch
        if tree.bonsaiName.localizedStandardContains(needle)
            || tree.botanicalName.localizedStandardContains(needle)
            || tree.nickname.localizedStandardContains(needle)
        {
            return true
        }
        let trip = listTripTitle(for: tree)
        return trip != FaloDisplayValue.empty && trip.localizedStandardContains(needle)
    }

    private var scopedInCareTrees: [Tree] {
        let base: [Tree]
        switch scope {
        case .garden:
            base = treeService.treesInCare.filter { !$0.yamadoriNursery }
        case .yamadoriNursery:
            base = treeService.treesInCare.filter(\.yamadoriNursery)
        case .yamadoriTransferred:
            base = treeService.treesInCare.filter {
                $0.sourceYamadoriID != nil && !$0.yamadoriNursery
            }
        }
        guard scope == .garden else { return base }
        let filtered: [Tree]
        switch appState.treesOverviewFilter {
        case .none:
            filtered = base
        case .developmentStage:
            let stageIDs = DashboardCollectionSummary.developmentStageIDs(in: referenceData.treeStages)
            filtered = base.filter { DashboardCollectionSummary.isDevelopmentTree($0, developmentStageIDs: stageIDs) }
        case .withoutPhoto:
            filtered = base.filter(DashboardCollectionSummary.lacksPhoto)
        case .withoutStatus:
            filtered = base.filter(DashboardCollectionSummary.lacksTreeStage)
        case .withoutSpecies:
            filtered = base.filter(DashboardCollectionSummary.lacksSpecies)
        }
        return shapingList(filtered)
    }

    /// Shaping's tree list is only trees with at least one filled Shaping field.
    private func shapingList(_ trees: [Tree]) -> [Tree] {
        guard scope == .garden, appState.selectedSection == .shaping else { return trees }
        return DashboardShapingTrees.matching(trees)
    }

    private var scopedFormerTrees: [Tree] {
        switch scope {
        case .garden:
            shapingList(treeService.treesFormer)
        case .yamadoriNursery:
            treeService.treesFormer.filter { $0.sourceYamadoriID != nil && $0.yamadoriNursery }
        case .yamadoriTransferred:
            []
        }
    }

    /// Table updates `sortOrder` on header click but does not reorder rows itself.
    private var sortedInCareRows: [TreeListRow] {
        if sortOrder.isEmpty {
            return inCareRows.sorted {
                $0.botanicalName.localizedStandardCompare($1.botanicalName) == .orderedAscending
            }
        }
        return inCareRows.sorted(using: sortOrder)
    }

    private var sortedFormerRows: [TreeListRow] {
        if sortOrder.isEmpty {
            return formerRows.sorted {
                $0.botanicalName.localizedStandardCompare($1.botanicalName) == .orderedAscending
            }
        }
        return formerRows.sorted(using: sortOrder)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label(overviewEmptyTitle, systemImage: "tree")
        } description: {
            Text(overviewEmptyDescription)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var overviewEmptyTitle: String {
        switch appState.treesOverviewFilter {
        case .none: scope.emptyStateTitle
        case .developmentStage: "No Development Trees"
        case .withoutPhoto: "No Trees Without a Photo"
        case .withoutStatus: "No Trees Without Status"
        case .withoutSpecies: "No Trees Without Species"
        }
    }

    private var overviewEmptyDescription: String {
        switch appState.treesOverviewFilter {
        case .none:
            appState.selectedSection == .shaping
                ? "No trees with shaping yet. Open a tree under Trees → Shaping and add Vision or fill an area."
                : scope.emptyStateDescription
        case .developmentStage:
            "No trees in care match the Development Tree Stage. Clear the filter to see all trees."
        case .withoutPhoto, .withoutStatus, .withoutSpecies:
            "No trees match this Library filter. Clear the filter to see all trees."
        }
    }
}

// MARK: - Sortable row

/// Display strings used for header sort. Acquisition / Age use `Int.max` when unset so blanks sort last.
private struct TreeListRow: Identifiable, Sendable {
    let tree: Tree
    let botanicalName: String
    let tripName: String
    let styleName: String
    let treeStageName: String
    let locationName: String
    let potName: String
    let ageYears: Int
    let ageLabel: String
    let acquisitionYear: Int
    let lastRepotDate: Date?
    let lastRepotLabel: String

    var id: Tree.ID { tree.id }

    @MainActor
    init(
        tree: Tree,
        referenceData: ReferenceDataService,
        potService: PotService,
        workService: WorkService,
        tripName: String = FaloDisplayValue.empty
    ) {
        self.tree = tree
        botanicalName = FaloDisplayValue.text(tree.botanicalName)
        self.tripName = tripName
        if let id = tree.styleID, let name = referenceData.style(id: id)?.name {
            styleName = name
        } else {
            styleName = FaloDisplayValue.empty
        }
        if let id = tree.treeStageID, let name = referenceData.treeStage(id: id)?.name {
            treeStageName = name
        } else {
            treeStageName = FaloDisplayValue.empty
        }
        locationName = FaloDisplayValue.text(referenceData.location(id: tree.locationID)?.name)
        potName = Self.resolvePotName(tree: tree, referenceData: referenceData, potService: potService)
        if let age = tree.ageInWholeYears() {
            ageYears = age
            ageLabel = String(age)
        } else {
            ageYears = Int.max
            ageLabel = FaloDisplayValue.empty
        }
        if let date = tree.acquisitionDate {
            acquisitionYear = Calendar.current.component(.year, from: date)
        } else {
            acquisitionYear = Int.max
        }
        // Last known on the tree is enough for this column — Plan next is only for the Task.
        let resolvedLastRepot = Self.resolveLastRepotDate(tree: tree, workService: workService)
        lastRepotDate = resolvedLastRepot
        if let date = resolvedLastRepot {
            lastRepotLabel = date.formatted(date: .abbreviated, time: .omitted)
        } else {
            lastRepotLabel = FaloDisplayValue.empty
        }
    }

    @MainActor
    static func resolveLastRepotDate(tree: Tree, workService: WorkService) -> Date? {
        let fromTree = tree.lastRepottedDate
        let fromWork = workService.lastCompletedRepottingDate(for: tree.id)
        switch (fromTree, fromWork) {
        case let (treeDate?, workDate?):
            return max(treeDate, workDate)
        case let (treeDate?, nil):
            return treeDate
        case let (nil, workDate?):
            return workDate
        case (nil, nil):
            return nil
        }
    }

    @MainActor
    static func resolvePotName(
        tree: Tree,
        referenceData: ReferenceDataService,
        potService: PotService
    ) -> String {
        TreeCurrentPotDisplay.resolve(
            tree: tree,
            potService: potService,
            referenceData: referenceData
        ).title ?? FaloDisplayValue.empty
    }
}

// MARK: - Column cell

private struct TreeListColumnCell: View {
    let columnID: TreeListColumnID
    let tree: Tree
    let referenceData: ReferenceDataService
    let imageService: ImageService

    var body: some View {
        switch columnID {
        case .botanicalName:
            TreeIdentityCell(tree: tree, imageService: imageService)
        case .style:
            plainText(styleName)
        case .treeStatus:
            plainText(treeStageName)
        case .location:
            plainText(locationName)
        case .acquisition:
            Text(acquisitionYear)
                .font(FaloTypography.body)
                .monospacedDigit()
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
        case .age, .pot, .lastRepot, .trip:
            // Rendered by ``TreeListView/columnCell`` using ``TreeListRow`` values.
            EmptyView()
        }
    }

    private func plainText(_ value: String) -> some View {
        Text(value)
            .font(FaloTypography.body)
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var styleName: String {
        guard let id = tree.styleID, let style = referenceData.style(id: id) else {
            return FaloDisplayValue.empty
        }
        return style.name
    }

    private var treeStageName: String {
        guard let id = tree.treeStageID,
              let stage = referenceData.treeStage(id: id)
        else {
            return FaloDisplayValue.empty
        }
        return stage.name
    }

    private var locationName: String {
        FaloDisplayValue.text(referenceData.location(id: tree.locationID)?.name)
    }

    private var acquisitionYear: String {
        guard let date = tree.acquisitionDate else {
            return FaloDisplayValue.empty
        }
        let year = Calendar.current.component(.year, from: date)
        return String(year)
    }
}

// MARK: - Identity cell (thumbnail + two compact lines)

private struct TreeIdentityCell: View {
    let tree: Tree
    let imageService: ImageService

    var body: some View {
        HStack(alignment: .center, spacing: FaloSpacing.small) {
            TreeListThumbnail(imageID: imageService.listImageID(for: tree), imageService: imageService)

            VStack(alignment: .leading, spacing: 1) {
                Text(botanicalLine)
                    .font(FaloTypography.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(bonsaiNameLine)
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
    }

    private var botanicalLine: String {
        FaloDisplayValue.text(tree.botanicalName)
    }

    private var bonsaiNameLine: String {
        let name = tree.bonsaiName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? FaloDisplayValue.empty : name
    }

    private var accessibilityLabel: String {
        let photo = imageService.listImageID(for: tree) == nil ? "No photo" : "Has photo"
        return "\(botanicalLine), \(bonsaiNameLine), \(photo)"
    }
}

#Preview("With trees") {
    let preview = PreviewData()
    let treeService = TreeService.preview(previewData: preview)
    return TreeListView()
        .environment(AppState())
        .environment(treeService)
        .environment(ReferenceDataService(previewData: ReferencePreviewData()))
        .environment(TreeListColumnConfiguration(visibleColumnIDs: TreeListColumnID.defaultOrder))
        .environment(ImageService(storage: .shared, previewData: ImagePreviewData()))
        .frame(width: 960, height: 280)
}

#Preview("Empty") {
    let preview = PreviewData()
    preview.trees = []
    let treeService = TreeService.preview(previewData: preview)
    return TreeListView()
        .environment(AppState())
        .environment(treeService)
        .environment(ReferenceDataService(previewData: ReferencePreviewData()))
        .environment(TreeListColumnConfiguration(visibleColumnIDs: TreeListColumnID.defaultOrder))
        .environment(ImageService(storage: .shared, previewData: ImagePreviewData()))
}
