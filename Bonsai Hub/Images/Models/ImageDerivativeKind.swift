//
//  ImageDerivativeKind.swift
//  Bonsai World
//
//  Package-local image sizes that sync via iCloud Drive.
//  Lists use Thumbnails; Overview uses Previews; open/crop uses Originals.
//

import Foundation

enum ImageDerivativeKind: String, Sendable {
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
        case .thumbnail: LibraryPackageLayout.imagesThumbnails
        case .preview: LibraryPackageLayout.imagesPreviews
        }
    }

    func relativePath(id: UUID) -> String {
        "\(folder)/\(id.uuidString).jpg"
    }

    /// List cells and small strip tiles.
    static func preferred(forMaxPixelSize maxPixelSize: Int) -> ImageDerivativeKind {
        maxPixelSize <= 768 ? .thumbnail : .preview
    }
}
