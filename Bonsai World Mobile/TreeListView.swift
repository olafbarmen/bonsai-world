//
//  TreeListView.swift
//  Bonsai World
//
//  My Trees — field list of canonical Tree records.
//

import SwiftUI

struct TreeListView: View {
    /// Pushed from Home. The Trees tab is the root and has no back button.
    var showsBackButton = false

    @Environment(DemoLibrary.self) private var library
    @Environment(\.openMobileTree) private var openMobileTree
    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""
    @FocusState private var isSearchFocused: Bool
    @State private var isShowingNewTree = false
    @State private var pendingCreatedTreeID: UUID?
    @State private var treePendingDelete: UUID?
    @State private var confirmDeleteTree = false
    @State private var scope: TreeListScope = .all
    @State private var sort: TreeListSort = .recentActivity
    @State private var extraFilter: TreeListExtraFilter?

    private enum TreeListScope: String, CaseIterable, Identifiable {
        case all
        case yamadori

        var id: String { rawValue }

        var title: String {
            switch self {
            case .all: "All"
            case .yamadori: "Yamadori"
            }
        }

        var systemImage: String {
            switch self {
            case .all: "leaf"
            case .yamadori: "mountain.2"
            }
        }
    }

    private enum TreeListSort: String, CaseIterable, Identifiable {
        case recentActivity
        case botanicalName
        case bonsaiName

        var id: String { rawValue }

        var menuTitle: String {
            switch self {
            case .recentActivity: "Recent activity"
            case .botanicalName: "Botanical Name"
            case .bonsaiName: "Bonsai Name"
            }
        }

        var statusPhrase: String {
            switch self {
            case .recentActivity: "sorted by recent activity"
            case .botanicalName: "sorted by Botanical Name"
            case .bonsaiName: "sorted by Bonsai Name"
            }
        }
    }

    /// Mac Trees list filters that are not already a chip.
    private enum TreeListExtraFilter: String, CaseIterable, Identifiable {
        case withoutPhoto
        case withoutStatus
        case withoutSpecies

        var id: String { rawValue }

        var title: String {
            switch self {
            case .withoutPhoto: "Without a photo"
            case .withoutStatus: "Without status"
            case .withoutSpecies: "Without species"
            }
        }
    }

    private var displayedTrees: [Tree] {
        let filtered = matchingSearch(applyingExtraFilter(trees(in: scope)))
        return filtered.sorted { lhs, rhs in
            switch sort {
            case .recentActivity:
                let order = activityDate(for: lhs).compare(activityDate(for: rhs))
                if order != .orderedSame { return order == .orderedDescending }
            case .botanicalName, .bonsaiName:
                let order = sortKey(lhs).localizedStandardCompare(sortKey(rhs))
                if order != .orderedSame { return order == .orderedAscending }
            }
            return MobileTreePresentation.bonsaiNameLine(for: lhs)
                .localizedStandardCompare(MobileTreePresentation.bonsaiNameLine(for: rhs))
                == .orderedAscending
        }
    }

    private var statusLine: String {
        let count = displayedTrees.count
        let noun = count == 1 ? "tree" : "trees"
        return "\(count) \(noun) · \(sort.statusPhrase)"
    }

    private func trees(in scope: TreeListScope) -> [Tree] {
        switch scope {
        case .all:
            return library.myTrees
        case .yamadori:
            let methodIDs = yamadoriMethodIDs
            return library.trees.filter { tree in
                tree.isInCare && tree.acquisitionMethodID.map { methodIDs.contains($0) } == true
            }
        }
    }

    /// Same acquisition set as Home → Yamadori trees.
    private var yamadoriMethodIDs: Set<UUID> {
        Set(
            library.referenceCatalog.acquisitionMethods.filter {
                $0.name.caseInsensitiveCompare("yamadori") == .orderedSame
            }.map(\.id)
        )
    }

    private func applyingExtraFilter(_ trees: [Tree]) -> [Tree] {
        guard let extraFilter else { return trees }
        switch extraFilter {
        case .withoutPhoto:
            return trees.filter(\.lacksPhoto)
        case .withoutStatus:
            return trees.filter { $0.treeStageID == nil }
        case .withoutSpecies:
            return trees.filter { $0.speciesID == nil }
        }
    }

    private func sortKey(_ tree: Tree) -> String {
        switch sort {
        case .recentActivity, .bonsaiName:
            return MobileTreePresentation.bonsaiNameLine(for: tree)
        case .botanicalName:
            let botanical = MobileTreePresentation.botanicalLine(for: tree)
            return botanical.isEmpty ? MobileTreePresentation.title(for: tree) : botanical
        }
    }

    private func activityDate(for tree: Tree) -> Date {
        library.work(for: tree.id).first?.performedAt ?? tree.modifiedDate
    }

    private func stageName(for tree: Tree) -> String? {
        guard let id = tree.treeStageID else { return nil }
        let name = library.orderedTreeStages.first { $0.id == id }?.name
            ?? library.referenceCatalog.treeStages.first { $0.id == id }?.name
        let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            header
            searchRow
            filterRow
            Text(statusLine)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .padding(.horizontal, FaloSpacing.large)
            treeList
        }
        .padding(.top, FaloSpacing.small)
        .background(BonsaiWorldColors.canvas)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $isShowingNewTree, onDismiss: {
            if let id = pendingCreatedTreeID {
                pendingCreatedTreeID = nil
                openMobileTree(id)
            }
        }) {
            NewTreeView { id in
                pendingCreatedTreeID = id
            }
        }
        .confirmationDialog(
            deleteTreeDialogTitle,
            isPresented: $confirmDeleteTree,
            titleVisibility: .visible
        ) {
            Button("Delete Tree", role: .destructive) {
                if let id = treePendingDelete {
                    library.deleteTree(id: id)
                }
                treePendingDelete = nil
            }
            Button("Cancel", role: .cancel) {
                treePendingDelete = nil
            }
        } message: {
            Text("Photos, work history, and tasks for this tree are removed. This cannot be undone.")
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: FaloSpacing.small) {
            if showsBackButton {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back")
            }
            Text("My Trees")
                .font(FaloTypography.greeting)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            Spacer(minLength: FaloSpacing.small)
            MobileContextualHelpButton(
                title: "My Trees",
                message: "Your trees live here. Open a tree for Overview, photos, care and history. Use Edit to change details."
            )
            Button {
                isShowingNewTree = true
            } label: {
                HStack(spacing: FaloSpacing.xSmall) {
                    Text("New Tree")
                    Image(systemName: "plus")
                }
                .font(.system(size: 15, weight: .semibold))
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

    private var searchRow: some View {
        HStack(spacing: FaloSpacing.small) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(BonsaiWorldColors.textTertiary)
            TextField("Search trees, species, location...", text: $searchText)
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($isSearchFocused)
                .submitLabel(.search)
                .onSubmit { isSearchFocused = false }
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                    isSearchFocused = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
            Divider()
                .frame(height: 18)
            Menu {
                ForEach(TreeListSort.allCases) { option in
                    Button {
                        sort = option
                        isSearchFocused = false
                    } label: {
                        if option == sort {
                            Label(option.menuTitle, systemImage: "checkmark")
                        } else {
                            Text(option.menuTitle)
                        }
                    }
                }
            } label: {
                Image(systemName: "arrow.up.arrow.down")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.accent)
                    .frame(width: 28, height: 28)
            }
            .accessibilityLabel(sort.menuTitle)
        }
        .padding(.leading, 14)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        .background(BonsaiWorldColors.raisedSurface, in: Capsule())
        .overlay {
            Capsule().strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
        }
        .padding(.horizontal, FaloSpacing.large)
    }

    private var filterRow: some View {
        ViewThatFits(in: .horizontal) {
            filterCluster(font: 14, chipPadding: 12, spacing: 8)
            filterCluster(font: 13, chipPadding: 10, spacing: 6)
            filterCluster(font: 12, chipPadding: 8, spacing: 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, FaloSpacing.large)
    }

    private func filterCluster(font: CGFloat, chipPadding: CGFloat, spacing: CGFloat) -> some View {
        HStack(spacing: spacing) {
            ForEach(TreeListScope.allCases) { item in
                scopeChip(item, font: font, horizontalPadding: chipPadding)
            }
            filterButton
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private var filterButton: some View {
        Menu {
            ForEach(TreeListExtraFilter.allCases) { filter in
                Button {
                    extraFilter = extraFilter == filter ? nil : filter
                } label: {
                    if extraFilter == filter {
                        Label(filter.title, systemImage: "checkmark")
                    } else {
                        Text(filter.title)
                    }
                }
            }
        } label: {
            Image(systemName: "line.3.horizontal.decrease")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(extraFilter == nil ? BonsaiWorldColors.accent : Color.white)
                .frame(width: 34, height: 34)
                .background(
                    extraFilter == nil ? BonsaiWorldColors.raisedSurface : BonsaiWorldColors.accent,
                    in: Circle()
                )
                .overlay {
                    Circle().strokeBorder(BonsaiWorldColors.border, lineWidth: extraFilter == nil ? 1 : 0)
                }
        }
        .accessibilityLabel("Filter")
    }

    private func scopeChip(_ item: TreeListScope, font: CGFloat, horizontalPadding: CGFloat) -> some View {
        let selected = scope == item
        return Button {
            scope = item
        } label: {
            HStack(spacing: 6) {
                Image(systemName: item.systemImage)
                Text(item.title)
                    .lineLimit(1)
                Text("\(trees(in: item).count)")
                    .foregroundStyle(selected ? BonsaiWorldColors.accent : BonsaiWorldColors.textSecondary)
                    .lineLimit(1)
            }
            .font(.system(size: font, weight: .semibold))
            .foregroundStyle(selected ? BonsaiWorldColors.accent : BonsaiWorldColors.textPrimary)
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, 8)
            .background(
                selected ? BonsaiWorldColors.accentSubtle : BonsaiWorldColors.raisedSurface,
                in: Capsule()
            )
            .overlay {
                Capsule().strokeBorder(BonsaiWorldColors.border, lineWidth: selected ? 0 : 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(item.title) \(trees(in: item).count)")
    }

    private var deleteTreeDialogTitle: String {
        guard let id = treePendingDelete, let tree = library.tree(id: id) else {
            return "Delete this tree?"
        }
        return "Delete \(MobileTreePresentation.title(for: tree))?"
    }

    private var treeList: some View {
        List {
            if library.myTrees.isEmpty && scope != .yamadori {
                ContentUnavailableView {
                    Label("No trees", systemImage: "leaf")
                } description: {
                    Text("Add a tree to start your collection.")
                } actions: {
                    Button("New Tree") {
                        isShowingNewTree = true
                    }
                    .accessibilityLabel("New Tree")
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            } else if displayedTrees.isEmpty {
                Text("No trees")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            } else {
                ForEach(displayedTrees) { tree in
                    NavigationLink(value: MobileRoute.tree(tree.id)) {
                        TreeListCard(tree: tree)
                    }
                    .buttonStyle(.plain)
                    .modifier(TreeListLinkIndicator())
                    .listRowInsets(EdgeInsets(top: 2, leading: 16, bottom: 2, trailing: 16))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button("Delete", role: .destructive) {
                            treePendingDelete = tree.id
                            confirmDeleteTree = true
                        }
                        .accessibilityLabel("Delete Tree")
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(BonsaiWorldColors.canvas)
        .onChange(of: scope) { _, _ in
            isSearchFocused = false
        }
    }

    /// Botanical Name, Bonsai Name, nickname, notes, common name, and location.
    private func matchingSearch(_ trees: [Tree]) -> [Tree] {
        let needle = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return trees }
        return trees.filter { tree in
            tree.botanicalName.localizedStandardContains(needle)
                || tree.bonsaiName.localizedStandardContains(needle)
                || tree.nickname.localizedStandardContains(needle)
                || tree.notes.localizedStandardContains(needle)
                || commonName(for: tree).localizedStandardContains(needle)
                || (library.locationName(for: tree.locationID)?.localizedStandardContains(needle) ?? false)
        }
    }

    private func commonName(for tree: Tree) -> String {
        guard let speciesID = tree.speciesID,
              let profile = SpeciesProfileCatalog.profile(speciesID: speciesID, cultivarID: tree.cultivarID)
        else { return "" }
        let common = profile.primaryCommonName.trimmingCharacters(in: .whitespacesAndNewlines)
        if common.caseInsensitiveCompare(profile.scientificName) == .orderedSame { return "" }
        let botanical = MobileTreePresentation.botanicalLine(for: tree)
        if common.caseInsensitiveCompare(botanical) == .orderedSame { return "" }
        return common
    }
}

private struct TreeListLinkIndicator: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.navigationLinkIndicatorVisibility(.hidden)
        } else {
            content
        }
    }
}

struct TreeListCard: View {
    @Environment(DemoLibrary.self) private var library
    let tree: Tree

    /// Half the previous column, so the lines on the left keep more of the card.
    private let statusColumnWidth: CGFloat = 62

    var body: some View {
        HStack(alignment: .center, spacing: FaloSpacing.small) {
            MobileTreeImage(tree: tree, style: .treeList)

            VStack(alignment: .leading, spacing: 2) {
                Text(rowTitle)
                    .font(FaloTypography.body.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 0) {
                    if let secondaryLine {
                        Text(secondaryLine)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                            .lineLimit(1)
                    }

                    if showsBotanical {
                        Text(botanical)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                            .lineLimit(1)
                    }

                    if locationName != nil || stageName != nil {
                        HStack(spacing: 6) {
                            if let locationName {
                                Image(systemName: "mappin")
                                Text(locationName)
                                    .lineLimit(1)
                            }
                            if let stageName {
                                if locationName != nil {
                                    Text("·")
                                }
                                Image(systemName: "leaf")
                                Text(stageName)
                                    .lineLimit(1)
                            }
                        }
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                    }

                    HStack(spacing: 6) {
                        Image(systemName: "calendar")
                        Text(repotLine)
                            .lineLimit(1)
                    }
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
                }
                .padding(.trailing, statusColumnWidth + FaloSpacing.small)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .trailing) {
                statusBadge
                    .frame(width: statusColumnWidth, alignment: .leading)
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(BonsaiWorldColors.textTertiary)
        }
        .padding(.horizontal, FaloSpacing.small)
        .padding(.vertical, 6)
        .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous)
                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
        }
    }

    private var statusBadge: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Circle()
                    .fill(healthColor)
                    .frame(width: 6, height: 6)
                    .frame(width: 12, alignment: .leading)
                Text(tree.healthStatus.title)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
            .foregroundStyle(BonsaiWorldColors.textPrimary)

            if let stageName {
                HStack(spacing: 4) {
                    Image(systemName: "leaf")
                        .frame(width: 12, alignment: .leading)
                    Text(stageName)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                }
                .foregroundStyle(BonsaiWorldColors.accent)
            }
        }
        .font(FaloTypography.caption.weight(.semibold))
    }

    private var healthColor: Color {
        switch tree.healthStatus {
        case .thriving, .stable:
            BonsaiWorldColors.statusPositive
        case .needsAttention:
            BonsaiWorldColors.statusAttention
        case .recovering:
            BonsaiWorldColors.statusInformation
        }
    }

    private var rowTitle: String {
        let code = MobileTreePresentation.bonsaiNameLine(for: tree)
        if !code.isEmpty { return code }
        if !botanical.isEmpty { return botanical }
        return nickname.isEmpty ? "Untitled Tree" : nickname
    }

    private var nickname: String {
        tree.nickname.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var botanical: String {
        MobileTreePresentation.botanicalLine(for: tree)
    }

    private var secondaryLine: String? {
        if !commonName.isEmpty, commonName.caseInsensitiveCompare(rowTitle) != .orderedSame {
            return commonName
        }
        if !nickname.isEmpty, nickname != rowTitle, nickname.caseInsensitiveCompare(botanical) != .orderedSame {
            return nickname
        }
        return nil
    }

    private var showsBotanical: Bool {
        !botanical.isEmpty && botanical != rowTitle && botanical.caseInsensitiveCompare(secondaryLine ?? "") != .orderedSame
    }

    private var commonName: String {
        guard let speciesID = tree.speciesID,
              let profile = SpeciesProfileCatalog.profile(speciesID: speciesID, cultivarID: tree.cultivarID)
        else { return "" }
        let common = profile.primaryCommonName.trimmingCharacters(in: .whitespacesAndNewlines)
        if common.caseInsensitiveCompare(profile.scientificName) == .orderedSame { return "" }
        if common.caseInsensitiveCompare(botanical) == .orderedSame { return "" }
        return common
    }

    private var stageName: String? {
        guard let id = tree.treeStageID else { return nil }
        let name = library.orderedTreeStages.first { $0.id == id }?.name
            ?? library.referenceCatalog.treeStages.first { $0.id == id }?.name
        let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }

    private var locationName: String? {
        guard let name = library.locationName(for: tree.locationID)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !name.isEmpty
        else { return nil }
        return name
    }

    private var repotLine: String {
        let date = tree.lastRepottedDate ?? library.lastRepotDate(for: tree.id)
        guard let date else { return "Repot · Never" }
        return "Repot · \(date.formatted(date: .abbreviated, time: .omitted))"
    }
}

struct TreeRowView: View {
    @Environment(DemoLibrary.self) private var library
    let tree: Tree

    var body: some View {
        HStack(alignment: .center, spacing: FaloSpacing.medium) {
            MobileTreeImage(tree: tree, style: .treeList)

            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                Text(rowTitle)
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)

                if showsNickname {
                    Text(nickname)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }

                if showsBotanical {
                    Text(botanical)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }

                if let locationName {
                    Text(locationName)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                }

                if let mixName = soilMixName {
                    Text(mixName)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                }

                Text(lastRepotCaption)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
            }
        }
    }

    /// Generated bonsai name with number. Nickname never replaces it.
    private var rowTitle: String {
        let code = MobileTreePresentation.bonsaiNameLine(for: tree)
        if !code.isEmpty { return code }
        if !botanical.isEmpty { return botanical }
        return nickname.isEmpty ? "Untitled Tree" : nickname
    }

    private var nickname: String {
        tree.nickname.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var botanical: String {
        MobileTreePresentation.botanicalLine(for: tree)
    }

    private var showsNickname: Bool {
        !nickname.isEmpty && nickname != rowTitle
    }

    private var showsBotanical: Bool {
        !botanical.isEmpty && botanical != rowTitle && botanical != nickname
    }

    private var lastRepotCaption: String {
        if let date = library.lastRepotDate(for: tree.id) {
            return "Last repot · \(date.formatted(date: .abbreviated, time: .omitted))"
        }
        return "Last repot · Never"
    }

    private var locationName: String? {
        guard let name = library.locationName(for: tree.locationID)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
            !name.isEmpty
        else { return nil }
        return name
    }

    private var soilMixName: String? {
        guard let mixID = tree.soilMixID,
              let name = library.soilMix(id: mixID)?.name.trimmingCharacters(in: .whitespacesAndNewlines),
              !name.isEmpty
        else { return nil }
        return name
    }

}

#Preview {
    NavigationStack {
        TreeListView()
    }
    .environment(DemoLibrary.preview)
}
