//
//  SeasonalAlertPreferences.swift
//  Bonsai World
//
//  My World → Seasonal alerts — which built-in / custom rows are on.
//  Mirrored to Database/SeasonalAlerts.json in the library package (shared).
//

import Foundation

enum SeasonalAlertPreferences {
    private static let disabledKey = "falo.seasonalAlerts.disabledIDs"
    private static let customKey = "falo.seasonalAlerts.custom"
    /// Keys: `alertID|yyyy-MM` — dismissed for this calendar month only; returns next year.
    private static let dismissedKey = "falo.seasonalAlerts.dismissedOccurrences"

    /// Package I/O attached by Mac (`StorageService`) or iPhone (`MobileLibraryStore`).
    static var packagePersistence: PackagePersistence?

    struct PackagePersistence {
        var load: () -> SeasonalAlertsFile?
        var save: (SeasonalAlertsFile) -> Void
    }

    /// IDs that are unchecked (off). Missing → on.
    static var disabledIDs: Set<String> {
        get {
            let raw = UserDefaults.standard.stringArray(forKey: disabledKey) ?? []
            return Set(raw)
        }
        set {
            UserDefaults.standard.set(Array(newValue).sorted(), forKey: disabledKey)
            persistToPackage()
        }
    }

    private static var dismissedOccurrences: Set<String> {
        get {
            let raw = UserDefaults.standard.stringArray(forKey: dismissedKey) ?? []
            return Set(raw)
        }
        set {
            UserDefaults.standard.set(Array(newValue).sorted(), forKey: dismissedKey)
            persistToPackage()
        }
    }

    /// Stable for this Care Calendar month — same alert returns automatically next year.
    static func occurrenceKey(alertID: String, date: Date = .now, calendar: Calendar = .current) -> String {
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        return String(format: "%@|%04d-%02d", alertID, year, month)
    }

    static func isDismissedForCurrentPhase(_ alertID: String, date: Date = .now) -> Bool {
        dismissedOccurrences.contains(occurrenceKey(alertID: alertID, date: date))
    }

    static func dismissForCurrentPhase(_ alertID: String, date: Date = .now) {
        var keys = dismissedOccurrences
        keys.insert(occurrenceKey(alertID: alertID, date: date))
        // Drop keys older than two years so the list stays small.
        let year = Calendar.current.component(.year, from: date)
        keys = Set(keys.filter { key in
            guard let yearPart = key.split(separator: "|").last?.split(separator: "-").first,
                  let keyYear = Int(yearPart)
            else { return true }
            return keyYear >= year - 1
        })
        dismissedOccurrences = keys
    }

    static var customAlerts: [SeasonalAlertDefinition] {
        get {
            guard let data = UserDefaults.standard.data(forKey: customKey),
                  let decoded = try? JSONDecoder().decode([SeasonalAlertDefinition].self, from: data)
            else { return [] }
            return decoded
        }
        set {
            let data = try? JSONEncoder().encode(newValue)
            UserDefaults.standard.set(data, forKey: customKey)
            persistToPackage()
        }
    }

    static var allDefinitions: [SeasonalAlertDefinition] {
        SeasonalAlertCatalog.builtIn + customAlerts
    }

    static func isEnabled(_ id: String) -> Bool {
        !disabledIDs.contains(id)
    }

    static func setEnabled(_ id: String, _ on: Bool) {
        var disabled = disabledIDs
        if on {
            disabled.remove(id)
        } else {
            disabled.insert(id)
        }
        disabledIDs = disabled
    }

    static func setAllEnabled(_ on: Bool) {
        if on {
            disabledIDs = []
        } else {
            disabledIDs = Set(allDefinitions.map(\.id))
        }
    }

    static func addCustom(_ alert: SeasonalAlertDefinition) {
        var list = customAlerts
        list.append(alert)
        customAlerts = list
    }

    static func removeCustom(id: String) {
        customAlerts = customAlerts.filter { $0.id != id }
        var disabled = disabledIDs
        disabled.remove(id)
        disabledIDs = disabled
    }

    /// Enabled alerts whose phase matches now and the grower has ≥1 matching tree.
    /// Skips alerts dismissed for this calendar month (they return next season/year).
    static func activeAlerts(trees: [Tree], garden: Garden?, date: Date = .now) -> [SeasonalAlertActive] {
        let phases = SeasonalAlertCatalog.currentPhases(garden: garden)
        guard !phases.isEmpty else { return [] }
        var result: [SeasonalAlertActive] = []
        for definition in allDefinitions {
            guard isEnabled(definition.id) else { continue }
            guard !isDismissedForCurrentPhase(definition.id, date: date) else { continue }
            guard definition.phases.contains(where: { phases.contains($0) }) else { continue }
            let count = SeasonalAlertCatalog.matchingTreeCount(trees: trees, group: definition.group)
            guard count > 0 else { continue }
            result.append(SeasonalAlertActive(definition: definition, treeCount: count))
        }
        return result
    }

    // MARK: - Library package

    /// Load package file into UserDefaults when present (package wins over local-only).
    static func loadFromPackageIfPresent() {
        guard let file = packagePersistence?.load() else { return }
        applyFile(file, persist: false)
    }

    /// Write current prefs out (e.g. after attaching storage on a fresh library).
    static func persistToPackage() {
        guard let save = packagePersistence?.save else { return }
        save(currentFile())
    }

    private static func currentFile() -> SeasonalAlertsFile {
        SeasonalAlertsFile(
            disabledIDs: Array(disabledIDs).sorted(),
            custom: customAlerts,
            dismissedOccurrences: Array(dismissedOccurrences).sorted()
        )
    }

    private static func applyFile(_ file: SeasonalAlertsFile, persist: Bool) {
        UserDefaults.standard.set(file.disabledIDs.sorted(), forKey: disabledKey)
        if let data = try? JSONEncoder().encode(file.custom) {
            UserDefaults.standard.set(data, forKey: customKey)
        } else {
            UserDefaults.standard.removeObject(forKey: customKey)
        }
        UserDefaults.standard.set(file.dismissedOccurrences.sorted(), forKey: dismissedKey)
        if persist {
            persistToPackage()
        }
    }
}
