import Foundation
import Security
import ComposableArchitecture

struct KeychainClient {
    var get: @Sendable (String) -> String?
    var set: @Sendable (String, String) -> Void
    var delete: @Sendable (String) -> Void
}

private let service = "com.alipishvaei.JobScout.ai"

extension KeychainClient: DependencyKey {
    static let liveValue = KeychainClient(
        get: { account in
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: account,
                kSecReturnData as String: true,
                kSecMatchLimit as String: kSecMatchLimitOne,
            ]
            var item: CFTypeRef?
            guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
                  let data = item as? Data, let str = String(data: data, encoding: .utf8) else { return nil }
            return str
        },
        set: { account, value in
            let base: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: account,
            ]
            SecItemDelete(base as CFDictionary)
            guard !value.isEmpty else { return }
            var add = base
            add[kSecValueData as String] = Data(value.utf8)
            SecItemAdd(add as CFDictionary, nil)
        },
        delete: { account in
            let base: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: account,
            ]
            SecItemDelete(base as CFDictionary)
        })
    static let testValue = KeychainClient(get: { _ in nil }, set: { _, _ in }, delete: { _ in })
}
extension DependencyValues {
    var keychainClient: KeychainClient { get { self[KeychainClient.self] } set { self[KeychainClient.self] = newValue } }
}
