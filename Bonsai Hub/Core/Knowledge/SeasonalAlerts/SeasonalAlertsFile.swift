//
//  SeasonalAlertsFile.swift
//  Bonsai World
//
//  Shared seasonal-alert preferences in the library package (ZIP backup +
//  Mac ↔ iPhone when the package syncs). UserDefaults mirrors for fast reads.
//

import Foundation

struct SeasonalAlertsFile: Codable, Equatable, Sendable {
    var disabledIDs: [String]
    var custom: [SeasonalAlertDefinition]
    var dismissedOccurrences: [String]
}
