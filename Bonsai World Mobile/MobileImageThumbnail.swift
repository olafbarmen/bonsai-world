//
//  MobileImageThumbnail.swift
//  Bonsai World
//
//  Downscales one library file for a list or hero. Prefer Thumbnail/Preview URLs.
//  LocalDerivativeStore first (CloudKit path) — works even when the package store is absent.
//  Memory cache is keyed by image id so list cells keep thumbs across SwiftUI rebuilds.
//

import ImageIO
import UIKit

enum MobileImageThumbnail {
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        // ~127 trees × list + a cushion for profile/grid reuse.
        cache.countLimit = 400
        return cache
    }()

    /// Sync hit for list cells — avoid blanking to the leaf placeholder when state is reset.
    static func cached(imageID: UUID, maxPixel: CGFloat) -> UIImage? {
        cache.object(forKey: idKey(imageID: imageID, maxPixel: maxPixel))
    }

    /// Local derivative bytes only (CloudKit write-through). No package root required.
    static func image(imageID: UUID, maxPixel: CGFloat) -> UIImage? {
        if let cached = cached(imageID: imageID, maxPixel: maxPixel) {
            return cached
        }
        let preferred = MobileImageDerivativeKind.preferred(forMaxPixel: maxPixel)
        let fallback: MobileImageDerivativeKind = preferred == .thumbnail ? .preview : .thumbnail
        for kind in [preferred, fallback] {
            if let data = MobileLocalDerivativeStore.load(id: imageID, kind: kind),
               let image = decode(data: data, maxPixel: maxPixel, cacheKeys: [
                idKey(imageID: imageID, maxPixel: maxPixel)
               ]) {
                return image
            }
        }
        return nil
    }

    /// P0/P1: local derivative store first, then package paths; write-through on package hit.
    static func image(
        imageID: UUID,
        maxPixel: CGFloat,
        packageRoot: URL?,
        relativePaths: [String]
    ) -> UIImage? {
        if let local = image(imageID: imageID, maxPixel: maxPixel) {
            return local
        }
        guard let packageRoot else { return nil }
        for relative in relativePaths {
            let url = packageRoot.appendingPathComponent(relative, isDirectory: false)
            if let image = image(at: url, maxPixel: maxPixel, imageID: imageID) {
                if relative.contains("/Thumbnails/") || relative.hasPrefix("Images/Thumbnails/") {
                    if let data = readWithTimeout(url, seconds: readTimeout), !data.isEmpty {
                        MobileLocalDerivativeStore.save(id: imageID, kind: .thumbnail, data: data)
                    }
                } else if relative.contains("/Previews/") || relative.hasPrefix("Images/Previews/") {
                    if let data = readWithTimeout(url, seconds: readTimeout), !data.isEmpty {
                        MobileLocalDerivativeStore.save(id: imageID, kind: .preview, data: data)
                    }
                }
                return image
            }
        }
        return nil
    }

    /// Compatibility — package root required by older call sites.
    static func image(
        imageID: UUID,
        maxPixel: CGFloat,
        packageRoot: URL,
        relativePaths: [String]
    ) -> UIImage? {
        image(
            imageID: imageID,
            maxPixel: maxPixel,
            packageRoot: Optional(packageRoot),
            relativePaths: relativePaths
        )
    }

    static func image(at url: URL, maxPixel: CGFloat, imageID: UUID? = nil) -> UIImage? {
        if let imageID, let cached = cached(imageID: imageID, maxPixel: maxPixel) {
            return cached
        }
        let pathKey = "\(url.path)#\(Int(maxPixel))" as NSString
        if let cached = cache.object(forKey: pathKey) {
            if let imageID {
                cache.setObject(cached, forKey: idKey(imageID: imageID, maxPixel: maxPixel))
            }
            return cached
        }
        guard let data = readWithTimeout(url, seconds: readTimeout), !data.isEmpty else { return nil }
        var keys: [NSString] = [pathKey]
        if let imageID {
            keys.append(idKey(imageID: imageID, maxPixel: maxPixel))
        }
        return decode(data: data, maxPixel: maxPixel, cacheKeys: keys)
    }

    /// Warm list/hero cache after CloudKit apply so cells do not stay on the leaf.
    static func seedCache(imageID: UUID, data: Data) {
        for maxPixel in [160, 220, 320, 360, 800] as [CGFloat] {
            _ = decode(data: data, maxPixel: maxPixel, cacheKeys: [
                idKey(imageID: imageID, maxPixel: maxPixel)
            ])
        }
    }

    /// Decode JPEG bytes already in memory (same source as MobilePhotoViewer).
    static func imageFromJPEGData(_ data: Data, imageID: UUID, maxPixel: CGFloat) -> UIImage? {
        if let cached = cached(imageID: imageID, maxPixel: maxPixel) {
            return cached
        }
        return decode(data: data, maxPixel: maxPixel, cacheKeys: [
            idKey(imageID: imageID, maxPixel: maxPixel)
        ])
    }

    private static func decode(data: Data, maxPixel: CGFloat, cacheKeys: [NSString]) -> UIImage? {
        if let source = CGImageSourceCreateWithData(data as CFData, nil) {
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixel,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true
            ]
            if let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) {
                let image = UIImage(cgImage: cgImage)
                for key in cacheKeys {
                    cache.setObject(image, forKey: key)
                }
                return image
            }
        }
        // Same path as MobilePhotoViewer — some CloudKit JPEGs decode here when ImageIO thumb fails.
        guard let full = UIImage(data: data) else { return nil }
        let image: UIImage
        if full.size.width > maxPixel || full.size.height > maxPixel {
            let scale = min(maxPixel / max(full.size.width, 1), maxPixel / max(full.size.height, 1))
            let size = CGSize(width: full.size.width * scale, height: full.size.height * scale)
            let renderer = UIGraphicsImageRenderer(size: size)
            image = renderer.image { _ in
                full.draw(in: CGRect(origin: .zero, size: size))
            }
        } else {
            image = full
        }
        for key in cacheKeys {
            cache.setObject(image, forKey: key)
        }
        return image
    }

    static func clearCache() {
        cache.removeAllObjects()
    }

    /// Drop cached thumbs for image IDs after a presentation crop changes.
    static func clearCache(for imageIDs: [UUID]) {
        let ids = Set(imageIDs.map(\.uuidString))
        // NSCache has no key enumeration — clear all when any crop changes (lists are small).
        if !ids.isEmpty {
            cache.removeAllObjects()
        }
    }

    private static func idKey(imageID: UUID, maxPixel: CGFloat) -> NSString {
        "id:\(imageID.uuidString)#\(Int(maxPixel))" as NSString
    }

    /// Simulator CloudDocs is flaky; device waits longer so a just-downloaded thumb can open.
    private static var readTimeout: TimeInterval {
        #if targetEnvironment(simulator)
        0.25
        #else
        2.5
        #endif
    }

    private static func readWithTimeout(_ url: URL, seconds: TimeInterval) -> Data? {
        final class Box: @unchecked Sendable { var data: Data? }
        let box = Box()
        let group = DispatchGroup()
        group.enter()
        DispatchQueue.global(qos: .userInitiated).async {
            defer { group.leave() }
            guard let handle = try? FileHandle(forReadingFrom: url) else { return }
            defer { try? handle.close() }
            box.data = try? handle.readToEnd()
        }
        guard group.wait(timeout: .now() + seconds) == .success else { return nil }
        return box.data
    }
}
