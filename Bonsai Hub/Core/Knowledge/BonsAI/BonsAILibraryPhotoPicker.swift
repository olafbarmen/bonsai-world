//
//  BonsAILibraryPhotoPicker.swift
//  Bonsai World
//
//  Add photo for BonsAI: tree gallery when the dialog has a tree,
//  otherwise Media → Images. External pick (Finder / Photos) is secondary.
//

import SwiftUI

struct BonsAILibraryPhotoPicker: View {
    /// When set and the tree has photos, show that gallery. Otherwise Images catalog.
    var treeID: UUID?
    let onSelectJPEG: (Data) -> Void
    let onPickExternal: () -> Void

    @Environment(\.dismiss) private var dismiss

    #if os(macOS)
    @Environment(TreeService.self) private var treeService
    @Environment(ImageService.self) private var imageService
    #else
    @Environment(DemoLibrary.self) private var library
    #endif

    @State private var isLoadingID: UUID?

    private var imageIDs: [UUID] {
        #if os(macOS)
        if let treeID, let tree = treeService.getTree(id: treeID), !tree.imageIDs.isEmpty {
            return tree.imageIDs
        }
        return imageService.allAssets()
            .sorted { lhs, rhs in
                if lhs.captureDate != rhs.captureDate {
                    return lhs.captureDate > rhs.captureDate
                }
                return lhs.id.uuidString > rhs.id.uuidString
            }
            .map(\.id)
        #else
        if let treeID, let tree = library.tree(id: treeID), !tree.imageIDs.isEmpty {
            return tree.imageIDs
        }
        return library.orderedImageAssets.map(\.id)
        #endif
    }

    private var usesTreeGallery: Bool {
        #if os(macOS)
        guard let treeID, let tree = treeService.getTree(id: treeID) else { return false }
        return !tree.imageIDs.isEmpty
        #else
        guard let treeID, let tree = library.tree(id: treeID) else { return false }
        return !tree.imageIDs.isEmpty
        #endif
    }

    private var title: String {
        usesTreeGallery ? "Tree Photos" : "Images"
    }

    private var emptyMessage: String {
        #if os(macOS)
        let external = "From Finder"
        #else
        let external = "From Photos"
        #endif
        if treeID != nil {
            return "This tree has no photos yet. Add one on the tree, or choose \(external)."
        }
        return "No photos in Images yet. Choose \(external) to add one."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            HStack {
                Text(title)
                    .font(FaloTypography.headline)
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }

            if imageIDs.isEmpty {
                Text(emptyMessage)
                    .font(FaloTypography.body)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 96), spacing: FaloSpacing.small)],
                        spacing: FaloSpacing.small
                    ) {
                        ForEach(imageIDs, id: \.self) { imageID in
                            Button {
                                Task { await select(imageID) }
                            } label: {
                                ZStack {
                                    thumbnail(imageID)
                                    if isLoadingID == imageID {
                                        ProgressView()
                                            .padding(8)
                                            .background(.ultraThinMaterial, in: Circle())
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .disabled(isLoadingID != nil)
                            .accessibilityLabel("Library photo")
                        }
                    }
                }
            }

            Button {
                dismiss()
                onPickExternal()
            } label: {
                #if os(macOS)
                Label("From Finder…", systemImage: "folder")
                #else
                Label("From Photos…", systemImage: "photo.on.rectangle")
                #endif
            }
            .buttonStyle(.bordered)
        }
        .padding(FaloSpacing.large)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BonsaiWorldColors.canvas)
        #if os(iOS)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    @ViewBuilder
    private func thumbnail(_ imageID: UUID) -> some View {
        #if os(macOS)
        TreeListThumbnail(
            imageID: imageID,
            imageService: imageService,
            width: 96,
            height: 128
        )
        #else
        MobileAssetImage(imageID: imageID, style: .thumbnail)
        #endif
    }

    @MainActor
    private func select(_ imageID: UUID) async {
        isLoadingID = imageID
        defer { isLoadingID = nil }
        #if os(macOS)
        do {
            let data = try await imageService.loadOriginalData(for: imageID)
            guard let jpeg = BonsAIImageCodec.jpegThumbnail(from: data) else { return }
            onSelectJPEG(jpeg)
            dismiss()
        } catch {
            return
        }
        #else
        guard let data = library.jpegData(for: imageID),
              let jpeg = BonsAIImageCodec.jpegThumbnail(from: data)
        else { return }
        onSelectJPEG(jpeg)
        dismiss()
        #endif
    }
}
