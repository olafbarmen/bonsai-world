//
//  MobileImageThumbnail.swift
//  Bonsai World
//
//  Downscales one library file for a list or hero. Prefer Thumbnail/Preview URLs.
//  Uses a timed FileHandle read — never getattrlist on the hot path (Simulator bird spam).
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
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }
        let image = UIImage(cgImage: cgImage)
        cache.setObject(image, forKey: pathKey)
        if let imageID {
            cache.setObject(image, forKey: idKey(imageID: imageID, maxPixel: maxPixel))
        }
        return image
    }

    static func clearCache() {
        cache.removeAllObjects()
    }

    private static func idKey(imageID: UUID, maxPixel: CGFloat) -> NSString {
        "id:\(imageID.uuidString)#\(Int(maxPixel))" as NSString
    }

    /// Simulator CloudDocs is flaky; device can wait a bit longer before giving up.
    private static var readTimeout: TimeInterval {
        #if targetEnvironment(simulator)
        0.25
        #else
        1.0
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
