//
//  MobileCropWorkspaceView.swift
//  Bonsai World
//
//  Full-screen non-destructive crop (Mac Crop labels). Original bytes untouched.
//

import SwiftUI
import UIKit

struct MobileCropWorkspaceView: View {
    let imageID: UUID

    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State private var cropRect: CGRect = CropGeometry.unitBounds
    @State private var aspectMode: CropAspectRatioMode = .portrait
    @State private var zoomLevel: Double = 1
    @State private var straightenDegrees: Double = 0
    @State private var rotationDegrees: Int = 0
    @State private var isMirroredHorizontally = false
    @State private var displayImage: UIImage?
    @State private var imagePixelSize: CGSize?
    @State private var isLoading = true
    @State private var didFail = false
    @State private var hasUnsavedChanges = false
    @State private var suppressDirty = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                MobileCropCanvasView(
                    displayImage: displayImage,
                    cropRect: $cropRect,
                    aspectMode: $aspectMode,
                    zoomLevel: $zoomLevel,
                    lockedNormalizedAspect: canvasLockedAspect,
                    imagePixelSize: imagePixelSize
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                controls
            }
            .background(Color.black)
            .navigationTitle(library.asset(id: imageID)?.photoName ?? "Crop")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save Crop") { saveCrop() }
                        .fontWeight(.semibold)
                        .disabled(displayImage == nil)
                }
            }
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .preferredColorScheme(.dark)
        }
        .task(id: imageLoadToken) {
            await loadImage()
        }
        .onAppear {
            loadSavedMetadata()
        }
        .onChange(of: cropRect) { _, _ in markDirty() }
        .onChange(of: aspectMode) { _, mode in
            applyAspectMode(mode)
            markDirty()
        }
        .onChange(of: zoomLevel) { _, _ in markDirty() }
        .onChange(of: straightenDegrees) { _, _ in
            markDirty()
            Task { await loadImage() }
        }
    }

    private var imageLoadToken: String {
        let straightenKey = String(format: "%.1f", straightenDegrees)
        return "\(imageID.uuidString)-\(rotationDegrees)-\(isMirroredHorizontally)-\(straightenKey)"
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: FaloSpacing.small) {
                    ForEach(CropAspectRatioMode.selectableMenuOptions, id: \.self) { mode in
                        Button(mode.title) {
                            aspectMode = mode
                        }
                        .buttonStyle(.bordered)
                        .tint(aspectMode == mode ? BonsaiWorldColors.accent : .white.opacity(0.7))
                    }
                }
                .padding(.horizontal, FaloSpacing.medium)
            }

            HStack(spacing: FaloSpacing.medium) {
                Label("Zoom", systemImage: "plus.magnifyingglass")
                    .font(FaloTypography.caption)
                    .foregroundStyle(.white.opacity(0.8))
                    .frame(width: 72, alignment: .leading)
                Slider(value: $zoomLevel, in: 1...5, step: 0.05)
            }
            .padding(.horizontal, FaloSpacing.medium)

            HStack(spacing: FaloSpacing.medium) {
                Label("Straighten", systemImage: "rotate.left")
                    .font(FaloTypography.caption)
                    .foregroundStyle(.white.opacity(0.8))
                    .frame(width: 72, alignment: .leading)
                Slider(value: $straightenDegrees, in: -15...15, step: 0.5)
                Text(String(format: "%.0f°", straightenDegrees))
                    .font(FaloTypography.caption)
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(width: 36, alignment: .trailing)
            }
            .padding(.horizontal, FaloSpacing.medium)

            HStack(spacing: FaloSpacing.small) {
                Button {
                    rotateClockwise()
                } label: {
                    Label("Rotate", systemImage: "rotate.right")
                }
                .buttonStyle(.bordered)

                Button {
                    mirrorHorizontally()
                } label: {
                    Label("Mirror", systemImage: "arrow.left.and.right.righttriangle.left.righttriangle.right")
                }
                .buttonStyle(.bordered)

                Button {
                    resetCrop()
                } label: {
                    Label("Reset to Original", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(.bordered)
            }
            .font(FaloTypography.caption)
            .padding(.horizontal, FaloSpacing.medium)
            .padding(.bottom, FaloSpacing.medium)
        }
        .padding(.top, FaloSpacing.small)
        .background(Color.black.opacity(0.94))
    }

    private var canvasLockedAspect: CGFloat? {
        guard let visual = aspectMode.fixedAspectRatio else { return nil }
        return CropGeometry.normalizedAspect(
            visualAspect: visual,
            imageSize: imagePixelSize ?? displayImage?.size ?? CGSize(width: 1, height: 1)
        )
    }

    private func loadSavedMetadata() {
        suppressDirty = true
        let gallery = library.exactPresentationMetadata(for: imageID, context: .galleryCard)
            ?? library.legacyPresentationMetadata(for: imageID)
        if let gallery {
            cropRect = gallery.cropNormalizedRect.cgRect
            aspectMode = gallery.aspectRatioMode
            zoomLevel = gallery.zoomLevel
            straightenDegrees = gallery.straightenDegrees
            rotationDegrees = gallery.rotationDegrees
            isMirroredHorizontally = gallery.isMirroredHorizontally
        } else {
            cropRect = CropGeometry.unitBounds
            aspectMode = .portrait
            zoomLevel = 1
            straightenDegrees = 0
            rotationDegrees = 0
            isMirroredHorizontally = false
        }
        hasUnsavedChanges = false
        suppressDirty = false
    }

    private func loadImage() async {
        if displayImage == nil {
            isLoading = true
        }
        didFail = false
        let id = imageID
        let rotation = rotationDegrees
        let mirrored = isMirroredHorizontally
        let straighten = straightenDegrees
        let data = library.cropWorkspaceData(for: id)
        let oriented: UIImage? = await Task.detached(priority: .userInitiated) { () -> UIImage? in
            guard let data,
                  let base = MobileImagePresentationCropping.decodeUIImage(from: data, maxPixelSize: 2400)
            else { return nil }
            var next = MobileImagePresentationCropping.rotated(base, degrees: rotation)
            if mirrored {
                next = MobileImagePresentationCropping.mirroredHorizontally(next)
            }
            return MobileImagePresentationCropping.straightened(next, degrees: straighten)
        }.value

        if let oriented {
            displayImage = oriented
            imagePixelSize = oriented.size
            isLoading = false
            didFail = false
        } else {
            didFail = true
            isLoading = false
            if displayImage == nil {
                displayImage = nil
            }
        }
    }

    private func applyAspectMode(_ mode: CropAspectRatioMode) {
        let size = imagePixelSize ?? displayImage?.size ?? CGSize(width: 1, height: 1)
        if let ratio = mode.fixedAspectRatio {
            let normalized = CropGeometry.normalizedAspect(visualAspect: ratio, imageSize: size)
            cropRect = CropGeometry.matchingAspect(cropRect, aspectRatio: normalized)
        } else if mode == .original {
            cropRect = CropGeometry.unitBounds
        }
    }

    private func saveCrop() {
        let sharedRotation = rotationDegrees
        let sharedMirror = isMirroredHorizontally
        let sharedStraighten = straightenDegrees
        let sharedZoom = zoomLevel
        let rect = NormalizedCropRect(cropRect)
        let items = ImagePresentationContext.allCases.map { context in
            ImagePresentationMetadata(
                sourceImageID: imageID,
                cropNormalizedRect: rect,
                aspectRatioMode: aspectMode,
                zoomLevel: sharedZoom,
                rotationDegrees: sharedRotation,
                straightenDegrees: sharedStraighten,
                isMirroredHorizontally: sharedMirror,
                contextID: context.rawValue
            )
        }
        library.savePresentationMetadata(items)
        hasUnsavedChanges = false
        dismiss()
    }

    private func resetCrop() {
        suppressDirty = true
        cropRect = CropGeometry.unitBounds
        aspectMode = .portrait
        zoomLevel = 1
        straightenDegrees = 0
        rotationDegrees = 0
        isMirroredHorizontally = false
        library.resetPresentationMetadata(for: imageID)
        hasUnsavedChanges = false
        suppressDirty = false
        Task { await loadImage() }
    }

    private func rotateClockwise() {
        rotationDegrees = ImagePresentationMetadata.normalizedRotation(rotationDegrees + 90)
        cropRect = NormalizedCropRect(cropRect).rotatedClockwise90().cgRect
        markDirty()
        Task { await loadImage() }
    }

    private func mirrorHorizontally() {
        isMirroredHorizontally.toggle()
        cropRect = NormalizedCropRect(cropRect).mirroredHorizontally().cgRect
        markDirty()
        Task { await loadImage() }
    }

    private func markDirty() {
        if suppressDirty { return }
        hasUnsavedChanges = true
    }
}
