//
//  MobileWorkBrowseView.swift
//  Bonsai World
//
//  Add Work — pick a tree, then the Mac Add Work form.
//  The list under it is compressed history. Tap a row for the rest.
//

import SwiftUI

struct MobileWorkBrowseView: View {
    @Environment(DemoLibrary.self) private var library

    @State private var isAddingWork = false

    private var records: [WorkRecord] {
        library.recentWork(limit: 200)
    }

    var body: some View {
        List {
            if records.isEmpty {
                ContentUnavailableView(
                    "No Work",
                    systemImage: "wrench.and.screwdriver",
                    description: Text("Work you log on trees appears here.")
                )
                .listRowBackground(Color.clear)
            } else {
                Section {
                    ForEach(records) { record in
                        NavigationLink {
                            WorkRecordDetailView(record: record)
                        } label: {
                            workRow(record)
                        }
                        .listRowBackground(BonsaiWorldColors.surface)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Add Work")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Add Work") {
                    isAddingWork = true
                }
                .accessibilityLabel("Add Work")
            }
        }
        .sheet(isPresented: $isAddingWork) {
            AddWorkTreePicker()
                .environment(library)
        }
    }

    private func workRow(_ record: WorkRecord) -> some View {
        let typeName = CanonicalWorkTypeID.name(for: record.workTypeID)
        let trees = record.treeIDs.compactMap { library.tree(id: $0) }
        let codes = trees.map(Self.treeCode)
        return HStack(alignment: .center, spacing: FaloSpacing.medium) {
            if let tree = trees.first {
                MobileTreeImage(tree: tree, style: .treeList)
            }
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: FaloSpacing.small) {
                    Text(typeName)
                        .font(FaloTypography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .lineLimit(1)
                    Spacer(minLength: FaloSpacing.xSmall)
                    Text(record.performedAt.formatted(date: .abbreviated, time: .omitted))
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(1)
                }
                if !codes.isEmpty {
                    Text(codes.joined(separator: " · "))
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.vertical, FaloSpacing.xSmall)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(typeName), \(codes.joined(separator: ", "))")
    }

    static func treeCode(_ tree: Tree) -> String {
        let code = MobileTreePresentation.bonsaiNameLine(for: tree)
        if !code.isEmpty { return code }
        let botanical = MobileTreePresentation.botanicalLine(for: tree)
        if !botanical.isEmpty { return botanical }
        let nickname = tree.nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        return nickname.isEmpty ? "Untitled Tree" : nickname
    }
}

/// First step of Add Work: the tree, titled with its bonsai number.
private struct AddWorkTreePicker: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""

    private var trees: [Tree] {
        let needle = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let matched = library.myTrees.filter { tree in
            needle.isEmpty
                || tree.botanicalName.localizedStandardContains(needle)
                || tree.bonsaiName.localizedStandardContains(needle)
                || tree.nickname.localizedStandardContains(needle)
                || tree.notes.localizedStandardContains(needle)
        }
        return matched.sorted {
            MobileWorkBrowseView.treeCode($0).localizedStandardCompare(MobileWorkBrowseView.treeCode($1)) == .orderedAscending
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if library.myTrees.isEmpty {
                    ContentUnavailableView("No Trees", systemImage: "leaf")
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(trees) { tree in
                        NavigationLink {
                            AddWorkLogView(treeID: tree.id, embedsInParentNavigation: true)
                        } label: {
                            HStack(alignment: .center, spacing: FaloSpacing.medium) {
                                MobileTreeImage(tree: tree, style: .treeList)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(MobileWorkBrowseView.treeCode(tree))
                                        .font(FaloTypography.caption)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                                        .lineLimit(1)
                                    let nickname = tree.nickname.trimmingCharacters(in: .whitespacesAndNewlines)
                                    if !nickname.isEmpty, nickname != MobileWorkBrowseView.treeCode(tree) {
                                        Text(nickname)
                                            .font(FaloTypography.caption)
                                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                                            .lineLimit(1)
                                    }
                                }
                            }
                            .padding(.vertical, FaloSpacing.xSmall)
                        }
                        .listRowBackground(BonsaiWorldColors.surface)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .navigationTitle("Add Work")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

private struct WorkRecordDetailView: View {
    @Environment(DemoLibrary.self) private var library

    let record: WorkRecord

    private var typeName: String {
        CanonicalWorkTypeID.name(for: record.workTypeID)
    }

    private var trees: [Tree] {
        record.treeIDs.compactMap { library.tree(id: $0) }
    }

    private var notes: String {
        record.notes.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        List {
            Section {
                LabeledContent("Date") {
                    Text(record.performedAt.formatted(date: .abbreviated, time: .omitted))
                        .font(FaloTypography.caption)
                }
                .font(FaloTypography.caption)
                ForEach(trees) { tree in
                    HStack(alignment: .center, spacing: FaloSpacing.medium) {
                        MobileTreeImage(tree: tree, style: .treeList)
                        Text(MobileWorkBrowseView.treeCode(tree))
                            .font(FaloTypography.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                    }
                }
            }
            if !notes.isEmpty {
                Section {
                    Text(notes)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                } header: {
                    Text("Notes")
                        .font(FaloCardTypography.sectionTitle)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .textCase(nil)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle(typeName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                MobileContextualHelpButton(
                    title: typeName,
                    message: "A logged work entry. Date and trees are what was recorded. Notes stay with this entry in the tree’s history."
                )
            }
        }
    }
}

#Preview {
    NavigationStack {
        MobileWorkBrowseView()
    }
    .environment(DemoLibrary.preview)
}
