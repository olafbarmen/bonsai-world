//
//  CareAutomationStore.swift
//  BonsaiCore
//
//  On/off and dates for automatic Care tasks. Same keys on Mac and iPhone.
//  A missing on/off key stays on. A missing species month or day means the
//  garden window, not a grower date.
//

import Foundation

enum CareAutomationStore {
    static func isOn(_ key: String) -> Bool {
        let stored = UserDefaults.standard.object(forKey: enabledKey(key))
        guard let stored else { return true }
        return (stored as? Bool) ?? true
    }

    static func setOn(_ key: String, _ on: Bool) {
        UserDefaults.standard.set(on, forKey: enabledKey(key))
    }

    static func optionalMonth(_ key: String) -> Int? {
        storedClamped(monthKey(key), range: 1...12)
    }

    static func setOptionalMonth(_ key: String, _ month: Int?) {
        setOptional(month, key: monthKey(key), range: 1...12)
    }

    static func optionalDay(_ key: String) -> Int? {
        storedClamped(dayKey(key), range: 1...28)
    }

    static func setOptionalDay(_ key: String, _ day: Int?) {
        setOptional(day, key: dayKey(key), range: 1...28)
    }

    static func month(_ key: String, default fallback: Int) -> Int {
        optionalMonth(key) ?? min(12, max(1, fallback))
    }

    static func setMonth(_ key: String, _ month: Int) {
        UserDefaults.standard.set(min(12, max(1, month)), forKey: monthKey(key))
    }

    static func day(_ key: String, default fallback: Int) -> Int {
        optionalDay(key) ?? min(28, max(1, fallback))
    }

    static func setDay(_ key: String, _ day: Int) {
        UserDefaults.standard.set(min(28, max(1, day)), forKey: dayKey(key))
    }

    /// This year's due date when both month and day are set.
    static func manualDueDate(key: String, now: Date, calendar: Calendar = .current) -> Date? {
        guard let month = optionalMonth(key), let day = optionalDay(key) else { return nil }
        let year = calendar.component(.year, from: now)
        return calendar.date(from: DateComponents(year: year, month: month, day: day)).map {
            calendar.startOfDay(for: $0)
        }
    }

    private static func enabledKey(_ key: String) -> String { "falo.careAutomation.enabled.\(key)" }
    private static func monthKey(_ key: String) -> String { "falo.careAutomation.month.\(key)" }
    private static func dayKey(_ key: String) -> String { "falo.careAutomation.day.\(key)" }

    private static func storedClamped(_ key: String, range: ClosedRange<Int>) -> Int? {
        guard let stored = UserDefaults.standard.object(forKey: key) as? Int else { return nil }
        guard range.contains(stored) else { return nil }
        return stored
    }

    private static func setOptional(_ value: Int?, key: String, range: ClosedRange<Int>) {
        guard let value, range.contains(value) else {
            UserDefaults.standard.removeObject(forKey: key)
            return
        }
        UserDefaults.standard.set(value, forKey: key)
    }
}
