import Foundation

enum APIAccountPreset: String, Codable, CaseIterable, Identifiable, Sendable {
    case deepseek, openai, openrouter, custom
    var id: String { rawValue }
    var title: String {
        switch self {
        case .deepseek: return "DeepSeek"
        case .openai: return "OpenAI"
        case .openrouter: return "OpenRouter"
        case .custom: return L10n.text("自定义接口")
        }
    }
    var endpoint: String {
        switch self {
        case .deepseek: return "https://api.deepseek.com/user/balance"
        case .openai: return "https://api.openai.com/v1/organization/costs"
        case .openrouter: return "https://openrouter.ai/api/v1/key"
        case .custom: return ""
        }
    }
    var detail: String {
        switch self {
        case .deepseek: return L10n.text("查询可用、赠金和充值余额")
        case .openai: return L10n.text("组织消费与 Token · Admin API Key")
        case .openrouter: return L10n.text("查询当前 Key 的消费和限额")
        case .custom: return L10n.text("填写 HTTPS 用量接口，并指定返回的数值字段")
        }
    }
    var iconProvider: ProviderKind? {
        switch self {
        case .deepseek: return .deepseek
        case .openai: return .openai
        case .openrouter, .custom: return nil
        }
    }
}

enum APIKeyHeader: String, Codable, CaseIterable, Sendable {
    case bearer, xAPIKey
    var title: String { self == .bearer ? "Authorization: Bearer" : "x-api-key" }
}

/// Only non-secret configuration is encoded. Credentials belong in Keychain.
struct APIAccount: Codable, Equatable, Identifiable, Sendable {
    static let storageKey = "api.accounts.v1"
    static let legacyOpenAIID = UUID(uuidString: "11F8BB5D-1AD1-4D9B-9439-C1F2A121AF01")!
    var id = UUID()
    var revision = UUID()
    var name: String
    var preset: APIAccountPreset
    var endpoint: String
    var header: APIKeyHeader = .bearer
    var remainingPath = "data.balance"
    var usedPath = ""
    var limitPath = ""
    var unit = "USD"
    var multiplier = 1.0
    var monthlyBudget: Double?
    var cycleResetDay: Int?
    var showsInMenuBar = true

    init(preset: APIAccountPreset) {
        self.name = preset == .custom ? "" : preset.title
        self.preset = preset
        self.endpoint = preset.endpoint
        if preset == .deepseek { self.unit = "CNY" }
    }

    var displayID: String { "api-" + id.uuidString.lowercased() }
    var updateDay: Int { cycleResetDay ?? 1 }

    func cycleInterval(at now: Date) -> DateInterval {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let month = calendar.dateInterval(of: .month, for: now)!.start
        func boundary(_ month: Date) -> Date {
            let days = calendar.range(of: .day, in: .month, for: month)!.count
            return calendar.date(byAdding: .day, value: min(max(updateDay, 1), days) - 1, to: month)!
        }
        let current = boundary(month)
        if now >= current {
            return DateInterval(start: current, end: boundary(calendar.date(byAdding: .month, value: 1, to: month)!))
        }
        return DateInterval(start: boundary(calendar.date(byAdding: .month, value: -1, to: month)!), end: current)
    }

    func validated() throws -> APIAccount {
        var account = self
        account.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !account.name.isEmpty, account.name.count <= 60,
              !account.name.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains) else {
            throw UsageError.requestFailed("请输入 1 至 60 字的账户名称")
        }
        if preset != .custom { account.endpoint = preset.endpoint; account.header = .bearer }
        _ = try Self.endpointURL(account.endpoint)
        if let monthlyBudget {
            guard monthlyBudget.isFinite, monthlyBudget >= 0.01, monthlyBudget <= 1_000_000_000 else {
                throw UsageError.requestFailed("额度上限请输入 0.01 至 1,000,000,000，或留空清除")
            }
        }
        if let cycleResetDay, !(1...31).contains(cycleResetDay) {
            throw UsageError.requestFailed("更新日请选择每月 1 至 31 日")
        }
        if preset == .custom {
            guard multiplier.isFinite, multiplier > 0, multiplier <= 1e12,
                  !unit.trimmingCharacters(in: .whitespaces).isEmpty, unit.count <= 20 else {
                throw UsageError.requestFailed("请填写有效的单位和大于 0 的换算倍率")
            }
            let paths = [remainingPath, usedPath, limitPath].filter { !$0.isEmpty }
            guard !paths.isEmpty, paths.allSatisfy(Self.validPath) else {
                throw UsageError.requestFailed("至少填写一个数值字段，路径使用 data.balance 或 data.0.balance 格式")
            }
        }
        return account
    }

    static func endpointURL(_ raw: String) throws -> URL {
        guard let url = URL(string: raw), url.scheme == "https", let host = url.host, !host.isEmpty,
              url.user == nil, url.password == nil, url.fragment == nil, raw.count <= 4096,
              !raw.contains(where: { $0.isWhitespace }) else {
            throw UsageError.requestFailed("请输入不含密钥的完整 HTTPS 用量接口地址")
        }
        let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let secretNames: Set<String> = ["key", "api_key", "apikey", "token", "access_token", "authorization", "secret"]
        guard !query.contains(where: { secretNames.contains($0.name.lowercased()) }) else {
            throw UsageError.requestFailed("接口地址不能包含密钥，请填写到 API Key 输入框")
        }
        return url
    }

    private static func validPath(_ path: String) -> Bool {
        path.count <= 200 && path.split(separator: ".", omittingEmptySubsequences: false).allSatisfy {
            !$0.isEmpty && $0.unicodeScalars.allSatisfy { CharacterSet.alphanumerics.contains($0) || $0 == "_" || $0 == "-" }
        }
    }
}

enum APIAccountArchive {
    static func load(defaults: UserDefaults) throws -> [APIAccount] {
        if let data = defaults.data(forKey: APIAccount.storageKey) {
            let accounts = try JSONDecoder().decode([APIAccount].self, from: data)
            guard Set(accounts.map(\.id)).count == accounts.count else { throw UsageError.invalidResponse("API 账户配置读取失败") }
            return try accounts.map { try $0.validated() }
        }
        guard defaults.bool(forKey: "openai.api.configured.v1") else { return [] }
        var account = APIAccount(preset: .openai)
        account.id = APIAccount.legacyOpenAIID
        let budget = defaults.double(forKey: "openai.api.monthlyBudget.v1")
        account.monthlyBudget = budget >= 0.01 && budget <= 1_000_000_000 ? budget : nil
        account.showsInMenuBar = defaults.object(forKey: ProviderKind.openai.menuBarPreferenceKey) == nil || defaults.bool(forKey: ProviderKind.openai.menuBarPreferenceKey)
        defaults.set(try JSONEncoder().encode([account]), forKey: APIAccount.storageKey)
        return [account]
    }
}
