//
//  ImageCameraReader.swift
//  Bonsai World
//
//  Reads Camera make/model from image TIFF metadata via ImageIO.
//

import Foundation
import ImageIO

enum ImageCameraReader {
    /// TIFF Make + Model (e.g. "Apple iPhone 15 Pro"). Returns nil when absent.
    static func camera(from data: Data) -> String? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let tiff = properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
        else {
            return nil
        }

        let make = cleaned(tiff[kCGImagePropertyTIFFMake] as? String)
        let model = cleaned(tiff[kCGImagePropertyTIFFModel] as? String)

        switch (make, model) {
        case let (make?, model?) where model.localizedCaseInsensitiveContains(make):
            return model
        case let (make?, model?):
            return "\(make) \(model)"
        case let (nil, model?):
            return model
        case let (make?, nil):
            return make
        case (nil, nil):
            return nil
        }
    }

    private static func cleaned(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
