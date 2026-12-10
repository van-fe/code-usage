import CoreFoundation
import Foundation

actor APIAccountProvider {
    private let session: URLSession
    init(session: URLSession? = nil) {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 25
        configuration.timeoutIntervalForResource = 40
        self.session = session ?? URLSession(configuration: configuration, delegate: APIAccountNoRedirects(), delegateQueue: nil)
    }

    func fetch(_ account: APIAccount, key: String, now: Date = Date()) async throws -> ProviderSnapshot {
        let account = try account.validated()
        let key = try APIAccountKeychain.validated(key)
        if account.preset == .openai {
            let snapshot = try await OpenAIProvider(readKey: { key }).fetch(budget: nil, period: account.cycleInterval(at: now), now: now)
            return try APICycleAllowance.apply(to: snapshot, account: account, now: now)
        }
        let request = try Self.request(account, key: key)
        let data: Data
        let response: URLResponse
        do { (data, response) = try await session.data(for: request) }
        catch { throw UsageError.requestFailed("用量查询失败，请检查接口地址和网络后重试") }
        guard let response = response as? HTTPURLResponse else { throw Self.invalidResponse }
        switch response.statusCode {
        case 200: break
        case 401, 403: throw UsageError.notSignedIn("密钥无效或权限不足，请编辑 API 账户")
        case 300..<400: throw UsageError.requestFailed("用量接口发生重定向，请填写最终 HTTPS 地址后重新保存密钥")
        case 429: throw UsageError.requestFailed("用量请求过于频繁，请稍后重试")
        default: throw UsageError.requestFailed("API HTTP \(response.statusCode)")
        }
        guard data.count <= 2 * 1024 * 1024 else { throw Self.invalidResponse }
        let snapshot: ProviderSnapshot
        switch account.preset {
        case .deepseek: snapshot = try DeepSeekProvider.mapAPI(data: data, now: now)
        case .openrouter: snapshot = try Self.mapOpenRouter(data: data)
        case .custom: snapshot = try Self.mapCustom(data: data, account: account)
        case .openai: throw Self.invalidResponse
        }
        return try APICycleAllowance.apply(to: snapshot, account: account, now: now)
    }

    static func request(_ account: APIAccount, key: String) throws -> URLRequest {
        let account = try account.validated()
        let key = try APIAccountKeychain.validated(key)
        guard !(account.endpoint.removingPercentEncoding ?? account.endpoint).contains(key) else {
            throw UsageError.requestFailed("接口地址不能包含密钥，请填写到 API Key 输入框")
        }
        var request = URLRequest(url: try APIAccount.endpointURL(account.endpoint), cachePolicy: .reloadIgnoringLocalCacheData)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        switch account.header {
        case .bearer: request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        case .xAPIKey: request.setValue(key, forHTTPHeaderField: "x-api-key")
        }
        return request
    }

    static func mapCustom(data: Data, account: APIAccount) throws -> ProviderSnapshot {
        let account = try account.validated()
        let root = try object(data)
        func amount(_ path: String) throws -> Double? {
            guard !path.isEmpty else { return nil }
            guard let raw = value(at: path, in: root), let number = number(raw),
                  (number * account.multiplier).isFinite else {
                throw UsageError.invalidResponse("未找到有效数值，请检查用量字段路径和换算倍率")
            }
            return number * account.multiplier
        }
        let remaining = try amount(account.remainingPath)
        let used = try amount(account.usedPath)
        let limit = try amount(account.limitPath)
        let derivedUsed = used ?? (remaining.flatMap { r in limit.map { max(0, $0 - r) } })
        let progress = derivedUsed != nil && (limit ?? 0) > 0
        let effectiveUsed = remaining.flatMap { r in limit.map { max(0, $0 - r) } } ?? derivedUsed
        let percent = progress ? effectiveUsed! / limit! * 100 : 0
        guard percent.isFinite else { throw invalidResponse }
        let metric = UsageMetric(id: "usage", title: progress ? "用量" : (remaining != nil ? "可用余额" : "用量"),
                                 usedPercent: percent, deadlineAt: nil,
                                 value: .quantity(used: derivedUsed, limit: limit, remaining: remaining, unit: account.unit), showsProgress: progress)
        return ProviderSnapshot(provider: .openai, planName: "API", metrics: [metric], fetchedAt: Date(), note: nil,
                                isUsageBlocked: limit == 0)
    }

    static func mapOpenRouter(data: Data) throws -> ProviderSnapshot {
        let root = try object(data)
        guard let usage = value(at: "data.usage", in: root).flatMap(number), usage >= 0 else { throw invalidResponse }
        var metrics: [UsageMetric] = []
        let limit = value(at: "data.limit", in: root).flatMap(number)
        if let limit, limit > 0,
           let remaining = value(at: "data.limit_remaining", in: root).flatMap(number) {
            let used = max(0, limit - remaining)
            guard (used / limit * 100).isFinite else { throw invalidResponse }
            metrics.append(UsageMetric(id: "key_limit", title: "Key 限额", usedPercent: used / limit * 100, deadlineAt: nil,
                                       value: .quantity(used: used, limit: limit, remaining: remaining, unit: "USD")))
        }
        metrics.append(UsageMetric(id: "key_usage", title: "Key 累计消费", usedPercent: 0, deadlineAt: nil,
                                   value: .quantity(used: usage, limit: nil, remaining: nil, unit: "USD"), showsProgress: false))
        if let monthly = value(at: "data.usage_monthly", in: root).flatMap(number), monthly >= 0 {
            metrics.append(UsageMetric(id: "key_monthly", title: "Key 本月消费", usedPercent: 0, deadlineAt: nil,
                                       value: .quantity(used: monthly, limit: nil, remaining: nil, unit: "USD"), showsProgress: false))
        }
        return ProviderSnapshot(provider: .openai, planName: "API", metrics: metrics, fetchedAt: Date(), note: nil,
                                isUsageBlocked: limit == 0)
    }

    static func value(at path: String, in root: Any) -> Any? {
        var current: Any = root
        for part in path.split(separator: ".", omittingEmptySubsequences: false) {
            if let dictionary = current as? [String: Any], let next = dictionary[String(part)] { current = next }
            else if let array = current as? [Any], let index = Int(part), array.indices.contains(index) { current = array[index] }
            else { return nil }
        }
        return current is NSNull ? nil : current
    }

    private static func number(_ raw: Any) -> Double? {
        if let value = raw as? NSNumber {
            guard CFGetTypeID(value) != CFBooleanGetTypeID(), value.doubleValue.isFinite else { return nil }
            return value.doubleValue
        }
        if let raw = raw as? String, let value = Double(raw), value.isFinite { return value }
        return nil
    }

    private static func object(_ data: Data) throws -> Any {
        guard let root = try? JSONSerialization.jsonObject(with: data), let dictionary = root as? [String: Any],
              dictionary["error"] == nil || dictionary["error"] is NSNull,
              !isFalse(dictionary["success"]), !isFalse(dictionary["status"]) else { throw invalidResponse }
        return root
    }

    private static func isFalse(_ raw: Any?) -> Bool {
        guard let value = raw as? NSNumber, CFGetTypeID(value) == CFBooleanGetTypeID() else { return false }
        return !value.boolValue
    }

    private static var invalidResponse: UsageError { .invalidResponse("用量接口返回无效数据，请检查接口与账户配置") }
}

private final class APIAccountNoRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
