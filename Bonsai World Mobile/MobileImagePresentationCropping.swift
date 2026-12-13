//
//  MobileImagePresentationCropping.swift
//  Bonsai World
//
//  Pixel crop of an Original using a normalized (0…1) presentation rectangle.
//  UIKit / CoreGraphics path — Original bytes are never modified.
//

import CoreGraphics
import Foundation
import ImageIO
import UIKit

enum MobileImagePresentationCropping {
    /// Returns `original` when the crop is full-frame or cannot be applied.
    static func croppedImage(
        from original: UIImage,
        normalizedCrop: CGRect,
        rotationDegrees: Int = 0,
        isMirroredHorizontally: Bool = false,
        straightenDegrees: Double = 0
    ) -> UIImage {
        var oriented = rotated(original, degrees: rotationDegrees)
        if isMirroredHorizontally {
            oriented = mirroredHorizontally(oriented)
        }
        oriented = straightened(oriented, degrees: straightenDegrees)
        let crop = sanitized(normalizedCrop)
        guard !isFullFrame(crop) else { return oriented }
        guard let cgImage = oriented.cgImage else { return oriented }

        let pixelBounds = CGRect(x: 0, y: 0, width: cgImage.width, height: cgImage.height)
        let pixelCrop = CGRect(
            x: crop.minX * pixelBounds.width,
            y: crop.minY * pixelBounds.height,
            width: crop.width * pixelBounds.width,
            height: crop.height * pixelBounds.height
        )
        .integral
        .intersection(pixelBounds)

        guard pixelCrop.width >= 1, pixelCrop.height >= 1,
              let cropped = cgImage.cropping(to: pixelCrop) else {
            return oriented
        }
        return UIImage(cgImage: cropped, scale: oriented.scale, orientation: .up)
    }

    /// Decode bytes to UIImage (ImageIO fallback for HEIC).
    static func decodeUIImage(from data: Data, maxPixelSize: Int? = nil) -> UIImage? {
        if let maxPixelSize {
            return imageIOThumbnail(from: data, maxPixelSize: maxPixelSize)
                ?? UIImage(data: data).map { downscaled($0, maxDimension: CGFloat(maxPixelSize)) }
                ?? imageIOFull(from: data).map { downscaled($0, maxDimension: CGFloat(maxPixelSize)) }
        }
        return UIImage(data: data) ?? imageIOFull(from: data)
    }

    /// Decode + apply recipe. Prefer ImageIO thumbnail when maxPixelSize is set.
    static func displayImage(
        from data: Data,
        normalizedCrop: CGRect,
        rotationDegrees: Int = 0,
        isMirroredHorizontally: Bool = false,
        straightenDegrees: Double = 0,
        maxPixelSize: Int? = nil
    ) -> UIImage? {
        let base: UIImage?
        if let maxPixelSize {
            base = imageIOThumbnail(from: data, maxPixelSize: maxPixelSize)
                ?? UIImage(data: data).map { downscaled($0, maxDimension: CGFloat(maxPixelSize)) }
        } else {
            base = UIImage(data: data) ?? imageIOFull(from: data)
        }
        guard let base else { return nil }
        return croppedImage(
            from: base,
            normalizedCrop: normalizedCrop,
            rotationDegrees: rotationDegrees,
            isMirroredHorizontally: isMirroredHorizontally,
            straightenDegrees: straightenDegrees
        )
    }

    static func rotated(_ image: UIImage, degrees: Int) -> UIImage {
        let turns = ((degrees / 90) % 4 + 4) % 4
        guard turns != 0, let cgImage = image.cgImage else { return image }

        let sourceSize = CGSize(width: cgImage.width, height: cgImage.height)
        let destSize = turns % 2 == 1
            ? CGSize(width: sourceSize.height, height: sourceSize.width)
            : sourceSize
        let radians = -CGFloat(turns) * .pi / 2
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: destSize, format: format)
        return renderer.image { ctx in
            let context = ctx.cgContext
            context.translateBy(x: destSize.width / 2, y: destSize.height / 2)
            context.rotate(by: radians)
            context.translateBy(x: -sourceSize.width / 2, y: -sourceSize.height / 2)
            context.draw(cgImage, in: CGRect(origin: .zero, size: sourceSize))
        }
    }

    static func mirroredHorizontally(_ image: UIImage) -> UIImage {
        guard let cgImage = image.cgImage else { return image }
        let size = CGSize(width: cgImage.width, height: cgImage.height)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { ctx in
            let context = ctx.cgContext
            context.translateBy(x: size.width, y: 0)
            context.scaleBy(x: -1, y: 1)
            context.draw(cgImage, in: CGRect(origin: .zero, size: size))
        }
    }

    static func straightened(_ image: UIImage, degrees: Double) -> UIImage {
        let clamped = ImagePresentationMetadata.clampedStraighten(degrees)
        guard abs(clamped) > 0.01, let cgImage = image.cgImage else { return image }

        let sourceSize = CGSize(width: cgImage.width, height: cgImage.height)
        let radians = clamped * .pi / 180
        let cosA = abs(cos(radians))
        let sinA = abs(sin(radians))
        let destSize = CGSize(
            width: sourceSize.width * cosA + sourceSize.height * sinA,
            height: sourceSize.width * sinA + sourceSize.height * cosA
        )
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: destSize, format: format)
        return renderer.image { ctx in
            let context = ctx.cgContext
            context.translateBy(x: destSize.width / 2, y: destSize.height / 2)
            context.rotate(by: -CGFloat(clamped) * .pi / 180)
            context.translateBy(x: -sourceSize.width / 2, y: -sourceSize.height / 2)
            context.draw(cgImage, in: CGRect(origin: .zero, size: sourceSize))
        }
    }

    static func downscaled(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > maxDimension, longest > 0 else { return image }
        let scale = maxDimension / longest
        let target = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: target)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }

    static func isFullFrame(_ crop: CGRect) -> Bool {
        let c = sanitized(crop)
        return c.minX <= 0.001
            && c.minY <= 0.001
            && c.maxX >= 0.999
            && c.maxY >= 0.999
    }

    private static func sanitized(_ crop: CGRect) -> CGRect {
        crop.standardized.intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
    }

    private static func imageIOThumbnail(from data: Data, maxPixelSize: Int) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }

    private static func imageIOFull(from data: Data) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }
}
