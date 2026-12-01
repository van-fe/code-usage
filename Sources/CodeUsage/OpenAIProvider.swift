import Foundation

actor OpenAIProvider {
    private let http: ProviderHTTPClient
    private let readKey: @Sendable () throws -> String

    init(http: ProviderHTTPClient = ProviderHTTPClient(), readKey: @escaping @Sendable () throws -> String = { try OpenAIKeychain.read() }) {
        self.http = http
        self.readKey = readKey
    }

    func fetch(budget: Double?, period: DateInterval? = nil, now: Date = Date()) async throws -> ProviderSnapshot {
        let key = try readKey()
        let interval = period ?? Self.monthInterval(now: now)
        let costs: [Cost] = try await fetchPages(path: "/v1/organization/costs", key: key, interval: interval, now: now)
        // The costs report covers organization spending. Completions tokens are
        // a separate measure and do not represent every billable API product.
        var notes: [String] = []
        var metrics = try Self.costMetrics(costs, budget: budget)
        if costs.isEmpty { notes.append(L10n.text("消费报表暂无数据")) }
        do {
            let usage: [Completion] = try await fetchPages(path: "/v1/organization/usage/completions", key: key, interval: interval, now: now)
            metrics += try Self.tokenMetrics(usage)
        } catch {
            notes.append(L10n.text("Token 用量暂不可用"))
        }
        return ProviderSnapshot(provider: .openai, planName: "API", metrics: metrics, fetchedAt: now,
                                note: notes.isEmpty ? nil : notes.joined(separator: " · "))
    }

    static func monthInterval(now: Date) -> DateInterval {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar.dateInterval(of: .month, for: now)!
    }

    static func costQueryEnd(now: Date) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        // Costs are daily buckets. A partial-day end_time omits today's bucket,
        // so include the whole current UTC day, just as the Spend dashboard does.
        return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))!
    }

    private func fetchPages<Result: Decodable>(path: String, key: String, interval: DateInterval, now: Date) async throws -> [Result] {
        var results: [Result] = []
        var cursor: String?
        var seen = Set<String>()
        let end = path == "/v1/organization/costs" ? Self.costQueryEnd(now: now) : now.addingTimeInterval(1)
        for _ in 0..<100 {
            var components = URLComponents(string: "https://api.openai.com" + path)!
            components.queryItems = [
                URLQueryItem(name: "start_time", value: String(Int(interval.start.timeIntervalSince1970))),
                URLQueryItem(name: "end_time", value: String(Int(end.timeIntervalSince1970))),
                URLQueryItem(name: "bucket_width", value: "1d"),
                URLQueryItem(name: "limit", value: "31")
            ]
            if let cursor { components.queryItems!.append(URLQueryItem(name: "page", value: cursor)) }
            var request = URLRequest(url: components.url!)
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
            let data = try await http.read(request, provider: .openai)
            let page = try Self.decodePage(data, as: Result.self)
            results += page.data.flatMap(\.results)
            guard page.has_more else { return results }
            guard let next = page.next_page, !next.isEmpty, seen.insert(next).inserted else { throw Self.invalidReport }
            cursor = next
        }
        throw Self.invalidReport
    }

    struct Page<Result: Decodable>: Decodable {
        let data: [Bucket<Result>]
        let has_more: Bool
        let next_page: String?
    }
    struct Bucket<Result: Decodable>: Decodable { let results: [Result] }
    struct Cost: Decodable {
        let amount: Amount
        struct Amount: Decodable { let value: Double; let currency: String }
    }
    struct Completion: Decodable {
        let input_tokens: Int64
        let output_tokens: Int64
    }

    static func decodePage<Result: Decodable>(_ data: Data, as type: Result.Type) throws -> Page<Result> {
        do { return try JSONDecoder().decode(Page<Result>.self, from: data) }
        catch { throw invalidReport }
    }

    static func costMetrics(_ costs: [Cost], budget: Double?) throws -> [UsageMetric] {
        guard !costs.isEmpty else {
            return [UsageMetric(id: "monthly_cost", title: "本月组织消费", usedPercent: 0, deadlineAt: nil,
                                value: nil, showsProgress: false)]
        }
        var total = 0.0
        for cost in costs {
            guard cost.amount.currency.lowercased() == "usd", cost.amount.value.isFinite else { throw invalidReport }
            total += cost.amount.value
        }
        guard total.isFinite else { throw invalidReport }
        let limit = budget.flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
        return [UsageMetric(id: "monthly_cost", title: "本月组织消费",
                            usedPercent: limit.map { total / $0 * 100 } ?? 0, deadlineAt: nil,
                            value: .quantity(used: total, limit: limit, remaining: nil, unit: "USD"), showsProgress: limit != nil)]
    }

    static func tokenMetrics(_ usage: [Completion]) throws -> [UsageMetric] {
        var input: Int64 = 0
        var output: Int64 = 0
        for item in usage {
            let nextInput = input.addingReportingOverflow(item.input_tokens)
            let nextOutput = output.addingReportingOverflow(item.output_tokens)
            guard item.input_tokens >= 0, item.output_tokens >= 0, !nextInput.overflow, !nextOutput.overflow else { throw invalidReport }
            input = nextInput.partialValue
            output = nextOutput.partialValue
        }
        return [("input_tokens", "本月模型输入", input), ("output_tokens", "本月模型输出", output)].map { id, title, count in
            UsageMetric(id: id, title: title, usedPercent: 0, deadlineAt: nil,
                        value: .quantity(used: Double(count), limit: nil, remaining: nil, unit: "tokens"), showsProgress: false)
        }
    }

    private static var invalidReport: UsageError { .invalidResponse("OpenAI 用量数据格式无效或分页不完整") }
}
