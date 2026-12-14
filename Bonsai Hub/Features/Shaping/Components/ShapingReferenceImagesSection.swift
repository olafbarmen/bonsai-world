//
//  ShapingReferenceImagesSection.swift
//  Bonsai World
//
//  Reference image strip for Vision or a Shaping area — picks from the tree gallery.
//

import AppKit
import SwiftUI

struct ShapingReferenceImagesSection: View {
    let treeID: UUID
    @Binding var imageIDs: [UUID]
    var showsTitle: Bool = true
    var helperText: String?

    @Environment(ImageService.self) private var imageService
    @Environment(TreeService.self) private var treeService
    @Environment(\.openWindow) private var openWindow

    @State private var showTreePhotoPicker = false
    @State private var showSketchFlow = false
    @State private var sketchInitialImageID: UUID?
    @State private var pendingDeleteID: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            if showsTitle {
                Text("Reference Images")
                    .font(FaloCardTypography.fieldLabel)
                    .foregroundStyle(.secondary)
            }

            if let helperText {
                Text(helperText)
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
            }

            if imageIDs.isEmpty {
                Text("No Reference Images yet.")
                    .font(FaloCardTypography.fieldValue)
                    .foregroundStyle(.secondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: FaloSpacing.small) {
                        ForEach(imageIDs, id: \.self) { imageID in
                            TreeListThumbnail(imageID: imageID, imageService: imageService) {
                                openReferenceImage(imageID)
                            }
                            .contextMenu {
                                Button("Draw on This Photo") {
                                    sketchInitialImageID = imageID
                                    showSketchFlow = true
                                }
                                if isShapingSketch(imageID) {
                                    Button("Delete This Photo", role: .destructive) {
                                        pendingDeleteID = imageID
                                    }
                                }
                            }
                        }
                    }
                }
            }

            HStack(spacing: FaloSpacing.small) {
                Button {
                    showTreePhotoPicker = true
                } label: {
                    Label("Add Photo", systemImage: "plus")
                }
                .buttonStyle(.bordered)
                .fixedSize(horizontal: true, vertical: false)
                .accessibilityLabel("Add Photo")

                Button {
                    sketchInitialImageID = nil
                    showSketchFlow = true
                } label: {
                    Label("Draw on Tree Photo", systemImage: "pencil.tip.crop.circle")
                }
                .buttonStyle(.bordered)
                .fixedSize(horizontal: true, vertical: false)
                .accessibilityLabel("Draw on Tree Photo")
            }
        }
        .sheet(isPresented: $showTreePhotoPicker) {
            ShapingTreePhotoPicker(
                treeID: treeID,
                title: "Add Tree Photo",
                emptyMessage: "Add a photo to this tree first, then link it here."
            ) { imageID in
                guard !imageIDs.contains(imageID) else { return }
                imageIDs.append(imageID)
            }
        }
        .sheet(isPresented: $showSketchFlow, onDismiss: {
            sketchInitialImageID = nil
        }) {
            ShapingSketchFlow(
                treeID: treeID,
                referenceImageIDs: $imageIDs,
                initialImageID: sketchInitialImageID,
                onSavedToTree: { _ in }
            )
            .frame(
                minWidth: max((NSScreen.main?.visibleFrame.width ?? 1100) - 40, 900),
                minHeight: max((NSScreen.main?.visibleFrame.height ?? 700) - 40, 640)
            )
        }
        .confirmationDialog(
            "Are you sure you will delete this photo?",
            isPresented: Binding(
                get: { pendingDeleteID != nil },
                set: { if !$0 { pendingDeleteID = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete This Photo", role: .destructive) {
                if let id = pendingDeleteID {
                    Task { await deletePhoto(id) }
                }
                pendingDeleteID = nil
            }
            Button("Cancel", role: .cancel) {
                pendingDeleteID = nil
            }
        }
    }

    private func openReferenceImage(_ imageID: UUID) {
        guard !imageIDs.isEmpty else { return }
        let context = TreeImageViewerContext(
            treeID: treeID,
            imageIDs: imageIDs,
            selectedImageID: imageID,
            displayContext: .galleryCard,
            allowsDelete: isShapingSketch(imageID)
        )
        openWindow(id: TreeImageViewerContext.windowID, value: context)
    }

    /// Tree gallery originals stay on the tree; only sketch-only catalog photos may be deleted here.
    private func isShapingSketch(_ imageID: UUID) -> Bool {
        let treeIDs = treeService.getTree(id: treeID)?.imageIDs ?? []
        return !treeIDs.contains(imageID)
    }

    @MainActor
    private func deletePhoto(_ imageID: UUID) async {
        guard isShapingSketch(imageID) else {
            imageIDs.removeAll { $0 == imageID }
            return
        }
        imageIDs.removeAll { $0 == imageID }
        try? treeService.detachImageEverywhere(treeID: treeID, imageID: imageID)
        try? await imageService.deletePhoto(id: imageID)
    }
}
