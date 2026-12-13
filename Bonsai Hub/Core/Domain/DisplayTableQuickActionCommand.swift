//
//  DisplayTableQuickActionCommand.swift
//  Bonsai World
//

import Foundation

enum DisplayTableQuickActionCommand: String, Hashable, Sendable {
    case editTable
    case addImage
    case markSold
    case markBroken
    case markRetired
    case returnToAvailable
    case deleteTable
    case cancel
}

struct DisplayTableQuickActionRequest: Hashable, Sendable, Identifiable {
    let id: UUID
    let command: DisplayTableQuickActionCommand

    init(command: DisplayTableQuickActionCommand) {
        self.id = UUID()
        self.command = command
    }
}

enum DisplayTableServiceError: Error, LocalizedError, Sendable {
    case identityLocked
    case notAvailable
    case treeNotFound
    case workTableCannotLinkTree

    var errorDescription: String? {
        switch self {
        case .identityLocked:
            return "Table ID cannot be changed after a table is created."
        case .notAvailable:
            return "That table is not Available and cannot be assigned to a tree."
        case .treeNotFound:
            return "That tree could not be found."
        case .workTableCannotLinkTree:
            return "Work tables cannot be linked to a tree. Use a Display table."
        }
    }
}
