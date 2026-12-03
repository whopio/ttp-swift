import Foundation
import Security
import WhopTTP

struct ExampleSettings: Hashable {
    var apiKey = ""
    var accountID = ""
    var variantID = ""
    var environment = TapToPayEnvironment.sandbox

    var isComplete: Bool {
        ![apiKey, accountID, variantID].contains(where: \.isEmpty)
    }

    var trimmed: ExampleSettings {
        var trimmed = self
        for field in [\ExampleSettings.apiKey, \.accountID, \.variantID] {
            trimmed[keyPath: field] = trimmed[keyPath: field].trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return trimmed
    }

    static func load() -> ExampleSettings {
        ExampleSettings(
            apiKey: Keychain.read("api_key"),
            accountID: Keychain.read("account_id"),
            variantID: Keychain.read("variant_id"),
            environment: TapToPayEnvironment(rawValue: Keychain.read("environment")) ?? .sandbox
        )
    }

    func save() throws {
        try Keychain.write(apiKey, to: "api_key")
        try Keychain.write(accountID, to: "account_id")
        try Keychain.write(variantID, to: "variant_id")
        try Keychain.write(environment.rawValue, to: "environment")
    }
}

private enum Keychain {
    static func read(_ account: String) -> String {
        var search = query(account)
        search[kSecReturnData as String] = true
        var item: CFTypeRef?
        guard SecItemCopyMatching(search as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return "" }
        return String(decoding: data, as: UTF8.self)
    }

    static func write(_ value: String, to account: String) throws {
        SecItemDelete(query(account) as CFDictionary)
        guard !value.isEmpty else { return }
        var item = query(account)
        item[kSecValueData as String] = Data(value.utf8)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let status = SecItemAdd(item as CFDictionary, nil)
        guard status == errSecSuccess else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }
    }

    private static func query(_ account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.whop.whopexample",
            kSecAttrAccount as String: account,
        ]
    }
}
