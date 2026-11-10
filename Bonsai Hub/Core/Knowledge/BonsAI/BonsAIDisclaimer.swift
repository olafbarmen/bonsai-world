//
//  BonsAIDisclaimer.swift
//  Bonsai World
//
//  Shown before the first BonsAI question. Acceptance is per device.
//

import Foundation

enum BonsAIDisclaimer {
    static let title = "Disclaimer"
    static let body = "BonsAI can be wrong. Check the advice before you act, especially on disease, chemicals, and repotting. You decide what happens to your trees. The developer is not responsible for advice given by the AI."
    /// Stays on the page after the grower accepts the disclaimer.
    static let reminder = "BonsAI can be wrong. The developer is not responsible for advice given by the AI."

    private static let defaultsKey = "bonsai.disclaimer.accepted"

    static var isAccepted: Bool {
        UserDefaults.standard.bool(forKey: defaultsKey)
    }

    static func accept() {
        UserDefaults.standard.set(true, forKey: defaultsKey)
    }
}
