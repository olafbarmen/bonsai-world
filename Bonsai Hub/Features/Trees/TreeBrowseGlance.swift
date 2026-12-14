//
//  TreeBrowseGlance.swift
//  Bonsai World
//
//  My Trees — compact list beside a short glance of the selected tree.
//  Open tree fills the window with the existing tree. Back returns here.
//

import SwiftUI

struct TreeBrowseGlance: View {
    @Environment(AppState.self) private var appState
    @Environment(TreeService.self) private var treeService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(WorkService.self) private var workService

    @State private var searchText = ""
    @State private var scope: TreeBrowseScope = .all
    @State private var sort: TreeBrowseSort = .latestReport
    /// Instant list chrome — updated before the heavy detail pane.
    @State private var highlightedID: UUID?
    /// Detail tree — advanced one run-loop tick after highlight.
    @State private var detailTreeID: UUID?
    @State private var detailSelectTask: Task<Void, Never>?

    private enum TreeBrowseScope: String, CaseIterable, Identifiable {
        case all
        case yamadori
        case former

        var id: String { rawValue }

        var title: String {
            switch self {
            case .all: "All trees"
            case .yamadori: "Yamadori"
            case .former: "Former Trees"
            }
        }

        var systemImage: String {
            switch self {
            case .all: "leaf"
            case .yamadori: "mountain.2"
            case .former: "archivebox"
            }
        }
    }

    private enum TreeBrowseSort: String, CaseIterable, Identifiable {
        case latestReport
        case botanicalName
        case bonsaiName

        var id: String { rawValue }

        var title: String {
            switch self {
            case .latestReport: "Latest report"
            case .botanicalName: "Botanical Name"
            case .bonsaiName: "Bonsai Name"
            }
        }
    }

    var body: some View {
        let rows = displayedTrees
        let counts = scopeCounts
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            header(rowCount: rows.count)
            filterRow(counts: counts)
            HSplitView {
                treeList(rows: rows)
                    .frame(minWidth: 360, idealWidth: 480, maxWidth: 560)
                    .frame(maxHeight: .infinity)
                treePane
                    .frame(minWidth: 520, maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.top, FaloSpacing.medium)
        .onAppear {
            adoptSelection(visible: rows)
            syncHighlightFromAppState()
        }
        .onChange(of: scope) { _, newScope in
            if newScope == .former {
                appState.treeDetailSegment = .overview
            }
            adoptSelection(visible: displayedTrees)
        }
        .onChange(of: searchText) { _, _ in
            adoptSelection(visible: displayedTrees)
        }
        .onChange(of: appState.selectedTreeID) { _, newID in
            if highlightedID != newID {
                highlightedID = newID
            }
            if detailTreeID != newID, detailSelectTask == nil {
                detailTreeID = newID
            }
        }
        .onDisappear {
            detailSelectTask?.cancel()
            detailSelectTask = nil
        }
    }

    private func header(rowCount: Int) -> some View {
        HStack(alignment: .center, spacing: FaloSpacing.medium) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .center, spacing: FaloSpacing.small) {
                    Text("My Trees")
                        .font(FaloTypography.greeting)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    #if os(macOS)
                    BonsAIHelperButton(pageTitle: "My Trees")
                    #endif
                    ContextualHelpButton(
                        title: "My Trees",
                        message: "Your trees live here. Open a tree for Overview, photos, care and history. Use Context Tools for New Tree, Add Work, Add Journal, and more."
                    )
                }
                Text("\(rowCount) \(rowCount == 1 ? "tree" : "trees")")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            Spacer(minLength: FaloSpacing.medium)
            Menu {
                ForEach(TreeBrowseSort.allCases) { option in
                    Button {
                        sort = option
                    } label: {
                        if option == sort {
                            Label(option.title, systemImage: "checkmark")
                        } else {
                            Text(option.title)
                        }
                    }
                }
            } label: {
                Label("Sort: \(sort.title)", systemImage: "arrow.up.arrow.down")
                    .font(FaloTypography.caption.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            if scope != .former {
                Picker("Section", selection: Binding(
                    get: { appState.treeDetailSegment },
                    set: { appState.treeDetailSegment = $0 }
                )) {
                    ForEach(TreeDetailSegment.allCases) { segment in
                        Text(segment.title).tag(segment)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 220)
                .accessibilityLabel("Overview or Shaping")
            }
            Button {
                appState.presentNewTree()
            } label: {
                HStack(spacing: FaloSpacing.xSmall) {
                    Text("New Tree")
                    Image(systemName: "plus")
                }
                .font(FaloTypography.caption.weight(.semibold))
                .foregroundStyle(Color.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(BonsaiWorldColors.accent, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("New Tree")
        }
        .padding(.horizontal, FaloSpacing.large)
    }

    private func filterRow(counts: [TreeBrowseScope: Int]) -> some View {
        HStack(spacing: FaloSpacing.small) {
            HStack(spacing: FaloSpacing.small) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
                TextField("Search trees...", text: $searchText)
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
            .background(BonsaiWorldColors.raisedSurface, in: Capsule())
            .overlay { Capsule().strokeBorder(BonsaiWorldColors.border, lineWidth: 1) }

            ForEach(TreeBrowseScope.allCases) { item in
                scopeChip(item, count: counts[item] ?? 0)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, FaloSpacing.large)
    }

    private func scopeChip(_ item: TreeBrowseScope, count: Int) -> some View {
        let selected = scope == item
        return Button {
            scope = item
        } label: {
            HStack(spacing: 6) {
                Image(systemName: item.systemImage)
                Text(item.title)
                Text("\(count)")
                    .foregroundStyle(selected ? BonsaiWorldColors.accent : BonsaiWorldColors.textSecondary)
            }
            .font(FaloTypography.caption.weight(.semibold))
            .foregroundStyle(selected ? BonsaiWorldColors.accent : BonsaiWorldColors.textPrimary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(selected ? BonsaiWorldColors.accentSubtle : BonsaiWorldColors.raisedSurface, in: Capsule())
            .overlay {
                Capsule().strokeBorder(BonsaiWorldColors.border, lineWidth: selected ? 0 : 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(item.title) \(count)")
    }

    private func treeList(rows: [Tree]) -> some View {
        let lastID = rows.last?.id
        return ScrollView {
            LazyVStack(spacing: 0) {
                if rows.isEmpty {
                    Text("No trees")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(FaloSpacing.medium)
                } else {
                    ForEach(rows) { tree in
                        TreeBrowseRow(
                            tree: tree,
                            isSelected: tree.id == highlightedID,
                            showsDivider: tree.id != lastID,
                            onSelect: { selectTree(tree.id) },
                            onOpenMainPage: {
                                appState.treeDetailSegment = .overview
                                selectTree(tree.id, openInPlace: true)
                            },
                            onOpenShaping: {
                                appState.treeDetailSegment = .shaping
                                selectTree(tree.id, openInPlace: true)
                            }
                        )
                    }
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
    private var treePane: some View {
        if let id = detailTreeID {
            TreeDetailView(
                mode: .edit(id),
                showsNavigationTitle: false,
                syncsDetailSegmentToSidebar: false,
                embeddedInBrowse: true
            )
            .id(id)
        } else {
            ContentUnavailableView(
                "Select a Tree",
                systemImage: "leaf",
                description: Text("Choose a tree in the list to see it here.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// Highlight immediately; load detail on the next turn so the list stays snappy.
    private func selectTree(_ id: UUID, openInPlace: Bool = false) {
        highlightedID = id
        appState.selectedTreeID = id
        if openInPlace {
            detailSelectTask?.cancel()
            detailSelectTask = nil
            detailTreeID = id
            appState.openTreeInPlace(treeID: id)
            return
        }
        guard detailTreeID != id else { return }
        detailSelectTask?.cancel()
        detailSelectTask = Task { @MainActor in
            await Task.yield()
            guard !Task.isCancelled else { return }
            detailTreeID = id
            detailSelectTask = nil
        }
    }

    private func syncHighlightFromAppState() {
        highlightedID = appState.selectedTreeID
        detailTreeID = appState.selectedTreeID
    }

    private var displayedTrees: [Tree] {
        let needle = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = trees(in: scope).filter { tree in
            guard !needle.isEmpty else { return true }
            if tree.bonsaiName.localizedStandardContains(needle)
                || tree.botanicalName.localizedStandardContains(needle)
                || tree.nickname.localizedStandardContains(needle)
            {
                return true
            }
            let location = referenceData.location(id: tree.locationID)?.name ?? ""
            return location.localizedStandardContains(needle)
        }
        guard sort == .latestReport else {
            return filtered.sorted { lhs, rhs in
                let order: ComparisonResult
                switch sort {
                case .botanicalName:
                    order = lhs.botanicalName.localizedStandardCompare(rhs.botanicalName)
                case .bonsaiName, .latestReport:
                    order = lhs.bonsaiName.localizedStandardCompare(rhs.bonsaiName)
                }
                if order != .orderedSame { return order == .orderedAscending }
                return lhs.bonsaiName.localizedStandardCompare(rhs.bonsaiName) == .orderedAscending
            }
        }

        // One O(n) activity map, then O(n log n) sort — not history() inside the comparator.
        _ = workService.revision
        return filtered.sorted { lhs, rhs in
            let left = activityDate(for: lhs)
            let right = activityDate(for: rhs)
            let order = left.compare(right)
            if order != .orderedSame { return order == .orderedDescending }
            return lhs.bonsaiName.localizedStandardCompare(rhs.bonsaiName) == .orderedAscending
        }
    }

    private var scopeCounts: [TreeBrowseScope: Int] {
        Dictionary(uniqueKeysWithValues: TreeBrowseScope.allCases.map { ($0, trees(in: $0).count) })
    }

    private func trees(in scope: TreeBrowseScope) -> [Tree] {
        switch scope {
        case .all:
            return gardenTrees
        case .yamadori:
            let methodIDs = Set(
                referenceData.acquisitionMethods
                    .filter { $0.name.caseInsensitiveCompare("yamadori") == .orderedSame }
                    .map(\.id)
            )
            return treeService.treesInCare.filter { tree in
                tree.acquisitionMethodID.map { methodIDs.contains($0) } == true
            }
        case .former:
            return treeService.treesFormer
        }
    }

    private var gardenTrees: [Tree] {
        treeService.treesInCare.filter { !$0.yamadoriNursery }
    }

    private func activityDate(for tree: Tree) -> Date {
        workService.latestActivityDate(for: tree.id) ?? tree.modifiedDate
    }

    private func adoptSelection(visible: [Tree]) {
        if let id = appState.selectedTreeID, visible.contains(where: { $0.id == id }) {
            highlightedID = id
            if detailTreeID == nil {
                detailTreeID = id
            }
            return
        }
        let first = visible.first?.id
        appState.selectedTreeID = first
        highlightedID = first
        detailTreeID = first
    }
}

struct TreeBrowseRow: View {
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(ImageService.self) private var imageService

    let tree: Tree
    let isSelected: Bool
    var showsDivider: Bool = false
    let onSelect: () -> Void
    let onOpenMainPage: () -> Void
    let onOpenShaping: () -> Void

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
        // AF2 — select on first tap; double-click opens main page without waiting for the click interval.
        .onTapGesture(perform: onSelect)
        .simultaneousGesture(TapGesture(count: 2).onEnded { onOpenMainPage() })
        .contextMenu {
            Button("Open Tree Main Page") {
                onSelect()
                onOpenMainPage()
            }
            Button("Open Tree in Shaping") {
                onSelect()
                onOpenShaping()
            }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .overlay(alignment: .bottom) {
            if showsDivider {
                Rectangle()
                    .fill(BonsaiWorldColors.border.opacity(0.55))
                    .frame(height: 1)
                    .padding(.leading, FaloSpacing.small)
            }
        }
    }

    private var title: String {
        let name = tree.bonsaiName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty { return name }
        let botanical = tree.botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
        return botanical.isEmpty ? "Untitled Tree" : botanical
    }

    private var botanical: String {
        let name = tree.botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "—" : name
    }

    private var location: String? {
        let name = referenceData.location(id: tree.locationID)?.name
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let name, !name.isEmpty else { return nil }
        return name
    }

    private var stage: String? {
        guard let id = tree.treeStageID else { return nil }
        let name = referenceData.treeStage(id: id)?.name
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let name, !name.isEmpty else { return nil }
        return name
    }
}
