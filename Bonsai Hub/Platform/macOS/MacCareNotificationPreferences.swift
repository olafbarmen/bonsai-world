//
//  MacCareNotificationPreferences.swift
//  Bonsai World
//
//  Device-only toggles for Mac care notifications. Same UserDefaults keys as
//  the iPhone companion so a future shared package can unify without migration.
//

import Foundation

enum MacCareNotificationPreferences {
    private static let todayEnabledKey = "bonsai.world.today.tasks.enabled"
    private static let overdueEnabledKey = "bonsai.world.overdue.tasks.enabled"

    /// Grower preference. Default on.
    static var isTodayEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: todayEnabledKey) == nil { return true }
            return UserDefaults.standard.bool(forKey: todayEnabledKey)
        }
        set { UserDefaults.standard.set(newValue, forKey: todayEnabledKey) }
    }

    /// Grower preference. Default on.
    static var isOverdueEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: overdueEnabledKey) == nil { return true }
            return UserDefaults.standard.bool(forKey: overdueEnabledKey)
        }
        set { UserDefaults.standard.set(newValue, forKey: overdueEnabledKey) }
    }
}
