//
//  TelldusLive.swift
//  Bonsai World
//
//  Telldus Live JSON API — sensors with temp / humidity / rain / wind when present.
//

import Foundation

enum TelldusLive {
    static func snapshot(using credentials: TelldusCredentials) async throws -> TelldusSnapshot {
        let data = try await fetch(
            "sensors/list",
            query: [
                URLQueryItem(name: "includeValues", value: "1"),
                URLQueryItem(name: "includeScale", value: "1"),
                URLQueryItem(name: "includeUnit", value: "1"),
                URLQueryItem(name: "includeIgnored", value: "0")
            ],
            credentials: credentials
        )
        return try parse(sensors: data)
    }

    static func parse(sensors: Data) throws -> TelldusSnapshot {
        let list = try JSONDecoder().decode(SensorList.self, from: sensors)
        if let error = list.error, !error.isEmpty {
            throw TelldusError.rejected(error)
        }
        return TelldusSnapshot(sensors: (list.sensor ?? []).map(sensorReading))
    }

    static func authorization(_ credentials: TelldusCredentials) -> String {
        let nonce = UUID().uuidString.replacingOccurrences(of: "-", with: "")
        let timestamp = String(Int(Date().timeIntervalSince1970))
        let signature = "\(oauthEscape(credentials.privateKey))%26\(oauthEscape(credentials.tokenSecret))"
        let fields = [
            "oauth_consumer_key=\"\(oauthEscape(credentials.publicKey))\"",
            "oauth_nonce=\"\(oauthEscape(nonce))\"",
            "oauth_signature=\"\(signature)\"",
            "oauth_signature_method=\"PLAINTEXT\"",
            "oauth_timestamp=\"\(timestamp)\"",
            "oauth_token=\"\(oauthEscape(credentials.token))\"",
            "oauth_version=\"1.0\""
        ]
        return "OAuth " + fields.joined(separator: ", ")
    }

    private static func fetch(_ function: String, query: [URLQueryItem], credentials: TelldusCredentials) async throws -> Data {
        var components = URLComponents(string: "https://pa-api.telldus.com/json/\(function)")!
        components.queryItems = query
        var request = URLRequest(url: components.url!)
        request.setValue(authorization(credentials), forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            throw TelldusError.unavailable(status: status)
        }
        return data
    }

    private static func oauthEscape(_ value: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }

    private static func sensorReading(_ item: SensorItem) -> TelldusSensorReading {
        let values = Dictionary(uniqueKeysWithValues: (item.data ?? []).map { ($0.name.lowercased(), $0) })
        let updated = Double(item.lastUpdated?.value ?? "").map { Date(timeIntervalSince1970: $0) }
        var detail = item.clientName?.trimmingCharacters(in: .whitespacesAndNewlines)
        if detail?.isEmpty == true { detail = nil }
        if item.online?.value == "0" {
            detail = [detail, "Offline"].compactMap { $0 }.joined(separator: " · ")
        } else if let updated {
            detail = [detail, "Updated \(clock.string(from: updated))"].compactMap { $0 }.joined(separator: " · ")
        }
        return TelldusSensorReading(
            id: item.id.value,
            name: displayName(item.name, fallback: "Sensor"),
            place: item.clientName?.isEmpty == false ? item.clientName! : "Telldus",
            temperature: values["temp"].map { measure($0.value.value, suffix: "°") },
            humidity: values["humidity"].map { measure($0.value.value, suffix: " %") },
            rain: rainMeasure(values),
            wind: windMeasure(values),
            detail: detail ?? "Telldus",
            updatedAt: updated
        )
    }

    private static func rainMeasure(_ values: [String: SensorDatum]) -> String? {
        if let rate = values["rainrate"] ?? values["rrate"] {
            return measure(rate.value.value, suffix: " mm/h")
        }
        if let total = values["raintotal"] ?? values["rtot"] ?? values["rain"] {
            return measure(total.value.value, suffix: " mm")
        }
        return nil
    }

    private static func windMeasure(_ values: [String: SensorDatum]) -> String? {
        if let wind = values["wavg"] ?? values["wgust"] ?? values["windvelocity"] ?? values["wind"] {
            return measure(wind.value.value, suffix: " m/s")
        }
        return nil
    }

    private static func displayName(_ name: String?, fallback: String) -> String {
        let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? fallback : trimmed
    }

    private static func measure(_ raw: String, suffix: String) -> String {
        let normalized = raw.replacingOccurrences(of: ",", with: ".")
        guard let value = Double(normalized) else { return raw + suffix }
        let formatter = NumberFormatter()
        formatter.locale = .current
        formatter.minimumFractionDigits = value.rounded() == value ? 0 : 1
        formatter.maximumFractionDigits = 1
        let number = formatter.string(from: NSNumber(value: value)) ?? raw
        return number + suffix
    }

    private static let clock: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter
    }()
}

enum TelldusError: LocalizedError {
    case unavailable(status: Int)
    case rejected(String)
    case incompleteCredentials

    var errorDescription: String? {
        switch self {
        case .unavailable(let status) where status == 0:
            "Could not reach Telldus"
        case .unavailable(let status):
            "Telldus responded \(status)"
        case .rejected(let reason):
            "Telldus: \(reason)"
        case .incompleteCredentials:
            "Enter all four Telldus Live keys"
        }
    }
}

private struct SensorList: Decodable {
    var sensor: [SensorItem]?
    var error: String?
}

private struct SensorItem: Decodable {
    var id: JSONScalar
    var name: String?
    var clientName: String?
    var lastUpdated: JSONScalar?
    var online: JSONScalar?
    var data: [SensorDatum]?
}

private struct SensorDatum: Decodable {
    var name: String
    var value: JSONScalar
}

private struct JSONScalar: Decodable {
    var value: String

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let string = try? container.decode(String.self) {
            value = string
        } else if let int = try? container.decode(Int.self) {
            value = String(int)
        } else if let double = try? container.decode(Double.self) {
            value = String(double)
        } else if container.decodeNil() {
            value = ""
        } else {
            value = ""
        }
    }
}
