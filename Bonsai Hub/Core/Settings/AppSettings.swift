//
//  AppSettings.swift
//  Bonsai World
//
//  Regional / display preferences (including Appearance theme).
//  Gardens and addresses live in UserProfileStore — never here.
//

import Foundation
import Observation

/// Global regional preferences. Inject via `.environment`.
@Observable
@MainActor
final class AppSettings {
    private static let currencyKey = "falo.appSettings.currencyCode"
    private static let measurementSystemKey = "falo.appSettings.measurementSystem"
    private static let temperatureUnitKey = "falo.appSettings.temperatureUnit"
    private static let dateFormatKey = "falo.appSettings.dateFormat"
    private static let timeFormatKey = "falo.appSettings.timeFormat"
    private static let firstDayOfWeekKey = "falo.appSettings.firstDayOfWeek"
    private static let themeKey = "falo.appSettings.theme"
    private static let socialEnabledKey = "falo.appSettings.isSocialEnabled"
    private static let experienceEditionKey = "falo.appSettings.experienceEdition"
    private static let winterCareReminderMonthKey = "falo.appSettings.winterCareReminderMonth"
    private static let winterCareReminderDayKey = "falo.appSettings.winterCareReminderDay"
    private static let winterCareFrostCelsiusKey = "falo.appSettings.winterCareFrostCelsius"
    private static let springCareReminderMonthKey = "falo.appSettings.springCareReminderMonth"
    private static let springCareReminderDayKey = "falo.appSettings.springCareReminderDay"
    private static let greenhouseSpringReminderMonthKey = "falo.appSettings.greenhouseSpringReminderMonth"
    private static let greenhouseSpringReminderDayKey = "falo.appSettings.greenhouseSpringReminderDay"
    private static let fertilizerBagsIntervalWeeksKey = "falo.appSettings.fertilizerBagsIntervalWeeks"
    private static let libraryBackupReminderIntervalKey = "falo.appSettings.libraryBackupReminderInterval"
    private static let lastLibraryBackupAtKey = "falo.appSettings.lastLibraryBackupAt"
    private static let libraryBackupReminderPostponedUntilKey = "falo.appSettings.libraryBackupReminderPostponedUntil"

    var currency: AppCurrency {
        didSet {
            guard currency != oldValue else { return }
            UserDefaults.standard.set(currency.rawValue, forKey: Self.currencyKey)
        }
    }

    var measurementSystem: MeasurementSystem {
        didSet {
            guard measurementSystem != oldValue else { return }
            UserDefaults.standard.set(measurementSystem.rawValue, forKey: Self.measurementSystemKey)
        }
    }

    var temperatureUnit: TemperatureUnit {
        didSet {
            guard temperatureUnit != oldValue else { return }
            UserDefaults.standard.set(temperatureUnit.rawValue, forKey: Self.temperatureUnitKey)
        }
    }

    var dateFormat: AppDateFormat {
        didSet {
            guard dateFormat != oldValue else { return }
            UserDefaults.standard.set(dateFormat.rawValue, forKey: Self.dateFormatKey)
        }
    }

    var timeFormat: AppTimeFormat {
        didSet {
            guard timeFormat != oldValue else { return }
            UserDefaults.standard.set(timeFormat.rawValue, forKey: Self.timeFormatKey)
        }
    }

    var firstDayOfWeek: FirstDayOfWeek {
        didSet {
            guard firstDayOfWeek != oldValue else { return }
            UserDefaults.standard.set(firstDayOfWeek.rawValue, forKey: Self.firstDayOfWeekKey)
        }
    }

    /// Appearance theme — Light (default) or Dark (hybrid sidebar / canvas).
    var theme: AppTheme {
        didSet {
            guard theme != oldValue else { return }
            UserDefaults.standard.set(theme.rawValue, forKey: Self.themeKey)
            BonsaiWorldColors.apply(theme)
        }
    }

    /// When false, Trees are not offered for Social sharing (share levels are ignored).
    var isSocialEnabled: Bool {
        didSet {
            guard isSocialEnabled != oldValue else { return }
            UserDefaults.standard.set(isSocialEnabled, forKey: Self.socialEnabledKey)
        }
    }

    /// Need-based edition: Essentials / Practice / Complete (presentation only).
    var experienceEdition: ExperienceEdition {
        didSet {
            guard experienceEdition != oldValue else { return }
            UserDefaults.standard.set(experienceEdition.rawValue, forKey: Self.experienceEditionKey)
            ExperienceEditionStore.apply(experienceEdition)
        }
    }

    /// Calendar month (1…12) when Winter Care reminders may start — default October.
    var winterCareReminderMonth: Int {
        didSet {
            let clamped = min(12, max(1, winterCareReminderMonth))
            if clamped != winterCareReminderMonth {
                winterCareReminderMonth = clamped
                return
            }
            guard winterCareReminderMonth != oldValue else { return }
            UserDefaults.standard.set(winterCareReminderMonth, forKey: Self.winterCareReminderMonthKey)
        }
    }

    /// Day of month for Winter Care reminder start — default 15.
    var winterCareReminderDay: Int {
        didSet {
            let clamped = min(28, max(1, winterCareReminderDay))
            if clamped != winterCareReminderDay {
                winterCareReminderDay = clamped
                return
            }
            guard winterCareReminderDay != oldValue else { return }
            UserDefaults.standard.set(winterCareReminderDay, forKey: Self.winterCareReminderDayKey)
        }
    }

    /// Night low at or below this (°C) also activates Winter Care (seasonal trees on summer placement).
    var winterCareFrostCelsius: Double {
        didSet {
            guard winterCareFrostCelsius != oldValue else { return }
            UserDefaults.standard.set(winterCareFrostCelsius, forKey: Self.winterCareFrostCelsiusKey)
        }
    }

    /// Calendar month (1…12) when Spring Care reminders may start — default April.
    var springCareReminderMonth: Int {
        didSet {
            let clamped = min(12, max(1, springCareReminderMonth))
            if clamped != springCareReminderMonth {
                springCareReminderMonth = clamped
                return
            }
            guard springCareReminderMonth != oldValue else { return }
            UserDefaults.standard.set(springCareReminderMonth, forKey: Self.springCareReminderMonthKey)
        }
    }

    /// Day of month for Spring Care reminder start — default 15.
    var springCareReminderDay: Int {
        didSet {
            let clamped = min(28, max(1, springCareReminderDay))
            if clamped != springCareReminderDay {
                springCareReminderDay = clamped
                return
            }
            guard springCareReminderDay != oldValue else { return }
            UserDefaults.standard.set(springCareReminderDay, forKey: Self.springCareReminderDayKey)
        }
    }

    /// Calendar month (1…12) when greenhouse spring heat / vent check starts — default April.
    var greenhouseSpringReminderMonth: Int {
        didSet {
            let clamped = min(12, max(1, greenhouseSpringReminderMonth))
            if clamped != greenhouseSpringReminderMonth {
                greenhouseSpringReminderMonth = clamped
                return
            }
            guard greenhouseSpringReminderMonth != oldValue else { return }
            UserDefaults.standard.set(greenhouseSpringReminderMonth, forKey: Self.greenhouseSpringReminderMonthKey)
        }
    }

    /// Day of month for greenhouse spring check — default 1.
    var greenhouseSpringReminderDay: Int {
        didSet {
            let clamped = min(28, max(1, greenhouseSpringReminderDay))
            if clamped != greenhouseSpringReminderDay {
                greenhouseSpringReminderDay = clamped
                return
            }
            guard greenhouseSpringReminderDay != oldValue else { return }
            UserDefaults.standard.set(greenhouseSpringReminderDay, forKey: Self.greenhouseSpringReminderDayKey)
        }
    }

    /// Weeks between fertilizer-bag replaces — default 6 (grower can change).
    var fertilizerBagsIntervalWeeks: Int {
        didSet {
            let clamped = min(26, max(1, fertilizerBagsIntervalWeeks))
            if clamped != fertilizerBagsIntervalWeeks {
                fertilizerBagsIntervalWeeks = clamped
                return
            }
            guard fertilizerBagsIntervalWeeks != oldValue else { return }
            UserDefaults.standard.set(fertilizerBagsIntervalWeeks, forKey: Self.fertilizerBagsIntervalWeeksKey)
        }
    }

    /// How often to remind the grower to save a ZIP backup — default weekly.
    var libraryBackupReminderInterval: LibraryBackupReminderInterval {
        didSet {
            guard libraryBackupReminderInterval != oldValue else { return }
            UserDefaults.standard.set(
                libraryBackupReminderInterval.rawValue,
                forKey: Self.libraryBackupReminderIntervalKey
            )
        }
    }

    /// Last successful ZIP backup that contained trees (this Mac).
    var lastLibraryBackupAt: Date? {
        didSet {
            guard lastLibraryBackupAt != oldValue else { return }
            if let lastLibraryBackupAt {
                UserDefaults.standard.set(lastLibraryBackupAt, forKey: Self.lastLibraryBackupAtKey)
            } else {
                UserDefaults.standard.removeObject(forKey: Self.lastLibraryBackupAtKey)
            }
        }
    }

    /// When set and still in the future, the launch modal stays quiet (Postpone).
    var libraryBackupReminderPostponedUntil: Date? {
        didSet {
            guard libraryBackupReminderPostponedUntil != oldValue else { return }
            if let libraryBackupReminderPostponedUntil {
                UserDefaults.standard.set(
                    libraryBackupReminderPostponedUntil,
                    forKey: Self.libraryBackupReminderPostponedUntilKey
                )
            } else {
                UserDefaults.standard.removeObject(forKey: Self.libraryBackupReminderPostponedUntilKey)
            }
        }
    }

    /// True when a ZIP backup reminder should be shown (Library Management + launch modal).
    var isLibraryBackupReminderDue: Bool {
        guard let days = libraryBackupReminderInterval.intervalDays else { return false }
        if let postponed = libraryBackupReminderPostponedUntil, postponed > Date() {
            return false
        }
        guard let last = lastLibraryBackupAt else { return true }
        return Date().timeIntervalSince(last) >= Double(days) * 24 * 60 * 60
    }

    /// Call after a ZIP backup finishes successfully.
    func noteLibraryBackupCompleted(at date: Date = .now) {
        libraryBackupReminderPostponedUntil = nil
        lastLibraryBackupAt = date
    }

    /// “Not this time” — wait a full reminder interval before asking again.
    func noteLibraryBackupSkippedThisTime(at date: Date = .now) {
        libraryBackupReminderPostponedUntil = nil
        lastLibraryBackupAt = date
    }

    /// “Postpone” — hide the modal for one week, then ask again if still due.
    func noteLibraryBackupPostponed(from date: Date = .now, days: Int = 7) {
        libraryBackupReminderPostponedUntil = Calendar.current.date(
            byAdding: .day,
            value: days,
            to: date
        ) ?? date.addingTimeInterval(Double(days) * 24 * 60 * 60)
    }

    init(
        currency: AppCurrency? = nil,
        measurementSystem: MeasurementSystem? = nil,
        temperatureUnit: TemperatureUnit? = nil,
        dateFormat: AppDateFormat? = nil,
        timeFormat: AppTimeFormat? = nil,
        firstDayOfWeek: FirstDayOfWeek? = nil,
        theme: AppTheme? = nil,
        isSocialEnabled: Bool? = nil,
        experienceEdition: ExperienceEdition? = nil,
        winterCareReminderMonth: Int? = nil,
        winterCareReminderDay: Int? = nil,
        winterCareFrostCelsius: Double? = nil,
        springCareReminderMonth: Int? = nil,
        springCareReminderDay: Int? = nil,
        greenhouseSpringReminderMonth: Int? = nil,
        greenhouseSpringReminderDay: Int? = nil,
        fertilizerBagsIntervalWeeks: Int? = nil,
        libraryBackupReminderInterval: LibraryBackupReminderInterval? = nil,
        lastLibraryBackupAt: Date? = nil,
        libraryBackupReminderPostponedUntil: Date? = nil
    ) {
        self.currency = currency
            ?? UserDefaults.standard.string(forKey: Self.currencyKey).flatMap(AppCurrency.init)
            ?? .nok
        self.measurementSystem = measurementSystem
            ?? UserDefaults.standard.string(forKey: Self.measurementSystemKey).flatMap(MeasurementSystem.init)
            ?? .metric
        self.temperatureUnit = temperatureUnit
            ?? UserDefaults.standard.string(forKey: Self.temperatureUnitKey).flatMap(TemperatureUnit.init)
            ?? .celsius
        self.dateFormat = dateFormat
            ?? UserDefaults.standard.string(forKey: Self.dateFormatKey).flatMap(AppDateFormat.init)
            ?? .dayMonthYear
        self.timeFormat = timeFormat
            ?? UserDefaults.standard.string(forKey: Self.timeFormatKey).flatMap(AppTimeFormat.init)
            ?? .twentyFourHour
        self.firstDayOfWeek = firstDayOfWeek
            ?? UserDefaults.standard.string(forKey: Self.firstDayOfWeekKey).flatMap(FirstDayOfWeek.init)
            ?? .monday
        self.theme = theme
            ?? UserDefaults.standard.string(forKey: Self.themeKey).flatMap(AppTheme.init)
            ?? .light
        if let isSocialEnabled {
            self.isSocialEnabled = isSocialEnabled
        } else if UserDefaults.standard.object(forKey: Self.socialEnabledKey) != nil {
            self.isSocialEnabled = UserDefaults.standard.bool(forKey: Self.socialEnabledKey)
        } else {
            self.isSocialEnabled = false
        }
        self.experienceEdition = experienceEdition
            ?? UserDefaults.standard.string(forKey: Self.experienceEditionKey).flatMap(ExperienceEdition.init)
            ?? .complete
        if let winterCareReminderMonth {
            self.winterCareReminderMonth = min(12, max(1, winterCareReminderMonth))
        } else {
            let stored = UserDefaults.standard.object(forKey: Self.winterCareReminderMonthKey) as? Int
            self.winterCareReminderMonth = min(12, max(1, stored ?? 10))
        }
        if let winterCareReminderDay {
            self.winterCareReminderDay = min(28, max(1, winterCareReminderDay))
        } else {
            let stored = UserDefaults.standard.object(forKey: Self.winterCareReminderDayKey) as? Int
            self.winterCareReminderDay = min(28, max(1, stored ?? 15))
        }
        if let winterCareFrostCelsius {
            self.winterCareFrostCelsius = winterCareFrostCelsius
        } else if UserDefaults.standard.object(forKey: Self.winterCareFrostCelsiusKey) != nil {
            self.winterCareFrostCelsius = UserDefaults.standard.double(forKey: Self.winterCareFrostCelsiusKey)
        } else {
            self.winterCareFrostCelsius = 2
        }
        if let springCareReminderMonth {
            self.springCareReminderMonth = min(12, max(1, springCareReminderMonth))
        } else {
            let stored = UserDefaults.standard.object(forKey: Self.springCareReminderMonthKey) as? Int
            self.springCareReminderMonth = min(12, max(1, stored ?? 4))
        }
        if let springCareReminderDay {
            self.springCareReminderDay = min(28, max(1, springCareReminderDay))
        } else {
            let stored = UserDefaults.standard.object(forKey: Self.springCareReminderDayKey) as? Int
            self.springCareReminderDay = min(28, max(1, stored ?? 15))
        }
        if let greenhouseSpringReminderMonth {
            self.greenhouseSpringReminderMonth = min(12, max(1, greenhouseSpringReminderMonth))
        } else {
            let stored = UserDefaults.standard.object(forKey: Self.greenhouseSpringReminderMonthKey) as? Int
            self.greenhouseSpringReminderMonth = min(12, max(1, stored ?? 4))
        }
        if let greenhouseSpringReminderDay {
            self.greenhouseSpringReminderDay = min(28, max(1, greenhouseSpringReminderDay))
        } else {
            let stored = UserDefaults.standard.object(forKey: Self.greenhouseSpringReminderDayKey) as? Int
            self.greenhouseSpringReminderDay = min(28, max(1, stored ?? 1))
        }
        if let fertilizerBagsIntervalWeeks {
            self.fertilizerBagsIntervalWeeks = min(26, max(1, fertilizerBagsIntervalWeeks))
        } else {
            let stored = UserDefaults.standard.object(forKey: Self.fertilizerBagsIntervalWeeksKey) as? Int
            self.fertilizerBagsIntervalWeeks = min(26, max(1, stored ?? 6))
        }
        self.libraryBackupReminderInterval = libraryBackupReminderInterval
            ?? UserDefaults.standard.string(forKey: Self.libraryBackupReminderIntervalKey)
            .flatMap(LibraryBackupReminderInterval.init)
            ?? .everyWeek
        if let lastLibraryBackupAt {
            self.lastLibraryBackupAt = lastLibraryBackupAt
        } else {
            self.lastLibraryBackupAt = UserDefaults.standard.object(forKey: Self.lastLibraryBackupAtKey) as? Date
        }
        if let libraryBackupReminderPostponedUntil {
            self.libraryBackupReminderPostponedUntil = libraryBackupReminderPostponedUntil
        } else {
            self.libraryBackupReminderPostponedUntil =
                UserDefaults.standard.object(forKey: Self.libraryBackupReminderPostponedUntilKey) as? Date
        }
        BonsaiWorldColors.apply(self.theme)
        ExperienceEditionStore.apply(self.experienceEdition)
    }

    /// Bumps when Settings → Care changes an on/off or a species / seasonal date.
    var careAutomationEpoch = 0

    func noteCareAutomation() {
        careAutomationEpoch += 1
    }

    // MARK: - Library package (shared settings)

    private weak var librarySettingsStorage: StorageService?

    /// Loads shared settings from `Database/LibrarySettings.json` when present, then mirrors current values out.
    func attachLibrarySettingsStorage(_ storage: StorageService) {
        librarySettingsStorage = storage
        if let file = loadLibrarySettingsFile(from: storage) {
            applyLibrarySettingsFile(file)
        }
        persistLibrarySettingsToPackage()
    }

    func persistLibrarySettingsToPackage() {
        guard let storage = librarySettingsStorage else { return }
        let file = makeLibrarySettingsFile()
        guard let data = try? JSONEncoder().encode(file) else { return }
        try? storage.savePackageFile(
            relativePath: LibraryPackageLayout.librarySettingsFileName,
            data: data,
            allowEmptyOverwrite: true
        )
    }

    private func makeLibrarySettingsFile() -> LibrarySettingsFile {
        LibrarySettingsFile(
            currencyCode: currency.rawValue,
            measurementSystem: measurementSystem.rawValue,
            temperatureUnit: temperatureUnit.rawValue,
            dateFormat: dateFormat.rawValue,
            timeFormat: timeFormat.rawValue,
            firstDayOfWeek: firstDayOfWeek.rawValue,
            winterCareReminderMonth: winterCareReminderMonth,
            winterCareReminderDay: winterCareReminderDay,
            winterCareFrostCelsius: winterCareFrostCelsius,
            springCareReminderMonth: springCareReminderMonth,
            springCareReminderDay: springCareReminderDay,
            greenhouseSpringReminderMonth: greenhouseSpringReminderMonth,
            greenhouseSpringReminderDay: greenhouseSpringReminderDay,
            fertilizerBagsIntervalWeeks: fertilizerBagsIntervalWeeks
        )
    }

    private func loadLibrarySettingsFile(from storage: StorageService) -> LibrarySettingsFile? {
        guard let data = try? storage.loadPackageFile(
            relativePath: LibraryPackageLayout.librarySettingsFileName
        ) else { return nil }
        return try? JSONDecoder().decode(LibrarySettingsFile.self, from: data)
    }

    private func applyLibrarySettingsFile(_ file: LibrarySettingsFile) {
        if let value = AppCurrency(rawValue: file.currencyCode) { currency = value }
        if let value = MeasurementSystem(rawValue: file.measurementSystem) { measurementSystem = value }
        if let value = TemperatureUnit(rawValue: file.temperatureUnit) { temperatureUnit = value }
        if let value = AppDateFormat(rawValue: file.dateFormat) { dateFormat = value }
        if let value = AppTimeFormat(rawValue: file.timeFormat) { timeFormat = value }
        if let value = FirstDayOfWeek(rawValue: file.firstDayOfWeek) { firstDayOfWeek = value }
        winterCareReminderMonth = file.winterCareReminderMonth
        winterCareReminderDay = file.winterCareReminderDay
        winterCareFrostCelsius = file.winterCareFrostCelsius
        springCareReminderMonth = file.springCareReminderMonth
        springCareReminderDay = file.springCareReminderDay
        greenhouseSpringReminderMonth = file.greenhouseSpringReminderMonth
        greenhouseSpringReminderDay = file.greenhouseSpringReminderDay
        fertilizerBagsIntervalWeeks = file.fertilizerBagsIntervalWeeks
    }
}

/// How often Library Management reminds the grower to save a ZIP backup.
enum LibraryBackupReminderInterval: String, CaseIterable, Identifiable, Sendable {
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

    /// `nil` means never due.
    var intervalDays: Int? {
        switch self {
        case .everyWeek: 7
        case .everyTwoWeeks: 14
        case .everyMonth: 30
        case .off: nil
        }
    }
}
