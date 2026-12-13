//
//  MobileCropCanvasView.swift
//  Bonsai World
//
//  Movable / resizable crop frame over the presentation image. Pinch to zoom.
//

import SwiftUI
import UIKit

struct MobileCropCanvasView: View {
    let displayImage: UIImage?
    @Binding var cropRect: CGRect
    @Binding var aspectMode: CropAspectRatioMode
    @Binding var zoomLevel: Double
    var lockedNormalizedAspect: CGFloat? = nil
    var imagePixelSize: CGSize?

    @State private var activeHandle: CropHandle?
    @State private var dragStartRect: CGRect = .zero
    @State private var imagePan: CGSize = .zero
    @State private var panDragStart: CGSize = .zero
    @State private var isPanningImage = false
    @GestureState private var magnifyBy: CGFloat = 1

    private let handleVisualSize: CGFloat = 14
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
                imageSize: imagePixelSize ?? displayImage?.size,
                zoom: effectiveZoom
            )
            let imageFrame = baseFrame.offsetBy(dx: imagePan.width, dy: imagePan.height)

            ZStack {
                Color.black.opacity(0.92)

                if let displayImage {
                    Image(uiImage: displayImage)
                        .resizable()
                        .scaledToFit()
                        .frame(width: imageFrame.width, height: imageFrame.height)
                        .position(x: imageFrame.midX, y: imageFrame.midY)

                    cropOverlay(imageFrame: imageFrame)
                } else {
                    ProgressView()
                        .tint(.white)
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
        let frame = fittedImageFrame(
            in: containerSize,
            imageSize: imagePixelSize ?? displayImage?.size,
            zoom: effectiveZoom
        )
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
            MobileCropDimmingOverlay(container: imageFrame, crop: cropViewRect)

            Color.clear
                .frame(width: bodyWidth, height: bodyHeight)
                .contentShape(Rectangle())
                .position(x: cropViewRect.midX, y: cropViewRect.midY)
                .gesture(bodyDragGesture(imageFrame: imageFrame))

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
}

private struct MobileCropDimmingOverlay: View {
    let container: CGRect
    let crop: CGRect

    var body: some View {
        Canvas { context, _ in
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
