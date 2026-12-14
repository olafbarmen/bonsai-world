//
//  ShapingSketchInk.swift
//  Bonsai World
//
//  Fixed inks and thicknesses for Shaping draw-on-photo (Mac + iPhone).
//

import Foundation

/// How a continued sketch is written back to Shaping.
enum ShapingSketchSaveMode: String, Sendable {
    /// Replace the sketch that was opened for more drawing.
    case replace
    /// Keep the previous sketch and add this as another photo.
    case saveAsNew
}

/// Fixed pen colors for shaping sketches.
enum ShapingSketchInk: String, CaseIterable, Identifiable, Codable, Sendable {
    case red
    case yellow
    case green
    case white
    case black
    case blue

    var id: String { rawValue }

    var title: String {
        switch self {
        case .red: "Red"
        case .yellow: "Yellow"
        case .green: "Green"
        case .white: "White"
        case .black: "Black"
        case .blue: "Blue"
        }
    }

    /// sRGB 0…1.
    var red: Double {
        switch self {
        case .red: 0.90
        case .yellow: 0.98
        case .green: 0.18
        case .white: 1.0
        case .black: 0.08
        case .blue: 0.12
        }
    }

    var green: Double {
        switch self {
        case .red: 0.16
        case .yellow: 0.82
        case .green: 0.72
        case .white: 1.0
        case .black: 0.08
        case .blue: 0.42
        }
    }

    var blue: Double {
        switch self {
        case .red: 0.14
        case .yellow: 0.10
        case .green: 0.28
        case .white: 1.0
        case .black: 0.08
        case .blue: 0.92
        }
    }
}

/// Fixed stroke widths for shaping sketches.
enum ShapingSketchThickness: String, CaseIterable, Identifiable, Codable, Sendable {
    case fine
    case medium
    case bold

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fine: "Fine"
        case .medium: "Medium"
        case .bold: "Bold"
        }
    }

    /// Line width as a fraction of the shorter side of the draw rect.
    var normalizedWidth: Double {
        switch self {
        case .fine: 0.005
        case .medium: 0.012
        case .bold: 0.024
        }
    }

    /// Approximate point width for a ~360 pt editor canvas.
    var editorLineWidth: Double {
        switch self {
        case .fine: 2.5
        case .medium: 5.5
        case .bold: 11
        }
    }
}

/// One freehand stroke in normalized image coordinates (0…1).
struct ShapingSketchStroke: Identifiable, Hashable, Sendable {
    struct Point: Hashable, Sendable {
        var x: Double
        var y: Double
    }

    var id: UUID
    var ink: ShapingSketchInk
    var thickness: ShapingSketchThickness
    var points: [Point]

    init(
        id: UUID = UUID(),
        ink: ShapingSketchInk,
        thickness: ShapingSketchThickness,
        points: [Point] = []
    ) {
        self.id = id
        self.ink = ink
        self.thickness = thickness
        self.points = points
    }
}
