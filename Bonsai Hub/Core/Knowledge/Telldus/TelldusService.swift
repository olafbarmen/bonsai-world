//
//  TelldusService.swift
//  Bonsai World
//
//  Live Telldus sensor feed for API Add-on and Dashboard.
//

import Foundation
import Observation

@Observable
@MainActor
final class TelldusService {
    enum State: Equatable {
        case idle
        case loading
        case loaded
        case failed(String)
    }

    private(set) var state: State = .idle
    private(set) var snapshot: TelldusSnapshot?
    private(set) var lastFetchedAt: Date?

    private var refreshTask: Task<Void, Never>?

    func refreshIfNeeded(force: Bool = false) async {
        guard TelldusAPIConfiguration.showsDashboardCard
                || TelldusAPIConfiguration.isInstalled
        else {
            snapshot = nil
            state = .idle
            return
        }
        guard let credentials = TelldusAPIConfiguration.credentials(),
              credentials.isComplete
        else {
            snapshot = nil
            state = .failed(TelldusError.incompleteCredentials.localizedDescription)
            return
        }
        if !force, let lastFetchedAt, Date().timeIntervalSince(lastFetchedAt) < 60, snapshot != nil {
            return
        }
        state = .loading
        do {
            let next = try await TelldusLive.snapshot(using: credentials)
            snapshot = next
            lastFetchedAt = Date()
            state = .loaded
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    func startAutoRefresh() {
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refreshIfNeeded()
                try? await Task.sleep(for: .seconds(300))
            }
        }
    }

    func stopAutoRefresh() {
        refreshTask?.cancel()
        refreshTask = nil
    }

    /// Sensors selected for Dashboard, with live readings when available.
    func dashboardRows(locationName: (UUID) -> String?) -> [TelldusDashboardGroup] {
        let links = TelldusAPIConfiguration.dashboardSensors()
        guard !links.isEmpty else { return [] }
        let byID = Dictionary(uniqueKeysWithValues: (snapshot?.sensors ?? []).map { ($0.id, $0) })
        var groups: [UUID: TelldusDashboardGroup] = [:]
        for link in links {
            let name = locationName(link.locationID) ?? "Location"
            var group = groups[link.locationID] ?? TelldusDashboardGroup(
                id: link.locationID,
                locationName: name,
                sensors: []
            )
            let reading = byID[link.id]
            group.sensors.append(
                TelldusDashboardRow(
                    id: link.id,
                    providerName: GardenSensorProviderName.telldus,
                    sensorName: reading?.name ?? "Sensor \(link.id)",
                    temperature: reading?.temperature,
                    humidity: reading?.humidity,
                    rain: reading?.rain,
                    wind: reading?.wind,
                    detail: reading?.detail
                )
            )
            groups[link.locationID] = group
        }
        return groups.values.sorted { $0.locationName.localizedStandardCompare($1.locationName) == .orderedAscending }
    }
}

struct TelldusDashboardGroup: Identifiable, Equatable, Sendable {
    var id: UUID
    var locationName: String
    var sensors: [TelldusDashboardRow]
}

struct TelldusDashboardRow: Identifiable, Equatable, Sendable {
    var id: String
    var providerName: String
    var sensorName: String
    var temperature: String?
    var humidity: String?
    var rain: String?
    var wind: String?
    var detail: String?

    /// Celsius from the display string (`5,1°`, `-1,0°`). Nil when no temperature.
    var temperatureCelsius: Double? {
        guard let temperature else { return nil }
        var digits = ""
        var sawDigit = false
        for character in temperature {
            if character == "-" && digits.isEmpty {
                digits.append(character)
            } else if character.isNumber {
                digits.append(character)
                sawDigit = true
            } else if (character == "," || character == ".") && sawDigit && !digits.contains(".") {
                digits.append(".")
            } else if sawDigit {
                break
            }
        }
        return Double(digits)
    }
}
