//
//  GardenSensorDashboard.swift
//  Bonsai World
//
//  Dashboard / Home sensor groups from any Other API (Telldus, RainPoint, …).
//

import Foundation

enum GardenSensorProviderName {
    static let telldus = "Telldus"
    static let rainPoint = "RainPoint"
}

enum GardenOtherAPIAddOn: String, CaseIterable, Identifiable {
    case telldusLive
    case rainPointHome

    var id: String { rawValue }

    var title: String {
        switch self {
        case .telldusLive: "Telldus Live"
        case .rainPointHome: "RainPoint Home"
        }
    }

    var isInstalled: Bool {
        switch self {
        case .telldusLive: TelldusAPIConfiguration.isInstalled
        case .rainPointHome: RainPointAPIConfiguration.isInstalled
        }
    }

    static var availableToAdd: [GardenOtherAPIAddOn] {
        allCases.filter { !$0.isInstalled }
    }
}

enum GardenSensorDashboard {
    static var showsCard: Bool {
        TelldusAPIConfiguration.showsDashboardCard
            || RainPointAPIConfiguration.showsDashboardCard
    }

    static func merged(_ groups: [TelldusDashboardGroup]...) -> [TelldusDashboardGroup] {
        var map: [UUID: TelldusDashboardGroup] = [:]
        for list in groups {
            for group in list {
                var existing = map[group.id] ?? TelldusDashboardGroup(
                    id: group.id,
                    locationName: group.locationName,
                    sensors: []
                )
                existing.sensors.append(contentsOf: group.sensors)
                map[group.id] = existing
            }
        }
        return map.values.sorted {
            $0.locationName.localizedStandardCompare($1.locationName) == .orderedAscending
        }
    }
}
