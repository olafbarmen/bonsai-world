//
//  TelldusCredentials.swift
//  Bonsai World
//
//  Telldus Live OAuth PLAINTEXT credentials (same shape as Falo Home).
//

import Foundation

struct TelldusCredentials: Equatable, Sendable {
    var publicKey: String
    var privateKey: String
    var token: String
    var tokenSecret: String

    var isComplete: Bool {
        [publicKey, privateKey, token, tokenSecret]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .allSatisfy { !$0.isEmpty }
    }
}

struct TelldusSensorReading: Identifiable, Equatable, Sendable {
    var id: String
    var name: String
    var place: String
    var temperature: String?
    var humidity: String?
    var rain: String?
    var wind: String?
    var detail: String
    var updatedAt: Date?
}

struct TelldusSnapshot: Equatable, Sendable {
    var sensors: [TelldusSensorReading]
}

/// Which sensors appear on Dashboard — Location is required (1B).
struct TelldusDashboardSensor: Codable, Equatable, Identifiable, Sendable {
    var id: String
    var locationID: UUID
}
