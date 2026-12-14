//
//  YamadoriListView.swift
//  Bonsai World
//
//  Field Yamadori — Mac workspace tabs: Yamadories, Uncollected Findings,
//  Yamadori Trees, Transferred Trees.
//

import SwiftUI

/// Survives a recreated list so Back returns to the segment that was open.
private enum MobileYamadoriTabMemory {
    static var selected: MobileYamadoriTab = .yamadories
}

private enum MobileYamadoriTab: String, CaseIterable, Identifiable, Hashable {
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
}

struct YamadoriListView: View {
    @Environment(DemoLibrary.self) private var library

    var onCreatedTrip: ((UUID) -> Void)? = nil

    @State private var selectedTab: MobileYamadoriTab = MobileYamadoriTabMemory.selected
    @State private var isShowingNew = false
    @State private var pendingCreatedTripID: UUID?

    private var trips: [Yamadori] { library.orderedYamadoriTrips }
    private var uncollectedFindings: [YamadoriFind] { library.uncollectedYamadoriFindings }
    private var formerFindings: [YamadoriFind] { library.formerYamadoriFindings }
    private var nurseryTrees: [Tree] { library.yamadoriNurseryTrees }
    private var transferredTrees: [Tree] { library.transferredYamadoriTrees }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Yamadori", selection: $selectedTab) {
                ForEach(MobileYamadoriTab.allCases) { tab in
                    Text(tab.title).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .font(FaloTypography.caption)
            .labelsHidden()
            .padding(.horizontal, FaloSpacing.medium)
            .padding(.vertical, FaloSpacing.small)
            .accessibilityLabel("Yamadori")

            tabContent
        }
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Yamadori")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: selectedTab) { _, newValue in
            MobileYamadoriTabMemory.selected = newValue
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: FaloSpacing.medium) {
                    MobileContextualHelpButton(
                        title: "Yamadori",
                        message: "Trips and finds. Open a trip for its finds, or a find for the tree material. New Yamadori starts a trip."
                    )
                    if selectedTab == .yamadories {
                        Button("New Yamadori") {
                            isShowingNew = true
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("New Yamadori")
                    }
                }
            }
        }
        .sheet(isPresented: $isShowingNew, onDismiss: {
            if let id = pendingCreatedTripID {
                pendingCreatedTripID = nil
                onCreatedTrip?(id)
            }
        }) {
            NewYamadoriView { tripID in
                pendingCreatedTripID = tripID
            }
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .yamadories:
            yamadoriesList
        case .uncollectedFindings:
            uncollectedFindingsList
        case .yamadoriTrees:
            treeList(
                trees: nurseryTrees,
                emptyTitle: "No Yamadori Trees",
                emptySystemImage: "tree",
                emptyDescription: "Trees appear here after Mark Collected, before Move to My Trees."
            )
        case .transferredTrees:
            treeList(
                trees: transferredTrees,
                emptyTitle: "No Transferred Trees",
                emptySystemImage: "tree",
                emptyDescription: "Trees moved from Yamadori to My Trees appear here."
            )
        }
    }

    private var yamadoriesList: some View {
        Group {
            if trips.isEmpty {
                ContentUnavailableView {
                    Label("No Yamadori yet", systemImage: "mountain.2")
                } description: {
                    Text("Start a trip to track finds in the field.")
                } actions: {
                    Button("New Yamadori") {
                        isShowingNew = true
                    }
                    .accessibilityLabel("New Yamadori")
                }
            } else {
                List {
                    ForEach(trips) { trip in
                        NavigationLink(value: MobileRoute.yamadoriTrip(trip.id)) {
                            tripRow(trip)
                        }
                        .listRowBackground(BonsaiWorldColors.surface)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(BonsaiWorldColors.canvas)
            }
        }
    }

    private var uncollectedFindingsList: some View {
        Group {
            if uncollectedFindings.isEmpty, formerFindings.isEmpty {
                ContentUnavailableView(
                    "No Uncollected Findings",
                    systemImage: "leaf",
                    description: Text("Findings from Yamadori trips appear here until collected.")
                )
            } else {
                List {
                    Section {
                        if uncollectedFindings.isEmpty {
                            Text("No uncollected findings.")
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                                .listRowBackground(BonsaiWorldColors.surface)
                        } else {
                            ForEach(uncollectedFindings) { find in
                                NavigationLink(value: MobileRoute.yamadoriFind(find.id)) {
                                    findRow(find, showTrip: true)
                                }
                                .listRowBackground(BonsaiWorldColors.surface)
                            }
                        }
                    } header: {
                        Text("Uncollected Findings")
                            .font(FaloCardTypography.sectionTitle)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                            .textCase(nil)
                    }

                    if !formerFindings.isEmpty {
                        Section {
                            ForEach(formerFindings) { find in
                                NavigationLink(value: MobileRoute.yamadoriFind(find.id)) {
                                    findRow(find, showTrip: true)
                                }
                                .listRowBackground(BonsaiWorldColors.surface)
                            }
                        } header: {
                            Text("Former Findings")
                                .font(FaloCardTypography.sectionTitle)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                                .textCase(nil)
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(BonsaiWorldColors.canvas)
            }
        }
    }

    private func treeList(
        trees: [Tree],
        emptyTitle: String,
        emptySystemImage: String,
        emptyDescription: String
    ) -> some View {
        Group {
            if trees.isEmpty {
                ContentUnavailableView(
                    emptyTitle,
                    systemImage: emptySystemImage,
                    description: Text(emptyDescription)
                )
            } else {
                List {
                    ForEach(trees) { tree in
                        NavigationLink {
                            TreeProfileView(treeID: tree.id)
                        } label: {
                            treeRow(tree)
                        }
                        .listRowBackground(BonsaiWorldColors.surface)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(BonsaiWorldColors.canvas)
            }
        }
    }

    private func tripRow(_ trip: Yamadori) -> some View {
        let finds = library.finds(forYamadoriID: trip.id)
        return VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text(trip.displayName.isEmpty ? "Yamadori" : trip.displayName)
                .font(FaloTypography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            Text(findsSummary(finds))
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
        }
        .padding(.vertical, FaloSpacing.xSmall)
        .accessibilityElement(children: .combine)
    }

    private func findRow(_ find: YamadoriFind, showTrip: Bool) -> some View {
        HStack(alignment: .center, spacing: FaloSpacing.medium) {
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                Text(find.displayName.isEmpty ? find.yamadoriCode : find.displayName)
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                Text(findSubtitle(find, showTrip: showTrip))
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            Spacer(minLength: 0)
            if find.hasCoordinates {
                Image(systemName: "mappin.circle.fill")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.accent)
                    .accessibilityLabel("Has map pin")
            }
        }
        .padding(.vertical, FaloSpacing.xSmall)
        .accessibilityElement(children: .combine)
    }

    private func findSubtitle(_ find: YamadoriFind, showTrip: Bool) -> String {
        var parts: [String] = [find.yamadoriCode, find.status.title]
        if showTrip {
            let tripName = library.yamadoriTrip(id: find.yamadoriID)?.displayName
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !tripName.isEmpty {
                parts.append(tripName)
            }
        }
        return parts.joined(separator: " · ")
    }

    private func treeRow(_ tree: Tree) -> some View {
        HStack(alignment: .center, spacing: FaloSpacing.medium) {
            MobileTreeImage(tree: tree, style: .list)
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                Text(MobileTreePresentation.title(for: tree))
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                Text(MobileTreePresentation.bonsaiNameLine(for: tree))
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                if let tripName = linkedTripName(for: tree) {
                    Text(tripName)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                }
            }
        }
        .padding(.vertical, FaloSpacing.xSmall)
        .accessibilityElement(children: .combine)
    }

    private func linkedTripName(for tree: Tree) -> String? {
        guard let find = library.yamadoriFinds.first(where: { $0.linkedTreeID == tree.id }),
              let trip = library.yamadoriTrip(id: find.yamadoriID)
        else { return nil }
        let name = trip.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : name
    }

    private func findsSummary(_ finds: [YamadoriFind]) -> String {
        let pinned = finds.filter(\.hasCoordinates).count
        let total = finds.count
        let base: String
        switch total {
        case 0: base = "No Finds"
        case 1: base = finds[0].yamadoriCode
        default: base = "\(total) Finds"
        }
        guard total > 0 else { return base }
        if pinned == 0 { return base }
        if pinned == total { return "\(base) · \(pinned == 1 ? "1 pinned" : "\(pinned) pinned")" }
        return "\(base) · \(pinned) of \(total) pinned"
    }
}

#Preview {
    NavigationStack {
        YamadoriListView()
    }
    .environment(DemoLibrary.preview)
}
