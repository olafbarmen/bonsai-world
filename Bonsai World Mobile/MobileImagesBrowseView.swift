//
//  MobileImagesBrowseView.swift
//  Bonsai World
//
//  Field → Images — browse the ImageAsset catalog (Mac Media → Images).
//  Optional tree focus uses Mac labels: Photos for … / Show all images / Primary.
//

import SwiftUI

struct MobileImagesBrowseView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.openMobileTree) private var openMobileTree

    /// When set, show only that tree’s photos (Mac tree-scoped Images).
    var focusedTreeID: UUID? = nil

    @State private var viewerPages: [MobilePhotoPage] = []
    @State private var viewerStartIndex = 0
    @State private var isViewerPresented = false
    @State private var cropImageID: UUID?
    @State private var primaryOnly = false
    @State private var clearedTreeFocus = false

    private var activeTreeID: UUID? {
        clearedTreeFocus ? nil : focusedTreeID
    }

    private var focusedTree: Tree? {
        guard let activeTreeID else { return nil }
        return library.tree(id: activeTreeID)
    }

    private var assets: [ImageAsset] {
        var list = library.orderedImageAssets
        if let tree = focusedTree {
            let ids = Set(tree.imageIDs)
            list = list.filter { ids.contains($0.id) }
        }
        if primaryOnly {
            let primaryIDs = Set(library.trees.compactMap(\.primaryImageID))
            list = list.filter { primaryIDs.contains($0.id) }
        }
        return list
    }

    /// Fixed three equal columns — square previews, no overlapping tiles.
    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: FaloSpacing.small),
        count: 3
    )

    var body: some View {
        Group {
            if assets.isEmpty {
                ContentUnavailableView(
                    "No Images",
                    systemImage: "photo.on.rectangle.angled",
                    description: Text(emptyDescription)
                )
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: FaloSpacing.small) {
                        ForEach(assets) { asset in
                            imageTile(asset)
                        }
                    }
                    .padding(.horizontal, FaloSpacing.medium)
                    .padding(.vertical, FaloSpacing.small)
                }
            }
        }
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Images")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: FaloSpacing.medium) {
                    MobileContextualHelpButton(
                        title: "Images",
                        message: "Photos from trees, seeds, and finds. Primary marks a tree’s main photo. Open a photo to view it large."
                    )
                    Toggle("Primary Images", isOn: $primaryOnly)
                        .toggleStyle(.button)
                        .accessibilityLabel("Primary Images")
                }
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if let tree = focusedTree {
                HStack(spacing: FaloSpacing.small) {
                    Text("Photos for \(MobileTreePresentation.title(for: tree))")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button("Show all images") {
                        clearedTreeFocus = true
                    }
                    .font(FaloTypography.caption.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.accent)
                }
                .padding(.horizontal, FaloSpacing.medium)
                .padding(.vertical, FaloSpacing.small)
                .background(BonsaiWorldColors.surface)
            }
        }
        .fullScreenCover(isPresented: $isViewerPresented) {
            MobilePhotoViewer(pages: viewerPages, startIndex: viewerStartIndex)
        }
        .fullScreenCover(item: Binding(
            get: { cropImageID.map { CropRoute(id: $0) } },
            set: { cropImageID = $0?.id }
        )) { route in
            MobileCropWorkspaceView(imageID: route.id)
        }
    }

    private struct CropRoute: Identifiable {
        let id: UUID
    }

    private var emptyDescription: String {
        if focusedTree != nil {
            return "This tree has no photos yet."
        }
        if primaryOnly {
            return "No primary photos match."
        }
        return "Photos you add to Trees, Seeds, and Yamadori Finds appear here."
    }

    private func imageTile(_ asset: ImageAsset) -> some View {
        let tree = library.tree(forImageID: asset.id)
        let isPrimary = tree?.primaryImageID == asset.id
        return Button {
            openViewer(startingAt: asset.id)
        } label: {
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                ZStack(alignment: .bottomLeading) {
                    MobileAssetImage(imageID: asset.id, style: .grid)
                    if isPrimary {
                        Text("Primary")
                            .font(FaloTypography.caption.weight(.medium))
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .padding(.horizontal, FaloSpacing.xSmall)
                            .padding(.vertical, 2)
                            .background(BonsaiWorldColors.surface.opacity(0.92))
                            .clipShape(RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous))
                            .padding(FaloSpacing.xSmall)
                    }
                }
                .frame(maxWidth: .infinity)
                .aspectRatio(1, contentMode: .fit)
                .clipped()
                Text(asset.photoName)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                if let tree {
                    Text(MobileTreePresentation.title(for: tree))
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Crop") {
                cropImageID = asset.id
            }
            if let tree {
                Button("Open Tree") {
                    openMobileTree(tree.id)
                }
                if tree.primaryImageID != asset.id {
                    Button("Set as Primary") {
                        library.setPrimaryImage(treeID: tree.id, imageID: asset.id)
                    }
                }
            }
        }
        .accessibilityLabel(accessibilityLabel(for: asset, tree: tree, isPrimary: isPrimary))
        .accessibilityHint("Opens photo viewer")
    }

    private func openViewer(startingAt imageID: UUID) {
        let pages: [MobilePhotoPage] = assets.compactMap { asset in
            guard let data = library.jpegData(for: asset.id) else { return nil }
            return MobilePhotoPage(id: asset.id, data: data)
        }
        guard !pages.isEmpty else { return }
        viewerPages = pages
        viewerStartIndex = pages.firstIndex(where: { $0.id == imageID }) ?? 0
        isViewerPresented = true
    }

    private func accessibilityLabel(for asset: ImageAsset, tree: Tree?, isPrimary: Bool) -> String {
        var parts = [asset.photoName]
        if isPrimary { parts.append("Primary") }
        if let tree {
            parts.append(MobileTreePresentation.title(for: tree))
        }
        return parts.joined(separator: ", ")
    }
}

#Preview {
    NavigationStack {
        MobileImagesBrowseView()
    }
    .environment(DemoLibrary.preview)
}
