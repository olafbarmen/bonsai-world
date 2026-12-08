//
//  CollectionProfileView.swift
//  Bonsai World
//
//  Collection Profile — canonical Collection + canonical Tree rows.
//  Add Existing Tree via toolbar +. Delete lives on Edit Collection.
//

import SwiftUI

struct CollectionProfileView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    let collectionID: UUID

    @State private var isShowingAddTree = false
    @State private var editSession: CollectionEditSession?

    private var collection: Collection? { library.collection(id: collectionID) }

    var body: some View {
        Group {
            if let collection {
                profileList(collection)
            } else {
                ContentUnavailableView("Collection not found", systemImage: "square.stack.3d.up")
            }
        }
        .onChange(of: library.collections.map(\.id)) { _, ids in
            if !ids.contains(collectionID) {
                dismiss()
            }
        }
        .sheet(item: $editSession) { session in
            EditCollectionView(session: session)
        }
        .sheet(isPresented: $isShowingAddTree) {
            CollectionAddTreeView(collectionID: collectionID)
        }
    }

    private func profileList(_ collection: Collection) -> some View {
        let members = library.trees(in: collection)
        let description = collection.description.trimmingCharacters(in: .whitespacesAndNewlines)
        return List {
            Section {
                VStack(alignment: .leading, spacing: FaloSpacing.small) {
                    Text(collection.name)
                        .font(FaloTypography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    if !description.isEmpty {
                        Text(description)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                    Text(members.count == 1 ? "1 Tree" : "\(members.count) Trees")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                }
                .padding(.vertical, FaloSpacing.small)
                .listRowBackground(BonsaiWorldColors.surface)
            }

            Section("Trees") {
                if members.isEmpty {
                    Text("Empty")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .listRowBackground(BonsaiWorldColors.surface)
                } else {
                    ForEach(members) { tree in
                        NavigationLink(value: MobileRoute.tree(tree.id)) {
                            TreeListCard(tree: tree)
                        }
                        .mobileTreeListRow()
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            if collection.isManual {
                                Button("Remove", role: .destructive) {
                                    library.removeTree(tree.id, from: collection.id)
                                }
                                .accessibilityLabel("Remove from Collection")
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle(collection.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if collection.isManual {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isShowingAddTree = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add Existing Tree")
                    .accessibilityHint("Add a tree that is already in the library")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Edit") {
                        editSession = CollectionEditSession(
                            id: collection.id,
                            name: collection.name,
                            collectionDescription: collection.description
                        )
                    }
                    .accessibilityLabel("Edit Collection")
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        CollectionProfileView(collectionID: UUID())
    }
    .environment(DemoLibrary.preview)
}
