//
//  TreePhotoManagerSection.swift
//  Bonsai World
//
//  Tree Detail photos — Primary image with filmstrip directly underneath
//  (column 0). Horizontal scroll when there are many thumbnails so columns
//  1–2 can start at the top of the card grid.
//

import AppKit
import SwiftUI

struct TreePhotoManagerSection: View {
    /// Legacy height hint for compatibility shells.
    static let defaultFixedHeight: CGFloat = 320

    /// Portrait Primary Image container (mild 3:4 — trees are taller than wide).
    private static let defaultMainAspectRatio: CGFloat = GalleryLayout.imageAspectRatio
    private static let thumbnailWidth: CGFloat = 48
    private static let thumbnailHeight: CGFloat = 64
    private static let filmstripItemWidth: CGFloat = 64
    /// Cap filmstrip height so a long gallery scrolls instead of pushing cards down.
    private static let filmstripMaxHeight: CGFloat = 120

    let treeID: UUID
    let imageIDs: [UUID]
    let primaryImageID: UUID?
    /// Resolved Photo Names for filmstrip (id → display name).
    let photoNames: [UUID: String]
    /// Resolved Capture Dates for filmstrip (id → date).
    let captureDates: [UUID: Date]
    @Binding var selectedImageID: UUID?
    var isEditing: Bool = false
    /// When false, only the primary preview is shown (Overview presence column).
    var showsFilmstrip: Bool = true
    /// Overview: single-click opens Media → Images for this tree (inspector + grid).
    var onOpenAllPhotos: (() -> Void)? = nil
    /// Width÷height for the main preview. Higher = shorter. Nil uses the default portrait ratio.
    var mainAspectRatio: CGFloat? = nil
    /// When set, the main preview scales to fit within this height (aspect preserved).
    var previewMaxHeight: CGFloat? = nil
    var onAddImage: () -> Void = {}
    /// Finder / Photos drag-and-drop of one or more images (Edit only).
    var onDropImageFiles: (([ImageDropSource]) -> Void)? = nil
    var onSelectImage: (UUID) -> Void = { _ in }
    var onSetPrimary: (UUID) -> Void = { _ in }
    var onUpdatePhotoMetadata: (UUID, String, Date) -> Void = { _, _, _ in }
    var onDeletePhoto: (UUID) -> Void = { _ in }
    /// Current inventory pot, shown on the Pot line inside the photo box.
    var assignedPotName: String? = nil
    var assignedPotImageID: UUID? = nil
    var onOpenAssignedPot: (() -> Void)? = nil

    private var resolvedMainAspectRatio: CGFloat {
        mainAspectRatio ?? Self.defaultMainAspectRatio
    }

    @Environment(ImageService.self) private var imageService
    @Environment(\.openWindow) private var openWindow

    @State private var mainImage: Image?
    /// True while the main preview load is in flight — avoids an endless spinner on failure.
    @State private var isLoadingMain = false
    @State private var thumbnails: [UUID: Image] = [:]
    @State private var infoPhotoID: UUID?
    @State private var infoName: String = ""
    @State private var infoCaptureDate: Date = .now
    @State private var deleteTargetID: UUID?
    /// When dismissing Photo Information to show delete confirmation, skip metadata commit.
    @State private var suppressInfoCommitOnDismiss = false
    @State private var isDropTargeted = false

    var body: some View {
        let _ = imageService.presentationRevision
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            mainPreview
            if showsFilmstrip {
                filmstrip
            }
        }
        .bonsaiImageFileDrop(
            isEnabled: isEditing && onDropImageFiles != nil,
            isTargeted: $isDropTargeted
        ) { urls in
            onDropImageFiles?(urls)
        }
        .overlay {
            if isDropTargeted {
                RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous)
                    .strokeBorder(BonsaiWorldColors.accent, style: StrokeStyle(lineWidth: 2, dash: [7, 4]))
                    .background(
                        RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous)
                            .fill(BonsaiWorldColors.accentSubtle.opacity(0.35))
                    )
                    .allowsHitTesting(false)
            }
        }
        .task(id: imageIDs) {
            await loadThumbnails()
        }
        .task(id: "\(treeID.uuidString)-\(selectedImageID?.uuidString ?? "nil")") {
            await loadMainImage()
        }
        .onChange(of: treeID) { _, _ in
            // Drop the previous tree's pixels immediately — async reload must not win a race.
            mainImage = nil
            isLoadingMain = false
            thumbnails = [:]
        }
        .onChange(of: imageService.presentationRevision) { _, _ in
            thumbnails = [:]
            Task {
                await loadThumbnails()
                await loadMainImage()
            }
        }
        .sheet(isPresented: Binding(
            get: { infoPhotoID != nil },
            set: { presented in
                guard !presented else { return }
                // Already cleared programmatically (e.g. Delete → confirm).
                guard infoPhotoID != nil else { return }
                dismissPhotoInformation(commitEdits: !suppressInfoCommitOnDismiss)
            }
        )) {
            photoInformationSheet
        }
        .confirmationDialog(
            "Delete photo?",
            isPresented: Binding(
                get: { deleteTargetID != nil },
                set: { if !$0 { deleteTargetID = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let deleteTargetID {
                    onDeletePhoto(deleteTargetID)
                }
                deleteTargetID = nil
            }
            Button("Cancel", role: .cancel) {
                deleteTargetID = nil
            }
        } message: {
            Text("This photo will be removed from the tree.")
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Tree photos")
    }

    // MARK: - Filmstrip

    private var filmstrip: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView(.horizontal, showsIndicators: true) {
                HStack(alignment: .top, spacing: FaloSpacing.small) {
                    ForEach(imageIDs, id: \.self) { imageID in
                        filmstripItem(imageID)
                    }
                }
                .padding(.horizontal, FaloSpacing.small)
                .padding(.vertical, FaloSpacing.small)
            }
            .frame(maxHeight: Self.filmstripMaxHeight)
            .faloScrollSurface()

            if let assignedPotName {
                TreeAssignedPotLine(
                    name: assignedPotName,
                    imageID: assignedPotImageID,
                    onOpen: { onOpenAssignedPot?() }
                )
                .padding(.horizontal, FaloSpacing.small)
                .padding(.bottom, FaloSpacing.small)
            }

            if isEditing {
                addImageButton
                    .padding(.horizontal, FaloSpacing.small)
                    .padding(.bottom, FaloSpacing.small)
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background {
            RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous)
                .fill(Color.primary.opacity(0.03))
        }
        .overlay {
            RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
        }
        .clipShape(RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous))
    }

    private func filmstripItem(_ imageID: UUID) -> some View {
        let isSelected = selectedImageID == imageID
        let isPrimary = primaryImageID == imageID
        let name = photoNames[imageID] ?? imageService.photoName(for: imageID)
        let capture = captureDates[imageID] ?? imageService.captureDate(for: imageID)
        let dateLabel = ImageAsset.displayCaptureDate(capture)

        return VStack(spacing: FaloSpacing.xSmall) {
            ZStack(alignment: .topTrailing) {
                ZStack {
                    RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous)
                        .fill(Color.primary.opacity(0.04))

                    if let thumb = thumbnails[imageID] {
                        Color.clear
                            .overlay {
                                thumb
                                    .resizable()
                                    .scaledToFill()
                            }
                    } else {
                        Image(systemName: "photo")
                            .font(.system(size: 14, weight: .regular))
                            .foregroundStyle(.tertiary)
                    }
                }
                .frame(width: Self.thumbnailWidth, height: Self.thumbnailHeight)
                .clipShape(RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous)
                        .strokeBorder(
                            isSelected ? BonsaiWorldColors.accent : BonsaiWorldColors.border,
                            lineWidth: isSelected ? 2 : 1
                        )
                }

                if isPrimary {
                    Image(systemName: "star.fill")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.accent)
                        .padding(2)
                        .background(Circle().fill(Color.black.opacity(0.35)))
                        .offset(x: 3, y: -3)
                        .accessibilityLabel("Primary photo")
                }
            }

            Text(name)
                .font(FaloTypography.caption)
                .foregroundStyle(isSelected ? .primary : .secondary)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(width: Self.filmstripItemWidth)
        }
        .frame(width: Self.filmstripItemWidth)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            select(imageID)
            openViewer(for: imageID)
        }
        .onTapGesture(count: 1) {
            select(imageID)
        }
        .contextMenu {
            Button("Photo Information…") {
                openPhotoInformation(for: imageID)
            }
            if isEditing {
                Button("Set as Primary Photo") {
                    onSetPrimary(imageID)
                    select(imageID)
                }
                Divider()
                Button("Delete Photo…", role: .destructive) {
                    requestDeleteConfirmation(for: imageID)
                }
            } else {
                Button("Set as Primary Photo") {
                    onSetPrimary(imageID)
                    select(imageID)
                }
            }
        }
        .accessibilityLabel(isSelected ? "Selected photo, \(name), \(dateLabel)" : "Photo, \(name), \(dateLabel)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .help("\(name) — \(dateLabel)")
    }

    private var addImageButton: some View {
        Button(action: onAddImage) {
            HStack(spacing: FaloSpacing.small) {
                Image(systemName: "plus")
                    .font(.system(size: 13, weight: .semibold))
                Text("Add Photo")
                    .font(FaloTypography.body.weight(.medium))
            }
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, FaloSpacing.small)
            .padding(.vertical, FaloSpacing.medium)
            .background {
                RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous)
                    .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .foregroundStyle(Color.primary.opacity(0.25))
            }
        }
        .buttonStyle(.plain)
        .help("Add Photo")
        .accessibilityLabel("Add Photo")
    }

    // MARK: - Main preview

    /// Portrait container. Layout size comes from the column width — never the photo pixels.
    /// Optional ``previewMaxHeight`` keeps the well from stretching the parent; image fits inside.
    private var mainPreview: some View {
        let shape = RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous)
        return Color.clear
            .aspectRatio(resolvedMainAspectRatio, contentMode: .fit)
            .frame(maxWidth: .infinity, maxHeight: previewMaxHeight)
            .background(shape.fill(Color.primary.opacity(0.03)))
            .overlay {
                mainImageContent
                    .padding(FaloSpacing.small)
            }
            .clipped()
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
            }
            .contentShape(shape)
            .onTapGesture(count: 2) {
                if onOpenAllPhotos == nil, let selectedImageID {
                    openViewer(for: selectedImageID)
                }
            }
            .onTapGesture(count: 1) {
                if let onOpenAllPhotos, !imageIDs.isEmpty {
                    onOpenAllPhotos()
                }
            }
            .contextMenu {
                if let selectedImageID {
                    Button("Photo Information…") {
                        openPhotoInformation(for: selectedImageID)
                    }
                    Button("Set as Primary Photo") {
                        onSetPrimary(selectedImageID)
                    }
                }
                if onOpenAllPhotos != nil, !imageIDs.isEmpty {
                    Button("View Photos") {
                        onOpenAllPhotos?()
                    }
                }
            }
            .accessibilityLabel("Main photo")
            .accessibilityHint(onOpenAllPhotos != nil ? "Opens Images for this tree" : "Double-click to view full size")
            .help(onOpenAllPhotos != nil ? "Click to open Images" : "Double-click to view full size")
    }

    private var mainImageContent: some View {
        Color.clear
            .overlay {
                if selectedImageID == nil {
                    emptyPlaceholder
                } else if let mainImage {
                    // Presentation crop is already framed — fit the whole result.
                    // Fill would re-crop a few pixels when aspect drifts slightly.
                    mainImage
                        .resizable()
                        .scaledToFit()
                } else if isLoadingMain {
                    ProgressView()
                        .controlSize(.regular)
                } else {
                    // Catalog lists a photo, but bytes are missing or still downloading.
                    Image(systemName: "photo")
                        .font(.system(size: 36, weight: .regular))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.secondary)
                }
            }
    }

    private var emptyPlaceholder: some View {
        VStack(spacing: FaloSpacing.medium) {
            Image(systemName: "tree.fill")
                .font(.system(size: 44, weight: .regular))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.secondary)

            VStack(spacing: FaloSpacing.xSmall) {
                Text("No photos")
                    .font(FaloTypography.body.weight(.semibold))
                    .foregroundStyle(.primary)

                if isEditing {
                    Text("Add Photo to get started")
                        .font(FaloTypography.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Photo Information

    private var photoInformationSheet: some View {
        PhotoInformationSheet(
            photoName: $infoName,
            captureDate: $infoCaptureDate,
            isPrimary: infoPhotoID.map { $0 == primaryImageID } ?? false,
            onSetPrimary: {
                if let infoPhotoID {
                    onSetPrimary(infoPhotoID)
                    select(infoPhotoID)
                }
            },
            onDelete: {
                requestDeleteConfirmationFromPhotoInformation()
            },
            onDismiss: {
                dismissPhotoInformation(commitEdits: true)
            }
        )
    }

    private func openPhotoInformation(for imageID: UUID) {
        select(imageID)
        infoName = photoNames[imageID] ?? imageService.photoName(for: imageID)
        infoCaptureDate = captureDates[imageID] ?? imageService.captureDate(for: imageID)
        infoPhotoID = imageID
    }

    private func dismissPhotoInformation(commitEdits: Bool) {
        if commitEdits {
            commitInfoEditsIfNeeded()
        }
        infoPhotoID = nil
    }

    /// Shared delete entry: confirm immediately, then ``onDeletePhoto`` (context menu + sheet).
    private func requestDeleteConfirmation(for imageID: UUID) {
        deleteTargetID = imageID
    }

    /// Sheet Delete must dismiss first — a parent confirmationDialog cannot appear over the sheet.
    private func requestDeleteConfirmationFromPhotoInformation() {
        guard let imageID = infoPhotoID else { return }
        suppressInfoCommitOnDismiss = true
        dismissPhotoInformation(commitEdits: false)
        // Present the same confirmationDialog used by the context menu after the sheet closes.
        Task { @MainActor in
            suppressInfoCommitOnDismiss = false
            requestDeleteConfirmation(for: imageID)
        }
    }

    private func commitInfoEditsIfNeeded() {
        guard let infoPhotoID else { return }
        onUpdatePhotoMetadata(infoPhotoID, infoName, infoCaptureDate)
    }

    // MARK: - Actions

    private func select(_ imageID: UUID) {
        selectedImageID = imageID
        onSelectImage(imageID)
    }

    private func openViewer(for imageID: UUID) {
        guard !imageIDs.isEmpty else { return }
        let context = TreeImageViewerContext(
            treeID: treeID,
            imageIDs: imageIDs,
            selectedImageID: imageID
        )
        openWindow(id: TreeImageViewerContext.windowID, value: context)
    }

    // MARK: - Loading

    private func loadMainImage() async {
        guard let selectedImageID else {
            mainImage = nil
            isLoadingMain = false
            return
        }
        // Never show another tree's selection, or an id that is not on this gallery.
        guard imageIDs.contains(selectedImageID) else {
            mainImage = nil
            isLoadingMain = false
            return
        }
        let loadingTreeID = treeID
        let loadingImageID = selectedImageID
        isLoadingMain = true
        mainImage = nil
        defer {
            if loadingTreeID == treeID, loadingImageID == selectedImageID {
                isLoadingMain = false
            }
        }
        do {
            let nsImage = try await imageService.loadDisplayNSImage(
                for: loadingImageID,
                context: .treeThumbnail,
                maxPixelSize: ImageDerivativeKind.preview.maxPixelSize
            )
            guard loadingTreeID == treeID, loadingImageID == selectedImageID else { return }
            let image = Image(nsImage: nsImage)
            mainImage = image
            // The strip uses the same pixels. A failed small load must not leave a hole under a photo that is already on screen.
            thumbnails[loadingImageID] = image
        } catch {
            guard loadingTreeID == treeID, loadingImageID == selectedImageID else { return }
            mainImage = nil
        }
    }

    private func loadThumbnails() async {
        var loaded = thumbnails
        for imageID in imageIDs {
            if loaded[imageID] != nil { continue }
            if let image = await thumbnailImage(for: imageID) {
                loaded[imageID] = image
            }
        }
        let valid = Set(imageIDs)
        for (id, image) in thumbnails where valid.contains(id) {
            loaded[id] = image
        }
        thumbnails = loaded.filter { valid.contains($0.key) }
    }

    private func thumbnailImage(for imageID: UUID) async -> Image? {
        if let first = try? await imageService.loadDisplayNSImage(
            for: imageID,
            context: .treeThumbnail,
            maxPixelSize: ImageDerivativeKind.thumbnail.maxPixelSize
        ) {
            return Image(nsImage: first)
        }
        return nil
    }
}

/// Pot line inside the tree photo box. Photo when the pot has one, otherwise a symbol with the pot name under it.
struct TreeAssignedPotLine: View {
    let name: String
    var imageID: UUID?
    var onOpen: () -> Void = {}

    @Environment(ImageService.self) private var imageService

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                Text("Pot")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)

                if imageID != nil {
                    TreeListThumbnail(
                        imageID: imageID,
                        imageService: imageService,
                        width: 48,
                        height: 64,
                        placeholderSystemImage: "shippingbox.fill"
                    )
                } else {
                    VStack(spacing: FaloSpacing.xSmall) {
                        Image(systemName: "shippingbox.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                        Text(name)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                    }
                    .frame(width: 72)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Pot, \(name)")
        .accessibilityHint("Opens this pot")
    }
}
