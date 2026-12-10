//
//  MobileWeatherBackgroundRefresh.swift
//  Bonsai World
//
//  Background App Refresh for Weather Care — fetches Open-Meteo while the app
//  is closed (when iOS allows) and updates local weather notifications.
//  Not remote push; iOS schedules the wake.
//

import BackgroundTasks
import Foundation

enum MobileWeatherBackgroundRefresh {
    static let taskIdentifier = "no.olafbarmen.Bonsai-Hub.weather-refresh"

    private static let latitudeKey = "bonsai.world.weather.bg.latitude"
    private static let longitudeKey = "bonsai.world.weather.bg.longitude"

    /// Earliest interval before iOS may run the next refresh (~1 hour).
    private static let earliestBeginInterval: TimeInterval = 60 * 60

    /// Call from `application(_:didFinishLaunchingWithOptions:)` before returning.
    static func register() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: taskIdentifier,
            using: nil
        ) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            handle(refreshTask)
        }
    }

    /// Remember default-garden coordinates from a foreground weather pass.
    static func rememberGardenPosition(latitude: Double?, longitude: Double?) {
        let defaults = UserDefaults.standard
        if let latitude, let longitude {
            defaults.set(latitude, forKey: latitudeKey)
            defaults.set(longitude, forKey: longitudeKey)
        } else {
            defaults.removeObject(forKey: latitudeKey)
            defaults.removeObject(forKey: longitudeKey)
        }
    }

    /// Ask iOS to wake us later for a weather refresh. Safe to call often.
    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: taskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: earliestBeginInterval)
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            // Duplicate submit / denied — ignore; next foreground will retry.
        }
    }

    private static func handle(_ task: BGAppRefreshTask) {
        schedule()

        let work = Task {
            await runRefresh()
        }

        task.expirationHandler = {
            work.cancel()
        }

        Task {
            let success = await work.value
            task.setTaskCompleted(success: success)
        }
    }

    @discardableResult
    private static func runRefresh() async -> Bool {
        let onPhone = MobileNotificationPreferences.delivery(for: .weatherCare).showsOnPhone
        guard onPhone else {
            MobileWeatherAlertsNotifier.sync(risks: [], hasGardenPosition: false)
            return true
        }

        let defaults = UserDefaults.standard
        guard
            defaults.object(forKey: latitudeKey) != nil,
            defaults.object(forKey: longitudeKey) != nil
        else {
            MobileWeatherAlertsNotifier.sync(risks: [], hasGardenPosition: false)
            return true
        }

        let latitude = defaults.double(forKey: latitudeKey)
        let longitude = defaults.double(forKey: longitudeKey)

        do {
            let snapshot = try await OpenMeteoWeatherProvider().fetchWeather(
                latitude: latitude,
                longitude: longitude
            )
            guard !Task.isCancelled else { return false }
            let risks = WeatherRiskAssessment.todaysRisks(for: snapshot)
            MobileWeatherAlertsNotifier.sync(risks: risks, hasGardenPosition: true)
            return true
        } catch {
            return false
        }
    }
}
