//
//  DisplayTableAssignTreeSheet.swift
//  Bonsai World
//

import SwiftUI

struct DisplayTableAssignTreeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(TreeService.self) private var treeService
    @Environment(DisplayTableService.self) private var displayTableService

    let tableID: UUID

    @State private var selectedTreeID: UUID?
    @State private var searchText = ""
    @State private var errorMessage: String?
    @State private var eligibleTrees: [Tree] = []

    private var filteredTrees: [Tree] {
        let needle = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return eligibleTrees }
        return eligibleTrees.filter { tree in
            tree.bonsaiName.localizedCaseInsensitiveContains(needle)
                || tree.botanicalName.localizedCaseInsensitiveContains(needle)
                || tree.nickname.localizedCaseInsensitiveContains(needle)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Text("Assign to Tree")
                    .font(FaloTypography.headline)
                Spacer()
                Button("Assign") { assign() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(selectedTreeID == nil)
            }
            .padding(.horizontal, FaloSpacing.large)
            .padding(.vertical, FaloSpacing.medium)

            Divider()

            if eligibleTrees.isEmpty {
                ContentUnavailableView(
                    "No Trees Available",
                    systemImage: "leaf",
                    description: Text("Add an in-care Tree before assigning this table.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                TextField("Bonsai name, species, or nickname", text: $searchText)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal, FaloSpacing.large)
                    .padding(.top, FaloSpacing.medium)

                List(filteredTrees, id: \.id, selection: $selectedTreeID) { tree in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(TreePresentation.registryLabel(for: tree))
                            .font(FaloTypography.body)
                        if let subtitle = TreePresentation.registrySubtitle(for: tree) {
                            Text(subtitle)
                                .font(FaloTypography.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tag(tree.id)
                    .contentShape(Rectangle())
                }
                .listStyle(.inset(alternatesRowBackgrounds: true))
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.statusCritical)
                    .padding()
            }
        }
        .frame(minWidth: 420, minHeight: 480)
        .onAppear {
            eligibleTrees = treeService.trees
                .filter(\.isInCare)
                .sorted {
                    $0.bonsaiName.localizedCaseInsensitiveCompare($1.bonsaiName) == .orderedAscending
                }
        }
    }

    private func assign() {
        guard let selectedTreeID else { return }
        do {
            try displayTableService.assign(tableID: tableID, toTreeID: selectedTreeID)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
