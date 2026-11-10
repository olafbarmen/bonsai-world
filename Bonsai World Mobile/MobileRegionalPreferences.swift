//
//  MobileRegionalPreferences.swift
//  Bonsai World
//
//  Display prefs for iOS — same UserDefaults keys as Mac AppSettings.
//

import Foundation
import Observation

enum MobileMeasurementSystem: String, CaseIterable, Identifiable, Hashable, Sendable {
    case metric
    case imperial

    var id: String { rawValue }

    var menuTitle: String {
        switch self {
        case .metric: "Metric (SI)"
        case .imperial: "Imperial (US)"
        }
    }
}

enum MobileAppCurrency: String, CaseIterable, Identifiable, Hashable, Sendable {
    case nok, sek, dkk, eur, gbp, usd, cad, aud, jpy, chf

    var id: String { rawValue }

    var code: String { rawValue.uppercased() }

    var name: String {
        switch self {
        case .nok: "Norwegian Krone"
        case .sek: "Swedish Krona"
        case .dkk: "Danish Krone"
        case .eur: "Euro"
        case .gbp: "British Pound"
        case .usd: "US Dollar"
        case .cad: "Canadian Dollar"
        case .aud: "Australian Dollar"
        case .jpy: "Japanese Yen"
        case .chf: "Swiss Franc"
        }
    }

    var menuTitle: String { "\(code) – \(name)" }
}

enum MobileLinearMeasurementRole: Sendable {
    case height
    case width
    case diameter
}

/// Shared with Mac `falo.appSettings.*` keys so Mac and iPhone stay aligned.
@Observable
@MainActor
final class MobileRegionalPreferences {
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
    private static let languageKey = "falo.appSettings.language"

    static let shared = MobileRegionalPreferences()

    var currency: MobileAppCurrency {
        didSet {
            guard currency != oldValue else { return }
            UserDefaults.standard.set(currency.rawValue, forKey: Self.currencyKey)
        }
    }

    var measurementSystem: MobileMeasurementSystem {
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

    var theme: AppTheme {
        didSet {
            guard theme != oldValue else { return }
            UserDefaults.standard.set(theme.rawValue, forKey: Self.themeKey)
            BonsaiWorldColors.apply(theme)
        }
    }

    var isSocialEnabled: Bool {
        didSet {
            guard isSocialEnabled != oldValue else { return }
            UserDefaults.standard.set(isSocialEnabled, forKey: Self.socialEnabledKey)
        }
    }

    var experienceEdition: ExperienceEdition {
        didSet {
            guard experienceEdition != oldValue else { return }
            UserDefaults.standard.set(experienceEdition.rawValue, forKey: Self.experienceEditionKey)
        }
    }

    var language: AppLanguage {
        didSet {
            guard language != oldValue else { return }
            UserDefaults.standard.set(language.rawValue, forKey: Self.languageKey)
        }
    }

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

    var winterCareFrostCelsius: Double {
        didSet {
            guard winterCareFrostCelsius != oldValue else { return }
            UserDefaults.standard.set(winterCareFrostCelsius, forKey: Self.winterCareFrostCelsiusKey)
        }
    }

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

    private init() {
        currency = UserDefaults.standard.string(forKey: Self.currencyKey)
            .flatMap(MobileAppCurrency.init)
            ?? .nok
        measurementSystem = UserDefaults.standard.string(forKey: Self.measurementSystemKey)
            .flatMap(MobileMeasurementSystem.init)
            ?? .metric
        temperatureUnit = UserDefaults.standard.string(forKey: Self.temperatureUnitKey)
            .flatMap(TemperatureUnit.init)
            ?? .celsius
        dateFormat = UserDefaults.standard.string(forKey: Self.dateFormatKey)
            .flatMap(AppDateFormat.init)
            ?? .dayMonthYear
        timeFormat = UserDefaults.standard.string(forKey: Self.timeFormatKey)
            .flatMap(AppTimeFormat.init)
            ?? .twentyFourHour
        firstDayOfWeek = UserDefaults.standard.string(forKey: Self.firstDayOfWeekKey)
            .flatMap(FirstDayOfWeek.init)
            ?? .monday
        theme = UserDefaults.standard.string(forKey: Self.themeKey)
            .flatMap(AppTheme.init)
            ?? .light
        if UserDefaults.standard.object(forKey: Self.socialEnabledKey) != nil {
            isSocialEnabled = UserDefaults.standard.bool(forKey: Self.socialEnabledKey)
        } else {
            isSocialEnabled = false
        }
        experienceEdition = UserDefaults.standard.string(forKey: Self.experienceEditionKey)
            .flatMap(ExperienceEdition.init)
            ?? .complete
        language = UserDefaults.standard.string(forKey: Self.languageKey)
            .flatMap(AppLanguage.init)
            ?? .english
        winterCareReminderMonth = min(12, max(1, (UserDefaults.standard.object(forKey: Self.winterCareReminderMonthKey) as? Int) ?? 10))
        winterCareReminderDay = min(28, max(1, (UserDefaults.standard.object(forKey: Self.winterCareReminderDayKey) as? Int) ?? 15))
        if UserDefaults.standard.object(forKey: Self.winterCareFrostCelsiusKey) != nil {
            winterCareFrostCelsius = UserDefaults.standard.double(forKey: Self.winterCareFrostCelsiusKey)
        } else {
            winterCareFrostCelsius = 2
        }
        springCareReminderMonth = min(12, max(1, (UserDefaults.standard.object(forKey: Self.springCareReminderMonthKey) as? Int) ?? 4))
        springCareReminderDay = min(28, max(1, (UserDefaults.standard.object(forKey: Self.springCareReminderDayKey) as? Int) ?? 15))
        greenhouseSpringReminderMonth = min(12, max(1, (UserDefaults.standard.object(forKey: Self.greenhouseSpringReminderMonthKey) as? Int) ?? 4))
        greenhouseSpringReminderDay = min(28, max(1, (UserDefaults.standard.object(forKey: Self.greenhouseSpringReminderDayKey) as? Int) ?? 1))
        fertilizerBagsIntervalWeeks = min(26, max(1, (UserDefaults.standard.object(forKey: Self.fertilizerBagsIntervalWeeksKey) as? Int) ?? 6))
        BonsaiWorldColors.apply(theme)
    }

    static func unitLabel(role: MobileLinearMeasurementRole, system: MobileMeasurementSystem) -> String {
        switch (system, role) {
        case (.metric, .height), (.metric, .width): "cm"
        case (.metric, .diameter): "mm"
        case (.imperial, _): "in"
        }
    }

    static func millimetres(
        fromDisplayText raw: String,
        role: MobileLinearMeasurementRole,
        system: MobileMeasurementSystem
    ) -> Int? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let normalized = trimmed.replacingOccurrences(of: ",", with: ".")
        guard let display = Decimal(string: normalized) else { return nil }
        let mm: Decimal
        switch (system, role) {
        case (.metric, .height), (.metric, .width):
            mm = display * 10
        case (.metric, .diameter):
            mm = display
        case (.imperial, _):
            mm = display * Decimal(string: "25.4")!
        }
        return Int((mm as NSDecimalNumber).doubleValue.rounded())
    }
}
