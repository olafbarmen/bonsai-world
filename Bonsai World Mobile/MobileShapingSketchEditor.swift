//
//  MobileShapingSketchEditor.swift
//  Bonsai World
//
//  Draw on a tree gallery photo → new tree image + Shaping area link.
//

import SwiftUI
import UIKit

// MARK: - Entry from Shaping area

struct MobileShapingSketchFlow: View {
    let treeID: UUID
    let area: ShapingAreaID
    @Binding var referenceImageIDs: [UUID]
    /// When set, skip the gallery picker and open this photo for more drawing.
    var initialImageID: UUID? = nil

    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State private var selectedSourceID: UUID?
    @State private var baseImage: UIImage?
    @State private var isLoading = false
    @State private var saveFailed = false
    @State private var didLoadInitial = false

    private var tree: Tree? { library.tree(id: treeID) }
    private var galleryIDs: [UUID] { tree?.imageIDs ?? [] }

    /// True when the opened photo is a shaping sketch (not a tree gallery original).
    private var canReplaceSource: Bool {
        guard let selectedSourceID else { return false }
        guard referenceImageIDs.contains(selectedSourceID) else { return false }
        return !galleryIDs.contains(selectedSourceID)
    }

    var body: some View {
        Group {
            if let baseImage {
                MobileShapingSketchCanvas(
                    baseImage: baseImage,
                    canReplace: canReplaceSource,
                    onCancel: { dismiss() },
                    onSave: { composite, mode in
                        save(composite, mode: mode)
                    }
                )
            } else if isLoading {
                ProgressView("Loading photo…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(BonsaiWorldColors.canvas)
            } else {
                picker
            }
        }
        .preferredColorScheme(.light)
        .task {
            guard !didLoadInitial, let initialImageID else { return }
            didLoadInitial = true
            await loadSource(initialImageID)
        }
        .alert("Couldn’t Save Sketch", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        }
    }

    private var picker: some View {
        NavigationStack {
            Group {
                if galleryIDs.isEmpty {
                    ContentUnavailableView(
                        "No Tree Photos",
                        systemImage: "photo",
                        description: Text("Add a photo to this tree first, then draw on it here.")
                    )
                } else {
                    ScrollView {
                        LazyVGrid(
                            columns: [GridItem(.adaptive(minimum: 100), spacing: FaloSpacing.small)],
                            spacing: FaloSpacing.small
                        ) {
                            ForEach(galleryIDs, id: \.self) { imageID in
                                Button {
                                    Task { await loadSource(imageID) }
                                } label: {
                                    MobileTreeImage(tree: tree!, imageID: imageID, style: .thumbnail)
                                        .overlay {
                                            if isLoading, selectedSourceID == imageID {
                                                ProgressView()
                                                    .padding(8)
                                                    .background(.ultraThinMaterial, in: Circle())
                                            }
                                        }
                                }
                                .buttonStyle(.plain)
                                .disabled(isLoading)
                                .accessibilityLabel("Tree photo")
                            }
                        }
                        .padding(FaloSpacing.medium)
                    }
                    .background(BonsaiWorldColors.canvas)
                }
            }
            .navigationTitle("Draw on Tree Photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
    }

    @MainActor
    private func loadSource(_ imageID: UUID) async {
        selectedSourceID = imageID
        isLoading = true
        defer { isLoading = false }
        guard let data = library.jpegData(for: imageID), let image = UIImage(data: data) else {
            return
        }
        baseImage = image
    }

    private func save(_ composite: UIImage, mode: ShapingSketchSaveMode) {
        guard let jpeg = composite.jpegData(compressionQuality: 0.92) else {
            saveFailed = true
            return
        }
        let width = Int(composite.size.width * composite.scale)
        let height = Int(composite.size.height * composite.scale)
        let stamp = Date.now.formatted(.dateTime.year().month().day().hour().minute())
        guard let asset = library.addShapingSketchPhoto(
            treeID: treeID,
            area: area,
            jpegData: jpeg,
            width: max(width, 1),
            height: max(height, 1),
            fileName: "Shaping Sketch \(stamp).jpg"
        ) else {
            saveFailed = true
            return
        }
        // Replace only deletes sketch-only photos — never a tree gallery original.
        if mode == .replace, let selectedSourceID, canReplaceSource {
            referenceImageIDs.removeAll { $0 == selectedSourceID }
            library.detachShapingSketchPhoto(treeID: treeID, imageID: selectedSourceID)
        }
        if !referenceImageIDs.contains(asset.id) {
            referenceImageIDs.append(asset.id)
        }
        dismiss()
    }
}

// MARK: - Canvas

struct MobileShapingSketchCanvas: View {
    let baseImage: UIImage
    var canReplace: Bool = false
    let onCancel: () -> Void
    let onSave: (UIImage, ShapingSketchSaveMode) -> Void

    @State private var strokes: [ShapingSketchStroke] = []
    @State private var currentStroke: ShapingSketchStroke?
    @State private var ink: ShapingSketchInk = .red
    @State private var thickness: ShapingSketchThickness = .medium
    @State private var canvasSize: CGSize = .zero

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                GeometryReader { geo in
                    let fit = fittedImageRect(in: geo.size)
                    ZStack {
                        Color.black.opacity(0.08)
                        Image(uiImage: baseImage)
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
                    .onAppear { canvasSize = fit.size }
                    .onChange(of: geo.size) { _, newSize in
                        canvasSize = fittedImageRect(in: newSize).size
                    }
                }

                controls
            }
            .background(BonsaiWorldColors.canvas)
            .navigationTitle("Sketch")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
                if canReplace {
                    ToolbarItem(placement: .confirmationAction) {
                        Menu {
                            Button("Save") { commit(.replace) }
                            Button("Save as New") { commit(.saveAsNew) }
                        } label: {
                            Text("Save")
                                .fontWeight(.semibold)
                        }
                        .disabled(strokes.isEmpty)
                    }
                } else {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") { commit(.saveAsNew) }
                            .fontWeight(.semibold)
                            .disabled(strokes.isEmpty)
                    }
                }
            }
            .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .tint(BonsaiWorldColors.accent)
        }
    }

    private func commit(_ mode: ShapingSketchSaveMode) {
        guard let image = MobileShapingSketchRenderer.composite(base: baseImage, strokes: strokes) else { return }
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
                            .frame(width: 28, height: 28)
                            .overlay {
                                Circle()
                                    .strokeBorder(
                                        ink == value ? BonsaiWorldColors.accent : BonsaiWorldColors.border,
                                        lineWidth: ink == value ? 2.5 : 1
                                    )
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(value.title)
                    .accessibilityAddTraits(ink == value ? .isSelected : [])
                }
                Spacer(minLength: 0)
                Button {
                    if !strokes.isEmpty { strokes.removeLast() }
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
                .disabled(strokes.isEmpty)
                .accessibilityLabel("Undo stroke")
            }

            Picker("Thickness", selection: $thickness) {
                ForEach(ShapingSketchThickness.allCases) { value in
                    Text(value.title).tag(value)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("Thickness")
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

// MARK: - Flatten

enum MobileShapingSketchRenderer {
    static func composite(base: UIImage, strokes: [ShapingSketchStroke]) -> UIImage? {
        let size = base.size
        guard size.width > 0, size.height > 0 else { return nil }
        let format = UIGraphicsImageRendererFormat()
        format.scale = base.scale
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { ctx in
            base.draw(in: CGRect(origin: .zero, size: size))
            let cg = ctx.cgContext
            cg.setLineCap(.round)
            cg.setLineJoin(.round)
            let shortSide = min(size.width, size.height)
            for stroke in strokes {
                guard stroke.points.count > 1 else { continue }
                cg.setStrokeColor(
                    UIColor(
                        red: stroke.ink.red,
                        green: stroke.ink.green,
                        blue: stroke.ink.blue,
                        alpha: 1
                    ).cgColor
                )
                cg.setLineWidth(stroke.thickness.normalizedWidth * shortSide)
                cg.beginPath()
                let first = stroke.points[0]
                cg.move(to: CGPoint(x: first.x * size.width, y: first.y * size.height))
                for point in stroke.points.dropFirst() {
                    cg.addLine(to: CGPoint(x: point.x * size.width, y: point.y * size.height))
                }
                cg.strokePath()
            }
        }
    }
}
