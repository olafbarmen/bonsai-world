//
//  CareDigestSlots.swift
//  BonsaiCore
//
//  Digest fire times for Today / Overdue local notifications.
//  Device-only (UserDefaults). Defaults: 07:00, 12:00, 16:00, 20:00.
//  Minutes are quarter-hours only. Grower may add or remove slots (S2 / T2).
//

import Foundation

struct CareDigestSlot: Codable, Hashable, Identifiable, Comparable, Sendable {
    var hour: Int
    var minute: Int

    var id: String { String(format: "%02d%02d", hour, minute) }

    static let allowedMinutes = [0, 15, 30, 45]

    static let defaults: [CareDigestSlot] = [
        CareDigestSlot(hour: 7, minute: 0),
        CareDigestSlot(hour: 12, minute: 0),
        CareDigestSlot(hour: 16, minute: 0),
        CareDigestSlot(hour: 20, minute: 0),
    ]

    static let maxCount = 12

    init(hour: Int, minute: Int) {
        self.hour = min(23, max(0, hour))
        let snapped = Self.snapMinute(minute)
        self.minute = snapped
    }

    static func snapMinute(_ minute: Int) -> Int {
        let clamped = min(59, max(0, minute))
        let nearest = allowedMinutes.min(by: { abs($0 - clamped) < abs($1 - clamped) }) ?? 0
        return nearest
    }

    static func < (lhs: CareDigestSlot, rhs: CareDigestSlot) -> Bool {
        if lhs.hour != rhs.hour { return lhs.hour < rhs.hour }
        return lhs.minute < rhs.minute
    }

    /// Time for DatePicker binding (today’s date, slot clock).
    func date(on day: Date = .now, calendar: Calendar = .current) -> Date {
        var components = calendar.dateComponents([.year, .month, .day], from: day)
        components.hour = hour
        components.minute = minute
        components.second = 0
        return calendar.date(from: components) ?? day
    }

    static func from(date: Date, calendar: Calendar = .current) -> CareDigestSlot {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return CareDigestSlot(hour: parts.hour ?? 0, minute: parts.minute ?? 0)
    }

    var displayLabel: String {
        String(format: "%02d:%02d", hour, minute)
    }
}

enum CareDigestSlotStore {
    private static let key = "bonsai.world.care.digestSlots.v1"

    static var slots: [CareDigestSlot] {
        get { load() }
        set { save(newValue) }
    }

    static func load() -> [CareDigestSlot] {
        guard let data = UserDefaults.standard.data(forKey: key) else {
            return CareDigestSlot.defaults
        }
        guard let decoded = try? JSONDecoder().decode([CareDigestSlot].self, from: data) else {
            return CareDigestSlot.defaults
        }
        return normalize(decoded)
    }

    static func save(_ slots: [CareDigestSlot]) {
        let normalized = normalize(slots)
        if let data = try? JSONEncoder().encode(normalized) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    /// Adds the next free quarter-hour after the last slot (or 08:00 when empty).
    @discardableResult
    static func addSlot() -> [CareDigestSlot] {
        var current = load()
        guard current.count < CareDigestSlot.maxCount else { return current }

        let candidate: CareDigestSlot
        if let last = current.last {
            candidate = nextAvailable(after: last, excluding: Set(current.map(\.id)))
        } else {
            candidate = CareDigestSlot(hour: 8, minute: 0)
        }
        current.append(candidate)
        save(current)
        return load()
    }

    static func remove(_ slot: CareDigestSlot) {
        var current = load()
        current.removeAll { $0.id == slot.id }
        save(current)
    }

    static func replace(_ old: CareDigestSlot, with new: CareDigestSlot) {
        var current = load()
        guard let index = current.firstIndex(where: { $0.id == old.id }) else { return }
        if current.contains(where: { $0.id == new.id && $0.id != old.id }) {
            return
        }
        current[index] = new
        save(current)
    }

    static func normalize(_ slots: [CareDigestSlot]) -> [CareDigestSlot] {
        var seen = Set<String>()
        var result: [CareDigestSlot] = []
        for raw in slots {
            let slot = CareDigestSlot(hour: raw.hour, minute: raw.minute)
            guard seen.insert(slot.id).inserted else { continue }
            result.append(slot)
            if result.count >= CareDigestSlot.maxCount { break }
        }
        return result.sorted()
    }

    private static func nextAvailable(after slot: CareDigestSlot, excluding: Set<String>) -> CareDigestSlot {
        var hour = slot.hour
        var minute = slot.minute
        for _ in 0..<(24 * CareDigestSlot.allowedMinutes.count) {
            if let index = CareDigestSlot.allowedMinutes.firstIndex(of: minute) {
                let nextIndex = index + 1
                if nextIndex < CareDigestSlot.allowedMinutes.count {
                    minute = CareDigestSlot.allowedMinutes[nextIndex]
                } else {
                    minute = 0
                    hour = (hour + 1) % 24
                }
            } else {
                minute = CareDigestSlot.snapMinute(minute + 15)
            }
            let candidate = CareDigestSlot(hour: hour, minute: minute)
            if !excluding.contains(candidate.id) {
                return candidate
            }
        }
        return CareDigestSlot(hour: (slot.hour + 1) % 24, minute: 0)
    }
}
