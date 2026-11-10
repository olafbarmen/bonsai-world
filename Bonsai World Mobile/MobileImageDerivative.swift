//
//  MobileImageDerivative.swift
//  Bonsai World
//
//  Package-local Thumbnail / Preview JPEGs — same layout as Mac.
//  Lists and heroes must prefer these over Originals.
//

import Darwin
import Foundation
import ImageIO
import UIKit

enum MobileImageDerivativeKind {
    case thumbnail
    case preview

    var maxPixelSize: Int {
        switch self {
        case .thumbnail: 512
        case .preview: 2048
        }
    }

    var jpegQuality: CGFloat {
        switch self {
        case .thumbnail: 0.72
        case .preview: 0.82
        }
    }

    var folder: String {
        switch self {
        case .thumbnail: MobileLibraryPackageLayout.imagesThumbnails
        case .preview: MobileLibraryPackageLayout.imagesPreviews
        }
    }

    func relativePath(id: UUID) -> String {
        "\(folder)/\(id.uuidString).jpg"
    }

    static func preferred(forMaxPixel maxPixel: CGFloat) -> MobileImageDerivativeKind {
        maxPixel <= 768 ? .thumbnail : .preview
    }
}

enum MobileImageDerivativeEncoder {
    static func jpegData(from original: Data, kind: MobileImageDerivativeKind) -> Data? {
        guard let source = CGImageSourceCreateWithData(original as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: kind.maxPixelSize,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }
        let mutable = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            mutable,
            "public.jpeg" as CFString,
            1,
            nil
        ) else {
            return nil
        }
        let encodeOptions: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: kind.jpegQuality
        ]
        CGImageDestinationAddImage(destination, cgImage, encodeOptions as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return mutable as Data
    }
}

enum MobileImageFileSafety {
    /// `true` when the file is dataless, missing, or getattrlist did not finish quickly.
    /// Call only off the main actor — Simulator can stall on ubiquity paths.
    static func isDatalessOrUncertain(_ url: URL) -> Bool {
        final class Box: @unchecked Sendable {
            var datalessOrBad = true
        }
        let box = Box()
        let group = DispatchGroup()
        group.enter()
        DispatchQueue.global(qos: .userInitiated).async {
            defer { group.leave() }
            var attributeList = attrlist()
            attributeList.bitmapcount = u_short(ATTR_BIT_MAP_COUNT)
            attributeList.commonattr = attrgroup_t(ATTR_CMN_FLAGS)
            var buffer = (length: UInt32(0), flags: UInt32(0))
            let result = url.withUnsafeFileSystemRepresentation { pathPtr -> Int32 in
                guard let pathPtr else { return -1 }
                return getattrlist(pathPtr, &attributeList, &buffer, MemoryLayout.size(ofValue: buffer), 0)
            }
            if result != 0 {
                box.datalessOrBad = true
            } else {
                box.datalessOrBad = (buffer.flags & UInt32(SF_DATALESS) != 0)
            }
        }
        if group.wait(timeout: .now() + 0.05) != .success {
            return true
        }
        return box.datalessOrBad
    }
}
