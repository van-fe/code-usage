import Foundation
import LocalAuthentication
import Security

/// Cache silent startup results until an explicit retry or account change.
struct APIAccountCredentialCache {
    private var values: [UUID: String] = [:]
    private var failures: [UUID: Error] = [:]
    private var didRequestStartupAccess = false

    private static func readError(_ error: Error) -> Error {
        if error is KeychainAccess.ReadFailure { return error }
        return (error as? UsageError) ?? .requestFailed("API 密钥读取失败")
    }

    mutating func loadAtStartup(_ ids: [UUID],
        load: ([UUID]) -> [UUID: Result<String, Error>] = APIAccountKeychain.readAtStartup) {
        guard !didRequestStartupAccess else { return }
        didRequestStartupAccess = true
        for (id, result) in load(ids) {
            guard values[id] == nil else { continue }
            switch result {
            case .success(let key): remember(key, for: id)
            case .failure(let error):
                failures[id] = Self.readError(error)
            }
        }
    }

    mutating func read(for id: UUID, load: (UUID) throws -> String = APIAccountKeychain.read(for:)) throws -> String {
        if let value = values[id] { return value }
        if let failure = failures[id] { throw failure }
        do {
            let value = try load(id)
            values[id] = value
            return value
        } catch {
            let failure = Self.readError(error)
            failures[id] = failure
            throw failure
        }
    }

    mutating func allowRetry() { failures.removeAll() }
    mutating func remember(_ key: String, for id: UUID) { values[id] = key; failures.removeValue(forKey: id) }
    mutating func remove(for id: UUID) { values.removeValue(forKey: id); failures.removeValue(forKey: id) }
}

/// One encrypted Keychain payload for every manually configured API account.
/// Storage is injectable so migration and failed writes can be verified without
/// touching the user's Keychain.
final class APIKeyVault {
    private struct Payload: Codable {
        let version: Int
        var keys: [String: String]
        var retired: Set<String>?
    }
    private let load: (Bool) throws -> Data?
    private let write: (Data, Bool) throws -> Void
    private let legacyRead: (UUID, Bool) throws -> String
    private let legacyDelete: (UUID) -> Void
    private var payload: Payload?
    private var loadFailure: Error?
    private var legacyValues: [UUID: String] = [:]
    private var legacyFailures: [UUID: Error] = [:]
    private let lock = NSRecursiveLock()

    init(load: @escaping (Bool) throws -> Data?, write: @escaping (Data, Bool) throws -> Void,
         legacyRead: @escaping (UUID, Bool) throws -> String,
         legacyDelete: @escaping (UUID) -> Void) {
        self.load = load; self.write = write
        self.legacyRead = legacyRead; self.legacyDelete = legacyDelete
    }

    private func contents(allowInteraction: Bool) throws -> Payload {
        if let payload { return payload }
        if let loadFailure, !allowInteraction { throw loadFailure }
        do {
            let loaded: Payload
            if let data = try load(allowInteraction) {
                loaded = try JSONDecoder().decode(Payload.self, from: data)
                guard loaded.version == 1,
                      loaded.keys.allSatisfy({ UUID(uuidString: $0.key) != nil && (try? APIAccountKeychain.validated($0.value)) == $0.value }) else {
                    throw UsageError.requestFailed("API 密钥读取失败")
                }
            } else { loaded = Payload(version: 1, keys: [:], retired: []) }
            payload = loaded
            loadFailure = nil
            return loaded
        } catch {
            loadFailure = error
            throw error
        }
    }

    func readAtStartup(_ ids: [UUID]) -> [UUID: Result<String, Error>] {
        lock.lock(); defer { lock.unlock() }
        guard !ids.isEmpty else { return [:] }
        do { try migrateMissingKeys(ids, allowInteraction: false) }
        catch { return Dictionary(uniqueKeysWithValues: Set(ids).map { ($0, .failure(error)) }) }
        return Dictionary(uniqueKeysWithValues: Set(ids).map { id in
            (id, Result { try read(for: id) })
        })
    }

    func read(for id: UUID, allowInteraction: Bool = false) throws -> String {
        lock.lock(); defer { lock.unlock() }
        let contents = try contents(allowInteraction: allowInteraction)
        if let key = contents.keys[id.uuidString] { return key }
        guard contents.retired?.contains(id.uuidString) != true else {
            throw UsageError.notSignedIn("未找到 API Key，请编辑账户并重新保存密钥")
        }
        if let key = legacyValues[id] { return key }
        if allowInteraction { legacyFailures.removeValue(forKey: id) }
        if let failure = legacyFailures[id] { throw failure }
        try migrateMissingKeys([id], allowInteraction: allowInteraction)
        if let key = legacyValues[id] { return key }
        throw legacyFailures[id] ?? UsageError.notSignedIn("未找到 API Key，请编辑账户并重新保存密钥")
    }

    private func migrateMissingKeys(_ ids: [UUID], allowInteraction: Bool) throws {
        var contents = try contents(allowInteraction: allowInteraction)
        var migrated: [UUID] = []
        var seen = Set<UUID>()
        var accessFailure: Error?
        for id in ids where seen.insert(id).inserted {
            guard contents.keys[id.uuidString] == nil,
                  contents.retired?.contains(id.uuidString) != true,
                  legacyValues[id] == nil, legacyFailures[id] == nil else { continue }
            if let accessFailure {
                legacyFailures[id] = accessFailure
                continue
            }
            do {
                let key = try APIAccountKeychain.validated(legacyRead(id, allowInteraction))
                legacyValues[id] = key
                contents.keys[id.uuidString] = key
                contents.retired = (contents.retired ?? []).union([id.uuidString])
                migrated.append(id)
            } catch {
                legacyFailures[id] = error
                if (error as? KeychainAccess.ReadFailure)?.stopsBatch == true { accessFailure = error }
            }
        }
        guard !migrated.isEmpty else { return }
        do {
            try write(JSONEncoder().encode(contents), allowInteraction && accessFailure == nil)
            payload = contents
            for id in migrated { legacyDelete(id) }
        } catch {
            // A denied migration must leave the original item intact. Return
            // an already readable key, but do not pretend it was migrated.
            // The loaded key stays in memory even when migration cannot save.
        }
    }

    func save(_ raw: String, for id: UUID) throws {
        lock.lock(); defer { lock.unlock() }
        let key = try APIAccountKeychain.validated(raw)
        var contents = try contents(allowInteraction: true)
        contents.keys[id.uuidString] = key
        contents.retired = (contents.retired ?? []).union([id.uuidString])
        try write(JSONEncoder().encode(contents), true)
        payload = contents
        legacyDelete(id)
    }

    func delete(for id: UUID) throws {
        lock.lock(); defer { lock.unlock() }
        var contents = try contents(allowInteraction: true)
        contents.keys.removeValue(forKey: id.uuidString)
        contents.retired = (contents.retired ?? []).union([id.uuidString])
        // Keep an empty vault so deleting the last account never removes the
        // shared authorization or requires creating a new item next time.
        try write(JSONEncoder().encode(contents), true)
        payload = contents
        legacyDelete(id)
    }
}

enum APIAccountKeychain {
    static let service = "com.van-fe.CodeUsage.api-accounts"
    static let vaultAccount = "api-key-vault-v1"
    private static let vault = APIKeyVault(load: readVault, write: writeVault,
                                           legacyRead: readLegacy, legacyDelete: deleteLegacy)

    private static func query(_ account: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account,
         kSecAttrSynchronizable as String: false]
    }

    static func validated(_ raw: String) throws -> String {
        let key = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty, key.count <= 4096,
              key.unicodeScalars.allSatisfy({ $0.value > 32 && $0.value < 127 }) else {
            throw UsageError.requestFailed("请填写有效的 API Key，不要包含空格或换行")
        }
        return key
    }

    static func save(_ raw: String, for id: UUID) throws { try vault.save(raw, for: id) }
    static func readAtStartup(_ ids: [UUID]) -> [UUID: Result<String, Error>] { vault.readAtStartup(ids) }
    static func read(for id: UUID) throws -> String { try vault.read(for: id) }
    static func readInteractively(for id: UUID) throws -> String { try vault.read(for: id, allowInteraction: true) }
    static func delete(for id: UUID) throws { try vault.delete(for: id) }

    private static func readItem(_ request: [String: Any], allowInteraction: Bool) throws -> Data? {
        try KeychainAccess.withInteraction(allowInteraction) {
            var request = request
            request[kSecReturnData as String] = true
            request[kSecMatchLimit as String] = kSecMatchLimitOne
            let context = LAContext()
            context.interactionNotAllowed = !allowInteraction
            request[kSecUseAuthenticationContext as String] = context
            var result: CFTypeRef?
            let status = SecItemCopyMatching(request as CFDictionary, &result)
            if status == errSecItemNotFound { return nil }
            guard status == errSecSuccess, let data = result as? Data else {
                throw KeychainAccess.ReadFailure(status: status)
            }
            return data
        }
    }

    private static func readVault(_ allowInteraction: Bool) throws -> Data? {
        try readItem(query(vaultAccount), allowInteraction: allowInteraction)
    }

    private static func writeVault(_ data: Data, _ allowInteraction: Bool) throws {
        try KeychainAccess.withInteraction(allowInteraction) {
            let attributes: [String: Any] = [kSecValueData as String: data,
                kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
            var status = SecItemUpdate(query(vaultAccount) as CFDictionary, attributes as CFDictionary)
            if status == errSecItemNotFound {
                status = SecItemAdd(query(vaultAccount).merging(attributes) { _, new in new } as CFDictionary, nil)
            }
            guard status == errSecSuccess else { throw UsageError.requestFailed("API 密钥保存失败") }
        }
    }

    private static func readLegacy(_ id: UUID, _ allowInteraction: Bool) throws -> String {
        if id == APIAccount.legacyOpenAIID { return try OpenAIKeychain.read(allowInteraction: allowInteraction) }
        guard let data = try readItem(query(id.uuidString), allowInteraction: allowInteraction),
              let key = String(data: data, encoding: .utf8) else {
            throw UsageError.notSignedIn("未找到 API Key，请编辑账户并重新保存密钥")
        }
        return try validated(key)
    }

    private static func deleteLegacy(_ id: UUID) {
        // Cleanup cannot produce another authorization prompt. A protected old
        // record may remain, but is never read again after successful migration.
        let request: [String: Any]
        if id == APIAccount.legacyOpenAIID {
            request = [kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: OpenAIKeychain.service,
                kSecAttrAccount as String: "admin-api-key", kSecAttrSynchronizable as String: false]
        } else { request = query(id.uuidString) }
        _ = try? KeychainAccess.withInteraction(false) { SecItemDelete(request as CFDictionary) }
    }
}
