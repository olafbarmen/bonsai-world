//
//  ProjectQuickActionCommand.swift
//  Bonsai World
//
//  Commands from Context Tools → Projects detail.
//

import Foundation

enum ProjectQuickActionCommand: String, Hashable, Sendable {
    case moveToTree
    case changeStyle
    case linkTree
    case discard
    case addInspirationPhoto
    case addProjectPhoto
}

struct ProjectQuickActionRequest: Hashable, Sendable, Identifiable {
    let id: UUID
    let command: ProjectQuickActionCommand

    init(command: ProjectQuickActionCommand) {
        self.id = UUID()
        self.command = command
    }
}
