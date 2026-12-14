//
//  GreenhouseListView.swift
//  Bonsai World
//
//  Garden → Greenhouses — Mac GreenhouseListView labels and empty copy.
//

import SwiftUI

struct GreenhouseListView: View {
    @Environment(DemoLibrary.self) private var library

    var onOpenGreenhouse: ((UUID) -> Void)? = nil

    @State private var isShowingNew = false
    @State private var pendingCreatedID: UUID?

    var body: some View {
        Group {
            if library.orderedGreenhouses.isEmpty {
                ContentUnavailableView {
                    Label("No Greenhouses yet", systemImage: "building.2")
                } description: {
                    Text("Add a glass house, wall greenhouse, tunnel, cold frame, or heat tent with Add Greenhouse. That also creates the Location so trees can stand there.")
                } actions: {
                    Button("Add Greenhouse") { isShowingNew = true }
                }
            } else {
                List {
                    ForEach(library.orderedGreenhouses) { greenhouse in
                        Button {
                            onOpenGreenhouse?(greenhouse.id)
                        } label: {
                            greenhouseRow(greenhouse)
                        }
                        .listRowBackground(BonsaiWorldColors.surface)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(BonsaiWorldColors.canvas)
            }
        }
        .navigationTitle("Greenhouses")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                MobileToolbarHelpAndAction(
                    helpTitle: "Greenhouses",
                    helpMessage: "Only structures you add with Add Greenhouse. Each one also becomes a Location so trees can stand there.",
                    actionAccessibilityLabel: "Add Greenhouse",
                    action: { isShowingNew = true }
                ) {
                    Text("Add Greenhouse")
                }
            }
        }
        .sheet(isPresented: $isShowingNew, onDismiss: {
            if let id = pendingCreatedID {
                pendingCreatedID = nil
                onOpenGreenhouse?(id)
            }
        }) {
            NewGreenhouseView { id in
                pendingCreatedID = id
            }
        }
    }

    private func greenhouseRow(_ greenhouse: Greenhouse) -> some View {
        let treeCount = library.trees(at: greenhouse.locationID).count
        let gardenName = library.gardenName(for: greenhouse.gardenID)
        return VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text(greenhouse.name)
                .font(FaloTypography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            HStack(spacing: FaloSpacing.small) {
                Text(greenhouse.form.title)
                if let gardenName, !gardenName.isEmpty {
                    Text("·")
                    Text(gardenName)
                }
                Text("·")
                Text(treeCount == 1 ? "1 tree" : "\(treeCount) trees")
            }
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}
