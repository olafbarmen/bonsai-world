//
//  MobileAppSettingsEnums.swift
//  Bonsai World
//
//  Same raw values / titles as Mac Core/Settings — shared UserDefaults keys.
//

import Foundation

enum TemperatureUnit: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case celsius
    case fahrenheit

    var id: String { rawValue }

    var menuTitle: String {
        switch self {
        case .celsius: "Celsius (°C)"
        case .fahrenheit: "Fahrenheit (°F)"
        }
    }

    func formatted(celsius: Double) -> String {
        switch self {
        case .celsius:
            "\(Int(celsius.rounded()))°"
        case .fahrenheit:
            "\(Int((celsius * 9 / 5 + 32).rounded()))°"
        }
    }
}

enum AppDateFormat: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case dayMonthYear
    case monthDayYear
    case yearMonthDay

    var id: String { rawValue }

    var menuTitle: String {
        switch self {
        case .dayMonthYear: "DD/MM/YYYY"
        case .monthDayYear: "MM/DD/YYYY"
        case .yearMonthDay: "YYYY-MM-DD"
        }
    }
}

enum AppTimeFormat: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case twentyFourHour
    case twelveHour

    var id: String { rawValue }

    var menuTitle: String {
        switch self {
        case .twentyFourHour: "24-hour"
        case .twelveHour: "12-hour"
        }
    }
}

enum FirstDayOfWeek: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case monday
    case sunday
    case saturday

    var id: String { rawValue }

    var menuTitle: String {
        switch self {
        case .monday: "Monday"
        case .sunday: "Sunday"
        case .saturday: "Saturday"
        }
    }
}

enum ExperienceEdition: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case essentials
    case practice
    case complete

    var id: String { rawValue }

    var menuTitle: String {
        switch self {
        case .essentials: "Essentials"
        case .practice: "Practice"
        case .complete: "Complete"
        }
    }

    var help: String {
        switch self {
        case .essentials:
            "Daily care focus. Fewer tools visible as we tune this edition."
        case .practice:
            "Growing craft — more tools as we open Practice capabilities."
        case .complete:
            "Full Bonsai World — every shipped capability available."
        }
    }
}

enum AppLanguage: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case english
    case norwegian
    case german
    case french
    case spanish

    var id: String { rawValue }

    var menuTitle: String {
        switch self {
        case .english: "English"
        case .norwegian: "Norwegian"
        case .german: "German"
        case .french: "French"
        case .spanish: "Spanish"
        }
    }
}
