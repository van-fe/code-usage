import Foundation

enum SubscriptionCategory: String, CaseIterable, Identifiable, Equatable, Sendable {
    case freeTrial
    case individual
    case team
    case enterprise
    case unknown

    var id: String { rawValue }

    var title: String {
        switch self {
        case .freeTrial: return L10n.text("免费试用")
        case .individual: return L10n.text("个人用户")
        case .team: return L10n.text("团队用户")
        case .enterprise: return L10n.text("企业用户")
        case .unknown: return L10n.text("未知订阅")
        }
    }

    var hasSharedOrganizationContext: Bool {
        self == .team || self == .enterprise
    }

    static func inferred(from planName: String?) -> SubscriptionCategory {
        let normalized = planName?
            .lowercased()
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "-", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !normalized.isEmpty else { return .unknown }
        if normalized.contains("enterprise") || normalized == "edu" {
            return .enterprise
        }
        if normalized.contains("team") ||
            normalized.contains("business") ||
            normalized.contains("organization") ||
            normalized.contains("organisation") {
            return .team
        }
        if normalized.contains("trial") ||
            normalized == "free" ||
            normalized.contains("hobby") {
            return .freeTrial
        }
        return .individual
    }
}

enum ProviderKind: String, CaseIterable, Identifiable, Hashable, Sendable {
    case codex
    case cursor
    case claude
    case kiro
    case antigravity
    case qoder
    case devin
    case deepseek
    case openai

    var id: String { rawValue }

    var title: String {
        switch self {
        case .codex: return "Codex"
        case .cursor: return "Grok Build"
        case .claude: return "Claude Code"
        case .antigravity: return "Antigravity"
        case .kiro: return "Kiro"
        case .qoder: return "Qoder"
        case .devin: return "Devin"
        case .deepseek: return "DeepSeek"
        case .openai: return "OpenAI API"
        }
    }

    var shortTitle: String {
        switch self {
        case .codex: return "C"
        case .cursor: return "↗"
        case .claude: return "CC"
        case .antigravity: return "A"
        case .kiro: return "K"
        case .qoder: return "Q"
        case .devin: return "D"
        case .deepseek: return "DS"
        case .openai: return "AI"
        }
    }

    var supportsValueOnlyMetrics: Bool { self == .devin || self == .deepseek || self == .openai }

    var menuBarPreferenceKey: String {
        "menuBar.\(rawValue)"
    }
}

enum ProviderArchive {
    static func decode(_ rawValues: [String]) -> Set<ProviderKind> {
        Set(rawValues.compactMap(ProviderKind.init(rawValue:)))
    }

    static func encode(_ providers: Set<ProviderKind>) -> [String] {
        ProviderKind.allCases
            .filter(providers.contains)
            .map(\.rawValue)
    }
}

enum ProviderInstallation {
    static func installedProviders() -> [ProviderKind] {
        ProviderKind.allCases.filter(isInstalled)
    }

    static func isInstalled(_ provider: ProviderKind) -> Bool {
        switch provider {
        case .antigravity:
            return cliExecutable(for: .antigravity) != nil
        case .openai:
            return false // API accounts are user-configured and tracked separately.
        case .devin:
            return FileManager.default.fileExists(atPath: "/Applications/Devin.app") ||
                FileManager.default.fileExists(atPath: expandedHome("~/Applications/Devin.app")) ||
                FileManager.default.fileExists(atPath: DevinProvider.databasePath)
        case .deepseek:
            return FileManager.default.fileExists(atPath: "/Applications/DeepSeek Harness.app") ||
                FileManager.default.fileExists(atPath: expandedHome("~/Applications/DeepSeek Harness.app")) ||
                FileManager.default.fileExists(atPath: DeepSeekProvider.credentialsPath)
        case .codex:
            return hasExecutable([
                "/Applications/ChatGPT.app/Contents/Resources/codex",
                "/Applications/Codex.app/Contents/MacOS/Codex",
                "~/.local/bin/codex",
                "/opt/homebrew/bin/codex",
                "/usr/local/bin/codex"
            ], named: "codex")
        case .cursor:
            return FileManager.default.fileExists(atPath: "/Applications/Grok Build.app") ||
                FileManager.default.fileExists(atPath: expandedHome("~/Applications/Grok Build.app")) ||
                FileManager.default.fileExists(atPath: "/Applications/Cursor.app") ||
                FileManager.default.fileExists(atPath: expandedHome(
                    "~/Library/Application Support/Cursor/User/globalStorage/state.vscdb"
                ))
        case .claude:
            return hasExecutable([
                "~/.local/bin/claude",
                "~/.claude/local/claude",
                "/opt/homebrew/bin/claude",
                "/usr/local/bin/claude"
            ], named: "claude")
        case .kiro:
            return FileManager.default.fileExists(atPath: "/Applications/Kiro.app") ||
                FileManager.default.fileExists(atPath: expandedHome("~/Applications/Kiro.app")) ||
                FileManager.default.fileExists(atPath: "/Applications/Kiro CLI.app") ||
                FileManager.default.fileExists(atPath: expandedHome("~/Applications/Kiro CLI.app")) ||
                FileManager.default.fileExists(atPath: expandedHome(
                    "~/Library/Application Support/kiro-cli/data.sqlite3"
                )) ||
                hasExecutable([
                    "/Applications/Kiro CLI.app/Contents/MacOS/kiro-cli",
                    "~/.local/bin/kiro-cli",
                    "/opt/homebrew/bin/kiro-cli",
                    "/usr/local/bin/kiro-cli"
                ], named: "kiro-cli") || hasExecutable([
                    "~/.local/bin/kiro",
                    "/opt/homebrew/bin/kiro",
                    "/usr/local/bin/kiro"
                ], named: "kiro")
        case .qoder:
            let fileManager = FileManager.default
            return isQoderInstalled(
                environment: ProcessInfo.processInfo.environment,
                fileExists: { fileManager.fileExists(atPath: $0) },
                isExecutable: { ProcessUtils.isExecutableRegularFile(atPath: $0) }
            )
        }
    }

    static func loginCommand(for provider: ProviderKind) -> String? {
        switch provider {
        case .antigravity:
            guard let path = cliExecutable(for: .antigravity) else { return nil }
            return shellQuoted(path)
        case .codex:
            return loginCommand(
                named: "codex",
                candidates: [
                    "~/.local/bin/codex",
                    "/opt/homebrew/bin/codex",
                    "/usr/local/bin/codex",
                    "/usr/bin/codex"
                ],
                arguments: "login"
            )
        case .devin, .deepseek, .openai:
            return nil
        case .cursor:
            return nil
        case .claude:
            return loginCommand(
                named: "claude",
                candidates: [
                    "~/.local/bin/claude",
                    "~/.claude/local/claude",
                    "/opt/homebrew/bin/claude",
                    "/usr/local/bin/claude"
                ],
                arguments: "auth login"
            )
        case .kiro:
            return loginCommand(
                named: "kiro-cli",
                candidates: [
                    "/Applications/Kiro CLI.app/Contents/MacOS/kiro-cli",
                    "~/.local/bin/kiro-cli",
                    "/opt/homebrew/bin/kiro-cli",
                    "/usr/local/bin/kiro-cli"
                ],
                arguments: "login"
            ) ?? loginCommand(
                named: "kiro",
                candidates: [
                    "~/.local/bin/kiro",
                    "/opt/homebrew/bin/kiro",
                    "/usr/local/bin/kiro"
                ],
                arguments: "login"
            )
        case .qoder:
            let environment = ProcessInfo.processInfo.environment
            var qoderCLICandidates: [String] = []
            if let override = environment["QODERCLI_PATH"], !override.isEmpty {
                qoderCLICandidates.append(override)
            }
            if let cliHome = environment["QODER_CLI_HOME"], !cliHome.isEmpty {
                qoderCLICandidates.append("\(cliHome)/.qoder/local/qodercli")
            }
            qoderCLICandidates += [
                "~/.qoder/local/qodercli",
                "~/.qoder/bin/qodercli",
                "~/.local/bin/qodercli",
                "/opt/homebrew/bin/qodercli",
                "/usr/local/bin/qodercli",
                "/usr/bin/qodercli"
            ]
            if let command = loginCommand(
                named: "qodercli",
                candidates: qoderCLICandidates,
                arguments: "login"
            ) {
                return command
            }
            return loginCommand(
                named: "qoder",
                candidates: [
                    "~/.qoder/local/qoder",
                    "~/.qoder/bin/qoder",
                    "~/.local/bin/qoder",
                    "/opt/homebrew/bin/qoder",
                    "/usr/local/bin/qoder",
                    "/usr/bin/qoder"
                ],
                arguments: "login"
            )
        }
    }

    static func cliExecutable(for provider: ProviderKind) -> String? {
        switch provider {
        case .antigravity:
            return executable(named: "agy", candidates: [
                "~/.local/bin/agy", "~/.antigravity/bin/agy", "~/.gemini/antigravity-cli/bin/agy",
                "/opt/homebrew/bin/agy", "/usr/local/bin/agy",
                "/Applications/Gemini.app/Contents/Helpers/agy", "~/Applications/Gemini.app/Contents/Helpers/agy",
                "/Applications/Antigravity.app/Contents/Helpers/agy", "~/Applications/Antigravity.app/Contents/Helpers/agy"
            ])
        case .codex:
            return executable(
                named: "codex",
                candidates: [
                    "~/.local/bin/codex",
                    "/Applications/ChatGPT.app/Contents/Resources/codex",
                    "/Applications/Codex.app/Contents/MacOS/Codex",
                    "/opt/homebrew/bin/codex",
                    "/usr/local/bin/codex",
                    "/usr/bin/codex"
                ]
            )
        case .devin, .deepseek, .openai:
            return nil
        case .cursor:
            // Cursor's `cursor`/`code` launchers open the IDE; they are not an
            // interactive agent CLI, so the IDE action handles this provider.
            return nil
        case .claude:
            return executable(
                named: "claude",
                candidates: [
                    "~/.local/bin/claude",
                    "~/.claude/local/claude",
                    "/opt/homebrew/bin/claude",
                    "/usr/local/bin/claude",
                    "/usr/bin/claude"
                ]
            )
        case .kiro:
            return executable(
                named: "kiro-cli",
                candidates: [
                    "/Applications/Kiro CLI.app/Contents/MacOS/kiro-cli",
                    "~/.local/bin/kiro-cli",
                    "/opt/homebrew/bin/kiro-cli",
                    "/usr/local/bin/kiro-cli"
                ]
            )
        case .qoder:
            let environment = ProcessInfo.processInfo.environment
            var qoderCLICandidates: [String] = []
            if let override = environment["QODERCLI_PATH"], !override.isEmpty {
                qoderCLICandidates.append(override)
            }
            if let cliHome = environment["QODER_CLI_HOME"], !cliHome.isEmpty {
                qoderCLICandidates.append("\(cliHome)/.qoder/local/qodercli")
            }
            qoderCLICandidates += [
                "~/.qoder/local/qodercli",
                "~/.qoder/bin/qodercli",
                "~/.local/bin/qodercli",
                "/opt/homebrew/bin/qodercli",
                "/usr/local/bin/qodercli",
                "/usr/bin/qodercli"
            ]
            if let executable = executable(
                named: "qodercli",
                candidates: qoderCLICandidates
            ) {
                return executable
            }
            return executable(
                named: "qoder",
                candidates: [
                    "~/.qoder/local/qoder",
                    "~/.qoder/bin/qoder",
                    "~/.local/bin/qoder",
                    "/opt/homebrew/bin/qoder",
                    "/usr/local/bin/qoder",
                    "/usr/bin/qoder"
                ]
            )
        }
    }

    static func isQoderInstalled(
        environment: [String: String],
        fileExists: (String) -> Bool,
        isExecutable: (String) -> Bool
    ) -> Bool {
        let installations = [
            "/Applications/Qoder IDE.app",
            "/Applications/Qoder.app",
            expandedHome("~/Applications/Qoder IDE.app"),
            expandedHome("~/Applications/Qoder.app"),
            expandedHome("~/Library/Application Support/Qoder/SharedClientCache/.info.json")
        ]
        if installations.contains(where: fileExists) { return true }

        var executables: [String] = []
        if let override = environment["QODERCLI_PATH"], !override.isEmpty {
            executables.append(expandedHome(override))
        }
        if let cliHome = environment["QODER_CLI_HOME"], !cliHome.isEmpty {
            let expandedCLIHome = expandedHome(cliHome)
            executables += [
                "\(expandedCLIHome)/.qoder/local/qodercli",
                "\(expandedCLIHome)/.qoder/local/qoder"
            ]
        }
        executables += [
            expandedHome("~/.qoder/local/qodercli"),
            expandedHome("~/.qoder/local/qoder"),
            expandedHome("~/.qoder/bin/qodercli"),
            expandedHome("~/.qoder/bin/qoder"),
            expandedHome("~/.local/bin/qodercli"),
            expandedHome("~/.local/bin/qoder"),
            "/opt/homebrew/bin/qodercli",
            "/opt/homebrew/bin/qoder",
            "/usr/local/bin/qodercli",
            "/usr/local/bin/qoder",
            "/usr/bin/qodercli",
            "/usr/bin/qoder"
        ]
        if let searchPath = environment["PATH"] {
            for directory in searchPath.split(separator: ":") {
                executables.append("\(directory)/qodercli")
                executables.append("\(directory)/qoder")
            }
        }
        return executables.contains(where: isExecutable)
    }

    private static func hasExecutable(_ candidates: [String], named name: String) -> Bool {
        executable(named: name, candidates: candidates) != nil
    }

    private static func executable(named name: String, candidates: [String]) -> String? {
        var paths = candidates.map(expandedHome)
        if let searchPath = ProcessInfo.processInfo.environment["PATH"] {
            paths += searchPath.split(separator: ":").map {
                URL(fileURLWithPath: String($0)).appendingPathComponent(name).path
            }
        }
        return paths.first(where: { ProcessUtils.isExecutableRegularFile(atPath: $0) })
    }

    private static func loginCommand(
        named name: String,
        candidates: [String],
        arguments: String
    ) -> String? {
        if let searchPath = ProcessInfo.processInfo.environment["PATH"],
           searchPath.split(separator: ":").contains(where: { directory in
               let path = URL(fileURLWithPath: String(directory))
                   .appendingPathComponent(name).path
               return ProcessUtils.isExecutableRegularFile(atPath: path)
           }) {
            return "\(name) \(arguments)"
        }
        guard let executable = candidates.lazy
            .map(expandedHome)
            .first(where: { ProcessUtils.isExecutableRegularFile(atPath: $0) })
        else { return nil }
        return "\(shellQuoted(executable)) \(arguments)"
    }

    private static func shellQuoted(_ value: String) -> String {
        guard !value.allSatisfy({ $0.isLetter || $0.isNumber || "/._-".contains($0) })
        else { return value }
        return "'\(value.replacingOccurrences(of: "'", with: "'\\''"))'"
    }

    private static func expandedHome(_ path: String) -> String {
        guard path.hasPrefix("~/") else { return path }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(String(path.dropFirst(2))).path
    }
}

enum UsageMetricValue: Equatable, Sendable {
    case usd(usedCents: Int64, limitCents: Int64?)
    case quantity(used: Double?, limit: Double?, remaining: Double?, unit: String)
}

struct UsageMetric: Identifiable, Equatable, Sendable {
    enum DeadlineKind: Equatable, Sendable {
        case reset
        case expiration
    }

    enum Group: String, Equatable, Sendable {
        case included
        case onDemand
        case credits
        case personalAddOn
        case organizationShared

        var title: String {
            switch self {
            case .included: return L10n.text("套餐内用量")
            case .onDemand: return L10n.text("按量付费")
            case .credits: return L10n.text("额外 Credits")
            case .personalAddOn: return L10n.text("个人加购额度")
            case .organizationShared: return L10n.text("组织共享额度")
            }
        }
    }

    let id: String
    let title: String
    let usedPercent: Double
    let deadlineAt: Date?
    let deadlineKind: DeadlineKind
    let windowDuration: TimeInterval?
    let group: Group?
    let value: UsageMetricValue?
    let showsProgress: Bool
    let allowsLimitEditing: Bool
    let quotaPoolID: String?
    let isAvailable: Bool

    init(
        id: String,
        title: String,
        usedPercent: Double,
        deadlineAt: Date?,
        deadlineKind: DeadlineKind = .reset,
        windowDuration: TimeInterval? = nil,
        group: Group? = nil,
        value: UsageMetricValue? = nil,
        showsProgress: Bool = true,
        allowsLimitEditing: Bool = false,
        quotaPoolID: String? = nil,
        isAvailable: Bool = true
    ) {
        self.id = id
        self.title = title
        self.usedPercent = usedPercent
        self.deadlineAt = deadlineAt
        self.deadlineKind = deadlineKind
        self.windowDuration = windowDuration
        self.group = group
        self.value = value
        self.showsProgress = showsProgress
        self.allowsLimitEditing = allowsLimitEditing
        self.quotaPoolID = quotaPoolID
        self.isAvailable = isAvailable
    }

    var clampedPercent: Double { min(max(usedPercent, 0), 100) }
    var remainingPercent: Double { min(max(100 - usedPercent, 0), 100) }

    var remainingAmount: Double? {
        switch value {
        case .quantity(let used, let limit, let remaining, _):
            return remaining ?? limit.flatMap { cap in used.map { max(0, cap - $0) } }
        case .usd(let used, let limit):
            return limit.map { max(0, Double($0) - Double(used)) / 100 }
        case nil: return nil
        }
    }

    var usedQuantity: Double? {
        guard case .quantity(let used, let limit, let remaining, _) = value else { return nil }
        if let used { return used }
        guard let limit, let remaining else { return nil }
        return max(0, limit - remaining)
    }

    var menuBarRemainingText: String {
        if showsProgress {
            return MenuBarValue.percentText(remainingPercent)
        }
        guard case .quantity(_, _, _?, _) = value else { return "–" }
        return UsageMetricDisplayFormatter.compactValueText(self) ?? "–"
    }

    func deadlineDescription(at date: Date = Date()) -> String? {
        guard let deadlineAt else { return nil }
        let interval = deadlineAt.timeIntervalSince(date)
        let prefix = deadlineKind == .expiration
            ? "deadline.expiration"
            : "deadline.reset"
        if interval <= 0 { return L10n.text("\(prefix).imminent") }
        if interval < 3_600 {
            return L10n.format("\(prefix).minutes", Int(ceil(interval / 60)))
        }
        let hours = Int(interval / 3_600)
        if hours < 24 {
            return L10n.format("\(prefix).hours", max(hours, 1))
        }
        let days = hours / 24
        let remainingHours = hours % 24
        if remainingHours > 0 {
            return L10n.format("\(prefix).days_hours", days, remainingHours)
        }
        return L10n.format("\(prefix).days", days)
    }

    func deadlineHelp(at date: Date = Date(), timeZone: TimeZone = .current) -> String? {
        guard let deadlineAt else { return nil }
        let minutes = Int(ceil(max(0, deadlineAt.timeIntervalSince(date)) / 60))
        let remaining = L10n.format(
            "deadline.remaining", minutes / 1_440, minutes % 1_440 / 60, minutes % 60
        )
        let formatter = DateFormatter()
        formatter.locale = L10n.locale
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        let timestamp = L10n.format(
            deadlineKind == .expiration ? "deadline.expiration.at" : "deadline.reset.at",
            formatter.string(from: deadlineAt)
        )
        return remaining + "\n" + timestamp
    }

    func suggestedUsedPercent(at date: Date = Date(), excluding weekends: WorkSchedule? = nil,
                              calendar: Calendar = Calendar(identifier: .gregorian)) -> Double? {
        // The team spend cap is a safety limit, not a monthly usage target.
        guard id != "on_demand_team" else { return nil }
        guard let deadlineAt, let windowDuration, windowDuration > 0 else { return nil }
        let remaining = deadlineAt.timeIntervalSince(date)
        if remaining > windowDuration { return 0 }
        if remaining <= 0 { return 100 }

        if let weekends, windowDuration > 24 * 60 * 60, windowDuration <= 366 * 86400 {
            return weekends.suggestedPercent(from: deadlineAt.addingTimeInterval(-windowDuration),
                                              to: deadlineAt, at: date, calendar: calendar)
        }

        let pacingUnit: TimeInterval = windowDuration >= 24 * 60 * 60
            ? 24 * 60 * 60
            : 60 * 60
        let totalUnits = max(1, Int(round(windowDuration / pacingUnit)))
        let elapsed = windowDuration - remaining
        let currentUnit = min(totalUnits, Int(floor(elapsed / pacingUnit)) + 1)
        return Double(currentUnit) / Double(totalUnits) * 100
    }
}

struct ProviderSnapshot: Equatable, Sendable {
    let provider: ProviderKind
    let planName: String?
    let metrics: [UsageMetric]
    let fetchedAt: Date
    let note: String?
    let subscriptionCategory: SubscriptionCategory
    let isUsageBlocked: Bool
    let menuBarMetrics: [UsageMetric]?

    init(
        provider: ProviderKind,
        planName: String?,
        metrics: [UsageMetric],
        fetchedAt: Date,
        note: String?,
        subscriptionCategory: SubscriptionCategory = .unknown,
        isUsageBlocked: Bool = false,
        menuBarMetrics: [UsageMetric]? = nil
    ) {
        self.provider = provider
        self.planName = planName
        self.metrics = metrics
        self.fetchedAt = fetchedAt
        self.note = note
        self.subscriptionCategory = subscriptionCategory
        self.isUsageBlocked = isUsageBlocked
        self.menuBarMetrics = menuBarMetrics
    }

    var primaryMetric: UsageMetric? {
        if provider == .cursor,
           let personalOnDemand = metrics.first(where: {
               $0.id == "on_demand_personal" && $0.showsProgress
           }) {
            return personalOnDemand
        }
        return metrics.first(where: \.showsProgress) ?? (provider.supportsValueOnlyMetrics ? metrics.first : nil)
    }

    var menuBarMetric: UsageMetric? {
        if isUsageBlocked {
            return UsageMetric(id: "unavailable", title: "可用余额", usedPercent: 100, deadlineAt: nil)
        }
        let reported = reportedMenuBarMetric
        if let allowance = metrics.first(where: { $0.id == "cycle_allowance" && $0.showsProgress }),
           case .quantity(let used, let limit?, let remaining?, let unit) = allowance.value, limit > 0 {
            var available = max(0, remaining)
            if let reported, let amount = reported.remainingAmount {
                switch reported.value {
                case .quantity(_, _, _, let reportedUnit) where reportedUnit.lowercased() == unit.lowercased():
                    available = min(available, max(0, amount))
                case .usd where unit == "USD": available = min(available, max(0, amount))
                default: break
                }
            }
            return UsageMetric(id: allowance.id, title: allowance.title,
                usedPercent: 100 - min(available / limit * 100, 100), deadlineAt: allowance.deadlineAt,
                windowDuration: allowance.windowDuration,
                value: .quantity(used: used, limit: limit, remaining: available, unit: unit))
        }
        return reported
    }

    private var reportedMenuBarMetric: UsageMetric? {
        let available = (menuBarMetrics ?? metrics).filter(\.isAvailable)
        let quotas = available.filter(\.showsProgress)
        switch provider {
        case .codex:
            let limiting = quotas.min { $0.remainingPercent < $1.remainingPercent }
            guard let limiting, limiting.remainingPercent == 0, limiting.id != "individual_limit" else {
                return limiting
            }
            let personal = available.first { $0.id == "individual_limit" }
            let workspace = available.first { $0.id == "workspace_credits" }
            if let personal, personal.showsProgress && personal.remainingPercent == 0 { return limiting }
            // The personal cap and workspace balance constrain the same credits.
            let balances = [personal?.remainingAmount, workspace?.remainingAmount].compactMap { $0 }
            guard let remaining = balances.min(), remaining.isFinite, remaining > 0 else { return limiting }
            return UsageMetric(id: "available_credits", title: "可用余额", usedPercent: 0, deadlineAt: nil,
                               value: .quantity(used: personal?.usedQuantity, limit: nil, remaining: remaining, unit: "credits"),
                               showsProgress: false)
        case .claude:
            return quotas.min { $0.remainingPercent < $1.remainingPercent }
        case .antigravity:
            let pools = Dictionary(grouping: quotas) { $0.quotaPoolID ?? $0.id }
            // Windows in one model pool all apply; separate model pools are alternatives.
            let limiting = pools.values.compactMap { pool in
                pool.min { $0.remainingPercent < $1.remainingPercent }
            }
            return quotas.first { metric in
                limiting.contains(where: { $0.id == metric.id }) &&
                    metric.remainingPercent == limiting.map(\.remainingPercent).max()
            }
        case .cursor:
            // A local display budget is not a provider-enforced allowance.
            let caps = quotas.filter {
                $0.id == "on_demand_team" || ($0.id == "on_demand_personal" && !$0.allowsLimitEditing)
            }
            let included = quotas.first(where: { $0.id == "total" && $0.value != nil })
                ?? quotas.filter { $0.id == "auto" || $0.id == "api" }
                .max { $0.remainingPercent < $1.remainingPercent }
            if let included, included.remainingPercent > 0 { return included }
            let cap = caps.min {
                ($0.remainingAmount ?? $0.remainingPercent) < ($1.remainingAmount ?? $1.remainingPercent)
            }
            return cap ?? included
        case .kiro, .qoder:
            return creditPoolMetric(available)
        case .devin:
            let included = quotas.filter { $0.id != "add_on_credits" }
                .min { $0.remainingPercent < $1.remainingPercent }
            if included == nil || included?.remainingPercent == 0,
               let addOn = available.first(where: { ["add_on_credits", "overage_balance"].contains($0.id) && ($0.remainingAmount ?? 0) > 0 }) {
                return balanceMetric([addOn]) ?? addOn
            }
            return included ?? available.first(where: { $0.remainingAmount != nil })
        case .deepseek:
            if let total = available.first(where: { $0.id.hasPrefix("balance_") }) { return total }
            guard let first = available.first, case .quantity(_, _, _, let currency) = first.value else { return nil }
            let wallets = available.filter {
                guard case .quantity(_, _, _, let unit) = $0.value else { return false }
                return unit == currency
            }
            return balanceMetric(wallets, clampPools: false)
        case .openai:
            // Cost and token reports do not expose spendable account balance.
            return available.first(where: { $0.id == "key_limit" || $0.id == "usage" })
                .flatMap { $0.showsProgress || $0.remainingAmount != nil ? $0 : nil }
        }
    }

    var menuBarDisplayText: String? {
        menuBarMetric?.menuBarRemainingText
    }

    private func creditPoolMetric(_ available: [UsageMetric]) -> UsageMetric? {
        let pools = available.filter { ["credits", "included", "add_on", "shared", "bonus"].contains($0.id) }
        let included = pools.first { $0.id == "credits" || $0.id == "included" }
        if let included, included.showsProgress && included.remainingPercent == 0 {
            let extras = pools.filter { $0.id != included.id && $0.remainingAmount != nil }
            if let balance = balanceMetric(extras), (balance.remainingAmount ?? 0) > 0 { return balance }
        }
        if pools.count == 1 { return pools.first }
        return balanceMetric(pools) ?? pools.filter { $0.showsProgress }
            .max { $0.remainingPercent < $1.remainingPercent }
            ?? available.first(where: { $0.showsProgress })
    }

    private func balanceMetric(_ pools: [UsageMetric], clampPools: Bool = true) -> UsageMetric? {
        guard let first = pools.first, case .quantity(_, _, _, let unit) = first.value else { return nil }
        var remaining = 0.0
        var used: Double? = 0
        for pool in pools {
            guard case .quantity(_, _, _, let poolUnit) = pool.value,
                  poolUnit.lowercased() == unit.lowercased(), let amount = pool.remainingAmount else { return nil }
            // A partial sum would understate usage when a pool only reports its balance.
            used = used.flatMap { total in pool.usedQuantity.map { total + $0 } }
            remaining += clampPools ? max(0, amount) : amount
        }
        guard remaining.isFinite else { return nil }
        return UsageMetric(id: "available_balance", title: "可用余额", usedPercent: 0, deadlineAt: nil,
                           value: .quantity(used: used, limit: nil, remaining: max(0, remaining), unit: unit), showsProgress: false)
    }

    var widgetPrimaryMetric: UsageMetric? {
        if provider == .cursor,
           let planUsage = metrics.first(where: {
               $0.id == "total" && $0.showsProgress
           }) {
            return planUsage
        }
        return primaryMetric
    }
}

struct ProviderDisplayState: Equatable, Sendable {
    var snapshot: ProviderSnapshot?
    var errorMessage: String?
    var isStale = false
    var requiresSignIn = false
    var needsAPIKeychainAuthorization = false

    var menuBarSnapshot: ProviderSnapshot? {
        guard !isStale, !requiresSignIn, errorMessage == nil else { return nil }
        return snapshot
    }
}

enum UsageError: LocalizedError, Sendable {
    case notInstalled(String)
    case notSignedIn(String)
    case timedOut(String)
    case invalidResponse(String)
    case requestFailed(String)

    var errorDescription: String? {
        switch self {
        case .notInstalled(let message), .notSignedIn(let message),
             .timedOut(let message), .invalidResponse(let message),
             .requestFailed(let message):
            return message
        }
    }

    var requiresSignIn: Bool {
        if case .notSignedIn = self { return true }
        return false
    }
}

enum DateParsing {
    static func date(from value: Any?) -> Date? {
        if let number = value as? NSNumber {
            let raw = number.doubleValue
            return Date(timeIntervalSince1970: raw > 10_000_000_000 ? raw / 1000 : raw)
        }
        guard let string = value as? String else { return nil }
        if let number = Double(string) {
            return Date(timeIntervalSince1970: number > 10_000_000_000 ? number / 1000 : number)
        }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: string) { return date }
        let standard = ISO8601DateFormatter()
        standard.formatOptions = [.withInternetDateTime]
        return standard.date(from: string)
    }
}

extension Dictionary where Key == String, Value == Any {
    func dictionary(_ key: String) -> [String: Any]? { self[key] as? [String: Any] }

    func double(_ key: String) -> Double? {
        if let number = self[key] as? NSNumber { return number.doubleValue }
        if let string = self[key] as? String { return Double(string) }
        return nil
    }
}
