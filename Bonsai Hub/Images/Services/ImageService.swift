//
//  ImageService.swift
//  Bonsai World
//
//  Image metadata and gallery access for Trees.
//  All file I/O goes through StorageService — never the file system directly.
//

import AppKit
import Darwin
import Foundation
import ImageIO
import Observation

/// App-wide image facade. Inject via `.environment`.
@Observable
@MainActor
final class ImageService {
    private let storage: StorageService
    private let previewData: ImagePreviewData
    private let presentationStore: ImagePresentationStore
    /// Bumps when a crop recipe is saved or reset so display views reload.
    private(set) var presentationRevision: Int = 0
    /// Bumps when the image catalog gains/loses assets so Gallery refreshes.
    private(set) var catalogRevision: Int = 0
    /// In-memory decode cache only — must not invalidate @Observable views
    /// (cache writes used to re-render every ImageService observer and freeze
    /// sheets that load many tree thumbnails, e.g. Assign to Tree).
    @ObservationIgnored
    private var thumbnailCache: [String: NSImage] = [:]
    @ObservationIgnored
    private var derivativeBackfillTask: Task<Void, Never>?
    @ObservationIgnored
    private var isDerivativeBackfillRunning = false
    /// Asks list and Gallery tiles that failed to try again. Does not bump
    /// `presentationRevision` — that reloaded every visible photo and blinked the grid.
    nonisolated static let missingImageRetry = Notification.Name("no.olafbarmen.BonsaiWorld.missingImageRetry")
    @ObservationIgnored
    private var missingImageRetryTimer: Timer?
    @ObservationIgnored
    private var missingImageActivateObserver: NSObjectProtocol?
    @ObservationIgnored
    private var ignoredLaunchActivation = false

    init(storage: StorageService, previewData: ImagePreviewData) {
        self.storage = storage
        self.previewData = previewData
        self.presentationStore = ImagePresentationStore(storage: storage)
        previewData.onCatalogChanged = { [weak self] in
            self?.catalogRevision += 1
        }
    }

    /// Re-load catalogs after the library package becomes ready.
    func attachStorage(_ storage: StorageService) {
        previewData.attachStorage(storage)
        presentationStore.attachStorage(storage)
        catalogRevision += 1
        startDerivativeBackfillIfNeeded()
    }

    /// Failed thumbnails try again when the app becomes active, then every 10 minutes.
    /// Photos that already loaded are left alone.
    func startMissingImageRetries() {
        guard missingImageRetryTimer == nil else { return }
        let center = NotificationCenter.default
        missingImageActivateObserver = center.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                if !self.ignoredLaunchActivation {
                    self.ignoredLaunchActivation = true
                    return
                }
                center.post(name: Self.missingImageRetry, object: nil)
            }
        }
        missingImageRetryTimer = Timer.scheduledTimer(withTimeInterval: 10 * 60, repeats: true) { _ in
            center.post(name: Self.missingImageRetry, object: nil)
        }
    }

    // MARK: - Metadata

    /// Loads metadata for a single image asset (catalog only).
    func metadata(for id: UUID) -> ImageAsset? {
        previewData.asset(id: id)
    }

    /// `true` when the id is in Images/Catalog (file may still be downloading).
    func isCatalogued(_ id: UUID) -> Bool {
        previewData.asset(id: id) != nil
    }

    /// Catalog finished a disk load and has at least one asset — safe to prune orphans.
    var isCatalogReadyForOrphanPrune: Bool {
        previewData.didLoadFromDisk && !previewData.assets.isEmpty
    }

    /// Keeps gallery order; drops ids that are not in the catalog (orphan leaf placeholders).
    func cataloguedIDs(in ids: [UUID]) -> [UUID] {
        ids.filter { previewData.asset(id: $0) != nil }
    }

    /// List photo: a saved Thumbnail first, then catalog primary / first.
    func listImageID(for tree: Tree) -> UUID? {
        var seen = Set<UUID>()
        var candidates: [UUID] = []
        if let primary = tree.primaryImageID {
            candidates.append(primary)
        }
        candidates.append(contentsOf: tree.imageIDs)
        for id in candidates where seen.insert(id).inserted {
            if LocalDerivativeStore.exists(id: id, kind: .thumbnail)
                || storage.imageDerivativeExists(id: StorageAssetID(id), kind: .thumbnail) {
                return id
            }
        }
        seen.removeAll()
        for id in candidates where seen.insert(id).inserted {
            if residentOriginalURL(for: id) != nil {
                return id
            }
        }
        if let primary = tree.primaryImageID, isCatalogued(primary) { return primary }
        return tree.imageIDs.first { isCatalogued($0) }
    }

    /// Loads metadata for many assets, preserving `ids` order.
    func metadata(for ids: [UUID]) -> [ImageAsset] {
        previewData.assets(ids: ids)
    }

    // MARK: - Tree gallery

    /// Primary image metadata for a tree, if `primaryImageID` resolves.
    func primaryImage(for tree: Tree) -> ImageAsset? {
        guard let primaryImageID = tree.primaryImageID else { return nil }
        return previewData.asset(id: primaryImageID)
    }

    /// Gallery image metadata for a tree (`imageIDs` order).
    func galleryImages(for tree: Tree) -> [ImageAsset] {
        previewData.assets(ids: tree.imageIDs)
    }

    // MARK: - Storage bridge

    /// Storage identity matching an `ImageAsset.id`.
    func storageAssetID(for imageID: UUID) -> StorageAssetID {
        StorageAssetID(imageID)
    }

    /// All image assets in the library catalog (unordered).
    func allAssets() -> [ImageAsset] {
        previewData.allAssets()
    }

    /// Count of catalogued images — use in Gallery to establish observation when wired.
    var libraryImageCount: Int {
        let _ = catalogRevision
        return previewData.allAssets().count
    }

    /// Loads original image bytes via StorageService (for Crop and decode).
    func loadOriginalData(for id: UUID) async throws -> Data {
        guard let asset = previewData.asset(id: id) else {
            throw StorageError.assetNotFound(StorageAssetID(id))
        }
        let primary = Self.fileExtension(fromRelativePath: asset.relativePath, fileName: asset.fileName)
        var extensions = [primary]
        for extra in ["jpeg", "jpg", "png", "heic", "heif"] where !extensions.contains(extra) {
            extensions.append(extra)
        }
        // Prefer a resident local file (correct extension) before asking storage.
        if let url = residentOriginalURL(for: id),
           let data = await Self.readOriginalFileWithTimeout(url, seconds: 3),
           !data.isEmpty {
            return data
        }
        var lastError: Error?
        for fileExtension in extensions {
            do {
                return try await storage.loadImage(
                    id: StorageAssetID(id),
                    fileExtension: fileExtension
                )
            } catch {
                lastError = error
            }
        }
        // Do not bump presentationRevision on notDownloaded — that reloaded every
        // Gallery/list thumbnail on a 3s loop and made the whole grid blink.
        throw lastError ?? StorageError.notDownloaded(StorageAssetID(id))
    }

    /// Bytes for Crop Workspace — Original when available, else Preview / Thumbnail.
    /// Normalized crop still applies the same way when display falls back to a derivative.
    func loadCropWorkspaceData(for id: UUID) async throws -> Data {
        if let data = try? await loadOriginalData(for: id), !data.isEmpty {
            return data
        }
        return try await loadDisplaySourceData(for: id, maxPixelSize: 2048)
    }

    /// Decode for Crop / canvas — NSImage or ImageIO (HEIC-safe).
    func loadCropWorkspaceNSImage(for id: UUID) async throws -> NSImage {
        let data = try await loadCropWorkspaceData(for: id)
        if let image = NSImage(data: data) {
            return image
        }
        if let image = Self.nsImageViaImageIO(from: data) {
            return image
        }
        throw StorageError.assetNotFound(StorageAssetID(id))
    }

    private static func nsImageViaImageIO(from data: Data) -> NSImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else { return nil }
        return NSImage(
            cgImage: cgImage,
            size: NSSize(width: cgImage.width, height: cgImage.height)
        )
    }

    /// Display pixels with the saved crop for `context`.
    /// - `maxPixelSize` set → prefers package Thumbnail (≤768) or Preview (>768); never needs Original when those exist.
    /// - `maxPixelSize` nil → Original (open / workspace / print full).
    func loadDisplayNSImage(
        for id: UUID,
        context: ImagePresentationContext = .galleryCard,
        maxPixelSize: Int? = nil
    ) async throws -> NSImage {
        let cacheKey = "\(id.uuidString)-\(context.rawValue)-\(maxPixelSize ?? 0)-\(presentationRevision)"
        if maxPixelSize != nil, let cached = thumbnailCache[cacheKey] {
            return cached
        }

        let data = try await loadDisplaySourceData(for: id, maxPixelSize: maxPixelSize)
        let recipe = presentationMetadata(for: id, context: context)
        let crop = recipe.cropNormalizedRect.cgRect
        let rotation = recipe.rotationDegrees
        let mirrored = recipe.isMirroredHorizontally
        let straighten = recipe.straightenDegrees
        let pixelSize = maxPixelSize
        let cgImage = await Task.detached(priority: .userInitiated) {
            ImagePresentationCropping.displayCGImage(
                from: data,
                normalizedCrop: crop,
                rotationDegrees: rotation,
                isMirroredHorizontally: mirrored,
                straightenDegrees: straighten,
                maxPixelSize: pixelSize
            )
        }.value
        guard let cgImage else {
            throw StorageError.assetNotFound(StorageAssetID(id))
        }
        let decoded = NSImage(
            cgImage: cgImage,
            size: NSSize(width: cgImage.width, height: cgImage.height)
        )
        if maxPixelSize != nil {
            thumbnailCache[cacheKey] = decoded
        }
        return decoded
    }

    /// Bytes for UI: Thumbnail / Preview when `maxPixelSize` is set; otherwise Original.
    /// P0: prefer the non-iCloud local derivative store so lists stay fast.
    private func loadDisplaySourceData(for id: UUID, maxPixelSize: Int?) async throws -> Data {
        guard let maxPixelSize else {
            return try await loadOriginalData(for: id)
        }
        let preferred = ImageDerivativeKind.preferred(forMaxPixelSize: maxPixelSize)
        let fallback: ImageDerivativeKind = preferred == .thumbnail ? .preview : .thumbnail
        if let data = LocalDerivativeStore.load(id: id, kind: preferred) {
            return data
        }
        if let data = try await storage.loadImageDerivative(id: StorageAssetID(id), kind: preferred) {
            LocalDerivativeStore.save(id: id, kind: preferred, data: data)
            return data
        }
        if let data = LocalDerivativeStore.load(id: id, kind: fallback) {
            return data
        }
        if let data = try await storage.loadImageDerivative(id: StorageAssetID(id), kind: fallback) {
            LocalDerivativeStore.save(id: id, kind: fallback, data: data)
            return data
        }
        if let url = residentOriginalURL(for: id),
           let data = await Self.readOriginalFileWithTimeout(url, seconds: 2),
           !data.isEmpty {
            return data
        }
        throw StorageError.notDownloaded(StorageAssetID(id))
    }

    /// Local Original only — no iCloud download, no wait on a missing file.
    private func residentOriginalURL(for id: UUID) -> URL? {
        guard let root = storage.libraryPackageRootURL else { return nil }
        var extensions: [String] = []
        if let asset = previewData.asset(id: id) {
            extensions.append(Self.fileExtension(fromRelativePath: asset.relativePath, fileName: asset.fileName))
        }
        for extra in ["jpeg", "jpg", "png"] where !extensions.contains(extra) {
            extensions.append(extra)
        }
        let originals = root.appendingPathComponent(LibraryPackageLayout.imagesOriginals, isDirectory: true)
        for ext in extensions {
            let url = originals.appendingPathComponent(id.uuidString).appendingPathExtension(ext)
            guard FileManager.default.fileExists(atPath: url.path) else { continue }
            if Self.isDatalessFile(url) { continue }
            return url
        }
        return nil
    }

    /// Background pass: create missing Thumbnails/Previews from local Originals only.
    /// Does not cancel an in-flight pass — `attachStorage` can run more than once at launch.
    private func startDerivativeBackfillIfNeeded() {
        guard !isDerivativeBackfillRunning else { return }
        let assets = previewData.allAssets()
        guard !assets.isEmpty else { return }
        guard let root = storage.libraryPackageRootURL else { return }
        isDerivativeBackfillRunning = true
        let work: [(UUID, String)] = assets.compactMap { asset in
            let id = StorageAssetID(asset.id)
            let needsThumb = !storage.imageDerivativeExists(id: id, kind: .thumbnail)
            let needsPreview = !storage.imageDerivativeExists(id: id, kind: .preview)
            guard needsThumb || needsPreview else { return nil }
            let ext = Self.fileExtension(fromRelativePath: asset.relativePath, fileName: asset.fileName)
            return (asset.id, ext)
        }
        guard !work.isEmpty else {
            isDerivativeBackfillRunning = false
            return
        }
        derivativeBackfillTask = Task(priority: .utility) { [weak self] in
            defer {
                Task { @MainActor in self?.isDerivativeBackfillRunning = false }
            }
            var built = 0
            for (assetID, fileExtension) in work {
                if Task.isCancelled { return }
                let originalURL = root
                    .appendingPathComponent(LibraryPackageLayout.imagesOriginals, isDirectory: true)
                    .appendingPathComponent(assetID.uuidString)
                    .appendingPathExtension(fileExtension)
                guard FileManager.default.fileExists(atPath: originalURL.path) else { continue }
                // Skip dataless — same SF_DATALESS check as LocalStorageProvider.
                if Self.isDatalessFile(originalURL) {
                    UbiquitousDownload.request(originalURL)
                    continue
                }
                guard let original = await Self.readOriginalFileWithTimeout(originalURL, seconds: 3),
                      !original.isEmpty else {
                    continue
                }
                var pairs: [(ImageDerivativeKind, Data)] = []
                for kind in [ImageDerivativeKind.thumbnail, .preview] {
                    if let jpeg = ImageDerivativeEncoder.jpegData(from: original, kind: kind) {
                        pairs.append((kind, jpeg))
                    }
                }
                guard !pairs.isEmpty else { continue }
                // Write on this utility thread — MainActor save into iCloud can stall the UI loop.
                for (kind, jpeg) in pairs {
                    let dest = root.appendingPathComponent(kind.relativePath(id: assetID), isDirectory: false)
                    try? FileManager.default.createDirectory(
                        at: dest.deletingLastPathComponent(),
                        withIntermediateDirectories: true
                    )
                    try? jpeg.write(to: dest, options: .atomic)
                    LocalDerivativeStore.save(id: assetID, kind: kind, data: jpeg)
                }
                built += 1
            }
            guard built > 0 else { return }
            await MainActor.run { [weak self] in
                self?.thumbnailCache.removeAll()
                self?.catalogRevision += 1
            }
        }
    }

    private static func readOriginalFileWithTimeout(_ url: URL, seconds: TimeInterval) async -> Data? {
        await Task.detached(priority: .utility) {
            final class Box: @unchecked Sendable {
                var data: Data?
            }
            let box = Box()
            let group = DispatchGroup()
            group.enter()
            DispatchQueue.global(qos: .utility).async {
                defer { group.leave() }
                guard let handle = try? FileHandle(forReadingFrom: url) else { return }
                defer { try? handle.close() }
                box.data = try? handle.readToEnd()
            }
            guard group.wait(timeout: .now() + seconds) == .success else { return nil }
            return box.data
        }.value
    }

    private static func isDatalessFile(_ url: URL) -> Bool {
        var attributeList = attrlist()
        attributeList.bitmapcount = u_short(ATTR_BIT_MAP_COUNT)
        attributeList.commonattr = attrgroup_t(ATTR_CMN_FLAGS)
        var buffer = (length: UInt32(0), flags: UInt32(0))
        let result = url.withUnsafeFileSystemRepresentation { pathPtr -> Int32 in
            guard let pathPtr else { return -1 }
            return getattrlist(pathPtr, &attributeList, &buffer, MemoryLayout.size(ofValue: buffer), 0)
        }
        return result == 0 && (buffer.flags & UInt32(SF_DATALESS) != 0)
    }

    /// Display name for filmstrip (Photo Name, never file name).
    func photoName(for id: UUID) -> String {
        previewData.displayName(for: id)
    }

    /// Capture Date for filmstrip / sorting (falls back to Import Date).
    func captureDate(for id: UUID) -> Date {
        previewData.asset(id: id)?.captureDate ?? .now
    }

    func setPrimaryFlag(id: UUID) {
        previewData.setPrimaryFlag(id: id)
    }

    func updatePhotoName(id: UUID, photoName: String) {
        previewData.updatePhotoName(id: id, photoName: photoName)
    }

    func updateCaptureDate(id: UUID, captureDate: Date) {
        previewData.updateCaptureDate(id: id, captureDate: captureDate)
    }

    func updatePhotoMetadata(id: UUID, photoName: String, captureDate: Date) {
        previewData.updatePhotoMetadata(id: id, photoName: photoName, captureDate: captureDate)
    }

    /// Fills empty Camera from the Original’s TIFF Make/Model (once per asset).
    func fillCameraIfNeeded(id: UUID) async {
        guard let asset = previewData.asset(id: id),
              asset.camera.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { return }
        guard let data = try? await loadOriginalData(for: id),
              let camera = ImageCameraReader.camera(from: data)
        else { return }
        previewData.updateCamera(id: id, camera: camera)
    }

    // MARK: - Presentation (non-destructive crop)

    /// Exact crop for `context`, or the legacy single crop, or a full-frame default.
    func presentationMetadata(
        for id: UUID,
        context: ImagePresentationContext
    ) -> ImagePresentationMetadata {
        presentationStore.metadata(for: id, context: context)
            ?? presentationStore.metadata(for: id, context: nil)
            ?? .defaultFullFrame(for: id)
    }

    /// Recipe saved for this context only — `nil` when the surface has never been cropped.
    func exactPresentationMetadata(
        for id: UUID,
        context: ImagePresentationContext
    ) -> ImagePresentationMetadata? {
        presentationStore.metadata(for: id, context: context)
    }

    /// Legacy single crop (no context), if one exists.
    func legacyPresentationMetadata(for id: UUID) -> ImagePresentationMetadata? {
        presentationStore.metadata(for: id, context: nil)
    }

    /// Persists presentation metadata only — never modifies Original bytes.
    func savePresentationMetadata(_ metadata: ImagePresentationMetadata) {
        savePresentationMetadata([metadata])
    }

    func savePresentationMetadata(_ items: [ImagePresentationMetadata]) {
        let stamped = items.map { item -> ImagePresentationMetadata in
            var saved = item
            saved.modifiedDate = .now
            return saved
        }
        presentationStore.save(stamped)
        thumbnailCache.removeAll()
        presentationRevision += 1
    }

    /// Shared clockwise rotation for an image’s recipes (0 when none saved).
    func presentationRotation(for id: UUID) -> Int {
        let degrees = presentationStore.recipes(for: id).first?.rotationDegrees ?? 0
        return ImagePresentationMetadata.normalizedRotation(degrees)
    }

    /// Shared horizontal mirror flag for an image’s recipes (false when none saved).
    func presentationIsMirroredHorizontally(for id: UUID) -> Bool {
        presentationStore.recipes(for: id).first?.isMirroredHorizontally ?? false
    }

    /// Shared straighten angle for an image’s recipes (0 when none saved).
    func presentationStraightenDegrees(for id: UUID) -> Double {
        ImagePresentationMetadata.clampedStraighten(
            presentationStore.recipes(for: id).first?.straightenDegrees ?? 0
        )
    }

    /// Rotate every saved recipe 90° clockwise. Creates a full-frame recipe when none exist.
    func rotatePresentationClockwise(for id: UUID) {
        let existing = presentationStore.recipes(for: id)
        if existing.isEmpty {
            savePresentationMetadata(
                ImagePresentationMetadata(
                    sourceImageID: id,
                    rotationDegrees: 90
                )
            )
            return
        }
        let updated = existing.map { item -> ImagePresentationMetadata in
            var next = item
            next.rotationDegrees = ImagePresentationMetadata.normalizedRotation(item.rotationDegrees + 90)
            next.cropNormalizedRect = item.cropNormalizedRect.rotatedClockwise90()
            return next
        }
        savePresentationMetadata(updated)
    }

    /// Removes saved crop — reverts to full-frame presentation.
    func resetPresentationMetadata(for id: UUID) {
        presentationStore.remove(for: id)
        thumbnailCache.removeAll()
        presentationRevision += 1
    }

    /// Bytes and catalog row for Edit → Undo after a photo is deleted.
    func snapshotDeletedPhoto(_ id: UUID) async -> LibraryDeletedPhoto? {
        guard let asset = previewData.asset(id: id) else { return nil }
        let fileExtension = Self.fileExtension(fromRelativePath: asset.relativePath, fileName: asset.fileName)
        guard let original = try? await storage.loadImage(
            id: StorageAssetID(id),
            fileExtension: fileExtension
        ) else { return nil }
        return LibraryDeletedPhoto(
            asset: asset,
            original: original,
            presentations: presentationStore.recipes(for: id)
        )
    }

    /// Puts a deleted photo's bytes and catalog row back.
    func restoreDeletedPhoto(_ photo: LibraryDeletedPhoto) async {
        let fileExtension = Self.fileExtension(
            fromRelativePath: photo.asset.relativePath,
            fileName: photo.asset.fileName
        )
        do {
            try await storage.saveImage(
                id: StorageAssetID(photo.asset.id),
                data: photo.original,
                fileExtension: fileExtension
            )
        } catch {
            return
        }
        previewData.upsert(photo.asset)
        if !photo.presentations.isEmpty {
            savePresentationMetadata(photo.presentations)
        }
        catalogRevision += 1
    }

    /// Removes catalog entry and deletes original bytes from the library.
    func deletePhoto(id: UUID) async throws {
        let asset = previewData.asset(id: id)
        let fileExtension: String
        if let asset {
            fileExtension = Self.fileExtension(fromRelativePath: asset.relativePath, fileName: asset.fileName)
        } else {
            fileExtension = "jpg"
        }
        try await storage.deleteImage(id: StorageAssetID(id), fileExtension: fileExtension)
        previewData.remove(id: id)
        presentationStore.remove(for: id)
        thumbnailCache.removeAll()
        presentationRevision += 1
    }

    private static func fileExtension(fromRelativePath relativePath: String, fileName: String) -> String {
        let fromPath = (relativePath as NSString).pathExtension
        if !fromPath.isEmpty { return fromPath.lowercased() }
        let fromName = (fileName as NSString).pathExtension
        if !fromName.isEmpty { return fromName.lowercased() }
        return "jpg"
    }
}
