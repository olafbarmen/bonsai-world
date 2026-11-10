//
//  WinterEngine.swift
//  Bonsai World
//
//  Growing Intelligence — Winter Engine v1 (iOS mirror of Mac).
//  Advisory lines from Location winterProtection + weather only.
//

import Foundation

struct WinterEngine: Sendable {
    /// Forecast night low at or below this (°C) — same fixed threshold as Mac WinterEngine.
    static let frostRiskCelsius: Double = 2

    func advice(
        environment: LocationEnvironmentProfile,
        snapshot: WeatherSnapshot?
    ) -> WinterAdvice {
        guard let snapshot, let today = snapshot.today else { return .empty }
        guard isFrostRisk(today: today, tomorrow: snapshot.tomorrow) else {
            return .empty
        }

        let line: String
        switch environment.winterProtection {
        case .frostFree:
            line = "Cold is forecast (near or below freezing). This Location is marked frost free — that holds only if this spot stays above 0 °C. Indoor rooms and greenhouses are not frost free unless you keep them that way."
        case .frostPossible:
            line = "Frost or near-freezing is forecast. This Location allows frost — check that your protection still holds overnight."
        case .outdoorWinter:
            line = "Frost or near-freezing is forecast and this Location is outdoor winter — move tender trees under reliable cover."
        case .none:
            line = "Frost or near-freezing is forecast. Set Winter protection on this Location so advice matches how you actually protect it — indoor and greenhouse are not assumed frost free."
        }

        return WinterAdvice(lines: [line])
    }

    func isFrostRisk(
        today: DailyWeatherForecast,
        tomorrow: DailyWeatherForecast?
    ) -> Bool {
        if today.minTemperatureCelsius <= Self.frostRiskCelsius { return true }
        if let tomorrow, tomorrow.minTemperatureCelsius <= Self.frostRiskCelsius {
            return true
        }
        return false
    }
}
