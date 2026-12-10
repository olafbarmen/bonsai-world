//
//  MacNotificationPreferences.swift
//  Bonsai World
//
//  My World → Notifications — per-element delivery (Off / In app only / Mac and app).
//  Same UserDefaults keys as iPhone so device prefs stay parallel.
//

import Foundation

enum MacNotificationDeliveryMode: String, CaseIterable, Identifiable, Sendable {
    case off
    case inAppOnly
    case onPhone

    var id: String { rawValue }

    var title: String {
        switch self {
        case .off: "Off"
        case .inAppOnly: "In app only"
        case .onPhone: "Mac and app"
        }
    }

    var showsInApp: Bool {
        self == .inAppOnly || self == .onPhone
    }

    var showsOnMac: Bool {
        self == .onPhone
    }
}

enum MacNotificationElement: String, CaseIterable, Identifiable, Sendable {
    case todayTasks
    case overdueCare
    case weatherCare
    case winterCare
    case springCare
    case greenhouseCheck
    case fertilizerBags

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
        }
    }

    fileprivate var defaultsKey: String {
        "bonsai.world.notify.element.\(rawValue)"
    }
}

enum MacNotificationPreferences {
    static let workTypesForSettings: [CanonicalWorkTypeID.Item] = [
        CanonicalWorkTypeID.watering,
        CanonicalWorkTypeID.fertilizing,
        CanonicalWorkTypeID.repotting,
        CanonicalWorkTypeID.id(n: 4),
        CanonicalWorkTypeID.branchPruning,
        CanonicalWorkTypeID.wiring,
        CanonicalWorkTypeID.wireRemoval,
        CanonicalWorkTypeID.pinching,
        CanonicalWorkTypeID.candleCutting,
        CanonicalWorkTypeID.id(n: 18),
        CanonicalWorkTypeID.id(n: 19),
        CanonicalWorkTypeID.id(n: 16),
    ].compactMap { id in
        CanonicalWorkTypeID.catalog.first { $0.id == id }
    }

    static func delivery(for element: MacNotificationElement) -> MacNotificationDeliveryMode {
        migrateLegacyIfNeeded(for: element)
        guard let raw = UserDefaults.standard.string(forKey: element.defaultsKey),
              let mode = MacNotificationDeliveryMode(rawValue: raw) else {
            return .onPhone
        }
        return mode
    }

    static func setDelivery(_ mode: MacNotificationDeliveryMode, for element: MacNotificationElement) {
        UserDefaults.standard.set(mode.rawValue, forKey: element.defaultsKey)
    }

    static func delivery(forWorkTypeID id: UUID) -> MacNotificationDeliveryMode {
        let key = workTypeKey(id)
        guard let raw = UserDefaults.standard.string(forKey: key),
              let mode = MacNotificationDeliveryMode(rawValue: raw) else {
            return .onPhone
        }
        return mode
    }

    static func setDelivery(_ mode: MacNotificationDeliveryMode, forWorkTypeID id: UUID) {
        UserDefaults.standard.set(mode.rawValue, forKey: workTypeKey(id))
    }

    static func delivery(forSystemKind kind: CareTaskSystemKind) -> MacNotificationDeliveryMode {
        switch kind {
        case .winterCare: return delivery(for: .winterCare)
        case .springCare: return delivery(for: .springCare)
        case .greenhouseSpringCheck: return delivery(for: .greenhouseCheck)
        case .fertilizerBags: return delivery(for: .fertilizerBags)
        case .pineCandlePinch, .pineDecandle, .mapleShootPinch, .juniperRunnerCut:
            return .onPhone
        }
    }

    private static func workTypeKey(_ id: UUID) -> String {
        "bonsai.world.notify.work.\(id.uuidString)"
    }

    private static func migrateLegacyIfNeeded(for element: MacNotificationElement) {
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
            UserDefaults.standard.set(
                (on ? MacNotificationDeliveryMode.onPhone : .off).rawValue,
                forKey: key
            )
        }
    }
}
