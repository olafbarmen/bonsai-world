//
//  MobileLibraryBackupReminder.swift
//  Bonsai World
//
//  Same intervals / actions as Mac AppSettings library backup reminder.
//

import Foundation

enum MobileLibraryBackupReminderInterval: String, CaseIterable, Identifiable, Sendable {
    case everyWeek
    case everyTwoWeeks
    case everyMonth
    case off

    var id: String { rawValue }

    var title: String {
        switch self {
        case .everyWeek: "Every week"
        case .everyTwoWeeks: "Every 2 weeks"
        case .everyMonth: "Every month"
        case .off: "Off"
        }
    }

    var intervalDays: Int? {
        switch self {
        case .everyWeek: 7
        case .everyTwoWeeks: 14
        case .everyMonth: 30
        case .off: nil
        }
    }
}

enum MobileLibraryBackupReminder {
    private static let intervalKey = "falo.mobile.libraryBackupReminderInterval"
    private static let lastBackupKey = "falo.mobile.lastLibraryBackupAt"
    private static let postponedKey = "falo.mobile.libraryBackupReminderPostponedUntil"

    static var interval: MobileLibraryBackupReminderInterval {
        get {
            UserDefaults.standard.string(forKey: intervalKey)
                .flatMap(MobileLibraryBackupReminderInterval.init) ?? .everyWeek
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: intervalKey)
        }
    }

    static var lastBackupAt: Date? {
        get { UserDefaults.standard.object(forKey: lastBackupKey) as? Date }
        set {
            if let newValue {
                UserDefaults.standard.set(newValue, forKey: lastBackupKey)
            } else {
                UserDefaults.standard.removeObject(forKey: lastBackupKey)
            }
        }
    }

    static var postponedUntil: Date? {
        get { UserDefaults.standard.object(forKey: postponedKey) as? Date }
        set {
            if let newValue {
                UserDefaults.standard.set(newValue, forKey: postponedKey)
            } else {
                UserDefaults.standard.removeObject(forKey: postponedKey)
            }
        }
    }

    static var isDue: Bool {
        guard let days = interval.intervalDays else { return false }
        if let postponed = postponedUntil, postponed > Date() { return false }
        guard let last = lastBackupAt else { return true }
        return Date().timeIntervalSince(last) >= Double(days) * 24 * 60 * 60
    }

    static func noteBackupCompleted(at date: Date = .now) {
        postponedUntil = nil
        lastBackupAt = date
    }

    static func noteSkippedThisTime(at date: Date = .now) {
        postponedUntil = nil
        lastBackupAt = date
    }

    static func notePostponed(from date: Date = .now, days: Int = 7) {
        postponedUntil = Calendar.current.date(byAdding: .day, value: days, to: date)
            ?? date.addingTimeInterval(Double(days) * 24 * 60 * 60)
    }
}
