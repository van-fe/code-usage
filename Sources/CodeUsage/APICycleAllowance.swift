import Foundation

enum APICycleAllowance {
    static func apply(to snapshot: ProviderSnapshot, account: APIAccount, now: Date) throws -> ProviderSnapshot {
        let normalized = snapshot.metrics.map { item -> UsageMetric in
            guard account.preset == .openai else { return item }
            let title: String
            switch item.id {
            case "monthly_cost": title = "周期消费"
            case "input_tokens": title = "周期模型输入"
            case "output_tokens": title = "周期模型输出"
            default: return item
            }
            return UsageMetric(id: item.id, title: title, usedPercent: item.usedPercent, deadlineAt: item.deadlineAt,
                               value: item.value, showsProgress: item.showsProgress)
        }
        guard let limit = account.monthlyBudget else {
            return ProviderSnapshot(provider: snapshot.provider, planName: snapshot.planName, metrics: normalized,
                                    fetchedAt: snapshot.fetchedAt, note: snapshot.note, subscriptionCategory: snapshot.subscriptionCategory,
                                    isUsageBlocked: snapshot.isUsageBlocked, menuBarMetrics: snapshot.menuBarMetrics)
        }
        let interval = account.cycleInterval(at: now)
        let unit = account.preset == .openai || account.preset == .openrouter ? "USD" : account.unit
        let source: UsageMetric?
        switch account.preset {
        case .openai: source = snapshot.metrics.first { $0.id == "monthly_cost" }
        case .deepseek: source = snapshot.metrics.first { $0.id == "balance_\(unit)" }
        case .openrouter:
            source = snapshot.metrics.first { $0.id == "key_limit" }
                ?? (account.updateDay == 1 ? snapshot.metrics.first { $0.id == "key_monthly" } : nil)
        case .custom: source = snapshot.metrics.first { $0.id == "usage" }
        }
        if account.preset == .deepseek, source == nil {
            throw UsageError.invalidResponse("接口未返回所选币种的余额")
        }
        var used: Double?
        var remaining: Double?
        if case .quantity(let sourceUsed, _, let sourceRemaining, let sourceUnit) = source?.value,
           sourceUnit == unit {
            if account.preset == .deepseek || (account.preset == .custom && account.usedPath.isEmpty) {
                remaining = sourceRemaining
                used = sourceRemaining.map { max(0, limit - $0) }
            } else {
                used = sourceUsed
                remaining = sourceUsed.map { max(0, limit - $0) }
            }
        }
        let percent = used.map { $0 / limit * 100 } ?? 0
        guard percent.isFinite else { throw UsageError.invalidResponse("周期用量数值无效") }
        let metric = UsageMetric(id: "cycle_allowance", title: "周期额度", usedPercent: percent,
                                 deadlineAt: interval.end, windowDuration: interval.duration,
                                 value: used.map { .quantity(used: $0, limit: limit, remaining: remaining, unit: unit) },
                                 showsProgress: used != nil)
        let details = normalized.filter { $0.id != source?.id }
        return ProviderSnapshot(provider: snapshot.provider, planName: snapshot.planName, metrics: [metric] + details,
                                fetchedAt: snapshot.fetchedAt, note: snapshot.note, subscriptionCategory: snapshot.subscriptionCategory,
                                isUsageBlocked: snapshot.isUsageBlocked, menuBarMetrics: snapshot.menuBarMetrics ?? snapshot.metrics)
    }
}
