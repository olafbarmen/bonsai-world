//
//  ShapingSketchEditor.swift
//  Bonsai World
//
//  Draw on a tree gallery photo → Images catalog + Shaping area link.
//

import AppKit
import SwiftUI

struct ShapingSketchFlow: View {
    let treeID: UUID
    @Binding var referenceImageIDs: [UUID]
    /// When set, skip the gallery picker and open this photo for more drawing.
    var initialImageID: UUID? = nil
    let onSavedToTree: (UUID) -> Void

    @Environment(ImageService.self) private var imageService
    @Environment(ImageImportService.self) private var imageImportService
    @Environment(TreeService.self) private var treeService
    @Environment(\.dismiss) private var dismiss

    @State private var baseImage: NSImage?
    @State private var sourceImageID: UUID?
    @State private var isLoading = false
    @State private var saveFailed = false
    @State private var didLoadInitial = false

    /// True when the opened photo is a shaping sketch (not a tree gallery original).
    private var canReplaceSource: Bool {
        guard let sourceImageID else { return false }
        guard referenceImageIDs.contains(sourceImageID) else { return false }
        let treeIDs = treeService.getTree(id: treeID)?.imageIDs ?? []
        return !treeIDs.contains(sourceImageID)
    }

    var body: some View {
        Group {
            if let baseImage {
                ShapingSketchCanvas(
                    baseImage: baseImage,
                    canReplace: canReplaceSource,
                    onCancel: { dismiss() },
                    onSave: { composite, mode in
                        Task { await save(composite, mode: mode) }
                    }
                )
            } else if isLoading {
                ProgressView("Loading photo…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ShapingTreePhotoPicker(
                    treeID: treeID,
                    title: "Draw on Tree Photo",
                    emptyMessage: "Add a photo to this tree first, then draw on it here.",
                    dismissOnSelect: false,
                    onCancel: { dismiss() }
                ) { imageID in
                    Task { await loadSource(imageID) }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BonsaiWorldColors.canvas)
        .alert("Couldn’t Save Sketch", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        }
        .task {
            guard !didLoadInitial, let initialImageID else { return }
            didLoadInitial = true
            await loadSource(initialImageID)
        }
    }

    @MainActor
    private func loadSource(_ imageID: UUID) async {
        isLoading = true
        defer { isLoading = false }
        do {
            baseImage = try await imageService.loadDisplayNSImage(
                for: imageID,
                context: .galleryCard,
                maxPixelSize: 2048
            )
            sourceImageID = imageID
        } catch {
            saveFailed = true
        }
    }

    @MainActor
    private func save(_ composite: NSImage, mode: ShapingSketchSaveMode) async {
        guard let jpeg = ShapingSketchRenderer.jpegData(from: composite) else {
            saveFailed = true
            return
        }
        let stamp = Date.now.formatted(.dateTime.year().month().day().hour().minute())
        do {
            let asset = try await imageImportService.importImage(
                data: jpeg,
                fileExtension: "jpg",
                fileName: "Shaping Sketch \(stamp).jpg",
                asPrimary: false
            )

            // Replace only deletes sketch-only photos — never a tree gallery original.
            if mode == .replace, let sourceImageID, canReplaceSource {
                referenceImageIDs.removeAll { $0 == sourceImageID }
                try? treeService.detachImageEverywhere(treeID: treeID, imageID: sourceImageID)
                try? await imageService.deletePhoto(id: sourceImageID)
            }

            if !referenceImageIDs.contains(asset.id) {
                referenceImageIDs.append(asset.id)
            }
            onSavedToTree(asset.id)
            dismiss()
        } catch {
            saveFailed = true
        }
    }
}

struct ShapingSketchCanvas: View {
    let baseImage: NSImage
    var canReplace: Bool = false
    let onCancel: () -> Void
    let onSave: (NSImage, ShapingSketchSaveMode) -> Void

    @State private var strokes: [ShapingSketchStroke] = []
    @State private var currentStroke: ShapingSketchStroke?
    @State private var ink: ShapingSketchInk = .red
    @State private var thickness: ShapingSketchThickness = .medium

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Sketch")
                    .font(FaloTypography.headline)
                Spacer()
                Button {
                    NSApp.keyWindow?.toggleFullScreen(nil)
                } label: {
                    Label("Full Screen", systemImage: "arrow.up.left.and.arrow.down.right")
                }
                .help("Show the photo full screen")
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                if canReplace {
                    Button("Save as New") {
                        commit(.saveAsNew)
                    }
                    .disabled(strokes.isEmpty)
                    Button("Save") {
                        commit(.replace)
                    }
                    .keyboardShortcut(.defaultAction)
                    .disabled(strokes.isEmpty)
                } else {
                    Button("Save") {
                        commit(.saveAsNew)
                    }
                    .keyboardShortcut(.defaultAction)
                    .disabled(strokes.isEmpty)
                }
            }
            .padding(FaloSpacing.medium)

            GeometryReader { geo in
                let fit = fittedImageRect(in: geo.size)
                ZStack {
                    Color.black
                    Image(nsImage: baseImage)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: fit.width, height: fit.height)
                        .overlay {
                            Canvas { context, _ in
                                drawStrokes(context: context, in: CGRect(origin: .zero, size: fit.size))
                            }
                            .frame(width: fit.width, height: fit.height)
                            .gesture(drawGesture(in: fit.size))
                        }
                        .position(x: geo.size.width / 2, y: geo.size.height / 2)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            controls
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BonsaiWorldColors.canvas)
    }

    private func commit(_ mode: ShapingSketchSaveMode) {
        guard let image = ShapingSketchRenderer.composite(base: baseImage, strokes: strokes) else { return }
        onSave(image, mode)
    }

    private var controls: some View {
        VStack(spacing: FaloSpacing.small) {
            HStack(spacing: FaloSpacing.small) {
                ForEach(ShapingSketchInk.allCases) { value in
                    Button {
                        ink = value
                    } label: {
                        Circle()
                            .fill(Color(red: value.red, green: value.green, blue: value.blue))
                            .frame(width: 22, height: 22)
                            .overlay {
                                Circle()
                                    .strokeBorder(
                                        ink == value ? BonsaiWorldColors.accent : BonsaiWorldColors.border,
                                        lineWidth: ink == value ? 2.5 : 1
                                    )
                            }
                    }
                    .buttonStyle(.plain)
                    .help(value.title)
                }
                Spacer(minLength: 0)
                Button {
                    if !strokes.isEmpty { strokes.removeLast() }
                } label: {
                    Label("Undo", systemImage: "arrow.uturn.backward")
                }
                .disabled(strokes.isEmpty)
            }

            Picker("Thickness", selection: $thickness) {
                ForEach(ShapingSketchThickness.allCases) { value in
                    Text(value.title).tag(value)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 320)
        }
        .padding(FaloSpacing.medium)
        .background(BonsaiWorldColors.surface)
    }

    private func fittedImageRect(in size: CGSize) -> CGRect {
        let imageSize = baseImage.size
        guard imageSize.width > 0, imageSize.height > 0, size.width > 0, size.height > 0 else {
            return .zero
        }
        let scale = min(size.width / imageSize.width, size.height / imageSize.height)
        let w = imageSize.width * scale
        let h = imageSize.height * scale
        return CGRect(x: (size.width - w) / 2, y: (size.height - h) / 2, width: w, height: h)
    }

    private func drawGesture(in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let point = ShapingSketchStroke.Point(
                    x: Double(value.location.x / max(size.width, 1)),
                    y: Double(value.location.y / max(size.height, 1))
                )
                if currentStroke == nil {
                    currentStroke = ShapingSketchStroke(ink: ink, thickness: thickness, points: [point])
                } else {
                    currentStroke?.points.append(point)
                }
            }
            .onEnded { _ in
                if let currentStroke, currentStroke.points.count > 1 {
                    strokes.append(currentStroke)
                }
                currentStroke = nil
            }
    }

    private func drawStrokes(context: GraphicsContext, in rect: CGRect) {
        var all = strokes
        if let currentStroke { all.append(currentStroke) }
        for stroke in all {
            guard stroke.points.count > 1 else { continue }
            var path = Path()
            let first = stroke.points[0]
            path.move(to: CGPoint(x: first.x * rect.width, y: first.y * rect.height))
            for point in stroke.points.dropFirst() {
                path.addLine(to: CGPoint(x: point.x * rect.width, y: point.y * rect.height))
            }
            context.stroke(
                path,
                with: .color(Color(red: stroke.ink.red, green: stroke.ink.green, blue: stroke.ink.blue)),
                style: StrokeStyle(
                    lineWidth: stroke.thickness.editorLineWidth,
                    lineCap: .round,
                    lineJoin: .round
                )
            )
        }
    }
}

enum ShapingSketchRenderer {
    /// Composites with an AppKit bitmap context (top-left, matches SwiftUI canvas).
    static func composite(base: NSImage, strokes: [ShapingSketchStroke]) -> NSImage? {
        guard let cgBase = cgImage(from: base) else { return nil }
        let width = cgBase.width
        let height = cgBase.height
        guard width > 0, height > 0 else { return nil }

        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: width,
            pixelsHigh: height,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return nil }
        rep.size = NSSize(width: width, height: height)

        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        guard let graphics = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.current = graphics

        let bounds = NSRect(x: 0, y: 0, width: width, height: height)
        // Bitmap contexts are flipped (y down) — same as SwiftUI stroke space.
        NSImage(cgImage: cgBase, size: bounds.size).draw(
            in: bounds,
            from: .zero,
            operation: .copy,
            fraction: 1,
            respectFlipped: true,
            hints: [.interpolation: NSNumber(value: NSImageInterpolation.high.rawValue)]
        )

        let ctx = graphics.cgContext
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        let shortSide = CGFloat(min(width, height))
        let w = CGFloat(width)
        let h = CGFloat(height)
        for stroke in strokes {
            guard stroke.points.count > 1 else { continue }
            ctx.setStrokeColor(
                CGColor(
                    srgbRed: stroke.ink.red,
                    green: stroke.ink.green,
                    blue: stroke.ink.blue,
                    alpha: 1
                )
            )
            ctx.setLineWidth(stroke.thickness.normalizedWidth * shortSide)
            ctx.beginPath()
            let first = stroke.points[0]
            ctx.move(to: CGPoint(x: first.x * w, y: first.y * h))
            for point in stroke.points.dropFirst() {
                ctx.addLine(to: CGPoint(x: point.x * w, y: point.y * h))
            }
            ctx.strokePath()
        }

        let image = NSImage(size: bounds.size)
        image.addRepresentation(rep)
        return image
    }

    static func jpegData(from image: NSImage, quality: CGFloat = 0.92) -> Data? {
        if let rep = image.representations.compactMap({ $0 as? NSBitmapImageRep }).first {
            return rep.representation(using: .jpeg, properties: [.compressionFactor: quality])
        }
        guard let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff)
        else { return nil }
        return rep.representation(using: .jpeg, properties: [.compressionFactor: quality])
    }

    private static func cgImage(from image: NSImage) -> CGImage? {
        var rect = CGRect(origin: .zero, size: image.size)
        if let cg = image.cgImage(forProposedRect: &rect, context: nil, hints: nil) {
            return cg
        }
        guard let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff)
        else { return nil }
        return rep.cgImage
    }
}
