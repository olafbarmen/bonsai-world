//
//  AssignTreeToPotView.swift
//  Bonsai World
//
//  Picks an in-care Tree for an Available inventory pot (Mac Assign to Tree).
//

import SwiftUI

struct AssignTreeToPotView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    let potID: UUID
    var onAssigned: (() -> Void)? = nil

    @State private var selectedTreeID: UUID?
    @State private var searchText = ""

    private var eligibleTrees: [Tree] {
        library.trees
            .filter(\.isInCare)
            .sorted {
                MobileTreePresentation.title(for: $0)
                    .localizedCaseInsensitiveCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
            }
    }

    private var filteredTrees: [Tree] {
        let needle = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return eligibleTrees }
        return eligibleTrees.filter { tree in
            MobileTreePresentation.title(for: tree).localizedCaseInsensitiveContains(needle)
                || tree.botanicalName.localizedCaseInsensitiveContains(needle)
                || tree.nickname.localizedCaseInsensitiveContains(needle)
                || tree.bonsaiName.localizedCaseInsensitiveContains(needle)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if eligibleTrees.isEmpty {
                    ContentUnavailableView(
                        "No Trees Available",
                        systemImage: "leaf",
                        description: Text("Add an in-care Tree before assigning this pot.")
                    )
                } else if filteredTrees.isEmpty {
                    ContentUnavailableView(
                        "No Matching Trees",
                        systemImage: "magnifyingglass",
                        description: Text("Try the bonsai name, species, or nickname.")
                    )
                } else {
                    List(filteredTrees, selection: $selectedTreeID) { tree in
                        treeRow(tree)
                            .tag(Optional(tree.id))
                            .listRowBackground(BonsaiWorldColors.surface)
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                    .background(BonsaiWorldColors.canvas)
                }
            }
            .searchable(text: $searchText, prompt: "Bonsai name, species, or nickname")
            .navigationTitle("Assign to Tree")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Assign") { assign() }
                        .fontWeight(.semibold)
                        .disabled(selectedTreeID == nil)
                }
            }
            .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
        }
    }

    private func treeRow(_ tree: Tree) -> some View {
        HStack(alignment: .center, spacing: FaloSpacing.medium) {
            MobileTreeImage(tree: tree, style: .list)
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                Text(MobileTreePresentation.title(for: tree))
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                if !tree.botanicalName.isEmpty {
                    Text(tree.botanicalName)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, FaloSpacing.xSmall)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(MobileTreePresentation.title(for: tree))
    }

    private func assign() {
        guard let selectedTreeID else { return }
        guard library.assignPot(potID, toTreeID: selectedTreeID) else { return }
        onAssigned?()
        dismiss()
    }
}
