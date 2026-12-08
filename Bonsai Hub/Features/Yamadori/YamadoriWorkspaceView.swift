//
//  YamadoriWorkspaceView.swift
//  Bonsai World
//
//  Nursery → Yamadori — same shell as My Trees:
//  tabs across the top, compact list on the left, detail filling the right.
//

import SwiftUI

enum YamadoriWorkspaceTab: String, CaseIterable, Identifiable, Hashable, Sendable {
    case yamadories
    case uncollectedFindings
    case yamadoriTrees
    case transferredTrees

    var id: Self { self }

    var title: String {
        switch self {
        case .yamadories: "Yamadories"
        case .uncollectedFindings: "Uncollected Findings"
        case .yamadoriTrees: "Yamadori Trees"
        case .transferredTrees: "Transferred Trees"
        }
    }

    var showsTreeDetail: Bool {
        switch self {
        case .yamadoriTrees, .transferredTrees: true
        default: false
        }
    }
}

struct YamadoriTransferSheetRequest: Identifiable, Hashable {
    var id: UUID
    var nurseryTreeID: UUID?
    /// The nursery tree's Find is gone. Move that tree only; do not take another tree's Find.
    var movesTreeWithoutFind: Bool = false
}

struct YamadoriWorkspaceView: View {
    @Environment(AppState.self) private var appState
    @Environment(YamadoriService.self) private var yamadoriService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(TreeService.self) private var treeService

    @State private var transferSheet: YamadoriTransferSheetRequest?
    @State private var transferErrorMessage: String?
    @State private var searchText = ""
    @State private var sort: YamadoriListSort = .name
    @State private var collectRequest: YamadoriCollectRequest?

    private enum YamadoriListSort: String, CaseIterable, Identifiable {
        case name
        case date

        var id: String { rawValue }
    }

    var body: some View {
        @Bindable var appState = appState

        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            header
            filterRow

            HSplitView {
                listPane
                    .frame(minWidth: 360, idealWidth: 480)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                detailPane
                    .frame(minWidth: 520, maxWidth: .infinity, maxHeight: .infinity)
                    .faloWorkspaceCanvas()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.top, FaloSpacing.medium)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .faloWorkspaceCanvas()
        .onAppear { adoptSelection(for: appState.selectedYamadoriWorkspaceTab) }
        .onChange(of: appState.selectedYamadoriWorkspaceTab) { _, newTab in
            clearSelection(for: newTab)
            adoptSelection(for: newTab)
        }
        .onChange(of: searchText) { _, _ in
            adoptSelection(for: appState.selectedYamadoriWorkspaceTab)
        }
        .onAppear { consumeTransferQuickAction() }
        .onChange(of: appState.pendingYamadoriQuickAction) { _, _ in
            consumeTransferQuickAction()
        }
        .sheet(item: $transferSheet) { request in
            YamadoriTransferSheet(
                findID: request.id,
                nurseryTreeID: request.nurseryTreeID,
                movesTreeWithoutFind: request.movesTreeWithoutFind
            ) { tree in
                appState.selectedTreeID = tree.id
                appState.selectedYamadoriWorkspaceTab = .transferredTrees
                appState.selectedYamadoriFindID = nil
            }
            .environment(appState)
            .environment(yamadoriService)
            .environment(treeService)
            .environment(referenceData)
        }
        .sheet(item: $collectRequest) { request in
            YamadoriCollectSheet(findIDs: request.findIDs) { tree in
                appState.selectedTreeID = tree.id
                appState.selectedSection = .nurseryYamadori
                appState.selectedYamadoriWorkspaceTab = .yamadoriTrees
            }
            .environment(yamadoriService)
            .environment(referenceData)
        }
        .alert("Could Not Move", isPresented: Binding(
            get: { transferErrorMessage != nil },
            set: { if !$0 { transferErrorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(transferErrorMessage ?? "")
        }
    }

    /// Same sets each list pane shows (active / in-care rows).
    private func tabCount(for tab: YamadoriWorkspaceTab) -> Int {
        switch tab {
        case .yamadories:
            yamadoriService.getAllYamadori().count
        case .uncollectedFindings:
            yamadoriService.getAllFinds().filter(\.status.isUncollected).count
        case .yamadoriTrees:
            treeService.treesInCare.filter(\.yamadoriNursery).count
        case .transferredTrees:
            treeService.treesInCare.filter {
                $0.sourceYamadoriID != nil && !$0.yamadoriNursery
            }.count
        }
    }

    /// Context Tools → Move to My Trees must work on Yamadori Trees (Tree detail),
    /// where ``YamadoriFindDetailView`` is not mounted.
    private func consumeTransferQuickAction() {
        guard let request = appState.pendingYamadoriQuickAction,
              request.command == .transferToTree else { return }

        // Find detail owns the sheet when a Find page is showing.
        if !appState.selectedYamadoriWorkspaceTab.showsTreeDetail,
           appState.selectedYamadoriFindID != nil {
            return
        }

        let selectedTree = appState.selectedYamadoriWorkspaceTab.showsTreeDetail
            ? appState.selectedTreeID.flatMap { treeService.getTree(id: $0) }
            : nil
        if let selectedTree, selectedTree.yamadoriNursery,
           yamadoriService.findAvailableForMove(of: selectedTree) == nil {
            transferSheet = YamadoriTransferSheetRequest(
                id: selectedTree.id,
                nurseryTreeID: selectedTree.id,
                movesTreeWithoutFind: true
            )
            appState.clearPendingYamadoriQuickAction()
            return
        }

        let findID = selectedTree.flatMap { yamadoriService.findAvailableForMove(of: $0)?.id }
            ?? appState.selectedYamadoriFindID

        guard let findID else {
            transferErrorMessage = "Could not find the Yamadori Find linked to this tree."
            appState.clearPendingYamadoriQuickAction()
            return
        }
        let nurseryTreeID: UUID? = if let selectedTree, selectedTree.yamadoriNursery {
            selectedTree.id
        } else {
            yamadoriService.nurseryTreeID(forFindID: findID)
        }
        let find: YamadoriFind
        do {
            find = try yamadoriService.healOrphanTreeLink(
                id: findID,
                preferredNurseryTreeID: nurseryTreeID
            )
        } catch {
            transferErrorMessage = error.localizedDescription
            appState.clearPendingYamadoriQuickAction()
            return
        }
        guard find.status.canTransferToTree else {
            transferErrorMessage = find.status == .transferred
                ? YamadoriServiceError.alreadyTransferred.localizedDescription
                : YamadoriServiceError.notEstablishedForTransfer.localizedDescription
            appState.clearPendingYamadoriQuickAction()
            return
        }

        transferSheet = YamadoriTransferSheetRequest(id: find.id, nurseryTreeID: nurseryTreeID)
        appState.clearPendingYamadoriQuickAction()
    }

    private var header: some View {
        HStack(alignment: .center, spacing: FaloSpacing.medium) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .center, spacing: FaloSpacing.small) {
                    Text("Yamadori")
                        .font(FaloTypography.greeting)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    ContextualHelpButton(
                        title: "Yamadori",
                        message: "Trips and finds. Open a trip for its finds, or a find for the tree material. Context Tools starts New Yamadori and Collect."
                    )
                }
                Text(countLine)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            Spacer(minLength: FaloSpacing.medium)
            Menu {
                ForEach(availableSorts) { option in
                    Button {
                        sort = option
                    } label: {
                        if option == sort {
                            Label(sortTitle(option), systemImage: "checkmark")
                        } else {
                            Text(sortTitle(option))
                        }
                    }
                }
            } label: {
                Label("Sort: \(sortTitle(sort))", systemImage: "arrow.up.arrow.down")
                    .font(FaloTypography.caption.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            Button {
                appState.presentNewYamadori()
            } label: {
                HStack(spacing: FaloSpacing.xSmall) {
                    Text("Add Yamadori")
                    Image(systemName: "plus")
                }
                .font(FaloTypography.caption.weight(.semibold))
                .foregroundStyle(Color.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(BonsaiWorldColors.accent, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Add Yamadori")
        }
        .padding(.horizontal, FaloSpacing.large)
    }

    private var filterRow: some View {
        HStack(spacing: FaloSpacing.small) {
            HStack(spacing: FaloSpacing.small) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
                TextField("Search yamadori...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(FaloTypography.body)
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(BonsaiWorldColors.textTertiary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(minWidth: 180, maxWidth: 320)
            .background(BonsaiWorldColors.raisedSurface, in: Capsule())
            .overlay { Capsule().strokeBorder(BonsaiWorldColors.border, lineWidth: 1) }

            ForEach(YamadoriWorkspaceTab.allCases) { tab in
                scopeChip(tab)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, FaloSpacing.large)
    }

    private func scopeChip(_ tab: YamadoriWorkspaceTab) -> some View {
        let selected = appState.selectedYamadoriWorkspaceTab == tab
        return Button {
            appState.selectedYamadoriWorkspaceTab = tab
        } label: {
            HStack(spacing: 6) {
                Image(systemName: chipSymbol(tab))
                Text(tab.title)
                Text("\(tabCount(for: tab))")
                    .foregroundStyle(selected ? BonsaiWorldColors.accent : BonsaiWorldColors.textSecondary)
            }
            .font(FaloTypography.caption.weight(.semibold))
            .foregroundStyle(selected ? BonsaiWorldColors.accent : BonsaiWorldColors.textPrimary)
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(selected ? BonsaiWorldColors.accentSubtle : BonsaiWorldColors.raisedSurface, in: Capsule())
            .overlay {
                Capsule().strokeBorder(BonsaiWorldColors.border, lineWidth: selected ? 0 : 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(tab.title) \(tabCount(for: tab))")
    }

    private func chipSymbol(_ tab: YamadoriWorkspaceTab) -> String {
        switch tab {
        case .yamadories: "mountain.2"
        case .uncollectedFindings: "leaf"
        case .yamadoriTrees: "tree"
        case .transferredTrees: "arrow.right"
        }
    }

    @ViewBuilder
    private var listPane: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                switch appState.selectedYamadoriWorkspaceTab {
                case .yamadories:
                    tripRows
                case .uncollectedFindings:
                    findRows
                case .yamadoriTrees:
                    treeRows(filteredTrees(yamadoriNurseryTrees))
                case .transferredTrees:
                    treeRows(filteredTrees(transferredTrees))
                }
            }
            .padding(.horizontal, FaloSpacing.small)
            .padding(.top, FaloSpacing.small)
            .padding(.bottom, FaloSpacing.medium)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous))
        .padding(.leading, FaloSpacing.medium)
        .padding(.trailing, FaloSpacing.medium)
        .padding(.bottom, FaloSpacing.medium)
    }

    @ViewBuilder
    private var tripRows: some View {
        let trips = filteredTrips
        if trips.isEmpty {
            emptyListLine("No Yamadories")
        } else {
            ForEach(trips) { trip in
                YamadoriCompactTripRow(
                    trip: trip,
                    findCount: yamadoriService.finds(forYamadoriID: trip.id).count,
                    isSelected: trip.id == appState.selectedYamadoriID && appState.selectedYamadoriFindID == nil
                ) {
                    appState.selectedYamadoriID = trip.id
                    appState.selectedYamadoriFindID = nil
                    appState.yamadoriDetailInteractionMode = .viewing
                } onOpen: {
                    appState.openYamadoriTripInPlace(tripID: trip.id)
                }
                .yamadoriListDivider(trip.id != trips.last?.id)
                .contextMenu {
                    Button("Open Trip Workspace") {
                        appState.openYamadoriTripInPlace(tripID: trip.id)
                    }
                    Divider()
                    Button("Delete Yamadori", role: .destructive) {
                        appState.selectedYamadoriID = trip.id
                        appState.requestYamadoriQuickAction(.deleteYamadori)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var findRows: some View {
        let active = filteredFinds(uncollectedFinds)
        let former = filteredFinds(formerFinds)
        if active.isEmpty, former.isEmpty {
            emptyListLine("No Uncollected Findings")
        } else {
            if active.isEmpty {
                emptyListLine("No uncollected findings.")
            } else {
                ForEach(active) { find in
                    findRow(find, showsDivider: find.id != active.last?.id)
                }
            }
            if !former.isEmpty {
                Text("Former Findings")
                    .font(FaloTypography.caption.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .padding(.top, FaloSpacing.small)
                    .padding(.horizontal, FaloSpacing.small)
                ForEach(former) { find in
                    findRow(find, showsDivider: find.id != former.last?.id)
                }
            }
        }
    }

    private func findRow(_ find: YamadoriFind, showsDivider: Bool) -> some View {
        YamadoriCompactFindRow(
            find: find,
            tripName: tripName(for: find),
            isSelected: find.id == appState.selectedYamadoriFindID
        ) {
            appState.selectedYamadoriFindID = find.id
            appState.selectedYamadoriID = find.yamadoriID
            appState.yamadoriDetailInteractionMode = .viewing
        } onOpen: {
            appState.openYamadoriFindInPlace(findID: find.id, tripID: find.yamadoriID)
        }
        .yamadoriListDivider(showsDivider)
        .contextMenu {
            if find.status.isUncollected {
                Button("Mark Collected…") {
                    collectRequest = YamadoriCollectRequest(findIDs: [find.id])
                }
                Divider()
            }
            Button("Open Find Workspace") {
                appState.openYamadoriFindInPlace(findID: find.id, tripID: find.yamadoriID)
            }
            Divider()
            Button("Delete Find", role: .destructive) {
                appState.selectedYamadoriFindID = find.id
                appState.selectedYamadoriID = find.yamadoriID
                appState.requestYamadoriQuickAction(.deleteYamadori)
            }
        }
    }

    private func treeRows(_ trees: [Tree]) -> some View {
        Group {
            if trees.isEmpty {
                emptyListLine("No trees")
            } else {
                ForEach(trees) { tree in
                    YamadoriCompactTreeRow(
                        tree: tree,
                        isSelected: tree.id == appState.selectedTreeID
                    ) {
                        appState.selectedTreeID = tree.id
                    } onOpen: {
                        appState.openTreeInPlace(treeID: tree.id)
                    }
                    .yamadoriListDivider(tree.id != trees.last?.id)
                }
            }
        }
    }

    private func emptyListLine(_ title: String) -> some View {
        Text(title)
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(FaloSpacing.medium)
    }

    @ViewBuilder
    private var detailPane: some View {
        switch appState.selectedYamadoriWorkspaceTab {
        case .yamadories:
            if appState.selectedYamadoriFindID != nil {
                YamadoriFindDetailView(embeddedBesideList: true)
            } else if appState.selectedYamadoriID != nil {
                YamadoriDetailView(embeddedBesideList: true)
            } else {
                emptyDetail(
                    title: "Select a Trip",
                    systemImage: "mountain.2",
                    description: "Choose a Yamadori trip in the list."
                )
            }
        case .uncollectedFindings:
            if appState.selectedYamadoriFindID != nil {
                YamadoriFindDetailView(embeddedBesideList: true)
            } else {
                emptyDetail(
                    title: "Select a Finding",
                    systemImage: "leaf",
                    description: "Choose a finding in the list."
                )
            }
        case .yamadoriTrees, .transferredTrees:
            if let treeID = appState.selectedTreeID {
                TreeDetailView(
                    mode: .edit(treeID),
                    showsNavigationTitle: false,
                    syncsDetailSegmentToSidebar: false
                )
                .id(treeID)
            } else {
                emptyDetail(
                    title: "Select a Tree",
                    systemImage: "tree",
                    description: "Choose a tree in the list."
                )
            }
        }
    }

    private func emptyDetail(title: String, systemImage: String, description: String) -> some View {
        ContentUnavailableView(
            title,
            systemImage: systemImage,
            description: Text(description)
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var countLine: String {
        switch appState.selectedYamadoriWorkspaceTab {
        case .yamadories:
            let count = filteredTrips.count
            return "\(count) \(count == 1 ? "trip" : "trips")"
        case .uncollectedFindings:
            let count = filteredFinds(uncollectedFinds).count
            return "\(count) \(count == 1 ? "finding" : "findings")"
        case .yamadoriTrees, .transferredTrees:
            let count = filteredTrees(appState.selectedYamadoriWorkspaceTab == .yamadoriTrees ? yamadoriNurseryTrees : transferredTrees).count
            return "\(count) \(count == 1 ? "tree" : "trees")"
        }
    }

    private var availableSorts: [YamadoriListSort] {
        switch appState.selectedYamadoriWorkspaceTab {
        case .yamadories: [.name, .date]
        case .uncollectedFindings, .yamadoriTrees, .transferredTrees: [.name]
        }
    }

    private func sortTitle(_ option: YamadoriListSort) -> String {
        switch (appState.selectedYamadoriWorkspaceTab, option) {
        case (.yamadories, .name): "Name"
        case (.yamadories, .date): "Trip Date"
        case (.uncollectedFindings, _): "Code"
        case (_, .name): "Bonsai Name"
        case (_, .date): "Trip Date"
        }
    }

    private var searchNeedle: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func matches(_ text: String) -> Bool {
        searchNeedle.isEmpty || text.localizedStandardContains(searchNeedle)
    }

    private var filteredTrips: [Yamadori] {
        yamadoriService.getAllYamadori()
            .filter { trip in
                matches(trip.displayName) || matches(trip.locationDescription)
            }
            .sorted { lhs, rhs in
                if sort == .date {
                    let left = lhs.tripDate ?? .distantPast
                    let right = rhs.tripDate ?? .distantPast
                    if left != right { return left > right }
                }
                return lhs.displayName.localizedStandardCompare(rhs.displayName) == .orderedAscending
            }
    }

    private var uncollectedFinds: [YamadoriFind] {
        yamadoriService.getAllFinds().filter(\.status.isUncollected)
    }

    private var formerFinds: [YamadoriFind] {
        yamadoriService.getAllFinds().filter { $0.status == .abandoned || $0.status == .archived }
    }

    private func filteredFinds(_ finds: [YamadoriFind]) -> [YamadoriFind] {
        finds
            .filter { find in
                matches(find.displayName) || matches(find.yamadoriCode) || matches(tripName(for: find))
            }
            .sorted { $0.yamadoriCode.localizedStandardCompare($1.yamadoriCode) == .orderedAscending }
    }

    private func filteredTrees(_ trees: [Tree]) -> [Tree] {
        trees
            .filter { tree in
                matches(tree.bonsaiName)
                    || matches(tree.botanicalName)
                    || matches(tree.nickname)
                    || matches(referenceData.location(id: tree.locationID)?.name ?? "")
            }
            .sorted { lhs, rhs in
                let left = sort == .name ? lhs.bonsaiName : lhs.botanicalName
                let right = sort == .name ? rhs.bonsaiName : rhs.botanicalName
                return left.localizedStandardCompare(right) == .orderedAscending
            }
    }

    private func tripName(for find: YamadoriFind) -> String {
        yamadoriService.getYamadori(id: find.yamadoriID)?.displayName
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private var yamadoriNurseryTrees: [Tree] {
        treeService.treesInCare
            .filter(\.yamadoriNursery)
            .sorted { $0.bonsaiName.localizedStandardCompare($1.bonsaiName) == .orderedAscending }
    }

    private var transferredTrees: [Tree] {
        treeService.treesInCare
            .filter { $0.sourceYamadoriID != nil && !$0.yamadoriNursery }
            .sorted { $0.bonsaiName.localizedStandardCompare($1.bonsaiName) == .orderedAscending }
    }

    /// Shows the first record when a tab has nothing selected, so the right side is not empty.
    private func adoptSelection(for tab: YamadoriWorkspaceTab) {
        switch tab {
        case .yamadories:
            let trips = filteredTrips
            if appState.selectedYamadoriID == nil || !trips.contains(where: { $0.id == appState.selectedYamadoriID }) {
                appState.selectedYamadoriID = trips.first?.id
                appState.selectedYamadoriFindID = nil
            }
        case .uncollectedFindings:
            let finds = filteredFinds(uncollectedFinds)
            if let id = appState.selectedYamadoriFindID, finds.contains(where: { $0.id == id }) { return }
            if let find = finds.first {
                appState.selectedYamadoriFindID = find.id
                appState.selectedYamadoriID = find.yamadoriID
            }
        case .yamadoriTrees:
            adoptTreeSelection(in: filteredTrees(yamadoriNurseryTrees))
        case .transferredTrees:
            adoptTreeSelection(in: filteredTrees(transferredTrees))
        }
    }

    private func adoptTreeSelection(in trees: [Tree]) {
        if let id = appState.selectedTreeID, trees.contains(where: { $0.id == id }) { return }
        appState.selectedTreeID = trees.first?.id
    }

    private func clearSelection(for tab: YamadoriWorkspaceTab) {
        if tab.showsTreeDetail {
            appState.selectedYamadoriID = nil
            appState.selectedYamadoriFindID = nil
            appState.yamadoriDetailInteractionMode = .viewing
            appState.pendingYamadoriQuickAction = nil
        } else {
            appState.selectedTreeID = nil
            appState.treeDetailInteractionMode = .viewing
            appState.pendingTreeQuickAction = nil
            // Do not clear selectedYamadoriFindID here — opening a Find from a trip
            // sets the Yamadories tab and find ID in the same update; wiping find
            // would cancel navigation. Trip list selection clears find when needed.
        }
    }
}

/// When embedded in ``YamadoriWorkspaceView``, skip own navigation chrome.
struct YamadoriEmbeddedListChrome: ViewModifier {
    var embedded: Bool
    var title: String

    func body(content: Content) -> some View {
        if embedded {
            content
        } else {
            content
                .navigationTitle(title)
                .navigationSplitViewColumnWidth(min: 320, ideal: 420, max: 640)
        }
    }
}

/// Yamadori Trees and Transferred Trees — same compact row as My Trees.
private struct YamadoriCompactTreeList: View {
    @Environment(AppState.self) private var appState

    let trees: [Tree]

    var body: some View {
        ScrollView {
            LazyVStack(spacing: FaloSpacing.xSmall) {
                if trees.isEmpty {
                    Text("No trees")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(FaloSpacing.medium)
                } else {
                    ForEach(trees) { tree in
                        YamadoriCompactTreeRow(
                            tree: tree,
                            isSelected: tree.id == appState.selectedTreeID
                        ) {
                            appState.selectedTreeID = tree.id
                        } onOpen: {
                            appState.openTreeInPlace(treeID: tree.id)
                        }
                    }
                }
            }
            .padding(.horizontal, FaloSpacing.small)
            .padding(.vertical, FaloSpacing.small)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous))
        .padding(FaloSpacing.medium)
    }
}

private struct YamadoriCompactTreeRow: View {
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(ImageService.self) private var imageService

    let tree: Tree
    let isSelected: Bool
    let onSelect: () -> Void
    let onOpen: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: FaloSpacing.small) {
            TreeListThumbnail(
                imageID: tree.listImageID,
                imageService: imageService,
                width: 64,
                height: 80
            )
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                Text(botanical)
                    .font(.system(size: 13))
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .lineLimit(1)
                HStack(spacing: 4) {
                    if let location {
                        Image(systemName: "mappin")
                        Text(location).lineLimit(1)
                    }
                    if let stage {
                        if location != nil { Text("·") }
                        Image(systemName: "leaf")
                        Text(stage).lineLimit(1)
                    }
                }
                .font(.system(size: 12))
                .foregroundStyle(BonsaiWorldColors.textTertiary)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(BonsaiWorldColors.textTertiary)
        }
        .padding(FaloSpacing.small)
        .background(
            isSelected ? BonsaiWorldColors.accentSubtle : Color.clear,
            in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
        )
        .contentShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        .onTapGesture(count: 2, perform: onOpen)
        .onTapGesture(count: 1, perform: onSelect)
    }

    private var title: String {
        let name = tree.bonsaiName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty { return name }
        let botanical = tree.botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
        return botanical.isEmpty ? "Untitled Tree" : botanical
    }

    private var botanical: String {
        let name = tree.botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? FaloDisplayValue.empty : name
    }

    private var location: String? {
        let name = referenceData.location(id: tree.locationID)?.name
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? nil : name
    }

    private var stage: String? {
        guard let id = tree.treeStageID else { return nil }
        let name = referenceData.treeStage(id: id)?.name
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? nil : name
    }
}

private struct YamadoriCompactTripRow: View {
    @Environment(ImageService.self) private var imageService

    let trip: Yamadori
    let findCount: Int
    let isSelected: Bool
    let onSelect: () -> Void
    let onOpen: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: FaloSpacing.small) {
            TreeListThumbnail(
                imageID: trip.listImageID,
                imageService: imageService,
                width: 88,
                height: 64,
                placeholderSystemImage: "mountain.2"
            )
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                Text(dateAndFinds)
                    .font(.system(size: 13))
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .lineLimit(1)
                if let location {
                    Text(location)
                        .font(.system(size: 12))
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(BonsaiWorldColors.textTertiary)
        }
        .padding(FaloSpacing.small)
        .background(
            isSelected ? BonsaiWorldColors.accentSubtle : Color.clear,
            in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
        )
        .contentShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        .onTapGesture(count: 2, perform: onOpen)
        .onTapGesture(count: 1, perform: onSelect)
    }

    private var title: String {
        let name = trip.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "Untitled trip" : name
    }

    private var location: String? {
        let name = trip.locationDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : name
    }

    private var dateAndFinds: String {
        let date = trip.tripDate?.formatted(date: .abbreviated, time: .omitted) ?? FaloDisplayValue.empty
        let finds = findCount == 1 ? "1 Find" : "\(findCount) Finds"
        return "\(date) · \(finds)"
    }
}

private struct YamadoriCompactFindRow: View {
    @Environment(ImageService.self) private var imageService

    let find: YamadoriFind
    let tripName: String
    let isSelected: Bool
    let onSelect: () -> Void
    let onOpen: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: FaloSpacing.small) {
            TreeListThumbnail(imageID: find.listImageID, imageService: imageService)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                Text(code)
                    .font(.system(size: 13))
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .lineLimit(1)
                HStack(spacing: 4) {
                    if !tripName.isEmpty {
                        Text(tripName).lineLimit(1)
                        Text("·")
                    }
                    Text(find.status.title)
                        .lineLimit(1)
                }
                .font(.system(size: 12))
                .foregroundStyle(BonsaiWorldColors.textTertiary)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(BonsaiWorldColors.textTertiary)
        }
        .padding(FaloSpacing.small)
        .background(
            isSelected ? BonsaiWorldColors.accentSubtle : Color.clear,
            in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
        )
        .contentShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        .onTapGesture(count: 2, perform: onOpen)
        .onTapGesture(count: 1, perform: onSelect)
    }

    private var title: String {
        let name = find.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? code : name
    }

    private var code: String {
        let value = find.yamadoriCode.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? FaloDisplayValue.empty : value
    }
}

private extension View {
    func yamadoriListDivider(_ shown: Bool) -> some View {
        overlay(alignment: .bottom) {
            if shown {
                Rectangle()
                    .fill(BonsaiWorldColors.border.opacity(0.55))
                    .frame(height: 1)
                    .padding(.leading, FaloSpacing.small)
            }
        }
    }
}
