//
//  TreeImageViewerView.swift
//  Bonsai World
//
//  Dedicated Tree Image Viewer window — display crop, fit-to-window, zoom and pan.
//  Original file is never shown here; Crop in Media → Images is the original canvas.
//  ESC / Close dismisses; selection is owned by the opener (Tree Detail).
//

import AppKit
import SwiftUI

struct TreeImageViewerView: View {
    @Environment(ImageService.self) private var imageService
    @Environment(TreeService.self) private var treeService
    @Environment(\.dismiss) private var dismiss

    @State private var context: TreeImageViewerContext
    @State private var displayImage: Image?
    @State private var isLoading = true
    @State private var zoomMultiplier: CGFloat = 1.0
    @State private var accumulatedZoom: CGFloat = 1.0
    @State private var zoomResetTrigger = UUID()
    @State private var showDeleteConfirmation = false

    init(context: TreeImageViewerContext) {
        _context = State(initialValue: context)
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.92)
                .ignoresSafeArea()

            ZoomableImageCanvas(
                displayImage: displayImage,
                isLoading: isLoading,
                loadFailed: !isLoading && displayImage == nil,
                style: .viewer,
                contentPadding: FaloSpacing.large,
                resetTrigger: zoomResetTrigger,
                zoomMultiplier: $zoomMultiplier,
                accumulatedZoom: $accumulatedZoom
            )
        }
        .contextMenu {
            if context.allowsDelete {
                Button("Delete This Photo", role: .destructive) {
                    showDeleteConfirmation = true
                }
            }
        }
        .frame(minWidth: 640, minHeight: 480)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Close") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                .help("Close image viewer")
            }

            ToolbarItemGroup(placement: .primaryAction) {
                if context.allowsDelete {
                    Button("Delete This Photo", role: .destructive) {
                        showDeleteConfirmation = true
                    }
                    .help("Delete this photo from the tree")
                }

                Button {
                    ZoomableImageCanvas.zoomOut(&zoomMultiplier, &accumulatedZoom)
                } label: {
                    Image(systemName: "minus.magnifyingglass")
                }
                .help("Zoom out")
                .keyboardShortcut("-", modifiers: .command)
                .disabled(displayImage == nil || accumulatedZoom <= 1.0)

                Button {
                    ZoomableImageCanvas.reset(&zoomMultiplier, &accumulatedZoom)
                } label: {
                    Text(zoomPercentageLabel)
                        .monospacedDigit()
                }
                .help("Reset zoom")
                .keyboardShortcut("0", modifiers: .command)
                .disabled(displayImage == nil || accumulatedZoom == 1.0)

                Button {
                    ZoomableImageCanvas.zoomIn(&zoomMultiplier, &accumulatedZoom)
                } label: {
                    Image(systemName: "plus.magnifyingglass")
                }
                .help("Zoom in")
                .keyboardShortcut("=", modifiers: .command)
                .disabled(displayImage == nil || accumulatedZoom >= 8.0)
            }
        }
        .navigationTitle(navigationTitle)
        .onExitCommand {
            dismiss()
        }
        .confirmationDialog(
            "Are you sure you will delete this photo?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete This Photo", role: .destructive) {
                Task { await deleteSelectedPhoto() }
            }
            Button("Cancel", role: .cancel) {}
        }
        .task(id: "\(context.selectedImageID.uuidString)-\(context.displayContext.rawValue)-\(imageService.presentationRevision)") {
            await loadSelectedImage()
        }
    }

    private var navigationTitle: String {
        if let index = context.selectedIndex {
            return "Image \(index + 1) of \(context.imageIDs.count)"
        }
        return "Image"
    }

    private var zoomPercentageLabel: String {
        "\(Int((accumulatedZoom * 100).rounded()))%"
    }

    private func loadSelectedImage() async {
        isLoading = true
        displayImage = nil
        ZoomableImageCanvas.reset(&zoomMultiplier, &accumulatedZoom)
        zoomResetTrigger = UUID()
        defer { isLoading = false }

        do {
            let nsImage = try await imageService.loadDisplayNSImage(
                for: context.selectedImageID,
                context: context.displayContext
            )
            displayImage = Image(nsImage: nsImage)
        } catch {
            displayImage = nil
        }
    }

    @MainActor
    private func deleteSelectedPhoto() async {
        let id = context.selectedImageID
        try? treeService.detachImageEverywhere(treeID: context.treeID, imageID: id)
        try? await imageService.deletePhoto(id: id)
        context.imageIDs.removeAll { $0 == id }
        if context.imageIDs.isEmpty {
            dismiss()
            return
        }
        if let next = context.imageIDs.first {
            context.selectedImageID = next
            await loadSelectedImage()
        }
    }
}
