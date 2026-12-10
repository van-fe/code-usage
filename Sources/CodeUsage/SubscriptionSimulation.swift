import Foundation

enum SubscriptionSimulation {
    static let launchFlag = "--subscription-simulation"
    static let environmentKey = "CODEUSAGE_SUBSCRIPTION_SIMULATION"

    static func launchCategory(
        arguments: [String] = ProcessInfo.processInfo.arguments,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> SubscriptionCategory? {
        let environmentValue = environment[environmentKey]?.lowercased()
        let isEnabled = arguments.contains(launchFlag) ||
            environmentValue == "1" ||
            environmentValue == "true"
        guard isEnabled else { return nil }

        if let rawValue = arguments.first(where: { $0.hasPrefix("--subscription=") })?
            .split(separator: "=", maxSplits: 1)
            .last {
            return category(from: String(rawValue)) ?? .freeTrial
        }
        if let environmentValue,
           environmentValue != "1",
           environmentValue != "true" {
            return category(from: environmentValue) ?? .freeTrial
        }
        return .freeTrial
    }

    static func states(
        for category: SubscriptionCategory,
        now: Date = Date()
    ) -> [ProviderKind: ProviderDisplayState] {
        let normalized = category == .unknown ? SubscriptionCategory.freeTrial : category
        var snapshots: [ProviderSnapshot]
        switch normalized {
        case .freeTrial:
            snapshots = freeTrialSnapshots(now: now)
        case .individual:
            snapshots = individualSnapshots(now: now)
        case .team:
            snapshots = teamSnapshots(now: now)
        case .enterprise:
            snapshots = enterpriseSnapshots(now: now)
        case .unknown:
            snapshots = []
        }
        snapshots += [
            ProviderSnapshot(provider: .antigravity, planName: nil, metrics: [
                UsageMetric(id: "gemini-5h", title: "Gemini · 5 小时额度", usedPercent: 5,
                            deadlineAt: now.addingTimeInterval(3600), windowDuration: 18000, group: .included, quotaPoolID: "Gemini Models"),
                UsageMetric(id: "gemini-weekly", title: "Gemini · 7 天额度", usedPercent: 2,
                            deadlineAt: now.addingTimeInterval(86400), windowDuration: 604800, group: .included, quotaPoolID: "Gemini Models"),
                UsageMetric(id: "3p-5h", title: "Claude / GPT · 5 小时额度", usedPercent: 0,
                            deadlineAt: nil, windowDuration: 18000, group: .included, quotaPoolID: "Claude and GPT models"),
                UsageMetric(id: "3p-weekly", title: "Claude / GPT · 7 天额度", usedPercent: 0,
                            deadlineAt: nil, windowDuration: 604800, group: .included, quotaPoolID: "Claude and GPT models")
            ], fetchedAt: now, note: "示例数据", subscriptionCategory: category),
            ProviderSnapshot(provider: .openai, planName: "API Demo", metrics: [
                UsageMetric(id: "monthly_cost", title: "本月组织消费", usedPercent: 0, deadlineAt: nil,
                            value: .quantity(used: 12.5, limit: nil, remaining: nil, unit: "USD"), showsProgress: false)
            ], fetchedAt: now, note: "示例数据", subscriptionCategory: category),
            devinSnapshot(for: normalized, now: now),
            ProviderSnapshot(provider: .deepseek, planName: "Harness Demo", metrics: [
                UsageMetric(id: "balance_CNY", title: "可用余额", usedPercent: 0, deadlineAt: nil,
                            value: .quantity(used: nil, limit: nil, remaining: 110, unit: "CNY"), showsProgress: false)
            ], fetchedAt: now, note: "示例数据", subscriptionCategory: category)
        ]
        return Dictionary(uniqueKeysWithValues: snapshots.map {
            ($0.provider, ProviderDisplayState(snapshot: $0))
        })
    }

    private static func devinSnapshot(for category: SubscriptionCategory, now: Date) -> ProviderSnapshot {
        let info: [String: Any]
        var plan: [String: Any]
        switch category {
        case .freeTrial, .unknown:
            info = ["planName": "Free"]
            plan = [:]
        case .individual:
            info = ["planName": "Pro", "billingStrategy": 2]
            plan = ["dailyQuotaRemainingPercent": 76, "weeklyQuotaRemainingPercent": 62,
                    "dailyQuotaResetAtUnix": now.addingTimeInterval(3600).timeIntervalSince1970,
                    "weeklyQuotaResetAtUnix": now.addingTimeInterval(86400).timeIntervalSince1970,
                    "overageBalanceMicros": 12500000]
        case .team:
            info = ["planName": "Teams", "billingStrategy": 2, "isTeams": true,
                    "hideDailyQuota": true, "hideWeeklyQuota": true]
            plan = ["dollarsConsumed": 24.5, "dollarsLimit": 100, "overageBalanceMicros": 55500000]
        case .enterprise:
            info = ["planName": "Enterprise", "billingStrategy": 3, "isEnterprise": true]
            plan = ["acuConsumed": 125.5, "acuLimit": 500, "dollarsConsumed": 31.25, "dollarsLimit": 200]
        }
        plan["planInfo"] = info
        do {
            let data = try JSONSerialization.data(withJSONObject: ["userStatus": ["planStatus": plan]])
            let mapped = try DevinProvider.map(data: data, now: now)
            return ProviderSnapshot(provider: .devin, planName: mapped.planName, metrics: mapped.metrics,
                fetchedAt: now, note: mapped.note, subscriptionCategory: category)
        } catch {
            preconditionFailure("Invalid Devin subscription simulation")
        }
    }

    private static func category(from value: String) -> SubscriptionCategory? {
        switch value.lowercased().replacingOccurrences(of: "_", with: "-") {
        case "free", "trial", "free-trial": return .freeTrial
        case "individual", "personal": return .individual
        case "team", "business": return .team
        case "enterprise", "organization", "organisation": return .enterprise
        default: return nil
        }
    }

    private static func freeTrialSnapshots(now: Date) -> [ProviderSnapshot] {
        [
            snapshot(
                .codex,
                plan: "Free",
                category: .freeTrial,
                now: now,
                metrics: [
                    percentage(
                        id: "session",
                        title: "5 小时额度",
                        used: 24,
                        reset: now.addingTimeInterval(3 * 60 * 60),
                        duration: 5 * 60 * 60,
                        group: .included
                    ),
                    percentage(
                        id: "weekly",
                        title: "7 天额度",
                        used: 12,
                        reset: now.addingTimeInterval(6 * 24 * 60 * 60),
                        duration: 7 * 24 * 60 * 60,
                        group: .included
                    )
                ],
                note: nil
            ),
            snapshot(
                .cursor,
                plan: "Hobby",
                category: .freeTrial,
                now: now,
                metrics: cursorIncludedMetrics(
                    total: 32,
                    auto: 18,
                    api: 14,
                    reset: now.addingTimeInterval(12 * 24 * 60 * 60),
                    duration: 14 * 24 * 60 * 60
                ),
                note: nil
            ),
            snapshot(
                .claude,
                plan: "Free",
                category: .freeTrial,
                now: now,
                metrics: [],
                note: "当前免费账号不包含可读取的 Claude Code 套餐额度"
            ),
            snapshot(
                .kiro,
                plan: "Free",
                category: .freeTrial,
                now: now,
                metrics: [
                    credits(
                        id: "credits",
                        title: "月度 Credits",
                        used: 18,
                        limit: 50,
                        reset: now.addingTimeInterval(12 * 24 * 60 * 60),
                        duration: 30 * 24 * 60 * 60,
                        group: .included
                    )
                ]
            ),
            snapshot(
                .qoder,
                plan: "Free Trial",
                category: .freeTrial,
                now: now,
                metrics: [
                    credits(
                        id: "included",
                        title: "试用 Credits",
                        used: 2,
                        limit: 300,
                        reset: now.addingTimeInterval(13 * 24 * 60 * 60),
                        duration: 14 * 24 * 60 * 60,
                        group: .included,
                        deadlineKind: .expiration
                    )
                ]
            )
        ]
    }

    private static func individualSnapshots(now: Date) -> [ProviderSnapshot] {
        let monthlyReset = now.addingTimeInterval(24 * 24 * 60 * 60)
        return [
            snapshot(
                .codex,
                plan: "Pro",
                category: .individual,
                now: now,
                metrics: [
                    percentage(
                        id: "session",
                        title: "5 小时额度",
                        used: 16,
                        reset: now.addingTimeInterval(3 * 60 * 60),
                        duration: 5 * 60 * 60,
                        group: .included
                    ),
                    percentage(
                        id: "weekly",
                        title: "7 天额度",
                        used: 29,
                        reset: now.addingTimeInterval(6 * 24 * 60 * 60),
                        duration: 7 * 24 * 60 * 60,
                        group: .included
                    )
                ]
            ),
            snapshot(
                .cursor,
                plan: "Pro",
                category: .individual,
                now: now,
                metrics: cursorIncludedMetrics(
                    total: 32,
                    auto: 19,
                    api: 73,
                    reset: monthlyReset,
                    duration: 30 * 24 * 60 * 60
                ) + [
                    UsageMetric(
                        id: "on_demand_personal",
                        title: "本期消费",
                        usedPercent: 27.15,
                        deadlineAt: monthlyReset,
                        windowDuration: 30 * 24 * 60 * 60,
                        group: .onDemand,
                        value: .usd(usedCents: 13_575, limitCents: 50_000)
                    )
                ]
            ),
            snapshot(
                .claude,
                plan: "Max 5x",
                category: .individual,
                now: now,
                metrics: [
                    percentage(
                        id: "session",
                        title: "5 小时会话",
                        used: 32,
                        reset: now.addingTimeInterval(2 * 60 * 60),
                        duration: 5 * 60 * 60,
                        group: .included
                    ),
                    percentage(
                        id: "weekly",
                        title: "周额度",
                        used: 26,
                        reset: now.addingTimeInterval(5 * 24 * 60 * 60),
                        duration: 7 * 24 * 60 * 60,
                        group: .included
                    )
                ],
                note: nil
            ),
            snapshot(
                .kiro,
                plan: "Pro",
                category: .individual,
                now: now,
                metrics: [
                    credits(
                        id: "credits",
                        title: "月度 Credits",
                        used: 420,
                        limit: 1_000,
                        reset: monthlyReset,
                        duration: 30 * 24 * 60 * 60,
                        group: .included
                    ),
                    credits(
                        id: "add_on",
                        title: "加购 Credits",
                        used: 25,
                        limit: 125,
                        reset: nil,
                        duration: nil,
                        group: .personalAddOn
                    )
                ]
            ),
            snapshot(
                .qoder,
                plan: "Personal Professional",
                category: .individual,
                now: now,
                metrics: [
                    credits(
                        id: "included",
                        title: "套餐 Credits",
                        used: 620,
                        limit: 2_000,
                        reset: monthlyReset,
                        duration: 30 * 24 * 60 * 60,
                        group: .included,
                        deadlineKind: .expiration
                    ),
                    credits(
                        id: "add_on",
                        title: "加购 Credits",
                        used: 150,
                        limit: 1_500,
                        reset: nil,
                        duration: nil,
                        group: .personalAddOn
                    )
                ]
            )
        ]
    }

    private static func teamSnapshots(now: Date) -> [ProviderSnapshot] {
        let monthlyReset = now.addingTimeInterval(24 * 24 * 60 * 60)
        return [
            snapshot(
                .codex,
                plan: "Business",
                category: .team,
                now: now,
                metrics: [
                    percentage(
                        id: "session",
                        title: "5 小时额度",
                        used: 18,
                        reset: now.addingTimeInterval(3 * 60 * 60),
                        duration: 5 * 60 * 60,
                        group: .included
                    ),
                    percentage(
                        id: "weekly",
                        title: "7 天额度",
                        used: 31,
                        reset: now.addingTimeInterval(5 * 24 * 60 * 60),
                        duration: 7 * 24 * 60 * 60,
                        group: .included
                    ),
                    credits(
                        id: "individual_limit",
                        title: "个人使用上限",
                        used: 1_200,
                        limit: 5_000,
                        reset: monthlyReset,
                        duration: 30 * 24 * 60 * 60,
                        group: .credits
                    ),
                    remainingCredits(
                        id: "workspace_credits",
                        title: "工作区余额",
                        remaining: 4_280,
                        group: .credits
                    )
                ],
                note: nil
            ),
            snapshot(
                .cursor,
                plan: "Team Standard",
                category: .team,
                now: now,
                metrics: cursorIncludedMetrics(
                    total: 34,
                    auto: 21,
                    api: 61,
                    reset: monthlyReset,
                    duration: 30 * 24 * 60 * 60
                ) + [
                    UsageMetric(
                        id: "on_demand_personal",
                        title: "我的消费",
                        usedPercent: 27.15,
                        deadlineAt: monthlyReset,
                        windowDuration: 30 * 24 * 60 * 60,
                        group: .onDemand,
                        value: .usd(usedCents: 13_575, limitCents: 50_000)
                    ),
                    UsageMetric(
                        id: "on_demand_team",
                        title: "团队总消费",
                        usedPercent: 5.13,
                        deadlineAt: monthlyReset,
                        windowDuration: 30 * 24 * 60 * 60,
                        group: .onDemand,
                        value: .usd(usedCents: 1_626_392, limitCents: 31_700_000)
                    )
                ]
            ),
            snapshot(
                .claude,
                plan: "Team Premium",
                category: .team,
                now: now,
                metrics: [
                    percentage(
                        id: "session",
                        title: "5 小时会话",
                        used: 28,
                        reset: now.addingTimeInterval(2 * 60 * 60),
                        duration: 5 * 60 * 60,
                        group: .included
                    ),
                    percentage(
                        id: "weekly",
                        title: "周额度",
                        used: 24,
                        reset: now.addingTimeInterval(5 * 24 * 60 * 60),
                        duration: 7 * 24 * 60 * 60,
                        group: .included
                    )
                ],
                note: nil
            ),
            snapshot(
                .kiro,
                plan: "Pro（组织成员）",
                category: .team,
                now: now,
                metrics: [
                    credits(
                        id: "credits",
                        title: "我的月度 Credits",
                        used: 360,
                        limit: 1_000,
                        reset: monthlyReset,
                        duration: 30 * 24 * 60 * 60,
                        group: .included
                    )
                ],
                note: nil
            ),
            snapshot(
                .qoder,
                plan: "Teams",
                category: .team,
                now: now,
                metrics: [
                    credits(
                        id: "included",
                        title: "我的套餐 Credits",
                        used: 860,
                        limit: 3_000,
                        reset: monthlyReset,
                        duration: 30 * 24 * 60 * 60,
                        group: .included,
                        deadlineKind: .expiration
                    ),
                    credits(
                        id: "add_on",
                        title: "加购 Credits",
                        used: 120,
                        limit: 1_500,
                        reset: nil,
                        duration: nil,
                        group: .personalAddOn
                    ),
                    credits(
                        id: "shared",
                        title: "组织共享 Credits",
                        used: 220,
                        limit: 1_000,
                        reset: nil,
                        duration: nil,
                        group: .organizationShared
                    )
                ],
                note: nil
            )
        ]
    }

    private static func enterpriseSnapshots(now: Date) -> [ProviderSnapshot] {
        let monthlyReset = now.addingTimeInterval(24 * 24 * 60 * 60)
        return [
            snapshot(
                .codex,
                plan: "Enterprise",
                category: .enterprise,
                now: now,
                metrics: [
                    UsageMetric(
                        id: "monthly_usage",
                        title: "本月我的用量",
                        usedPercent: 0,
                        deadlineAt: nil,
                        group: .onDemand,
                        value: .quantity(
                            used: 1_260,
                            limit: nil,
                            remaining: nil,
                            unit: "credits"
                        ),
                        showsProgress: false
                    )
                ],
                note: nil
            ),
            snapshot(
                .cursor,
                plan: "Enterprise",
                category: .enterprise,
                now: now,
                metrics: cursorIncludedMetrics(
                    total: 26,
                    auto: 17,
                    api: 48,
                    reset: monthlyReset,
                    duration: 30 * 24 * 60 * 60
                ) + [
                    UsageMetric(
                        id: "on_demand_personal",
                        title: "我的消费",
                        usedPercent: 19.1,
                        deadlineAt: monthlyReset,
                        windowDuration: 30 * 24 * 60 * 60,
                        group: .onDemand,
                        value: .usd(usedCents: 19_100, limitCents: 100_000)
                    ),
                    UsageMetric(
                        id: "on_demand_team",
                        title: "组织总消费",
                        usedPercent: 42.4,
                        deadlineAt: monthlyReset,
                        windowDuration: 30 * 24 * 60 * 60,
                        group: .onDemand,
                        value: .usd(usedCents: 4_240_000, limitCents: 10_000_000)
                    )
                ],
                note: nil
            ),
            snapshot(
                .claude,
                plan: "Enterprise",
                category: .enterprise,
                now: now,
                metrics: [
                    UsageMetric(
                        id: "monthly_usage",
                        title: "本月我的用量",
                        usedPercent: 0,
                        deadlineAt: nil,
                        group: .onDemand,
                        value: .usd(usedCents: 3_820, limitCents: nil),
                        showsProgress: false
                    )
                ],
                note: nil
            ),
            snapshot(
                .kiro,
                plan: "组织管理 · Pro+",
                category: .enterprise,
                now: now,
                metrics: [
                    credits(
                        id: "credits",
                        title: "我的月度 Credits",
                        used: 740,
                        limit: 2_000,
                        reset: monthlyReset,
                        duration: 30 * 24 * 60 * 60,
                        group: .included
                    )
                ],
                note: nil
            ),
            snapshot(
                .qoder,
                plan: "Enterprise",
                category: .enterprise,
                now: now,
                metrics: [
                    credits(
                        id: "shared",
                        title: "组织共享 Credits",
                        used: 720,
                        limit: 5_000,
                        reset: nil,
                        duration: nil,
                        group: .organizationShared
                    )
                ],
                note: nil
            )
        ]
    }

    private static func cursorIncludedMetrics(
        total: Double,
        auto: Double,
        api: Double,
        reset: Date,
        duration: TimeInterval
    ) -> [UsageMetric] {
        [
            percentage(
                id: "total",
                title: "总用量",
                used: total,
                reset: reset,
                duration: duration,
                group: .included
            ),
            percentage(
                id: "auto",
                title: "Auto",
                used: auto,
                reset: reset,
                duration: duration,
                group: .included
            ),
            percentage(
                id: "api",
                title: "指定模型（API）",
                used: api,
                reset: reset,
                duration: duration,
                group: .included
            )
        ]
    }

    private static func snapshot(
        _ provider: ProviderKind,
        plan: String,
        category: SubscriptionCategory,
        now: Date,
        metrics: [UsageMetric],
        note: String? = nil
    ) -> ProviderSnapshot {
        ProviderSnapshot(
            provider: provider,
            planName: plan,
            metrics: metrics,
            fetchedAt: now,
            note: note,
            subscriptionCategory: category
        )
    }

    private static func percentage(
        id: String,
        title: String,
        used: Double,
        reset: Date?,
        duration: TimeInterval?,
        group: UsageMetric.Group
    ) -> UsageMetric {
        UsageMetric(
            id: id,
            title: title,
            usedPercent: used,
            deadlineAt: reset,
            windowDuration: duration,
            group: group
        )
    }

    private static func credits(
        id: String,
        title: String,
        used: Double,
        limit: Double,
        reset: Date?,
        duration: TimeInterval?,
        group: UsageMetric.Group,
        deadlineKind: UsageMetric.DeadlineKind = .reset
    ) -> UsageMetric {
        UsageMetric(
            id: id,
            title: title,
            usedPercent: limit > 0 ? used / limit * 100 : 0,
            deadlineAt: reset,
            deadlineKind: deadlineKind,
            windowDuration: duration,
            group: group,
            value: .quantity(
                used: used,
                limit: limit,
                remaining: nil,
                unit: "credits"
            )
        )
    }

    private static func remainingCredits(
        id: String,
        title: String,
        remaining: Double,
        group: UsageMetric.Group
    ) -> UsageMetric {
        UsageMetric(
            id: id,
            title: title,
            usedPercent: 0,
            deadlineAt: nil,
            group: group,
            value: .quantity(
                used: nil,
                limit: nil,
                remaining: remaining,
                unit: "credits"
            ),
            showsProgress: false
        )
    }
}
