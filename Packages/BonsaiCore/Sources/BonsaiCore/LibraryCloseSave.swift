//
//  LibraryCloseSave.swift
//  BonsaiCore
//
//  Runs registered saves on the main thread when the app is actually closing.
//  Handlers stay idle while the grower is working.
//

import Foundation

/// One-shot flush of open edits when Mac quits or iPhone leaves the foreground.
@MainActor
enum LibraryCloseSave {
    private static var handlers: [UUID: () -> Void] = [:]

    @discardableResult
    static func add(_ handler: @escaping () -> Void) -> UUID {
        let id = UUID()
        handlers[id] = handler
        return id
    }

    static func remove(_ id: UUID) {
        handlers.removeValue(forKey: id)
    }

    /// Calls every registered save. Copies the list first so a save may dismiss its view.
    static func flush() {
        let pending = Array(handlers.values)
        for handler in pending {
            handler()
        }
    }
}
