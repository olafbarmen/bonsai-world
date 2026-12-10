//
//  MacCareNotificationPreferences.swift
//  Bonsai World
//
//  Thin back-compat over ``MacNotificationPreferences`` for Today / Overdue.
//

import Foundation

enum MacCareNotificationPreferences {
    static var isTodayEnabled: Bool {
        get { MacNotificationPreferences.delivery(for: .todayTasks).showsOnMac }
        set {
            MacNotificationPreferences.setDelivery(
                newValue ? .onPhone : .off,
                for: .todayTasks
            )
        }
    }

    static var isOverdueEnabled: Bool {
        get { MacNotificationPreferences.delivery(for: .overdueCare).showsOnMac }
        set {
            MacNotificationPreferences.setDelivery(
                newValue ? .onPhone : .off,
                for: .overdueCare
            )
        }
    }
}
