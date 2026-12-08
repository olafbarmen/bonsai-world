//
//  LibrarySettingsFile.swift
//  Bonsai World
//
//  Shared settings that belong in the library package (and ZIP backup).
//  Device-only prefs (theme, list columns, drafts) stay in UserDefaults.
//

import Foundation

struct LibrarySettingsFile: Codable, Equatable, Sendable {
    var currencyCode: String
    var measurementSystem: String
    var temperatureUnit: String
    var dateFormat: String
    var timeFormat: String
    var firstDayOfWeek: String
    var winterCareReminderMonth: Int
    var winterCareReminderDay: Int
    var winterCareFrostCelsius: Double
    var springCareReminderMonth: Int
    var springCareReminderDay: Int
    var greenhouseSpringReminderMonth: Int
    var greenhouseSpringReminderDay: Int
    var fertilizerBagsIntervalWeeks: Int
}
