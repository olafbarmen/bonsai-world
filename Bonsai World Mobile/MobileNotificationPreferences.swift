//
//  MobileNotificationPreferences.swift
//  Bonsai World
//
//  My World → Notifications — per-element delivery (Off / In app only / On phone).
//  Device-only; grower can change through the year (mute watering in summer, etc.).
//

import Foundation

enum NotificationDeliveryMode: String, CaseIterable, Identifiable, Sendable {
    case off
    case inAppOnly
    case onPhone

    var id: String { rawValue }

    var title: String {
        switch self {
        case .off: "Off"
        case .inAppOnly: "In app only"
        case .onPhone: "iPhone and app"
        }
    }

    var showsInApp: Bool {
        self == .inAppOnly || self == .onPhone
    }

    var showsOnPhone: Bool {
        self == .onPhone
    }
}

/// Fixed notification elements (digests, weather, Care system). Work types use UUID keys.
enum MobileNotificationElement: String, CaseIterable, Identifiable, Sendable {
    case todayTasks
    case overdueCare
    case weatherCare
    case winterCare
    case springCare
    case greenhouseCheck
    case fertilizerBags
    case seasonalAlerts

    var id: String { rawValue }

    var title: String {
        switch self {
        case .todayTasks: "Today Tasks"
        case .overdueCare: "Overdue Care"
        case .weatherCare: "Weather Care"
        case .winterCare: "Winter Care"
        case .springCare: "Spring Care"
        case .greenhouseCheck: "Greenhouse check"
        case .fertilizerBags: "Fertilizer bags"
        case .seasonalAlerts: "Seasonal alerts"
        }
    }

    fileprivate var defaultsKey: String {
        "bonsai.world.notify.element.\(rawValue)"
    }
}

enum MobileNotificationPreferences {
    /// Work types shown under Notifications (mute through the year). Not the full catalog.
    static let workTypesForSettings: [CanonicalWorkTypeID.Item] = [
        CanonicalWorkTypeID.watering,
        CanonicalWorkTypeID.fertilizing,
        CanonicalWorkTypeID.repotting,
        CanonicalWorkTypeID.id(n: 4), // Root Pruning
        CanonicalWorkTypeID.branchPruning,
        CanonicalWorkTypeID.wiring,
        CanonicalWorkTypeID.wireRemoval,
        CanonicalWorkTypeID.pinching,
        CanonicalWorkTypeID.candleCutting,
        CanonicalWorkTypeID.id(n: 18), // Pest Inspection
        CanonicalWorkTypeID.id(n: 19), // Disease Inspection
        CanonicalWorkTypeID.id(n: 16), // Cleaning
    ].compactMap { id in
        CanonicalWorkTypeID.catalog.first { $0.id == id }
    }

    static func delivery(for element: MobileNotificationElement) -> NotificationDeliveryMode {
        migrateLegacyIfNeeded(for: element)
        guard let raw = UserDefaults.standard.string(forKey: element.defaultsKey),
              let mode = NotificationDeliveryMode(rawValue: raw) else {
            return .onPhone
        }
        return mode
    }

    static func setDelivery(_ mode: NotificationDeliveryMode, for element: MobileNotificationElement) {
        UserDefaults.standard.set(mode.rawValue, forKey: element.defaultsKey)
    }

    static func delivery(forWorkTypeID id: UUID) -> NotificationDeliveryMode {
        let key = workTypeKey(id)
        guard let raw = UserDefaults.standard.string(forKey: key),
              let mode = NotificationDeliveryMode(rawValue: raw) else {
            return .onPhone
        }
        return mode
    }

    static func setDelivery(_ mode: NotificationDeliveryMode, forWorkTypeID id: UUID) {
        UserDefaults.standard.set(mode.rawValue, forKey: workTypeKey(id))
    }

    static func delivery(forSystemKind kind: CareTaskSystemKind) -> NotificationDeliveryMode {
        switch kind {
        case .winterCare: return delivery(for: .winterCare)
        case .springCare: return delivery(for: .springCare)
        case .greenhouseSpringCheck: return delivery(for: .greenhouseCheck)
        case .fertilizerBags: return delivery(for: .fertilizerBags)
        case .pineCandlePinch, .pineDecandle, .mapleShootPinch, .juniperRunnerCut:
            return .onPhone
        }
    }

    /// Any element currently set to On phone (needs notification permission).
    static var needsPhoneAuthorization: Bool {
        MobileNotificationElement.allCases.contains { delivery(for: $0).showsOnPhone }
            || workTypesForSettings.contains { delivery(forWorkTypeID: $0.id).showsOnPhone }
    }

    private static func workTypeKey(_ id: UUID) -> String {
        "bonsai.world.notify.work.\(id.uuidString)"
    }

    /// One-time map from the old Today / Overdue / Weather bool toggles.
    private static func migrateLegacyIfNeeded(for element: MobileNotificationElement) {
        let key = element.defaultsKey
        guard UserDefaults.standard.object(forKey: key) == nil else { return }

        let legacyKey: String?
        switch element {
        case .todayTasks: legacyKey = "bonsai.world.today.tasks.enabled"
        case .overdueCare: legacyKey = "bonsai.world.overdue.tasks.enabled"
        case .weatherCare: legacyKey = "bonsai.world.weather.alerts.enabled"
        default: legacyKey = nil
        }

        if let legacyKey, UserDefaults.standard.object(forKey: legacyKey) != nil {
            let on = UserDefaults.standard.bool(forKey: legacyKey)
            UserDefaults.standard.set((on ? NotificationDeliveryMode.onPhone : .off).rawValue, forKey: key)
        }
    }
}
