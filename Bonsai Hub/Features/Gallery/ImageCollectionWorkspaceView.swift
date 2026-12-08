//
//  ImageCollectionWorkspaceView.swift
//  Bonsai World
//
//  Media → Image Collection — primary photos by Species search or Collection
//  (e.g. Exhibitions), with zoomable density (slider + pinch).
//

import SwiftUI

private enum ImageCollectionMode: String, CaseIterable, Identifiable {
    case species
    case collections

    var id: Self { self }

    var title: String {
        switch self {
        case .species: "Species"
        case .collections: "Collections"
        }
    }
}

struct ImageCollectionWorkspaceView: View {
    @Environment(AppState.self) private var appState
    @Environment(TreeService.self) private var treeService
    @Environment(TaskService.self) private var taskService
    @Environment(GalleryService.self) private var galleryService
    @Environment(ImageService.self) private var imageService
    @Environment(BotanicalService.self) private var botanicalService
    @Environment(ReferenceDataService.self) private var referenceData

    @State private var mode: ImageCollectionMode = .species
    @State private var speciesQuery = ""
    @State private var selectedCollectionID: UUID?
    @State private var selectedImageIDs: Set<UUID> = []
    /// Card target width — lower = more photos on screen.
    @State private var cardWidth: CGFloat = 220
    @State private var pinchBaseWidth: CGFloat = 220

    private static let minCardWidth: CGFloat = 110
    private static let maxCardWidth: CGFloat = 320

    private var collections: [Collection] {
        treeService.manualCollections + treeService.smartCollections
    }

    private var matchingTrees: [Tree] {
        switch mode {
        case .species:
            return treesMatchingSpeciesQuery(speciesQuery)
        case .collections:
            guard let selectedCollectionID else { return [] }
            return treeService.trees(
                inCollection: selectedCollectionID,
                disposalMethods: referenceData.disposalMethods,
                liveMembers: taskService.liveSmartCollectionMembers()
            )
        }
    }

    private var entries: [GalleryEntry] {
        let _ = imageService.catalogRevision
        var result: [GalleryEntry] = []
        for tree in matchingTrees {
            guard let imageID = tree.primaryImageID ?? tree.imageIDs.first else { continue }
            if let entry = galleryService.entry(for: imageID) {
                result.append(entry)
            }
        }
        return result.sorted {
            let left = $0.treeDisplayName ?? $0.photoName
            let right = $1.treeDisplayName ?? $1.photoName
            return left.localizedCaseInsensitiveCompare(right) == .orderedAscending
        }
    }

    private var columns: [GridItem] {
        [
            GridItem(
                .adaptive(minimum: cardWidth, maximum: max(cardWidth, cardWidth + 40)),
                spacing: FaloSpacing.large,
                alignment: .top
            )
        ]
    }

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            Divider()
            content
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .faloWorkspaceCanvas()
        .bonsaiWorkspaceNavigationTitle("Image Collection")
        .onAppear {
            if selectedCollectionID == nil {
                selectedCollectionID = treeService.defaultCollectionID(lastOpened: appState.lastOpenedCollectionID)
            }
        }
        .onChange(of: mode) { _, _ in
            selectedImageIDs = []
        }
        .onChange(of: speciesQuery) { _, _ in
            selectedImageIDs = []
        }
        .onChange(of: selectedCollectionID) { _, _ in
            selectedImageIDs = []
        }
    }

    private var toolbar: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            HStack(spacing: FaloSpacing.medium) {
                Picker("Browse", selection: $mode) {
                    ForEach(ImageCollectionMode.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 280)

                if mode == .species {
                    TextField("Search species (e.g. lerk, Larix)", text: $speciesQuery)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 360)
                } else {
                    Picker("Collection", selection: $selectedCollectionID) {
                        Text("Select collection").tag(Optional<UUID>.none)
                        ForEach(collections) { collection in
                            Text(collection.name).tag(Optional(collection.id))
                        }
                    }
                    .frame(maxWidth: 320)
                }

                Spacer(minLength: 0)

                Text(countLabel)
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: FaloSpacing.small) {
                Image(systemName: "minus.magnifyingglass")
                    .foregroundStyle(.secondary)
                Slider(
                    value: Binding(
                        get: { cardWidth },
                        set: {
                            cardWidth = $0
                            pinchBaseWidth = $0
                        }
                    ),
                    in: Self.minCardWidth...Self.maxCardWidth
                )
                .frame(maxWidth: 280)
                Image(systemName: "plus.magnifyingglass")
                    .foregroundStyle(.secondary)
                Text("Zoom")
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, FaloSpacing.xLarge)
        .padding(.vertical, FaloSpacing.medium)
    }

    @ViewBuilder
    private var content: some View {
        if mode == .species, speciesQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            ContentUnavailableView(
                "Search a species",
                systemImage: "leaf",
                description: Text("Type a name such as lerk or Larix to see primary photos of matching trees.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if mode == .collections, selectedCollectionID == nil {
            ContentUnavailableView(
                "Select a collection",
                systemImage: "square.grid.2x2",
                description: Text("Choose a collection such as Exhibitions to see primary photos of its trees.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if entries.isEmpty {
            ContentUnavailableView(
                "No primary photos",
                systemImage: "photo",
                description: Text(emptyDescription)
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVGrid(columns: columns, alignment: .leading, spacing: FaloSpacing.large) {
                    ForEach(entries) { entry in
                        GalleryImageTile(
                            entry: entry,
                            isSelected: selectedImageIDs.contains(entry.id),
                            showsFeaturedBadge: false,
                            onSelect: { _ in
                                selectedImageIDs = [entry.id]
                                appState.selectedMediaImageID = entry.id
                            },
                            onOpenWorkspace: {
                                appState.openImageInPlace(imageID: entry.id)
                            }
                        )
                    }
                }
                .padding(.horizontal, FaloSpacing.xLarge)
                .padding(.top, FaloSpacing.small)
                .padding(.bottom, FaloSpacing.xxLarge)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .faloScrollSurface()
            .gesture(zoomGesture)
        }
    }

    private var zoomGesture: some Gesture {
        MagnificationGesture()
            .onChanged { scale in
                // Pinch out → larger cards (fewer on screen); pinch in → more photos.
                let next = pinchBaseWidth * scale
                cardWidth = min(Self.maxCardWidth, max(Self.minCardWidth, next))
            }
            .onEnded { _ in
                pinchBaseWidth = cardWidth
            }
    }

    private var countLabel: String {
        let trees = matchingTrees.count
        let photos = entries.count
        if trees == 0 { return "0 trees" }
        return "\(photos) photo\(photos == 1 ? "" : "s") · \(trees) tree\(trees == 1 ? "" : "s")"
    }

    private var emptyDescription: String {
        switch mode {
        case .species:
            return "No trees with a primary photo match “\(speciesQuery.trimmingCharacters(in: .whitespacesAndNewlines))”."
        case .collections:
            let name = selectedCollectionID.flatMap { treeService.collection(id: $0)?.name } ?? "this collection"
            return "No trees with a primary photo in \(name)."
        }
    }

    private func treesMatchingSpeciesQuery(_ raw: String) -> [Tree] {
        let needle = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return [] }
        return treeService.treesInCare.filter { tree in
            speciesSearchHaystack(for: tree).contains { hay in
                hay.localizedCaseInsensitiveContains(needle)
            }
        }
    }

    private func speciesSearchHaystack(for tree: Tree) -> [String] {
        var parts: [String] = [
            tree.botanicalName,
            tree.nickname,
            tree.bonsaiName,
            TreePresentation.registryLabel(for: tree),
            TreePresentation.registrySubtitle(for: tree) ?? ""
        ]
        if let speciesID = tree.speciesID, let species = botanicalService.species(id: speciesID) {
            parts.append(species.name)
            parts.append(species.epithet)
            if let genus = botanicalService.genus(id: species.genusID) {
                parts.append(genus.name)
            }
        } else if let genusID = tree.genusID, let genus = botanicalService.genus(id: genusID) {
            parts.append(genus.name)
        }
        return parts.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
}
