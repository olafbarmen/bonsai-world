//
//  ImageDerivativeEncoder.swift
//  Bonsai World
//
//  Builds JPEG Thumbnail / Preview bytes from an Original (ImageIO only).
//

import CoreGraphics
import Foundation
import ImageIO

enum ImageDerivativeEncoder {
    /// Returns JPEG data scaled to `kind.maxPixelSize`, or `nil` if encode fails.
    static func jpegData(from original: Data, kind: ImageDerivativeKind) -> Data? {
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
