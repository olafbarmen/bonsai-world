//
//  RainPointAPIConfiguration.swift
//  Bonsai World
//
//  RainPoint Home add-on — email / password in Keychain; Dashboard needs Location.
//

import Foundation
import Security

struct RainPointCredentials: Equatable, Sendable {
    var email: String
    var password: String
    var countryCode: String

    var isComplete: Bool {
        !email.isEmpty && !password.isEmpty && !countryCode.isEmpty
    }
}

struct RainPointSession: Equatable, Sendable {
    var token: String
    var refreshToken: String
    var expiresAt: Date
}

enum RainPointAPIConfiguration {
    private static let keychainService = "no.olafbarmen.Bonsai-Hub.rainpoint"
    private static let installedKey = "bonsai.rainpoint.installed"
    private static let dashboardSensorsKey = "bonsai.rainpoint.dashboardSensors"
    private static let emailAccount = "rainpoint.email"
    private static let passwordAccount = "rainpoint.password"
    private static let countryAccount = "rainpoint.country"
    private static let tokenAccount = "rainpoint.token"
    private static let refreshAccount = "rainpoint.refresh"
    private static let expiryAccount = "rainpoint.expiry"

    static var isInstalled: Bool {
        UserDefaults.standard.bool(forKey: installedKey)
    }

    static func install() {
        UserDefaults.standard.set(true, forKey: installedKey)
    }

    static func removeAddOn() {
        UserDefaults.standard.set(false, forKey: installedKey)
        setCredentials(nil)
        setSession(nil)
        setDashboardSensors([])
    }

    static var hasUsableCredentials: Bool {
        credentials()?.isComplete == true
    }

    static var showsDashboardCard: Bool {
        isInstalled && hasUsableCredentials
    }

    static func credentials() -> RainPointCredentials? {
        let email = readKeychain(account: emailAccount)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let password = readKeychain(account: passwordAccount) ?? ""
        let country = readKeychain(account: countryAccount)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if email.isEmpty && password.isEmpty && country.isEmpty { return nil }
        return RainPointCredentials(email: email, password: password, countryCode: country)
    }

    static func setCredentials(_ credentials: RainPointCredentials?) {
        let email = credentials?.email.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let password = credentials?.password ?? ""
        let country = credentials?.countryCode.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        writeOrDelete(account: emailAccount, value: email)
        writeOrDelete(account: passwordAccount, value: password)
        writeOrDelete(account: countryAccount, value: country)
    }

    static func session() -> RainPointSession? {
        guard let token = nonempty(tokenAccount),
              let refresh = nonempty(refreshAccount),
              let expiryText = nonempty(expiryAccount),
              let expiry = Double(expiryText)
        else { return nil }
        return RainPointSession(
            token: token,
            refreshToken: refresh,
            expiresAt: Date(timeIntervalSince1970: expiry)
        )
    }

    static func setSession(_ session: RainPointSession?) {
        writeOrDelete(account: tokenAccount, value: session?.token ?? "")
        writeOrDelete(account: refreshAccount, value: session?.refreshToken ?? "")
        if let session {
            writeOrDelete(
                account: expiryAccount,
                value: String(session.expiresAt.timeIntervalSince1970)
            )
        } else {
            writeOrDelete(account: expiryAccount, value: "")
        }
    }

    static func dashboardSensors() -> [TelldusDashboardSensor] {
        guard let data = UserDefaults.standard.data(forKey: dashboardSensorsKey),
              let decoded = try? JSONDecoder().decode([TelldusDashboardSensor].self, from: data)
        else { return [] }
        return decoded
    }

    static func setDashboardSensors(_ sensors: [TelldusDashboardSensor]) {
        let valid = sensors.filter { !$0.id.isEmpty }
        if let data = try? JSONEncoder().encode(valid) {
            UserDefaults.standard.set(data, forKey: dashboardSensorsKey)
        } else {
            UserDefaults.standard.removeObject(forKey: dashboardSensorsKey)
        }
    }

    static func setSensorOnDashboard(id: String, locationID: UUID?) {
        var current = dashboardSensors().filter { $0.id != id }
        if let locationID {
            current.append(TelldusDashboardSensor(id: id, locationID: locationID))
        }
        setDashboardSensors(current)
    }

    static func locationID(forSensorID id: String) -> UUID? {
        dashboardSensors().first { $0.id == id }?.locationID
    }

    static func isOnDashboard(_ id: String) -> Bool {
        dashboardSensors().contains { $0.id == id }
    }

    private static func nonempty(_ account: String) -> String? {
        let value = readKeychain(account: account)?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (value?.isEmpty == false) ? value : nil
    }

    private static func writeOrDelete(account: String, value: String) {
        if value.isEmpty {
            deleteKeychain(account: account)
        } else {
            writeKeychain(account: account, value: value)
        }
    }

    private static func readKeychain(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let string = String(data: data, encoding: .utf8)
        else { return nil }
        return string
    }

    private static func writeKeychain(account: String, value: String) {
        deleteKeychain(account: account)
        guard !value.isEmpty else { return }
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    private static func deleteKeychain(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}
