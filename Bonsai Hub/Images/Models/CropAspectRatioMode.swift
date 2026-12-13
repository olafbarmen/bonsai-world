//
//  CropAspectRatioMode.swift
//  Bonsai World
//
//  Predefined crop aspect ratios for non-destructive presentation metadata.
//

import CoreGraphics
import Foundation

/// Aspect ratio preset for the Crop Workspace.
enum CropAspectRatioMode: String, Codable, CaseIterable, Hashable, Sendable {
    case original
    case square
    case landscape
    case portrait
    case treePortrait
    case custom

    var title: String {
        switch self {
        case .original: "Original"
        case .square: "Square"
        case .landscape: "Landscape"
        case .portrait: "Portrait"
        case .treePortrait: "Tree Portrait"
        case .custom: "Custom"
        }
    }

    /// Fixed width:height ratio; `nil` means free-form (Original / Custom).
    var fixedAspectRatio: CGFloat? {
        switch self {
        case .original, .custom: nil
        case .square: 1
        case .landscape: 4.0 / 3.0
        case .portrait: 5.0 / 6.0
        case .treePortrait: 2.0 / 3.0
        }
    }

    /// Whether this mode is selectable today (Tree Portrait reserved for future).
    var isSelectable: Bool {
        self != .treePortrait
    }

    /// Mobile / shared picker — all current selectable modes.
    static var selectableMenuOptions: [CropAspectRatioMode] {
        allCases.filter(\.isSelectable)
    }
}
