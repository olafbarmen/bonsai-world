//
//  MobileSelectTreePicker.swift
//  Bonsai World
//
//  Tree choice with thumbs — same row chrome as My Trees / New Task.
//

import SwiftUI

struct MobileSelectTreePicker: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @Binding var treeID: UUID?
    /// When true, first row clears the selection.
    var allowsNone: Bool = false
    var noneTitle: String = "None"
    /// Trees already linked elsewhere (e.g. other project links).
    var excludedTreeIDs: Set<UUID> = []
    var navigationTitle: String = "Select Tree"

    @State private var searchText = ""

    private var trees: [Tree] {
        let needle = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let matched = library.myTrees.filter { tree in
            !excludedTreeIDs.contains(tree.id)
                && (
                    needle.isEmpty
                        || tree.botanicalName.localizedStandardContains(needle)
                        || tree.bonsaiName.localizedStandardContains(needle)
                        || tree.nickname.localizedStandardContains(needle)
                        || tree.notes.localizedStandardContains(needle)
                )
        }
        return matched.sorted { lhs, rhs in
            let order = sortKey(lhs).localizedStandardCompare(sortKey(rhs))
            if order != .orderedSame { return order == .orderedAscending }
            return MobileTreePresentation.bonsaiNameLine(for: lhs)
                .localizedStandardCompare(MobileTreePresentation.bonsaiNameLine(for: rhs))
                == .orderedAscending
        }
    }

    private func sortKey(_ tree: Tree) -> String {
        let botanical = MobileTreePresentation.botanicalLine(for: tree)
        return botanical.isEmpty ? MobileTreePresentation.title(for: tree) : botanical
    }

    var body: some View {
        List {
            if allowsNone {
                Button {
                    treeID = nil
                    dismiss()
                } label: {
                    HStack {
                        Text(noneTitle)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                        Spacer()
                        if treeID == nil {
                            Image(systemName: "checkmark")
                                .foregroundStyle(BonsaiWorldColors.accent)
                        }
                    }
                }
                .buttonStyle(.plain)
                .listRowBackground(BonsaiWorldColors.surface)
            }

            if library.myTrees.isEmpty {
                ContentUnavailableView {
                    Label("No trees", systemImage: "leaf")
                }
                .listRowBackground(Color.clear)
            } else if trees.isEmpty {
                Text("No trees")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .listRowBackground(BonsaiWorldColors.surface)
            } else {
                ForEach(trees) { tree in
                    Button {
                        treeID = tree.id
                        dismiss()
                    } label: {
                        HStack(alignment: .center, spacing: FaloSpacing.small) {
                            TreeRowView(tree: tree)
                            if tree.id == treeID {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(BonsaiWorldColors.accent)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    .listRowBackground(BonsaiWorldColors.surface)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle(navigationTitle)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "Search")
    }
}

/// Compact label for a NavigationLink into ``MobileSelectTreePicker``.
struct MobileSelectedTreeLinkLabel: View {
    @Environment(DemoLibrary.self) private var library

    let title: String
    let treeID: UUID?
    var placeholder: String = "Select Tree"

    var body: some View {
        HStack(spacing: FaloSpacing.medium) {
            Text(title)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            Spacer(minLength: FaloSpacing.small)
            if let treeID, let tree = library.tree(id: treeID) {
                MobileTreeImage(tree: tree, style: .list)
                Text(treeListTitle(tree))
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
            } else {
                Text(placeholder)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        }
    }

    private func treeListTitle(_ tree: Tree) -> String {
        let code = MobileTreePresentation.bonsaiNameLine(for: tree)
        if !code.isEmpty { return code }
        let botanical = MobileTreePresentation.botanicalLine(for: tree)
        if !botanical.isEmpty { return botanical }
        let nickname = tree.nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        return nickname.isEmpty ? "Untitled Tree" : nickname
    }
}
