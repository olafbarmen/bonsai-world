//
//  CropWorkspaceCanvasView.swift
//  Bonsai World
//
//  Dominant crop surface — Original image with movable, resizable crop frame.
//  Zoom / pan for framing; free or locked aspect. Never modifies Original bytes.
//

import AppKit
import SwiftUI

struct CropWorkspaceCanvasView: View {
    let imageID: UUID
    @Binding var cropRect: CGRect
    @Binding var aspectMode: CropAspectRatioMode
    @Binding var zoomLevel: Double
    var hidesCropOverlay: Bool = false
    /// When set, resize handles keep this normalized width/height ratio.
    var lockedNormalizedAspect: CGFloat? = nil
    var rotationDegrees: Int = 0
    var isMirroredHorizontally: Bool = false
    var straightenDegrees: Double = 0

    @Environment(ImageService.self) private var imageService

    @State private var displayImage: Image?
    @State private var imagePixelSize: CGSize?
    @State private var isLoading = true
    @State private var didFail = false
    @State private var activeHandle: CropHandle?
    @State private var dragStartRect: CGRect = .zero
    @State private var imagePan: CGSize = .zero
    @State private var panDragStart: CGSize = .zero
    @State private var isPanningImage = false
    @GestureState private var magnifyBy: CGFloat = 1

    private let handleVisualSize: CGFloat = 12
    private let handleHitSize: CGFloat = 44
    private let minZoom: Double = 1
    private let maxZoom: Double = 5

    private var effectiveZoom: Double {
        min(maxZoom, max(minZoom, zoomLevel * Double(magnifyBy)))
    }

    var body: some View {
        GeometryReader { geometry in
            let baseFrame = fittedImageFrame(
                in: geometry.size,
                imageSize: imagePixelSize,
                zoom: effectiveZoom
            )
            let imageFrame = baseFrame.offsetBy(dx: imagePan.width, dy: imagePan.height)

            ZStack {
                CropCanvasBackground()

                if let displayImage {
                    displayImage
                        .resizable()
                        .scaledToFit()
                        .frame(width: imageFrame.width, height: imageFrame.height)
                        .position(x: imageFrame.midX, y: imageFrame.midY)

                    if !hidesCropOverlay {
                        cropOverlay(imageFrame: imageFrame)
                    }
                } else if isLoading {
                    ProgressView()
                        .controlSize(.large)
                } else if didFail {
                    ContentUnavailableView(
                        "Image Unavailable",
                        systemImage: "photo",
                        description: Text("The original file could not be loaded.")
                    )
                }
            }
            .clipped()
            .contentShape(Rectangle())
            .gesture(magnificationGesture)
            .simultaneousGesture(imagePanGesture(containerSize: geometry.size))
            .onChange(of: zoomLevel) { _, newValue in
                if newValue <= 1.01 {
                    imagePan = .zero
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: imageLoadToken) {
            await loadImage()
        }
        .help(effectiveZoom > 1.01
              ? "Drag empty area to pan · Pinch or use Zoom slider · Drag crop handles to frame"
              : "Drag crop to move · Drag handles to resize · Zoom in for finer framing")
    }

    private var imageLoadToken: String {
        let straightenKey = String(format: "%.1f", straightenDegrees)
        return "\(imageID.uuidString)-\(rotationDegrees)-\(isMirroredHorizontally)-\(straightenKey)"
    }

    private var magnificationGesture: some Gesture {
        MagnificationGesture()
            .updating($magnifyBy) { value, state, _ in
                state = value
            }
            .onEnded { value in
                zoomLevel = min(maxZoom, max(minZoom, zoomLevel * Double(value)))
            }
    }

    private func imagePanGesture(containerSize: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { value in
                guard effectiveZoom > 1.01, activeHandle == nil else { return }
                if !isPanningImage {
                    isPanningImage = true
                    panDragStart = imagePan
                }
                imagePan = CGSize(
                    width: panDragStart.width + value.translation.width,
                    height: panDragStart.height + value.translation.height
                )
                imagePan = clampedPan(imagePan, containerSize: containerSize)
            }
            .onEnded { _ in
                isPanningImage = false
            }
    }

    private func clampedPan(_ pan: CGSize, containerSize: CGSize) -> CGSize {
        let frame = fittedImageFrame(in: containerSize, imageSize: imagePixelSize, zoom: effectiveZoom)
        let maxX = max((frame.width - containerSize.width) / 2 + FaloSpacing.large, 0)
        let maxY = max((frame.height - containerSize.height) / 2 + FaloSpacing.large, 0)
        return CGSize(
            width: min(maxX, max(-maxX, pan.width)),
            height: min(maxY, max(-maxY, pan.height))
        )
    }

    @ViewBuilder
    private func cropOverlay(imageFrame: CGRect) -> some View {
        let cropViewRect = CropGeometry.viewRect(from: cropRect, in: imageFrame)
        let bodyWidth = max(cropViewRect.width - handleHitSize, 8)
        let bodyHeight = max(cropViewRect.height - handleHitSize, 8)

        ZStack {
            CropDimmingOverlay(container: imageFrame, crop: cropViewRect)

            Color.clear
                .frame(width: bodyWidth, height: bodyHeight)
                .contentShape(Rectangle())
                .position(x: cropViewRect.midX, y: cropViewRect.midY)
                .gesture(bodyDragGesture(imageFrame: imageFrame))
                .help("Drag to move crop")

            Rectangle()
                .strokeBorder(Color.white.opacity(0.95), lineWidth: 1.5)
                .frame(width: cropViewRect.width, height: cropViewRect.height)
                .position(x: cropViewRect.midX, y: cropViewRect.midY)
                .allowsHitTesting(false)

            ForEach(CropHandle.allCases.filter { $0 != .body }, id: \.self) { handle in
                handleView(for: handle, cropViewRect: cropViewRect, imageFrame: imageFrame)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func handleView(for handle: CropHandle, cropViewRect: CGRect, imageFrame: CGRect) -> some View {
        let point = handlePoint(for: handle, in: cropViewRect)
        let visual = handle.isCorner ? handleVisualSize : handleVisualSize - 2

        return Circle()
            .fill(Color.white)
            .overlay {
                Circle().strokeBorder(Color.black.opacity(0.35), lineWidth: 1)
            }
            .frame(width: visual, height: visual)
            .frame(width: handleHitSize, height: handleHitSize)
            .contentShape(Rectangle())
            .position(x: point.x, y: point.y)
            .help(handleHelp(for: handle))
            .highPriorityGesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { value in
                        if activeHandle == nil {
                            activeHandle = handle
                            dragStartRect = cropRect
                        }
                        guard activeHandle == handle else { return }
                        applyHandleDrag(
                            handle: handle,
                            translation: value.translation,
                            imageFrame: imageFrame,
                            startRect: dragStartRect
                        )
                    }
                    .onEnded { _ in
                        if activeHandle == handle {
                            activeHandle = nil
                            if aspectMode == .original {
                                aspectMode = .custom
                            }
                        }
                    }
            )
    }

    private func bodyDragGesture(imageFrame: CGRect) -> some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { value in
                if activeHandle == nil {
                    activeHandle = .body
                    dragStartRect = cropRect
                }
                guard activeHandle == .body else { return }
                let normalizedDelta = CGSize(
                    width: value.translation.width / max(imageFrame.width, 1),
                    height: value.translation.height / max(imageFrame.height, 1)
                )
                cropRect = CropGeometry.move(dragStartRect, by: normalizedDelta)
            }
            .onEnded { _ in
                if activeHandle == .body {
                    activeHandle = nil
                }
            }
    }

    private func handlePoint(for handle: CropHandle, in rect: CGRect) -> CGPoint {
        switch handle {
        case .topLeft: CGPoint(x: rect.minX, y: rect.minY)
        case .top: CGPoint(x: rect.midX, y: rect.minY)
        case .topRight: CGPoint(x: rect.maxX, y: rect.minY)
        case .right: CGPoint(x: rect.maxX, y: rect.midY)
        case .bottomRight: CGPoint(x: rect.maxX, y: rect.maxY)
        case .bottom: CGPoint(x: rect.midX, y: rect.maxY)
        case .bottomLeft: CGPoint(x: rect.minX, y: rect.maxY)
        case .left: CGPoint(x: rect.minX, y: rect.midY)
        case .body: CGPoint(x: rect.midX, y: rect.midY)
        }
    }

    private func handleHelp(for handle: CropHandle) -> String {
        switch handle {
        case .body: "Drag to move crop"
        default: lockedNormalizedAspect == nil
            ? "Drag to resize freely"
            : "Drag to resize (aspect locked)"
        }
    }

    private func applyHandleDrag(
        handle: CropHandle,
        translation: CGSize,
        imageFrame: CGRect,
        startRect: CGRect
    ) {
        let normalizedTranslation = CGSize(
            width: translation.width / max(imageFrame.width, 1),
            height: translation.height / max(imageFrame.height, 1)
        )
        cropRect = CropGeometry.resize(
            rect: startRect,
            handle: handle,
            translation: normalizedTranslation,
            aspectRatio: lockedNormalizedAspect
        )
    }

    private func fittedImageFrame(in containerSize: CGSize, imageSize: CGSize?, zoom: Double) -> CGRect {
        let inset = FaloSpacing.large
        let maxWidth = max(containerSize.width - inset * 2, 1)
        let maxHeight = max(containerSize.height - inset * 2, 1)

        guard let imageSize, imageSize.width > 0, imageSize.height > 0 else {
            return CGRect(
                x: (containerSize.width - maxWidth) / 2,
                y: (containerSize.height - maxHeight) / 2,
                width: maxWidth,
                height: maxHeight
            )
        }

        let fitScale = min(maxWidth / imageSize.width, maxHeight / imageSize.height)
        let scale = fitScale * zoom
        let width = imageSize.width * scale
        let height = imageSize.height * scale
        return CGRect(
            x: (containerSize.width - width) / 2,
            y: (containerSize.height - height) / 2,
            width: width,
            height: height
        )
    }

    private func loadImage() async {
        if displayImage == nil {
            isLoading = true
        }
        didFail = false

        do {
            let nsImage = try await imageService.loadCropWorkspaceNSImage(for: imageID)
            // Downscale for canvas responsiveness — crop math stays normalized 0…1.
            let base = downscaled(nsImage, maxDimension: 2400)
            var oriented = ImagePresentationCropping.rotated(base, degrees: rotationDegrees)
            if isMirroredHorizontally {
                oriented = ImagePresentationCropping.mirroredHorizontally(oriented)
            }
            oriented = ImagePresentationCropping.straightened(oriented, degrees: straightenDegrees)
            imagePixelSize = oriented.size
            displayImage = Image(nsImage: oriented)
            isLoading = false
        } catch {
            didFail = true
            isLoading = false
            displayImage = nil
        }
    }

    private func downscaled(_ image: NSImage, maxDimension: CGFloat) -> NSImage {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > maxDimension, longest > 0 else { return image }
        let scale = maxDimension / longest
        let target = NSSize(width: size.width * scale, height: size.height * scale)
        let copy = NSImage(size: target)
        copy.lockFocus()
        NSGraphicsContext.current?.imageInterpolation = .high
        image.draw(
            in: NSRect(origin: .zero, size: target),
            from: NSRect(origin: .zero, size: size),
            operation: .copy,
            fraction: 1
        )
        copy.unlockFocus()
        return copy
    }
}

// MARK: - Overlay

private struct CropCanvasBackground: View {
    var body: some View {
        Color(nsColor: .controlBackgroundColor)
            .overlay { Color.primary.opacity(0.02) }
            .ignoresSafeArea()
    }
}

private struct CropDimmingOverlay: View {
    let container: CGRect
    let crop: CGRect

    var body: some View {
        Canvas { context, size in
            var path = Path()
            path.addRect(container)
            path.addRect(crop)
            context.fill(
                path,
                with: .color(.black.opacity(0.52)),
                style: FillStyle(eoFill: true, antialiased: true)
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
    }
}
