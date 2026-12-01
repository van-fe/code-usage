import Foundation
import LocalAuthentication
import Security

/// A dedicated, local-only item owned by CodeUsage. Never inspect other apps' keys.
enum OpenAIKeychain {
    static let service = "com.van-fe.CodeUsage.openai-api"
    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: "admin-api-key",
         kSecAttrSynchronizable as String: false]
    }

    static func validated(_ raw: String) throws -> String {
        let key = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard key.hasPrefix("sk-admin-"), key.count > 12, key.count <= 1024,
              key.unicodeScalars.allSatisfy({ $0.value > 32 && $0.value < 127 }) else {
            throw UsageError.requestFailed("请填写 OpenAI Admin API Key")
        }
        return key
    }

    static func save(_ raw: String) throws {
        let key = try validated(raw)
        let attributes: [String: Any] = [
            kSecValueData as String: Data(key.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        try KeychainAccess.withInteraction(true) {
            var status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
            if status == errSecItemNotFound {
                status = SecItemAdd(query.merging(attributes) { _, new in new } as CFDictionary, nil)
            }
            guard status == errSecSuccess else { throw failure }
        }
    }

    static func read(allowInteraction: Bool = false) throws -> String {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        let context = LAContext()
        context.interactionNotAllowed = !allowInteraction
        request[kSecUseAuthenticationContext as String] = context
        var result: CFTypeRef?
        let status = try KeychainAccess.withInteraction(allowInteraction) {
            SecItemCopyMatching(request as CFDictionary, &result)
        }
        if status == errSecItemNotFound {
            throw UsageError.notSignedIn("请在设置中保存 OpenAI Admin API Key")
        }
        if status != errSecSuccess && !allowInteraction {
            throw UsageError.requestFailed("请重启应用授权读取密钥")
        }
        guard status == errSecSuccess, let data = result as? Data,
              let key = String(data: data, encoding: .utf8) else { throw failure }
        return try validated(key)
    }

    static func delete() throws {
        let status = try KeychainAccess.withInteraction(true) { SecItemDelete(query as CFDictionary) }
        guard status == errSecSuccess || status == errSecItemNotFound else { throw failure }
    }

    private static var failure: UsageError {
        .requestFailed("请授权读取 OpenAI 密钥")
    }
}
