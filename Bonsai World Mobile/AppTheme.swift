//
//  AppTheme.swift
//  Bonsai World
//
//  Same cases as Mac `AppTheme` so `BonsaiWorldColors` compiles on iOS.
//  Theme is set in Settings → Appearance (shared UserDefaults key with Mac).
//

import Foundation

enum AppTheme: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case light
    case dark

    var id: String { rawValue }

    var menuTitle: String {
        switch self {
        case .light: "Light"
        case .dark: "Dark"
        }
    }
}
