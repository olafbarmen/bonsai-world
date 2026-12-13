//
//  BonsAIAPIConfiguration.swift
//  Bonsai World
//
//  Device-only Add-on settings for BonsAI cloud providers.
//  API keys live in Keychain — never in the library package or iCloud.
//

import Foundation
import Security

enum BonsAIAPIProvider: String, CaseIterable, Identifiable, Hashable, Sendable {
    case anthropic
    case openAI

    var id: Self { self }

    var title: String {
        switch self {
        case .anthropic: "Claude (Anthropic)"
        case .openAI: "OpenAI"
        }
    }

    /// Console page where the grower creates an API key.
    var createAPIKeyURL: URL {
        switch self {
        case .anthropic:
            URL(string: "https://console.anthropic.com/settings/keys")!
        case .openAI:
            URL(string: "https://platform.openai.com/api-keys")!
        }
    }

    var createAPIKeyLinkTitle: String {
        switch self {
        case .anthropic: "Create Anthropic API key"
        case .openAI: "Create OpenAI API key"
        }
    }
}

struct BonsAIAPIModelOption: Identifiable, Hashable, Sendable {
    var id: String { modelID }
    var modelID: String
    var title: String
}

enum BonsAIAPIConfiguration {
    private static let providerKey = "bonsai.bonsaiAPI.provider"
    private static let modelKey = "bonsai.bonsaiAPI.modelID"
    private static let installedKey = "bonsai.bonsaiAPI.installedAddOns"
    private static let keychainService = "no.olafbarmen.Bonsai-Hub.BonsAI"
    private static let openAIAccount = "openai.apiKey"
    private static let anthropicAccount = "anthropic.apiKey"

    static var provider: BonsAIAPIProvider {
        get {
            let raw = UserDefaults.standard.string(forKey: providerKey) ?? BonsAIAPIProvider.anthropic.rawValue
            return BonsAIAPIProvider(rawValue: raw) ?? .anthropic
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: providerKey)
            if !models(for: newValue).contains(where: { $0.modelID == storedModelID(for: newValue) }) {
                setStoredModelID(defaultModelID(for: newValue), for: newValue)
            }
            // Keep legacy shared key aligned with the active provider’s model.
            UserDefaults.standard.set(storedModelID(for: newValue), forKey: modelKey)
        }
    }

    /// Providers shown as Add-on boxes. Seeded from existing keys once.
    static var installedProviders: [BonsAIAPIProvider] {
        ensureInstalledMigrated()
        let raw = UserDefaults.standard.array(forKey: installedKey) as? [String] ?? []
        let set = Set(raw.compactMap(BonsAIAPIProvider.init(rawValue:)))
        return BonsAIAPIProvider.allCases.filter { set.contains($0) }
    }

    static var availableProvidersToAdd: [BonsAIAPIProvider] {
        let installed = Set(installedProviders)
        return BonsAIAPIProvider.allCases.filter { !installed.contains($0) }
    }

    static func isInstalled(_ provider: BonsAIAPIProvider) -> Bool {
        installedProviders.contains(provider)
    }

    static func addAddOn(_ provider: BonsAIAPIProvider) {
        ensureInstalledMigrated()
        var raw = UserDefaults.standard.array(forKey: installedKey) as? [String] ?? []
        if !raw.contains(provider.rawValue) {
            raw.append(provider.rawValue)
            UserDefaults.standard.set(raw, forKey: installedKey)
        }
        if models(for: provider).contains(where: { $0.modelID == storedModelID(for: provider) }) == false {
            setStoredModelID(defaultModelID(for: provider), for: provider)
        }
    }

    /// Clears the key and removes the provider box.
    static func removeAddOn(_ provider: BonsAIAPIProvider) {
        ensureInstalledMigrated()
        setAPIKey(nil, for: provider)
        var raw = UserDefaults.standard.array(forKey: installedKey) as? [String] ?? []
        raw.removeAll { $0 == provider.rawValue }
        UserDefaults.standard.set(raw, forKey: installedKey)
        if self.provider == provider, let next = installedProviders.first {
            self.provider = next
        }
    }

    static var selectedModelID: String {
        get { storedModelID(for: provider) }
        set {
            setStoredModelID(newValue, for: provider)
            UserDefaults.standard.set(newValue, forKey: modelKey)
        }
    }

    static func models(for provider: BonsAIAPIProvider) -> [BonsAIAPIModelOption] {
        switch provider {
        case .anthropic:
            return [
                BonsAIAPIModelOption(modelID: "claude-sonnet-5-5", title: "Claude Sonnet 5.5"),
                BonsAIAPIModelOption(modelID: "claude-opus-5-5", title: "Claude Opus 5.5")
            ]
        case .openAI:
            return [
                BonsAIAPIModelOption(modelID: "gpt-4o", title: "GPT-4o"),
                BonsAIAPIModelOption(modelID: "gpt-4o-mini", title: "GPT-4o mini")
            ]
        }
    }

    static func defaultModelID(for provider: BonsAIAPIProvider) -> String {
        models(for: provider).first?.modelID ?? ""
    }

    static func modelID(for provider: BonsAIAPIProvider) -> String? {
        let id = storedModelID(for: provider)
        guard models(for: provider).contains(where: { $0.modelID == id }) else { return nil }
        return id
    }

    static func setModelID(_ id: String, for provider: BonsAIAPIProvider) {
        setStoredModelID(id, for: provider)
        self.provider = provider
    }

    static func storedModelID(for provider: BonsAIAPIProvider) -> String {
        let key = modelDefaultsKey(for: provider)
        if let stored = UserDefaults.standard.string(forKey: key), !stored.isEmpty,
           models(for: provider).contains(where: { $0.modelID == stored }) {
            return stored
        }
        // Migrate legacy shared model key when it belongs to this provider.
        if let legacy = UserDefaults.standard.string(forKey: modelKey), !legacy.isEmpty,
           models(for: provider).contains(where: { $0.modelID == legacy }) {
            UserDefaults.standard.set(legacy, forKey: key)
            return legacy
        }
        return defaultModelID(for: provider)
    }

    static var hasUsableAPIKey: Bool {
        hasAPIKey(for: provider)
    }

    static func hasAPIKey(for provider: BonsAIAPIProvider) -> Bool {
        !(apiKey(for: provider) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Model for a one-shot Ask (Use API), without changing the Add-on default provider.
    static func resolvedModelID(for provider: BonsAIAPIProvider) -> String {
        storedModelID(for: provider)
    }

    private static func setStoredModelID(_ id: String, for provider: BonsAIAPIProvider) {
        UserDefaults.standard.set(id, forKey: modelDefaultsKey(for: provider))
    }

    private static func modelDefaultsKey(for provider: BonsAIAPIProvider) -> String {
        "bonsai.bonsaiAPI.modelID.\(provider.rawValue)"
    }

    private static func ensureInstalledMigrated() {
        if UserDefaults.standard.object(forKey: installedKey) != nil { return }
        let seeded = BonsAIAPIProvider.allCases.filter { hasAPIKey(for: $0) }.map(\.rawValue)
        UserDefaults.standard.set(seeded, forKey: installedKey)
    }

    static func apiKey(for provider: BonsAIAPIProvider) -> String? {
        readKeychain(account: account(for: provider))
    }

    static func setAPIKey(_ key: String?, for provider: BonsAIAPIProvider) {
        let trimmed = key?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if trimmed.isEmpty {
            deleteKeychain(account: account(for: provider))
        } else {
            writeKeychain(account: account(for: provider), value: trimmed)
        }
    }

    private static func account(for provider: BonsAIAPIProvider) -> String {
        switch provider {
        case .openAI: openAIAccount
        case .anthropic: anthropicAccount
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
