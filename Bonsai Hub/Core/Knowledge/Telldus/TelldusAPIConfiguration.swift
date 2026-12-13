//
//  TelldusAPIConfiguration.swift
//  Bonsai World
//
//  Telldus Live add-on — keys in Keychain; Dashboard sensor → Location on device.
//

import Foundation
import Security

enum TelldusAPIConfiguration {
    private static let keychainService = "no.olafbarmen.Bonsai-Hub.telldus"
    private static let installedKey = "bonsai.telldus.installed"
    private static let dashboardSensorsKey = "bonsai.telldus.dashboardSensors"
    private static let publicKeyAccount = "telldus.publicKey"
    private static let privateKeyAccount = "telldus.privateKey"
    private static let tokenAccount = "telldus.token"
    private static let tokenSecretAccount = "telldus.tokenSecret"

    static var isInstalled: Bool {
        UserDefaults.standard.bool(forKey: installedKey)
    }

    static func install() {
        UserDefaults.standard.set(true, forKey: installedKey)
    }

    static func removeAddOn() {
        UserDefaults.standard.set(false, forKey: installedKey)
        setCredentials(nil)
        setDashboardSensors([])
    }

    static var hasUsableCredentials: Bool {
        credentials()?.isComplete == true
    }

    /// Dashboard card shows only when Telldus is installed and keys are complete.
    static var showsDashboardCard: Bool {
        isInstalled && hasUsableCredentials
    }

    static func credentials() -> TelldusCredentials? {
        let publicKey = readKeychain(account: publicKeyAccount) ?? ""
        let privateKey = readKeychain(account: privateKeyAccount) ?? ""
        let token = readKeychain(account: tokenAccount) ?? ""
        let tokenSecret = readKeychain(account: tokenSecretAccount) ?? ""
        let creds = TelldusCredentials(
            publicKey: publicKey,
            privateKey: privateKey,
            token: token,
            tokenSecret: tokenSecret
        )
        return creds.isComplete ? creds : (publicKey.isEmpty && privateKey.isEmpty && token.isEmpty && tokenSecret.isEmpty ? nil : creds)
    }

    static func setCredentials(_ credentials: TelldusCredentials?) {
        guard let credentials else {
            deleteKeychain(account: publicKeyAccount)
            deleteKeychain(account: privateKeyAccount)
            deleteKeychain(account: tokenAccount)
            deleteKeychain(account: tokenSecretAccount)
            return
        }
        writeKeychain(account: publicKeyAccount, value: credentials.publicKey.trimmingCharacters(in: .whitespacesAndNewlines))
        writeKeychain(account: privateKeyAccount, value: credentials.privateKey.trimmingCharacters(in: .whitespacesAndNewlines))
        writeKeychain(account: tokenAccount, value: credentials.token.trimmingCharacters(in: .whitespacesAndNewlines))
        writeKeychain(account: tokenSecretAccount, value: credentials.tokenSecret.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    static func dashboardSensors() -> [TelldusDashboardSensor] {
        guard let data = UserDefaults.standard.data(forKey: dashboardSensorsKey),
              let decoded = try? JSONDecoder().decode([TelldusDashboardSensor].self, from: data)
        else { return [] }
        return decoded
    }

    static func setDashboardSensors(_ sensors: [TelldusDashboardSensor]) {
        // Only keep entries that have a location (1B).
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
