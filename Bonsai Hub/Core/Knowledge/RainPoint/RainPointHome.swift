//
//  RainPointHome.swift
//  Bonsai World
//
//  RainPoint Home / HomGar cloud — login + refresh, then header `auth`.
//

import CryptoKit
import Foundation

enum RainPointHome {
    private static let bases = [
        "https://region3.homgarus.com:1443",
        "https://region3.homgarus.com",
        "https://region1.homgarus.com:1443"
    ]
    private static let appCodes = ["2", "1"]
    private static let apiVersion = "1.16.1065"

    static func snapshot(using credentials: RainPointCredentials) async throws -> TelldusSnapshot {
        var session = try await validSession(using: credentials)
        do {
            return try await snapshot(token: session.token)
        } catch is RainPointUnauthorized {
            session = try await refreshOrLogin(credentials, current: session)
            RainPointAPIConfiguration.setSession(session)
            return try await snapshot(token: session.token)
        }
    }

    private static func validSession(using credentials: RainPointCredentials) async throws -> RainPointSession {
        if let existing = RainPointAPIConfiguration.session(),
           existing.expiresAt.timeIntervalSinceNow > 5 * 60 {
            return existing
        }
        let session = try await refreshOrLogin(credentials, current: RainPointAPIConfiguration.session())
        RainPointAPIConfiguration.setSession(session)
        return session
    }

    private static func refreshOrLogin(
        _ credentials: RainPointCredentials,
        current: RainPointSession?
    ) async throws -> RainPointSession {
        if let current {
            do {
                return try await refresh(current.refreshToken)
            } catch {
                // Full login kicks other RainPoint sessions on this account.
            }
        }
        return try await login(credentials)
    }

    private static func login(_ credentials: RainPointCredentials) async throws -> RainPointSession {
        let body: [String: String] = [
            "areaCode": credentials.countryCode,
            "phoneOrEmail": credentials.email,
            "password": md5Hex(credentials.password),
            "deviceId": md5Hex(credentials.email + credentials.countryCode)
        ]
        var lastError: Error = RainPointError.unauthorized
        for base in bases {
            for appCode in appCodes {
                do {
                    return try await sessionFromPOST(
                        path: "/auth/basic/app/login",
                        body: body,
                        base: base,
                        appCode: appCode
                    )
                } catch {
                    lastError = error
                }
            }
        }
        throw lastError
    }

    private static func refresh(_ refreshToken: String) async throws -> RainPointSession {
        var lastError: Error = RainPointError.unauthorized
        for base in bases {
            for appCode in appCodes {
                do {
                    return try await sessionFromPOST(
                        path: "/app/refreshToken",
                        body: ["refreshToken": refreshToken],
                        base: base,
                        appCode: appCode
                    )
                } catch {
                    lastError = error
                }
            }
        }
        throw lastError
    }

    private static func sessionFromPOST(
        path: String,
        body: [String: String],
        base: String,
        appCode: String
    ) async throws -> RainPointSession {
        let data = try await postJSON(path: path, body: body, token: nil, base: base, appCode: appCode)
        guard let dict = data as? [String: Any],
              let token = dict["token"] as? String, !token.isEmpty
        else { throw RainPointError.badResponse }
        let refresh = (dict["refreshToken"] as? String) ?? ""
        let seconds = dict["tokenExpired"] as? Double ?? Double(dict["tokenExpired"] as? Int ?? 0)
        let expires = Date().addingTimeInterval(max(seconds, 3600))
        return RainPointSession(token: token, refreshToken: refresh, expiresAt: expires)
    }

    private static func snapshot(token: String) async throws -> TelldusSnapshot {
        var lastError: Error = RainPointError.noHomes
        for base in bases {
            do {
                return try await snapshot(token: token, base: base)
            } catch is RainPointUnauthorized {
                throw RainPointUnauthorized()
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    private static func snapshot(token: String, base: String) async throws -> TelldusSnapshot {
        let homes = try await getJSON(path: "/app/member/appHome/list", token: token, base: base)
        guard let homeList = homes as? [[String: Any]], !homeList.isEmpty else {
            throw RainPointError.noHomes
        }
        var readings: [TelldusSensorReading] = []
        for home in homeList {
            guard let hid = home["hid"] else { continue }
            let devices = try await getJSON(
                path: "/app/device/getDeviceByHid",
                query: ["hid": "\(hid)"],
                token: token,
                base: base
            )
            guard let deviceList = devices as? [[String: Any]] else { continue }
            for device in deviceList {
                var staged = stagedSensors(from: device)
                if let mid = device["mid"],
                   let status = try? await getJSON(
                    path: "/app/device/getDeviceStatus",
                    query: ["mid": "\(mid)"],
                    token: token,
                    base: base
                   ) as? [String: Any] {
                    applyStatus(status, to: &staged)
                }
                readings.append(contentsOf: staged.map(\.reading))
            }
        }
        return TelldusSnapshot(sensors: readings)
    }

    private struct StagedSensor {
        var reading: TelldusSensorReading
        var addr: Int?
        var model: String
    }

    private static func stagedSensors(from device: [String: Any]) -> [StagedSensor] {
        let hubID = sensorID(device)
        let hubName = (device["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Hub"
        let hubModel = (device["model"] as? String) ?? ""
        let hubAddr = intValue(device["addr"]) ?? 1
        let subs = device["subDevices"] as? [[String: Any]] ?? []
        var staged: [StagedSensor] = []

        let includeHub = subs.isEmpty || hubModel.uppercased().hasPrefix("HWS")
        if includeHub {
            staged.append(
                StagedSensor(
                    reading: TelldusSensorReading(
                        id: hubID,
                        name: hubName,
                        place: "",
                        temperature: nil,
                        humidity: nil,
                        rain: nil,
                        wind: nil,
                        detail: hubModel,
                        updatedAt: nil
                    ),
                    addr: hubAddr,
                    model: hubModel
                )
            )
        }

        for sub in subs {
            let did = intValue(sub["did"]) ?? 0
            if did == 1 { continue }
            let name = (sub["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            let model = (sub["model"] as? String) ?? ""
            staged.append(
                StagedSensor(
                    reading: TelldusSensorReading(
                        id: sensorID(sub, fallback: hubID),
                        name: (name?.isEmpty == false) ? name! : hubName,
                        place: hubName,
                        temperature: nil,
                        humidity: nil,
                        rain: nil,
                        wind: nil,
                        detail: model,
                        updatedAt: nil
                    ),
                    addr: intValue(sub["addr"]) ?? intValue(sub["sid"]),
                    model: model
                )
            )
        }
        return staged
    }

    private static func applyStatus(_ status: [String: Any], to staged: inout [StagedSensor]) {
        let items = status["subDeviceStatus"] as? [[String: Any]] ?? []
        for item in items {
            guard let statusID = item["id"] as? String,
                  let value = item["value"] as? String, !value.isEmpty
            else { continue }
            if statusID == "connected" { continue }
            if statusID == "state", !value.contains(";"), !value.contains("#") { continue }
            let parsed = RainPointStatusDecoder.metrics(value: value, model: modelFor(statusID, in: staged))
            guard parsed.temperature != nil || parsed.humidity != nil || parsed.rain != nil else { continue }
            if let index = index(forStatusID: statusID, in: staged) {
                apply(parsed, to: &staged[index].reading)
            } else if statusID == "state", let index = staged.firstIndex(where: { $0.model.uppercased().hasPrefix("HWS") }) {
                apply(parsed, to: &staged[index].reading)
            } else if staged.count == 1 {
                apply(parsed, to: &staged[0].reading)
            }
        }
    }

    private static func modelFor(_ statusID: String, in staged: [StagedSensor]) -> String {
        if let index = index(forStatusID: statusID, in: staged) {
            return staged[index].model
        }
        return staged.first?.model ?? ""
    }

    private static func index(forStatusID statusID: String, in staged: [StagedSensor]) -> Int? {
        guard let addr = addr(fromStatusID: statusID) else { return nil }
        if let sub = staged.firstIndex(where: {
            $0.addr == addr && !$0.model.uppercased().hasPrefix("HWS")
        }) {
            return sub
        }
        return staged.firstIndex { $0.addr == addr }
    }

    private static func addr(fromStatusID statusID: String) -> Int? {
        let upper = statusID.uppercased()
        guard upper.hasPrefix("D") else { return nil }
        return Int(upper.dropFirst())
    }

    private static func apply(
        _ parsed: (temperature: String?, humidity: String?, rain: String?),
        to reading: inout TelldusSensorReading
    ) {
        if let temperature = parsed.temperature { reading.temperature = temperature }
        if let humidity = parsed.humidity { reading.humidity = humidity }
        if let rain = parsed.rain { reading.rain = rain }
    }

    private static func intValue(_ value: Any?) -> Int? {
        if let number = value as? Int { return number }
        if let number = value as? NSNumber { return number.intValue }
        if let string = value as? String { return Int(string) }
        return nil
    }

    private static func sensorID(_ device: [String: Any], fallback: String = "") -> String {
        if let did = device["did"] { return "rp-\(did)" }
        if let mid = device["mid"] { return "rp-mid-\(mid)" }
        return fallback.isEmpty ? "rp-\(UUID().uuidString)" : fallback
    }

    private static func getJSON(
        path: String,
        query: [String: String] = [:],
        token: String,
        base: String
    ) async throws -> Any {
        var components = URLComponents(string: base + path)
        if !query.isEmpty {
            components?.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        guard let url = components?.url else { throw RainPointError.badURL }
        var request = URLRequest(url: url)
        applyHeaders(&request, token: token, appCode: appCodes[0])
        return try await sendJSON(request)
    }

    private static func postJSON(
        path: String,
        body: [String: String],
        token: String?,
        base: String,
        appCode: String
    ) async throws -> Any {
        guard let url = URL(string: base + path) else { throw RainPointError.badURL }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        applyHeaders(&request, token: token, appCode: appCode)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return try await sendJSON(request)
    }

    private static func applyHeaders(_ request: inout URLRequest, token: String?, appCode: String) {
        request.setValue("en", forHTTPHeaderField: "lang")
        request.setValue(appCode, forHTTPHeaderField: "appCode")
        request.setValue(apiVersion, forHTTPHeaderField: "version")
        request.setValue("1", forHTTPHeaderField: "sceneType")
        if let token {
            request.setValue(token, forHTTPHeaderField: "auth")
        }
    }

    private static func sendJSON(_ request: URLRequest) async throws -> Any {
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode == 401 {
            throw RainPointUnauthorized()
        }
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw RainPointError.badResponse
        }
        let code = object["code"] as? Int ?? -1
        if code == 1001 || code == 1004 {
            throw RainPointUnauthorized()
        }
        guard code == 0 else {
            throw RainPointError.api(code, object["msg"] as? String ?? "RainPoint request failed.")
        }
        return object["data"] ?? [:]
    }

    private static func md5Hex(_ string: String) -> String {
        Insecure.MD5.hash(data: Data(string.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

private struct RainPointUnauthorized: Error {}

enum RainPointError: LocalizedError {
    case badURL
    case badResponse
    case unauthorized
    case noHomes
    case api(Int, String)

    var errorDescription: String? {
        switch self {
        case .badURL: "Could not reach RainPoint Home."
        case .badResponse: "RainPoint Home returned an unexpected response."
        case .unauthorized: "RainPoint Home rejected the login. Check email, password, and country code."
        case .noHomes: "No RainPoint home found for this account."
        case .api(_, let message): message
        }
    }
}
