//
//  CropWorkspaceView.swift
//  Bonsai World
//
//  Focused non-destructive crop surface (Blueprint §5.5).
//  Original bytes never modified — only presentation metadata is saved.
//

import SwiftUI

struct CropWorkspaceView: View {
    let imageID: UUID

    @Environment(ImageService.self) private var imageService
    @Environment(AppSettings.self) private var appSettings
    @Environment(\.dismissWindow) private var dismissWindow

    @State private var crops: [CropLivePreviewSurface: CGRect] = [:]
    @State private var aspectModes: [CropLivePreviewSurface: CropAspectRatioMode] = [:]
    @State private var aspectMode: CropAspectRatioMode
    @State private var zoomLevel: Double
    @State private var straightenDegrees: Double = 0
    @State private var rotationDegrees: Int = 0
    @State private var isMirroredHorizontally = false
    @State private var hasUnsavedChanges = false
    @State private var isComparingOriginal = false
    @State private var comingSoonTitle: String?
    @State private var selectedPreview: CropLivePreviewSurface = .galleryCard
    @State private var suppressDirty = false

    private var experienceLevel: CropWorkspaceExperienceLevel {
        let _ = appSettings.experienceEdition
        return .current
    }

    init(imageID: UUID) {
        self.imageID = imageID
        _aspectMode = State(initialValue: .portrait)
        _zoomLevel = State(initialValue: 1.0)
    }

    var body: some View {
        NavigationSplitView {
            cropToolsSidebar
        } detail: {
            workspaceContent
        }
        .navigationSplitViewStyle(.balanced)
        .frame(minWidth: 980, minHeight: 640)
        .onChange(of: crops) { _, _ in
            if suppressDirty {
                suppressDirty = false
                hasUnsavedChanges = false
                return
            }
            markDirty()
        }
        .onExitCommand {
            cancel()
        }
        .onAppear {
            loadSavedMetadata()
        }
        .alert(
            "Coming Soon",
            isPresented: Binding(
                get: { comingSoonTitle != nil },
                set: { if !$0 { comingSoonTitle = nil } }
            )
        ) {
            Button("OK", role: .cancel) { comingSoonTitle = nil }
        } message: {
            Text(comingSoonTitle.map { "“\($0)” is not available yet." } ?? "")
        }
    }

    private func loadSavedMetadata() {
        let fallback = imageService.legacyPresentationMetadata(for: imageID)?.cropNormalizedRect.cgRect
            ?? CropGeometry.unitBounds
        var loaded: [CropLivePreviewSurface: CGRect] = [:]
        var modes: [CropLivePreviewSurface: CropAspectRatioMode] = [:]
        for surface in CropLivePreviewSurface.allCases {
            if let exact = imageService.exactPresentationMetadata(for: imageID, context: surface.context) {
                loaded[surface] = exact.cropNormalizedRect.cgRect
                modes[surface] = exact.aspectRatioMode
            } else if let legacy = imageService.legacyPresentationMetadata(for: imageID) {
                loaded[surface] = legacy.cropNormalizedRect.cgRect
                modes[surface] = legacy.aspectRatioMode
            } else {
                let normalized = CropGeometry.normalizedAspect(
                    visualAspect: surface.visualAspectRatio,
                    imageSize: imagePixelSize
                )
                loaded[surface] = CropGeometry.matchingAspect(fallback, aspectRatio: normalized)
                modes[surface] = surface.aspectMode
            }
        }
        suppressDirty = true
        crops = loaded
        aspectModes = modes
        selectedPreview = .galleryCard
        aspectMode = modes[.galleryCard] ?? .portrait
        let galleryRecipe = imageService.exactPresentationMetadata(for: imageID, context: .galleryCard)
            ?? imageService.legacyPresentationMetadata(for: imageID)
        zoomLevel = galleryRecipe?.zoomLevel ?? 1.0
        straightenDegrees = imageService.presentationStraightenDegrees(for: imageID)
        rotationDegrees = imageService.presentationRotation(for: imageID)
        isMirroredHorizontally = imageService.presentationIsMirroredHorizontally(for: imageID)
        hasUnsavedChanges = false
    }

    private var photoTitle: String {
        imageService.photoName(for: imageID)
    }

    @ViewBuilder
    private var workspaceContent: some View {
        if imageService.metadata(for: imageID) != nil {
            VStack(spacing: 0) {
                CropWorkspaceHeader(
                    title: photoTitle,
                    hasUnsavedChanges: hasUnsavedChanges,
                    onSave: saveCrop
                )

                HStack(spacing: 0) {
                    CropWorkspaceCanvasView(
                        imageID: imageID,
                        cropRect: selectedCropBinding,
                        aspectMode: $aspectMode,
                        zoomLevel: $zoomLevel,
                        hidesCropOverlay: isComparingOriginal,
                        lockedNormalizedAspect: canvasLockedAspect,
                        rotationDegrees: rotationDegrees,
                        isMirroredHorizontally: isMirroredHorizontally,
                        straightenDegrees: straightenDegrees
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onChange(of: zoomLevel) { _, _ in markDirty() }
                    .onChange(of: straightenDegrees) { _, _ in markDirty() }
                    .onChange(of: aspectMode) { _, mode in
                        aspectModes[selectedPreview] = mode
                    }
                    .onChange(of: selectedPreview) { _, surface in
                        aspectMode = aspectModes[surface] ?? surface.aspectMode
                    }

                    CropWorkspacePreviewPanel(
                        imageID: imageID,
                        crops: $crops,
                        aspectMode: $aspectMode,
                        selectedPreview: $selectedPreview,
                        zoomLevel: $zoomLevel,
                        straightenDegrees: $straightenDegrees,
                        imageSize: imagePixelSize,
                        experienceLevel: experienceLevel,
                        rotationDegrees: rotationDegrees,
                        isMirroredHorizontally: isMirroredHorizontally,
                        onApplyCropToAll: applySelectedCropToAll
                    )
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .faloWorkspaceCanvas()
        } else {
            ContentUnavailableView(
                "Image Not Found",
                systemImage: "photo",
                description: Text("This image may have been removed from the library.")
            )
        }
    }

    private var cropToolsSidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            SidebarSectionHeader(
                title: "Crop Tools",
                topPadding: FaloSpacing.large
            )
            .padding(.horizontal, FaloSpacing.small)

            VStack(alignment: .leading, spacing: 0) {
                ForEach(CropWorkspaceToolsCatalog.actions(for: experienceLevel)) { definition in
                    QuickActionRow(
                        definition: definition,
                        appearance: .quieter,
                        onAction: performTool
                    )
                    .padding(.horizontal, FaloSpacing.small)
                }
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        // Same theme surface as main sidebar so menu text/icons stay readable
        // in Light (dark on warm) and Dark (cream on forest green).
        .background(BonsaiWorldColors.sidebar)
        .tint(BonsaiWorldColors.sidebarAccent)
        .navigationSplitViewColumnWidth(
            min: 180,
            ideal: CropWorkspaceLayout.toolsSidebarWidth,
            max: 260
        )
    }

    private func performTool(_ definition: ActionDefinition) {
        switch definition.availability {
        case .comingSoon:
            comingSoonTitle = definition.title
        case .disabled:
            break
        case .available:
            switch definition.id {
            case CropWorkspaceToolsCatalog.saveCropID:
                saveCrop()
            case CropWorkspaceToolsCatalog.resetCropID:
                resetCrop()
            case CropWorkspaceToolsCatalog.rotateID:
                rotateClockwise()
            case CropWorkspaceToolsCatalog.mirrorID:
                mirrorHorizontally()
            case CropWorkspaceToolsCatalog.compareOriginalID:
                isComparingOriginal.toggle()
            case CropWorkspaceToolsCatalog.cancelID:
                cancel()
            default:
                break
            }
        }
    }

    private func saveCrop() {
        let items = CropLivePreviewSurface.allCases.map { surface in
            ImagePresentationMetadata(
                sourceImageID: imageID,
                cropNormalizedRect: NormalizedCropRect(
                    crops[surface] ?? CropGeometry.unitBounds
                ),
                aspectRatioMode: aspectModes[surface] ?? surface.aspectMode,
                zoomLevel: zoomLevel,
                rotationDegrees: rotationDegrees,
                straightenDegrees: straightenDegrees,
                isMirroredHorizontally: isMirroredHorizontally,
                contextID: surface.context.rawValue
            )
        }
        imageService.savePresentationMetadata(items)
        hasUnsavedChanges = false
        closeWindow()
    }

    private func resetCrop() {
        var reset: [CropLivePreviewSurface: CGRect] = [:]
        var modes: [CropLivePreviewSurface: CropAspectRatioMode] = [:]
        for surface in CropLivePreviewSurface.allCases {
            let normalized = CropGeometry.normalizedAspect(
                visualAspect: surface.visualAspectRatio,
                imageSize: imagePixelSize
            )
            reset[surface] = CropGeometry.centeredCrop(aspectRatio: normalized)
            modes[surface] = surface.aspectMode
        }
        suppressDirty = true
        crops = reset
        aspectModes = modes
        selectedPreview = .galleryCard
        aspectMode = CropLivePreviewSurface.galleryCard.aspectMode
        zoomLevel = 1.0
        straightenDegrees = 0
        rotationDegrees = 0
        isMirroredHorizontally = false
        isComparingOriginal = false
        imageService.resetPresentationMetadata(for: imageID)
        suppressDirty = true
        hasUnsavedChanges = false
    }

    private func rotateClockwise() {
        rotationDegrees = ImagePresentationMetadata.normalizedRotation(rotationDegrees + 90)
        var rotated: [CropLivePreviewSurface: CGRect] = [:]
        for (surface, rect) in crops {
            rotated[surface] = NormalizedCropRect(rect).rotatedClockwise90().cgRect
        }
        crops = rotated
        markDirty()
    }

    private func mirrorHorizontally() {
        isMirroredHorizontally.toggle()
        var mirrored: [CropLivePreviewSurface: CGRect] = [:]
        for (surface, rect) in crops {
            mirrored[surface] = NormalizedCropRect(rect).mirroredHorizontally().cgRect
        }
        crops = mirrored
        markDirty()
    }

    private func cancel() {
        closeWindow()
    }

    private func closeWindow() {
        dismissWindow(id: CropWorkspaceWindowContext.windowID)
    }

    private func markDirty() {
        hasUnsavedChanges = true
    }

    private func applySelectedCropToAll() {
        let rect = crops[selectedPreview, default: CropGeometry.unitBounds]
        let mode = aspectMode
        var nextCrops = crops
        var nextModes = aspectModes
        for surface in CropLivePreviewSurface.allCases {
            nextCrops[surface] = rect
            nextModes[surface] = mode
        }
        crops = nextCrops
        aspectModes = nextModes
        markDirty()
    }

    private var selectedCropBinding: Binding<CGRect> {
        Binding(
            get: { crops[selectedPreview, default: CropGeometry.unitBounds] },
            set: { crops[selectedPreview] = $0 }
        )
    }

    private var imagePixelSize: CGSize {
        let asset = imageService.metadata(for: imageID)
        let width = CGFloat(asset?.width ?? 0)
        let height = CGFloat(asset?.height ?? 0)
        let base = (width > 0 && height > 0)
            ? CGSize(width: width, height: height)
            : CGSize(width: 1, height: 1)
        if rotationDegrees == 90 || rotationDegrees == 270 {
            return CGSize(width: base.height, height: base.width)
        }
        return base
    }

    /// `nil` = free resize (Custom / Original). Fixed modes keep a locked ratio.
    private var canvasLockedAspect: CGFloat? {
        guard let visual = aspectMode.fixedAspectRatio else { return nil }
        return CropGeometry.normalizedAspect(
            visualAspect: visual,
            imageSize: imagePixelSize
        )
    }
}

// MARK: - Header

private struct CropWorkspaceHeader: View {
    let title: String
    let hasUnsavedChanges: Bool
    let onSave: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: FaloSpacing.large) {
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                Text("Crop Photo")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)

                HStack(spacing: FaloSpacing.xSmall) {
                    Text("Media")
                    chevron
                    Text("Images")
                    chevron
                    Text(title)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(1)
                }
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            }

            Spacer(minLength: 0)

            Button(action: onSave) {
                Label("Save Crop", systemImage: "checkmark.circle")
            }
            .buttonStyle(.borderedProminent)
            .tint(BonsaiWorldColors.accent)
            .keyboardShortcut("s", modifiers: .command)
            .help(hasUnsavedChanges
                ? "Save presentation crop metadata — Original is never modified"
                : "Save the current crop and close")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, FaloSpacing.large)
        .padding(.vertical, FaloSpacing.medium)
        .background(BonsaiWorldColors.canvas)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(FaloColors.borderSubtle)
                .frame(height: 1)
        }
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(BonsaiWorldColors.textSecondary)
    }
}
