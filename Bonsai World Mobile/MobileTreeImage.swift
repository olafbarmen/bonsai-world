//
//  MobileTreeImage.swift
//  Bonsai World
//
//  Presentation adapter for Tree image IDs. Outside BonsaiCore.
//  Pixels come from DemoLibrary (disk-backed JPEG cache keyed by ImageAsset.id).
//

import SwiftUI
import UIKit

struct MobileTreeImage: View {
    enum Style {
        case list
        /// My Trees row. About 30% larger than `.list`.
        case treeList
        case hero
        /// Tree profile. Fixed portrait beside the name, not full width.
        case profile
        case thumbnail
        /// Attention card photo. Half a column wide, original height.
        case card
        /// Small row photo inside the home Attention card.
        case attentionRow
        /// My Trees strip. Fixed small frame.
        case strip
    }

    let tree: Tree
    var imageID: UUID?
    var style: Style = .list

    @Environment(DemoLibrary.self) private var library
    @State private var uiImage: UIImage?
    @State private var loadedID: UUID?

    init(tree: Tree, imageID: UUID? = nil, style: Style = .list) {
        self.tree = tree
        self.imageID = imageID
        self.style = style
    }

    var body: some View {
        Group {
            if let uiImage {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else {
                placeholder
            }
        }
        .frame(width: side, height: height)
        .frame(maxWidth: style == .hero || style == .card ? .infinity : nil)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
        }
        .accessibilityLabel(uiImage == nil ? "No photo" : "Tree photo")
        .task(id: "\(tree.id.uuidString)-\(resolvedID?.uuidString ?? "")-\(styleKey)-\(library.presentationRevision)") {
            await prepareAndLoad()
        }
        .onChange(of: library.imageRevision) {
            guard uiImage == nil else { return }
            Task { await loadImage() }
        }
        .onChange(of: library.presentationRevision) {
            Task { await loadImage() }
        }
        .onReceive(NotificationCenter.default.publisher(for: DemoLibrary.missingImageRetry)) { _ in
            guard uiImage == nil, resolvedID != nil else { return }
            Task { await loadImage() }
        }
    }

    private var resolvedID: UUID? { imageID ?? tree.listImageID }

    private var styleKey: String {
        switch style {
        case .list: "list"
        case .treeList: "treeList"
        case .hero: "hero"
        case .profile: "profile"
        case .thumbnail: "thumbnail"
        case .card: "card"
        case .attentionRow: "attentionRow"
        case .strip: "strip"
        }
    }

    private var maxPixel: CGFloat {
        switch style {
        case .hero: 800
        case .profile: 480
        case .card: 360
        case .treeList: 220
        default: 160
        }
    }

    @MainActor
    private func prepareAndLoad() async {
        let id = resolvedID
        let pixel = maxPixel
        if id != loadedID {
            if let id, let cached = MobileImageThumbnail.cached(imageID: id, maxPixel: pixel) {
                uiImage = cached
            } else if loadedID != nil {
                uiImage = nil
            }
            loadedID = id
        } else if uiImage == nil, let id, let cached = MobileImageThumbnail.cached(imageID: id, maxPixel: pixel) {
            uiImage = cached
        }
        await loadImage()
    }

    @MainActor
    private func loadImage() async {
        let pixel = maxPixel
        guard let id = resolvedID else { return }
        // LocalDerivativeStore (CloudKit) first — do not require package store.
        let plan = library.imageDisplayCandidates(for: id, preferredMaxPixel: pixel)
        let root = plan?.root
        let paths = plan?.paths ?? []
        let recipe = library.displayPresentationMetadata(for: id)
        var image: UIImage? = await Task.detached(priority: .userInitiated) { () -> UIImage? in
            MobileImageThumbnail.image(
                imageID: id,
                maxPixel: pixel,
                packageRoot: root,
                relativePaths: paths
            )
        }.value
        // Same bytes as PhotoViewer when package thumbs are missing/dataless.
        if image == nil, let data = library.jpegData(for: id), !data.isEmpty {
            image = await Task.detached(priority: .userInitiated) { () -> UIImage? in
                MobileImageThumbnail.imageFromJPEGData(data, imageID: id, maxPixel: pixel)
            }.value
        }
        if var presented = image, let recipe, needsPresentationApply(recipe) {
            if let data = library.jpegData(for: id), !data.isEmpty {
                presented = await Task.detached(priority: .userInitiated) { () -> UIImage? in
                    MobileImagePresentationCropping.displayImage(
                        from: data,
                        normalizedCrop: recipe.cropNormalizedRect.cgRect,
                        rotationDegrees: recipe.rotationDegrees,
                        isMirroredHorizontally: recipe.isMirroredHorizontally,
                        straightenDegrees: recipe.straightenDegrees,
                        maxPixelSize: Int(pixel)
                    )
                }.value ?? presented
            } else {
                presented = MobileImagePresentationCropping.croppedImage(
                    from: presented,
                    normalizedCrop: recipe.cropNormalizedRect.cgRect,
                    rotationDegrees: recipe.rotationDegrees,
                    isMirroredHorizontally: recipe.isMirroredHorizontally,
                    straightenDegrees: recipe.straightenDegrees
                )
            }
            image = presented
        }
        guard resolvedID == id else { return }
        if let image {
            uiImage = image
            loadedID = id
        } else {
            for relative in paths {
                library.notePendingImagePath(relative)
            }
            // CloudDocs / CloudKit often lands a second later — retry once.
            let retryID = id
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                guard resolvedID == retryID, uiImage == nil else { return }
                await loadImage()
            }
        }
    }

    private func needsPresentationApply(_ recipe: ImagePresentationMetadata) -> Bool {
        !MobileImagePresentationCropping.isFullFrame(recipe.cropNormalizedRect.cgRect)
            || recipe.rotationDegrees != 0
            || recipe.isMirroredHorizontally
            || abs(recipe.straightenDegrees) > 0.01
    }

    private var side: CGFloat? {
        switch style {
        case .list: 56
        case .attentionRow: 32
        case .treeList: 73
        case .thumbnail: 72
        case .strip: 76
        case .profile: 148
        case .hero, .card: nil
        }
    }

    private var height: CGFloat {
        switch style {
        case .list: 56
        case .attentionRow: 32
        case .treeList: 73
        case .thumbnail: 72
        case .strip: 92
        case .card: 96
        case .profile: 196
        case .hero: 220
        }
    }

    private var cornerRadius: CGFloat {
        switch style {
        case .list, .treeList, .thumbnail, .strip, .attentionRow, .profile: FaloRadius.medium
        case .card: 0
        case .hero: FaloRadius.hero
        }
    }

    private var placeholder: some View {
        ZStack {
            BonsaiWorldColors.surface
            Image(systemName: "leaf.fill")
                .font(.system(size: style == .hero || style == .card ? FaloIconSize.emptyState : FaloIconSize.informational))
                .foregroundStyle(BonsaiWorldColors.accent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// One library image by id — pot photos on a tree, not the tree gallery.
struct MobileLibraryImage: View {
    let imageID: UUID?
    var side: CGFloat = 64

    @Environment(DemoLibrary.self) private var library
    @State private var uiImage: UIImage?
    @State private var loadedID: UUID?

    var body: some View {
        Group {
            if let uiImage {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else {
                BonsaiWorldColors.surface
            }
        }
        .frame(width: side, height: side)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
        }
        .accessibilityLabel(uiImage == nil ? "No pot photo" : "Pot photo")
        .task(id: imageID) {
            await prepareAndLoad()
        }
        .onChange(of: library.imageRevision) {
            guard uiImage == nil else { return }
            Task { await loadImage() }
        }
        .onReceive(NotificationCenter.default.publisher(for: DemoLibrary.missingImageRetry)) { _ in
            guard uiImage == nil, imageID != nil else { return }
            Task { await loadImage() }
        }
    }

    @MainActor
    private func prepareAndLoad() async {
        let pixel = side * 2
        if imageID != loadedID {
            if let imageID, let cached = MobileImageThumbnail.cached(imageID: imageID, maxPixel: pixel) {
                uiImage = cached
            } else if loadedID != nil {
                uiImage = nil
            }
            loadedID = imageID
        } else if uiImage == nil, let imageID, let cached = MobileImageThumbnail.cached(imageID: imageID, maxPixel: pixel) {
            uiImage = cached
        }
        await loadImage()
    }

    @MainActor
    private func loadImage() async {
        let pixel = side * 2
        guard let id = imageID else { return }
        let plan = library.imageDisplayCandidates(for: id, preferredMaxPixel: pixel)
        let root = plan?.root
        let paths = plan?.paths ?? []
        var image: UIImage? = await Task.detached(priority: .userInitiated) { () -> UIImage? in
            MobileImageThumbnail.image(
                imageID: id,
                maxPixel: pixel,
                packageRoot: root,
                relativePaths: paths
            )
        }.value
        if image == nil, let data = library.jpegData(for: id), !data.isEmpty {
            image = await Task.detached(priority: .userInitiated) { () -> UIImage? in
                MobileImageThumbnail.imageFromJPEGData(data, imageID: id, maxPixel: pixel)
            }.value
        }
        guard imageID == id else { return }
        if let image {
            uiImage = image
            loadedID = id
        } else {
            for relative in paths {
                library.notePendingImagePath(relative)
            }
        }
    }
}
