//
//  TreeWorkspaceView.swift
//  Bonsai World
//
//  Trees → My Trees glance, or Shaping → compact list (left) and Shaping
//  pane (right) — same list chrome as Yamadori / Trees glance.
//

import SwiftUI

struct TreeWorkspaceView: View {
    @Environment(AppState.self) private var appState
    @Environment(TreeService.self) private var treeService

    @State private var searchText = ""

    var body: some View {
        Group {
            if appState.selectedSection == .shaping {
                shapingSplit
            } else {
                TreeBrowseGlance()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .faloWorkspaceCanvas()
        .modifier(TreeWorkspaceNavigationTitleModifier(
            title: appState.selectedSection == .shaping ? "Shaping" : nil,
            helpMessage: appState.selectedSection == .shaping
                ? "Shaping is where design lives — the plan for a tree’s form, and the work still in progress. This list shows trees with Vision text or content in a Shaping area. Open one to continue. Start shaping from a tree under Trees → Shaping."
                : nil
        ))
        .onAppear {
            guard appState.selectedSection == .shaping else { return }
            adoptShapingSelection()
        }
        .onChange(of: searchText) { _, _ in
            guard appState.selectedSection == .shaping else { return }
            adoptShapingSelection()
        }
        .onChange(of: appState.selectedSection) { _, section in
            guard section == .shaping else { return }
            adoptShapingSelection()
        }
    }

    private var shapingTrees: [Tree] {
        let needle = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return DashboardShapingTrees.matching(treeService.treesInCare).filter { tree in
            guard !needle.isEmpty else { return true }
            if tree.bonsaiName.localizedStandardContains(needle) { return true }
            if tree.botanicalName.localizedStandardContains(needle) { return true }
            if tree.vision?.statement.localizedStandardContains(needle) == true { return true }
            return false
        }
    }

    private var shapingSplit: some View {
        HSplitView {
            shapingListPane
                .frame(minWidth: 320, idealWidth: 400, maxWidth: 520)
                .frame(maxHeight: .infinity)

            shapingDetailPane
                .frame(minWidth: 420, maxWidth: .infinity, maxHeight: .infinity)
                .faloWorkspaceCanvas()
        }
    }

    private var shapingListPane: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            HStack(spacing: FaloSpacing.small) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
                TextField("Search shaping…", text: $searchText)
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
                }
            }
            .padding(.horizontal, FaloSpacing.small)
            .padding(.vertical, FaloSpacing.xSmall)
            .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
            .padding(.horizontal, FaloSpacing.medium)
            .padding(.top, FaloSpacing.medium)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    let rows = shapingTrees
                    if rows.isEmpty {
                        Text(
                            searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? "No trees with shaping yet. Open a tree under Trees → Shaping and add Vision or fill an area."
                                : "No matching trees."
                        )
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(FaloSpacing.medium)
                    } else {
                        ForEach(rows) { tree in
                            TreeBrowseRow(
                                tree: tree,
                                isSelected: tree.id == appState.selectedTreeID,
                                showsDivider: tree.id != rows.last?.id,
                                onSelect: { selectShapingTree(tree.id) },
                                onOpenMainPage: {
                                    selectShapingTree(tree.id, openInPlace: true, segment: .overview)
                                },
                                onOpenShaping: {
                                    selectShapingTree(tree.id, openInPlace: true, segment: .shaping)
                                }
                            )
                        }
                    }
                }
                .padding(.horizontal, FaloSpacing.small)
                .padding(.top, FaloSpacing.small)
                .padding(.bottom, FaloSpacing.medium)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous))
            .padding(.horizontal, FaloSpacing.medium)
            .padding(.bottom, FaloSpacing.medium)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private var shapingDetailPane: some View {
        if let treeID = appState.selectedTreeID,
           shapingTrees.contains(where: { $0.id == treeID }) {
            TreeDetailView(
                mode: .edit(treeID),
                showsNavigationTitle: false,
                syncsDetailSegmentToSidebar: true,
                embeddedInBrowse: true
            )
            .id(treeID)
        } else if shapingTrees.isEmpty {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ContentUnavailableView(
                "Select a Tree",
                systemImage: "leaf",
                description: Text("Choose a tree in the list to open its Shaping.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func selectShapingTree(
        _ id: UUID,
        openInPlace: Bool = false,
        segment: TreeDetailSegment = .shaping
    ) {
        appState.treeDetailSegment = segment
        appState.selectedTreeID = id
        if openInPlace {
            appState.openTreeInPlace(treeID: id)
            appState.treeDetailSegment = segment
        }
    }

    private func adoptShapingSelection() {
        let rows = shapingTrees
        guard !rows.isEmpty else { return }
        if let id = appState.selectedTreeID, rows.contains(where: { $0.id == id }) {
            appState.treeDetailSegment = .shaping
            return
        }
        selectShapingTree(rows[0].id)
    }
}

/// Applies ``bonsaiWorkspaceNavigationTitle`` only when a title is present.
private struct TreeWorkspaceNavigationTitleModifier: ViewModifier {
    let title: String?
    var helpMessage: String? = nil

    func body(content: Content) -> some View {
        if let title {
            content.bonsaiWorkspaceNavigationTitle(title, helpMessage: helpMessage)
        } else {
            content
        }
    }
}

#Preview {
    let preview = PreviewData()
    let treeService = TreeService.preview(previewData: preview)
    return TreeWorkspaceView()
        .environment(AppState())
        .environment(treeService)
        .environment(ReferenceDataService(previewData: ReferencePreviewData()))
        .environment(TreeListColumnConfiguration(visibleColumnIDs: TreeListColumnID.defaultOrder))
        .frame(width: 1000, height: 720)
}
