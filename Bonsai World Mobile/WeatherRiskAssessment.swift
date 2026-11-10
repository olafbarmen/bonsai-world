//
//  WeatherRiskAssessment.swift
//  Bonsai World
//
//  iOS mirror of Mac Core/Weather — Care Watering / Heat watch lines.
//  Pure functions over WeatherSnapshot; no UI, no networking.
//

import Foundation

enum WeatherRiskAssessment {
    /// Forecast night low at or below this (°C) — same as Mac WinterEngine.frostRiskCelsius.
    static let frostRiskCelsius: Double = 2

    /// Strong-wind Alert copy (today or tomorrow). Threshold: 35 km/h max.
    static let strongWindAlertMessage =
        "Strong wind — check your trees. Wind can tip trees, crack pots, and break branches."

    /// Bonsai-facing risk bullets for Alerts — **today and tomorrow** (Tomorrow: …).
    static func todaysRisks(for snapshot: WeatherSnapshot) -> [String] {
        var risks: [String] = []
        if let today = snapshot.today {
            risks.append(contentsOf: dayRiskLines(for: today, dayPrefix: nil))
        }
        if let tomorrow = snapshot.tomorrow {
            risks.append(contentsOf: dayRiskLines(for: tomorrow, dayPrefix: "Tomorrow"))
        }
        return risks
    }

    private static func dayRiskLines(for day: DailyWeatherForecast, dayPrefix: String?) -> [String] {
        func line(_ text: String) -> String {
            if let dayPrefix { return "\(dayPrefix): \(text)" }
            return text
        }

        var risks: [String] = []
        if day.maxTemperatureCelsius >= 30 {
            risks.append(line("High heat expected — protect exposed benches and check watering more than once."))
        }
        if day.minTemperatureCelsius <= 0 {
            risks.append(line("Frost risk overnight — move tender trees under cover."))
        }
        if isHeavyRain(day) {
            risks.append(line("Heavy rain likely — may wash fertilizer away."))
        }
        if let wind = day.windSpeedMaxKph, wind >= 35 {
            risks.append(line(strongWindAlertMessage))
        }
        if let uv = day.uvIndexMax, uv >= 8 {
            risks.append(line("Very high UV — afternoon sun may require additional watering or shade."))
        }
        return risks
    }

    /// Amount still expected, not the chance of any rain. A wet morning that is already over is not heavy rain.
    private static func isHeavyRain(_ day: DailyWeatherForecast) -> Bool {
        if let hour = day.maxHourlyPrecipitationMillimeters, hour >= 8 { return true }
        if let total = day.precipitationMillimeters, total >= 20 { return true }
        return false
    }

    /// High-heat day for Collection Heat watch.
    static func isHeatWatchCondition(snapshot: WeatherSnapshot) -> Bool {
        guard let today = snapshot.today else { return false }
        return today.maxTemperatureCelsius >= 30
    }

    /// Location-specific risk bullets (default Garden weather + Location environment).
    static func locationRisks(
        environment: LocationEnvironmentProfile,
        snapshot: WeatherSnapshot
    ) -> [String] {
        guard let today = snapshot.today else { return [] }
        let tomorrow = snapshot.tomorrow
        var risks: [String] = []

        if environment.windExposure == .exposed {
            let highWind = (today.windSpeedMaxKph ?? 0) >= 35 || (tomorrow?.windSpeedMaxKph ?? 0) >= 35
            if highWind {
                risks.append(
                    "This Location is wind-exposed and strong wind is forecast — check your trees. Wind can tip trees, crack pots, and break branches."
                )
            }
        }

        if environment.winterProtection == .outdoorWinter {
            let frostExpected = today.minTemperatureCelsius <= frostRiskCelsius
                || (tomorrow?.minTemperatureCelsius ?? 99) <= frostRiskCelsius
            if frostExpected {
                risks.append("This Location has no winter protection and frost is forecast — cover or move tender trees.")
            }
        }

        if environment.rainExposure == .fullyExposed {
            let heavyRain = isHeavyRain(today) || tomorrow.map(isHeavyRain) == true
            if heavyRain {
                risks.append("This Location is fully rain-exposed and heavy rain is likely — reapply fertilizer if it washes off.")
            }
        }

        if environment.shadeLevel == .fullSun {
            let highHeatOrUV = today.maxTemperatureCelsius >= 30 || (today.uvIndexMax ?? 0) >= 8
            if highHeatOrUV {
                risks.append("This Location is full sun and high heat/UV is expected — check watering more than once today.")
            }
        }

        return risks
    }
}
