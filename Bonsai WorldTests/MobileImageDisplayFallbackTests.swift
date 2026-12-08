//
//  MobileImageDisplayFallbackTests.swift
//  Bonsai WorldTests
//
//  Proves list/detail photo paths can resolve Thumbnail when Original is missing,
//  and that .jpeg originals are found when Catalog rows are absent.
//

import Foundation
import Testing
import UIKit
@testable import Bonsai_World

struct MobileImageDisplayFallbackTests {
    private let liveThumbID = UUID(uuidString: "672650EF-9B5F-4DE0-9B61-D0C93E724BA2")!
    private let liveTreeID = UUID(uuidString: "00000000-0000-4000-8000-00000000ACE1")!

    private func makeTempStore() throws -> (MobileLibraryStore, URL) {
        let temp = FileManager.default.temporaryDirectory
            .appendingPathComponent("bonsai-ios-image-fallback-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
        let store = MobileLibraryStore(rootURL: temp)
        try store.ensureFolderStructure()
        return (store, temp)
    }

    private func installThumbnail(into store: MobileLibraryStore) throws -> Data {
        let live = URL(fileURLWithPath:
            NSString("~/Library/Mobile Documents/iCloud~no~olafbarmen~BonsaiWorld/Documents/Bonsai World Library")
                .expandingTildeInPath
        )
        let src = live
            .appendingPathComponent("Images/Thumbnails/\(liveThumbID.uuidString).jpg", isDirectory: false)
        let data: Data
        if FileManager.default.fileExists(atPath: src.path) {
            data = try Data(contentsOf: src)
        } else {
            // Fallback fixture when live iCloud package is absent.
            data = Self.tinyJPEG
        }
        try store.saveImageData(
            data,
            relativePath: MobileImageDerivativeKind.thumbnail.relativePath(id: liveThumbID)
        )
        return data
    }

    private static var tinyJPEG: Data {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 16, height: 16))
        let image = renderer.image { context in
            UIColor.systemGreen.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 16, height: 16))
        }
        return image.jpegData(compressionQuality: 0.85) ?? Data()
    }

    @Test func thumbnailLoadsWhenOriginalMissing() throws {
        let (store, temp) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: temp) }

        let thumbBytes = try installThumbnail(into: store)
        #expect(thumbBytes.count > 10)

        let tree = Tree(
            id: liveTreeID,
            botanicalName: "Acer palmatum",
            nickname: "Fallback Test",
            bonsaiName: "TEST-IMG-001",
            locationID: CanonicalLocationID.altan,
            primaryImageID: liveThumbID,
            imageIDs: [liveThumbID]
        )
        try store.saveTrees([tree])

        let library = DemoLibrary(store: store)
        #expect(library.tree(id: liveTreeID)?.primaryImageID == liveThumbID)

        let plan = try #require(
            library.imageDisplayCandidates(for: liveThumbID, preferredMaxPixel: 160)
        )
        #expect(plan.paths.contains(MobileImageDerivativeKind.thumbnail.relativePath(id: liveThumbID)))
        #expect(plan.paths.contains { $0.contains("Originals/") })

        // Original is absent — jpegData must still return the resident thumbnail.
        #expect(store.residentImageData(relativePath: ImageAsset.originalsRelativePath(id: liveThumbID)) == nil)
        let jpeg = try #require(library.jpegData(for: liveThumbID))
        #expect(jpeg.count > 10)

        let thumbURL = store.url(for: MobileImageDerivativeKind.thumbnail.relativePath(id: liveThumbID))
        let uiImage = try #require(
            MobileImageThumbnail.image(at: thumbURL, maxPixel: 160, imageID: liveThumbID)
        )
        #expect(uiImage.size.width > 1)
        #expect(uiImage.size.height > 1)
    }

    @Test func originalJpegFoundWithoutCatalogRow() throws {
        let (store, temp) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: temp) }

        let id = UUID()
        let jpeg = Self.tinyJPEG
        try store.saveImageData(
            jpeg,
            relativePath: ImageAsset.originalsRelativePath(id: id, fileExtension: "jpeg")
        )

        let library = DemoLibrary(store: store)
        #expect(library.asset(id: id) == nil)

        let plan = try #require(library.imageDisplayCandidates(for: id, preferredMaxPixel: 160))
        #expect(plan.paths.contains(ImageAsset.originalsRelativePath(id: id, fileExtension: "jpeg")))

        let data = try #require(library.jpegData(for: id))
        #expect(data == jpeg)
    }
}
