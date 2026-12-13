//
//  BonsAIDialogCloudBridge.swift
//  Bonsai World
//
//  Hooks BonsAIDialogStore into LibraryCloudSyncEngine (Keep on both devices).
//

import Foundation

@MainActor
enum BonsAIDialogCloudBridge {
    private static weak var engine: LibraryCloudSyncEngine?

    static func attach(engine: LibraryCloudSyncEngine) {
        self.engine = engine
    }

    static func enqueue(dialogID: UUID, deleted: Bool = false) {
        engine?.enqueueBonsAIDialogChange(dialogID: dialogID, deleted: deleted)
    }
}
