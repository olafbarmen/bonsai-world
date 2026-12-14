//
//  ShapingTreePhotoPicker.swift
//  Bonsai World
//
//  In-app picker for photos already on the tree — no Finder.
//

import SwiftUI

struct ShapingTreePhotoPicker: View {
    let treeID: UUID
    var title: String = "Tree Photos"
    var emptyMessage: String = "Add a photo to this tree first."
    /// When embedded (e.g. sketch flow), selection should not dismiss the parent sheet.
    var dismissOnSelect: Bool = true
    var onCancel: (() -> Void)?
    let onSelect: (UUID) -> Void

    @Environment(TreeService.self) private var treeService
    @Environment(ImageService.self) private var imageService
    @Environment(\.dismiss) private var dismiss

    private var galleryIDs: [UUID] {
        treeService.getTree(id: treeID)?.imageIDs ?? []
    }

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            HStack {
                Text(title)
                    .font(FaloTypography.headline)
                Spacer()
                Button("Cancel") {
                    if let onCancel {
                        onCancel()
                    } else {
                        dismiss()
                    }
                }
                .keyboardShortcut(.cancelAction)
            }

            if galleryIDs.isEmpty {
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
                        ForEach(galleryIDs, id: \.self) { imageID in
                            Button {
                                onSelect(imageID)
                                if dismissOnSelect {
                                    dismiss()
                                }
                            } label: {
                                TreeListThumbnail(
                                    imageID: imageID,
                                    imageService: imageService,
                                    width: 96,
                                    height: 128
                                )
                            }
                            .buttonStyle(.plain)
                            .help("Use this tree photo")
                            .accessibilityLabel("Tree photo")
                        }
                    }
                }
            }
        }
        .padding(FaloSpacing.large)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BonsaiWorldColors.canvas)
    }
}
