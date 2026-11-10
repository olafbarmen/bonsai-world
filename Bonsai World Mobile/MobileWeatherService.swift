//
//  MobileWeatherService.swift
//  Bonsai World
//
//  Same Open-Meteo path as Mac WeatherService, keyed to DemoLibrary.defaultGarden
//  latitude/longitude (Mac: UserProfileStore.defaultGarden.gardenPosition).
//

import Foundation
import Observation

@Observable
@MainActor
final class MobileWeatherService {
    enum LoadState: Equatable, Sendable {
        case idle
        case loading
        case loaded
        case failed(String)
        case noGardenPosition
    }

    private let provider: any WeatherProviding
    private let refreshInterval: TimeInterval

    private(set) var snapshot: WeatherSnapshot?
    private(set) var state: LoadState = .idle
    private(set) var lastUpdated: Date?

    init(
        provider: any WeatherProviding = OpenMeteoWeatherProvider(),
        refreshInterval: TimeInterval = 30 * 60
    ) {
        self.provider = provider
        self.refreshInterval = refreshInterval
    }

    func refreshIfNeeded(
        latitude: Double?,
        longitude: Double?,
        minimumInterval: TimeInterval = 5 * 60
    ) async {
        if let lastUpdated, snapshot != nil, Date.now.timeIntervalSince(lastUpdated) < minimumInterval {
            return
        }
        await refresh(latitude: latitude, longitude: longitude)
    }

    func refresh(latitude: Double?, longitude: Double?) async {
        guard let latitude, let longitude else {
            state = .noGardenPosition
            snapshot = nil
            return
        }

        state = .loading
        do {
            let result = try await provider.fetchWeather(latitude: latitude, longitude: longitude)
            snapshot = result
            lastUpdated = .now
            state = .loaded
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}
