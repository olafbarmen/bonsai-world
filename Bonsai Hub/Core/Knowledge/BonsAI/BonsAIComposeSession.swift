//
//  BonsAIComposeSession.swift
//  Bonsai World
//
//  Compose draft lives on a class so SwiftUI remounts cannot wipe typing
//  (same pattern as CollectionEditSession / Edit Collection).
//

import Foundation
import Observation

@Observable
final class BonsAIComposeSession: Identifiable {
    let id: UUID
    var draft: String
    var pendingJPEG: Data?
    var useAPI: Bool
    var askAPIProvider: BonsAIAPIProvider

    init(
        id: UUID = UUID(),
        draft: String = "",
        pendingJPEG: Data? = nil,
        useAPI: Bool = false,
        askAPIProvider: BonsAIAPIProvider = BonsAIAPIConfiguration.provider
    ) {
        self.id = id
        self.draft = draft
        self.pendingJPEG = pendingJPEG
        self.useAPI = useAPI
        self.askAPIProvider = askAPIProvider
    }

    func clearAfterAsk() {
        draft = ""
        pendingJPEG = nil
        useAPI = false
    }
}
