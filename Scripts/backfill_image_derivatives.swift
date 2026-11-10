#!/usr/bin/env swift
// Builds Images/Thumbnails + Images/Previews from local Originals.
// Run outside the Mac app sandbox when iCloud Originals are slow to read in-process:
//   swift Scripts/backfill_image_derivatives.swift
//
import Darwin
import Foundation
import ImageIO

let lib = URL(
    fileURLWithPath: NSHomeDirectory()
        + "/Library/Mobile Documents/iCloud~no~olafbarmen~BonsaiWorld/Documents/Bonsai World Library"
)
let catalogURL = lib.appendingPathComponent("Images/Catalog.json")
let originals = lib.appendingPathComponent("Images/Originals", isDirectory: true)
let thumbs = lib.appendingPathComponent("Images/Thumbnails", isDirectory: true)
let previews = lib.appendingPathComponent("Images/Previews", isDirectory: true)
try FileManager.default.createDirectory(at: thumbs, withIntermediateDirectories: true)
try FileManager.default.createDirectory(at: previews, withIntermediateDirectories: true)

struct Asset: Decodable {
    let id: UUID
    let relativePath: String
    let fileName: String
}

let assets = try JSONDecoder().decode([Asset].self, from: Data(contentsOf: catalogURL))

func isDataless(_ url: URL) -> Bool {
    var attributeList = attrlist()
    attributeList.bitmapcount = u_short(ATTR_BIT_MAP_COUNT)
    attributeList.commonattr = attrgroup_t(ATTR_CMN_FLAGS)
    var buffer = (length: UInt32(0), flags: UInt32(0))
    let result = url.withUnsafeFileSystemRepresentation { path -> Int32 in
        guard let path else { return -1 }
        return getattrlist(path, &attributeList, &buffer, MemoryLayout.size(ofValue: buffer), 0)
    }
    return result == 0 && (buffer.flags & UInt32(SF_DATALESS) != 0)
}

func jpeg(from data: Data, maxPixel: Int, quality: CGFloat) -> Data? {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
    let options: [CFString: Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: maxPixel,
        kCGImageSourceShouldCacheImmediately: true
    ]
    guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
    let out = NSMutableData()
    guard let dest = CGImageDestinationCreateWithData(out, "public.jpeg" as CFString, 1, nil) else { return nil }
    CGImageDestinationAddImage(dest, cg, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
    guard CGImageDestinationFinalize(dest) else { return nil }
    return out as Data
}

var built = 0
var skipped = 0
var failed = 0
for asset in assets {
    let thumbURL = thumbs.appendingPathComponent(asset.id.uuidString).appendingPathExtension("jpg")
    let previewURL = previews.appendingPathComponent(asset.id.uuidString).appendingPathExtension("jpg")
    if FileManager.default.fileExists(atPath: thumbURL.path),
       FileManager.default.fileExists(atPath: previewURL.path) {
        skipped += 1
        continue
    }
    let ext = (asset.relativePath as NSString).pathExtension
    let originalURL = originals.appendingPathComponent(asset.id.uuidString).appendingPathExtension(ext)
    guard FileManager.default.fileExists(atPath: originalURL.path) else {
        failed += 1
        continue
    }
    if isDataless(originalURL) {
        failed += 1
        continue
    }
    guard let data = try? Data(contentsOf: originalURL), !data.isEmpty else {
        failed += 1
        continue
    }
    if let thumb = jpeg(from: data, maxPixel: 512, quality: 0.72) {
        try? thumb.write(to: thumbURL, options: .atomic)
    }
    if let preview = jpeg(from: data, maxPixel: 2048, quality: 0.82) {
        try? preview.write(to: previewURL, options: .atomic)
    }
    built += 1
    if built.isMultiple(of: 25) { print("built \(built)...") }
}

print("done built=\(built) skipped=\(skipped) failed_or_dataless=\(failed)")
print("thumbs=\(try FileManager.default.contentsOfDirectory(atPath: thumbs.path).count)")
print("previews=\(try FileManager.default.contentsOfDirectory(atPath: previews.path).count)")
