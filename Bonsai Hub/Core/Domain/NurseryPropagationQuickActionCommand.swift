//
//  NurseryPropagationQuickActionCommand.swift
//  Bonsai World
//
//  Platform-independent commands from Context Tools → Nursery detail.
//

import Foundation

enum NurseryPropagationQuickActionCommand: String, Hashable, Sendable {
    case advanceStage
    case transferToTree
    case markFailed
    case delete
}

/// One-shot request so SwiftUI can observe distinct enqueues of the same command.
struct NurseryPropagationQuickActionRequest: Hashable, Sendable, Identifiable {
    let id: UUID
    let command: NurseryPropagationQuickActionCommand

    init(command: NurseryPropagationQuickActionCommand) {
        self.id = UUID()
        self.command = command
    }
}
