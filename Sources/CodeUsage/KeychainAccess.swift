import Foundation
import LocalAuthentication
import Security

/// Legacy login-keychain ACL prompts are not controlled by LAContext alone.
/// Serialize every CodeUsage keychain operation while changing the process-wide
/// legacy interaction setting, and restore it even if the operation fails.
enum KeychainAccess {
    struct ReadFailure: LocalizedError {
        let status: OSStatus

        var needsAuthorization: Bool {
            [errSecUserCanceled, errSecAuthFailed, errSecInteractionNotAllowed].contains(status)
        }

        var stopsBatch: Bool { needsAuthorization || status == errSecNotAvailable }

        var errorDescription: String? {
            if needsAuthorization { return L10n.text("需要授权才能读取已保存的 API Key") }
            if status == errSecNotAvailable { return L10n.text("钥匙串暂时不可用") }
            return L10n.text("API 密钥读取失败")
        }
    }

    private static let lock = NSRecursiveLock()

    static func withInteraction<T>(_ allowed: Bool, operation: () throws -> T) throws -> T {
        lock.lock()
        defer { lock.unlock() }
        return try perform(allowed, get: {
            var previous = DarwinBoolean(false)
            let status = SecKeychainGetUserInteractionAllowed(&previous)
            guard status == errSecSuccess else { throw failure }
            return previous.boolValue
        }, set: { value in
            guard SecKeychainSetUserInteractionAllowed(value) == errSecSuccess else { throw failure }
        }, operation: operation)
    }

    static func perform<T>(_ allowed: Bool, get: () throws -> Bool,
                           set: (Bool) throws -> Void, operation: () throws -> T) throws -> T {
        let previous = try get()
        try set(allowed)
        defer { try? set(previous) }
        return try operation()
    }

    static func read(service: String, allowInteraction: Bool = false) throws -> Data {
        try withInteraction(allowInteraction) {
            let context = LAContext()
            context.interactionNotAllowed = !allowInteraction
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecReturnData as String: true,
                kSecMatchLimit as String: kSecMatchLimitOne,
                kSecUseAuthenticationContext as String: context
            ]
            var result: CFTypeRef?
            let status = SecItemCopyMatching(query as CFDictionary, &result)
            guard status == errSecSuccess, let data = result as? Data else { throw failure }
            return data
        }
    }

    private static var failure: UsageError {
        .requestFailed("请在账户菜单中授权钥匙串读取")
    }
}
