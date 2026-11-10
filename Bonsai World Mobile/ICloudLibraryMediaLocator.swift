//
//  ICloudLibraryMediaLocator.swift
//  Bonsai World
//
//  Finds Images/Catalog.json and JPEGs in the shared iCloud package.
//  Same rule as Trees.json: startDownloading on a guessed path is a no-op
//  until CloudDocs lists the file.
//

import Foundation

/// Discovers the Mac photo catalog via NSMetadataQuery.
final class ICloudLibraryMediaLocator: NSObject {
    private var query: NSMetadataQuery?
    var onCatalogReady: ((URL) -> Void)?
    var onImageListed: ((URL) -> Void)?

    func start() {
        guard query == nil else { return }
        let query = NSMetadataQuery()
        query.searchScopes = [NSMetadataQueryUbiquitousDocumentsScope]
        query.predicate = NSPredicate(
            format: "%K == %@ OR %K LIKE %@ OR %K LIKE %@",
            NSMetadataItemFSNameKey, "Catalog.json",
            NSMetadataItemFSNameKey, "*.jpg",
            NSMetadataItemFSNameKey, "*.jpeg"
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(queryDidChange(_:)),
            name: .NSMetadataQueryDidFinishGathering,
            object: query
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(queryDidChange(_:)),
            name: .NSMetadataQueryDidUpdate,
            object: query
        )
        self.query = query
        query.start()
        print("Bonsai World: started iCloud Images metadata query")
    }

    func stop() {
        guard let query else { return }
        query.stop()
        NotificationCenter.default.removeObserver(self, name: .NSMetadataQueryDidFinishGathering, object: query)
        NotificationCenter.default.removeObserver(self, name: .NSMetadataQueryDidUpdate, object: query)
        self.query = nil
    }

    @objc private func queryDidChange(_ notification: Notification) {
        guard let query else { return }
        query.disableUpdates()
        defer { query.enableUpdates() }
        for raw in query.results {
            guard let item = raw as? NSMetadataItem,
                  let url = item.value(forAttribute: NSMetadataItemURLKey) as? URL,
                  Self.shouldFetchForLists(url)
            else { continue }
            CloudDownload.forceRequest(url)
            let status = item.value(forAttribute: NSMetadataUbiquitousItemDownloadingStatusKey) as? String
            let ready = status == NSMetadataUbiquitousItemDownloadingStatusCurrent
                || status == NSMetadataUbiquitousItemDownloadingStatusDownloaded
                || FileManager.default.fileExists(atPath: url.path)
            guard ready else { continue }
            if url.lastPathComponent == "Catalog.json" {
                print("Bonsai World: metadata query found Images/Catalog.json")
                onCatalogReady?(url)
            } else {
                onImageListed?(url)
            }
        }
    }

    /// Lists need Catalog.json and Thumbnails only — not Originals (1+ GB).
    static func shouldFetchForLists(_ url: URL) -> Bool {
        guard BonsaiWorldICloudLibrary.isSharedLibraryImagesFile(url) else { return false }
        if url.lastPathComponent == "Catalog.json" { return true }
        return url.path.contains("/Images/Thumbnails/")
    }

    deinit {
        stop()
    }
}
