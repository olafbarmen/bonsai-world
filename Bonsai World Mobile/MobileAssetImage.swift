//
//  MobileAssetImage.swift
//  Bonsai World
//
//  Presentation for catalog image IDs (Tree or Find). Disk I/O stays off the main actor.
//  Once shown, keep the thumb — never flash the placeholder on the same image id.
//

import SwiftUI
import UIKit

struct MobileAssetImage: View {
    enum Style {
        case thumbnail
        case hero
        /// Square tile that fills the proposed width (Images browse grid).
        case grid
    }

    let imageID: UUID
    var style: Style = .thumbnail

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
                placeholder
            }
        }
        .frame(width: side, height: height)
        .frame(maxWidth: style == .hero || style == .grid ? .infinity : nil)
        .frame(maxHeight: style == .hero ? .infinity : nil)
        // Grid tiles are always square — fill then clip (never grow past the cell).
        .aspectRatio(style == .grid ? 1 : nil, contentMode: .fill)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
        }
        .accessibilityLabel(uiImage == nil ? "No photo" : "Photo")
        .task(id: "\(imageID.uuidString)-\(styleKey)-\(library.presentationRevision)") {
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
            guard uiImage == nil else { return }
            Task { await loadImage() }
        }
    }

    private var styleKey: String {
        switch style {
        case .thumbnail: "thumbnail"
        case .hero: "hero"
        case .grid: "grid"
        }
    }

    private var maxPixel: CGFloat {
        switch style {
        case .hero: 800
        case .grid: 320
        case .thumbnail: 160
        }
    }

    @MainActor
    private func prepareAndLoad() async {
        let pixel = maxPixel
        if imageID != loadedID {
            if let cached = MobileImageThumbnail.cached(imageID: imageID, maxPixel: pixel) {
                uiImage = cached
            } else if loadedID != nil {
                uiImage = nil
            }
            loadedID = imageID
        } else if uiImage == nil,
                  let cached = MobileImageThumbnail.cached(imageID: imageID, maxPixel: pixel) {
            uiImage = cached
        }
        await loadImage()
    }

    @MainActor
    private func loadImage() async {
        let pixel = maxPixel
        let id = imageID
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
        if image == nil, let data = library.jpegData(for: id), !data.isEmpty {
            image = await Task.detached(priority: .userInitiated) { () -> UIImage? in
                MobileImageThumbnail.imageFromJPEGData(data, imageID: id, maxPixel: pixel)
            }.value
        }
        if var presented = image, let recipe, !MobileImagePresentationCropping.isFullFrame(recipe.cropNormalizedRect.cgRect)
            || recipe.rotationDegrees != 0
            || recipe.isMirroredHorizontally
            || abs(recipe.straightenDegrees) > 0.01 {
            // Prefer applying recipe to fuller bytes when available.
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
        if let image {
            uiImage = image
            loadedID = imageID
        } else {
            for relative in paths {
                library.notePendingImagePath(relative)
            }
        }
    }

    private var side: CGFloat? {
        switch style {
        case .thumbnail: 72
        case .hero, .grid: nil
        }
    }

    private var height: CGFloat? {
        switch style {
        case .thumbnail: 72
        case .hero: 220
        case .grid: nil
        }
    }

    private var cornerRadius: CGFloat {
        switch style {
        case .thumbnail: FaloRadius.medium
        case .hero, .grid: FaloRadius.hero
        }
    }

    private var placeholder: some View {
        ZStack {
            BonsaiWorldColors.surface
            Image(systemName: "leaf.fill")
                .font(.system(size: (style == .hero || style == .grid) ? FaloIconSize.emptyState : FaloIconSize.informational))
                .foregroundStyle(BonsaiWorldColors.accent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
