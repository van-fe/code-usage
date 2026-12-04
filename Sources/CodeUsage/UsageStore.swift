import Combine
import CodeUsageDisplay
import Foundation
import WidgetKit

@MainActor
final class UsageStore: ObservableObject {
    @Published private(set) var states: [ProviderKind: ProviderDisplayState] = [
        .codex: ProviderDisplayState(),
        .cursor: ProviderDisplayState(),
        .claude: ProviderDisplayState(),
        .kiro: ProviderDisplayState(),
        .antigravity: ProviderDisplayState(),
        .qoder: ProviderDisplayState(),
        .devin: ProviderDisplayState(),
        .deepseek: ProviderDisplayState(),
        .openai: ProviderDisplayState()
    ]
    @Published private(set) var installedProviders = ProviderInstallation.installedProviders()
    @Published private(set) var archivedProviders: Set<ProviderKind>
    @Published private(set) var menuBarProviders: Set<ProviderKind>
    @Published private(set) var cursorIndividualLimitCents: Int64?
    @Published private(set) var apiAccounts: [APIAccount] = []
    @Published private(set) var apiAccountStates: [UUID: ProviderDisplayState] = [:]
    @Published private(set) var apiAccountConfigurationError: String?
    @Published private(set) var isRefreshing = false
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var simulationCategory: SubscriptionCategory?
    @Published private(set) var isCloudSyncEnabled: Bool
    @Published private(set) var cloudSyncStatus: CloudSyncStatus
    @Published private(set) var menuBarPresentationMode: UsagePresentationMode
    @Published private(set) var widgetSyncError: String?

    private let defaults: UserDefaults
    private let codex = CodexProvider()
    private let cursor = CursorProvider()
    private let claude = ClaudeCodeProvider()
    private let kiro = KiroProvider()
    private let antigravity = AntigravityProvider()
    private let qoder = QoderProvider()
    private let devin = DevinProvider()
    private let deepseek = DeepSeekProvider()
    private let apiAccountProvider = APIAccountProvider()
    private var apiKeys = APIAccountCredentialCache()
    private let cloudSync = CloudUsageSyncService()
    private var refreshLoop: Task<Void, Never>?
    private var cloudSyncTask: Task<Void, Never>?
    private var refreshAfterCurrent = false
    private let cursorIndividualLimitKey = "cursor.onDemand.personalLimitCents.v1"
    private let archivedProvidersKey = "providers.archived.v1"
    private let cloudSyncEnabledKey = "icloud.sync.enabled.v1"
    private let menuBarPresentationModeKey = "presentation.menuBar.mode.v1"

    init(
        defaults: UserDefaults = .standard,
        simulationCategory: SubscriptionCategory? = SubscriptionSimulation.launchCategory()
    ) {
        self.defaults = defaults
        self.simulationCategory = simulationCategory
        let cloudSyncEnabled = simulationCategory == nil
            && defaults.bool(forKey: "icloud.sync.enabled.v1")
        self.isCloudSyncEnabled = cloudSyncEnabled
        self.cloudSyncStatus = cloudSyncEnabled ? .idle : .disabled
        self.menuBarPresentationMode = UsagePresentationMode(
            storedValue: defaults.string(forKey: "presentation.menuBar.mode.v1")
        )
        self.widgetSyncError = nil
        self.archivedProviders = ProviderArchive.decode(
            defaults.stringArray(forKey: "providers.archived.v1") ?? []
        )
        if let simulationCategory {
            self.cursorIndividualLimitCents = nil
            self.menuBarProviders = Set(ProviderKind.allCases)
            self.installedProviders = ProviderKind.allCases
            self.archivedProviders = []
            self.states = SubscriptionSimulation.states(for: simulationCategory)
            self.lastUpdated = Date()
            publishSharedSnapshot()
            return
        }
        if let stored = defaults.object(
            forKey: "cursor.onDemand.personalLimitCents.v1"
        ) as? NSNumber, stored.int64Value > 0 {
            self.cursorIndividualLimitCents = stored.int64Value
        } else if let legacy = defaults.object(
            forKey: "cursor.onDemandIndividualLimitDollars"
        ) as? NSNumber, legacy.doubleValue.isFinite, legacy.doubleValue > 0 {
            let cents = Int64((legacy.doubleValue * 100).rounded())
            self.cursorIndividualLimitCents = cents
            defaults.set(cents, forKey: "cursor.onDemand.personalLimitCents.v1")
            defaults.removeObject(forKey: "cursor.onDemandIndividualLimitDollars")
        } else {
            self.cursorIndividualLimitCents = nil
        }
        self.menuBarProviders = Set(ProviderKind.allCases.filter { provider in
            defaults.object(forKey: provider.menuBarPreferenceKey) == nil
                || defaults.bool(forKey: provider.menuBarPreferenceKey)
        })
        do { self.apiAccounts = try APIAccountArchive.load(defaults: defaults) }
        catch { self.apiAccountConfigurationError = "API 账户配置读取失败" }
        publishSharedSnapshot()
    }

    func start() {
        guard simulationCategory == nil else { return }
        guard refreshLoop == nil else { return }
        refreshLoop = Task { [weak self] in
            guard let self else { return }
            self.apiKeys.loadAtStartup(self.apiAccounts.map(\.id))
            await self.refresh()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 5 * 60 * 1_000_000_000)
                guard !Task.isCancelled else { break }
                await self.refresh()
            }
        }
    }

    func refresh() async {
        if let simulationCategory {
            states = SubscriptionSimulation.states(for: simulationCategory)
            installedProviders = ProviderKind.allCases
            lastUpdated = Date()
            publishSharedSnapshot()
            return
        }
        guard !isRefreshing else { return }
        isRefreshing = true
        publishSharedSnapshot()
        installedProviders = ProviderInstallation.installedProviders().filter { $0 != .openai }
        let providersToRefresh = displayedProviders
        let cursorLimit = cursorIndividualLimitCents

        var tasks: [Task<CapturedResult, Never>] = []
        if providersToRefresh.contains(.codex) {
            tasks.append(Task {
                await self.capture(provider: .codex) { try await self.codex.fetch() }
            })
        }
        if providersToRefresh.contains(.cursor) {
            tasks.append(Task {
                await self.capture(provider: .cursor) {
                    try await self.cursor.fetch(individualLimitCents: cursorLimit)
                }
            })
        }
        if providersToRefresh.contains(.claude) {
            tasks.append(Task {
                await self.capture(provider: .claude) { try await self.claude.fetch() }
            })
        }
        if providersToRefresh.contains(.antigravity) {
            tasks.append(Task { await self.capture(provider: .antigravity) { try await self.antigravity.fetch() } })
        }
        if providersToRefresh.contains(.kiro) {
            tasks.append(Task {
                await self.capture(provider: .kiro) { try await self.kiro.fetch() }
            })
        }
        if providersToRefresh.contains(.qoder) {
            tasks.append(Task {
                await self.capture(provider: .qoder) { try await self.qoder.fetch() }
            })
        }

        if providersToRefresh.contains(.devin) {
            tasks.append(Task { await self.capture(provider: .devin) { try await self.devin.fetch() } })
        }
        if providersToRefresh.contains(.deepseek) {
            tasks.append(Task { await self.capture(provider: .deepseek) { try await self.deepseek.fetch() } })
        }

        let accountTasks = apiAccounts.map { account in
            Task { @MainActor in
                let result: ProviderDisplayState
                do {
                    let key = try self.apiKeys.read(for: account.id)
                    let snapshot = try await self.apiAccountProvider.fetch(account, key: key)
                    result = ProviderDisplayState(snapshot: snapshot)
                } catch {
                    let usageError = error as? UsageError
                    var state = self.apiAccountStates[account.id] ?? ProviderDisplayState()
                    if usageError?.requiresSignIn == true { state.snapshot = nil }
                    state.errorMessage = (error as? LocalizedError)?.errorDescription ?? "用量查询失败，请检查接口地址和网络后重试"
                    state.isStale = state.snapshot != nil
                    state.requiresSignIn = usageError?.requiresSignIn ?? false
                    result = state
                }
                return (account, result)
            }
        }

        var successfulSnapshots: [ProviderSnapshot] = []
        for task in tasks {
            let result = await task.value
            switch result {
            case .success(let snapshot):
                states[snapshot.provider] = ProviderDisplayState(snapshot: snapshot)
                successfulSnapshots.append(snapshot)
            case .failure(let failure):
                var state = states[failure.provider] ?? ProviderDisplayState()
                state.errorMessage = failure.message
                if failure.requiresSignIn && (failure.provider == .devin || failure.provider == .deepseek || failure.provider == .openai) {
                    state.snapshot = nil
                }
                state.isStale = state.snapshot != nil
                state.requiresSignIn = failure.requiresSignIn
                states[failure.provider] = state
            }
        }
        var accountSnapshots: [CloudUsageSnapshot] = []
        for task in accountTasks {
            let (account, result) = await task.value
            guard apiAccounts.contains(where: { $0.id == account.id && $0.revision == account.revision }) else { continue }
            apiAccountStates[account.id] = result
            if let snapshot = result.snapshot, !result.isStale {
                accountSnapshots.append(CloudUsageSnapshot(snapshot: snapshot, providerID: account.displayID, name: account.name))
            }
        }
        lastUpdated = Date()
        isRefreshing = false
        publishSharedSnapshot()
        scheduleCloudSync(successfulSnapshots, additional: accountSnapshots)
        if refreshAfterCurrent {
            refreshAfterCurrent = false
            await refresh()
        }
    }

    func state(for provider: ProviderKind) -> ProviderDisplayState {
        states[provider] ?? ProviderDisplayState()
    }

    var displayedProviders: [ProviderKind] {
        ProviderKind.allCases.filter {
            installedProviders.contains($0) && !archivedProviders.contains($0)
        }
    }

    var archivedProvidersList: [ProviderKind] {
        ProviderKind.allCases.filter(archivedProviders.contains)
    }

    var visibleMenuBarProviders: [ProviderKind] {
        ProviderKind.allCases.filter {
            installedProviders.contains($0)
                && !archivedProviders.contains($0)
                && menuBarProviders.contains($0)
        }
    }

    func archive(_ provider: ProviderKind) {
        guard installedProviders.contains(provider), !archivedProviders.contains(provider)
        else { return }
        var updated = archivedProviders
        updated.insert(provider)
        setArchivedProviders(updated)
    }

    func unarchive(_ provider: ProviderKind) {
        guard archivedProviders.contains(provider) else { return }
        var updated = archivedProviders
        updated.remove(provider)
        setArchivedProviders(updated)
        guard simulationCategory == nil, installedProviders.contains(provider) else { return }
        if isRefreshing {
            refreshAfterCurrent = true
        } else {
            Task { await refresh() }
        }
    }

    func isShownInMenuBar(_ provider: ProviderKind) -> Bool {
        menuBarProviders.contains(provider)
    }

    func toggleMenuBarVisibility(_ provider: ProviderKind) {
        var updated = menuBarProviders
        if updated.contains(provider) {
            updated.remove(provider)
        } else {
            updated.insert(provider)
        }
        menuBarProviders = updated
        if simulationCategory == nil {
            defaults.set(updated.contains(provider), forKey: provider.menuBarPreferenceKey)
        }
    }

    func setMenuBarPresentationMode(_ mode: UsagePresentationMode) {
        guard mode != menuBarPresentationMode else { return }
        menuBarPresentationMode = mode
        defaults.set(mode.rawValue, forKey: menuBarPresentationModeKey)
    }

    var isSimulationMode: Bool {
        simulationCategory != nil
    }

    func setSimulationCategory(_ category: SubscriptionCategory) {
        guard simulationCategory != nil, category != .unknown else { return }
        simulationCategory = category
        states = SubscriptionSimulation.states(for: category)
        installedProviders = ProviderKind.allCases
        lastUpdated = Date()
        publishSharedSnapshot()
    }

    func setCursorIndividualLimitDollars(_ value: Double?) {
        guard simulationCategory == nil else { return }
        let normalized: Int64? = value.flatMap {
            guard $0.isFinite, $0 > 0,
                  $0 <= Double(Int64.max) / 100 else { return nil }
            return Int64(($0 * 100).rounded())
        }.flatMap { $0 > 0 ? $0 : nil }
        guard normalized != cursorIndividualLimitCents else { return }
        cursorIndividualLimitCents = normalized
        if let normalized {
            defaults.set(normalized, forKey: cursorIndividualLimitKey)
        } else {
            defaults.removeObject(forKey: cursorIndividualLimitKey)
        }

        if isRefreshing {
            refreshAfterCurrent = true
        } else {
            Task { await refresh() }
        }
    }

    func authorizeClientKeychain(_ provider: ProviderKind) async {
        guard simulationCategory == nil else { return }
        do {
            if provider == .cursor { try await cursor.authorizeKeychain() }
            else if provider == .claude { try await claude.authorizeKeychain() }
            else { return }
            if isRefreshing { refreshAfterCurrent = true }
            else { await refresh() }
        } catch {
            var state = states[provider] ?? ProviderDisplayState()
            state.errorMessage = (error as? UsageError)?.localizedDescription ?? error.localizedDescription
            states[provider] = state
        }
    }

    var visibleAPIAccounts: [APIAccount] { apiAccounts.filter(\.showsInMenuBar) }

    func apiState(for account: APIAccount) -> ProviderDisplayState {
        apiAccountStates[account.id] ?? ProviderDisplayState()
    }

    func apiKey(for account: APIAccount, enteredKey: String) throws -> String {
        if !enteredKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return try APIAccountKeychain.validated(enteredKey)
        }
        guard let existing = apiAccounts.first(where: { $0.id == account.id }),
              existing.endpoint == account.endpoint, existing.preset == account.preset,
              existing.header == account.header else {
            throw UsageError.requestFailed("新增账户或更换接口后，请重新填写 API Key")
        }
        let key = try APIAccountKeychain.readInteractively(for: account.id)
        apiKeys.remember(key, for: account.id)
        return key
    }

    func testAPIAccount(_ account: APIAccount, enteredKey: String) async throws -> ProviderSnapshot {
        let account = try account.validated()
        apiKeys.allowRetry()
        let key = try apiKey(for: account, enteredKey: enteredKey)
        return try await apiAccountProvider.fetch(account, key: key)
    }

    func saveAPIAccount(_ draft: APIAccount, enteredKey: String) throws {
        guard simulationCategory == nil else { return }
        guard apiAccountConfigurationError == nil else { throw UsageError.requestFailed("API 账户配置读取失败") }
        var account = try draft.validated()
        account.revision = UUID()
        apiKeys.allowRetry()
        let key = try apiKey(for: account, enteredKey: enteredKey)
        guard !(account.endpoint.removingPercentEncoding ?? account.endpoint).contains(key) else {
            throw UsageError.requestFailed("接口地址不能包含密钥，请填写到 API Key 输入框")
        }
        var accounts = apiAccounts
        if let index = accounts.firstIndex(where: { $0.id == account.id }) { accounts[index] = account }
        else { accounts.append(account) }
        let data = try JSONEncoder().encode(accounts)
        try APIAccountKeychain.save(key, for: account.id)
        apiKeys.remember(key, for: account.id)
        defaults.set(data, forKey: APIAccount.storageKey)
        apiAccounts = accounts
        apiAccountStates[account.id] = ProviderDisplayState()
        publishSharedSnapshot()
        if isRefreshing { refreshAfterCurrent = true }
        else { Task { await refresh() } }
    }

    func deleteAPIAccount(_ account: APIAccount) throws {
        guard simulationCategory == nil else { return }
        let accounts = apiAccounts.filter { $0.id != account.id }
        let data = try JSONEncoder().encode(accounts)
        try APIAccountKeychain.delete(for: account.id)
        apiKeys.remove(for: account.id)
        defaults.set(data, forKey: APIAccount.storageKey)
        apiAccounts = accounts
        apiAccountStates.removeValue(forKey: account.id)
        publishSharedSnapshot()
    }

    func toggleAPIMenuBar(_ account: APIAccount) {
        guard let index = apiAccounts.firstIndex(where: { $0.id == account.id }) else { return }
        var accounts = apiAccounts
        accounts[index].showsInMenuBar.toggle()
        guard let data = try? JSONEncoder().encode(accounts) else { return }
        defaults.set(data, forKey: APIAccount.storageKey)
        apiAccounts = accounts
        publishSharedSnapshot()
    }

    func apiRemainingText(for account: APIAccount) -> String {
        guard let metric = apiState(for: account).snapshot?.primaryMetric else { return isRefreshing ? "…" : "–" }
        return metric.showsProgress ? "\(Int(metric.remainingPercent.rounded()))%" : (UsageMetricDisplayFormatter.compactValueText(metric) ?? "–")
    }

    func setCloudSyncEnabled(_ enabled: Bool) {
        guard simulationCategory == nil, enabled != isCloudSyncEnabled else { return }
        isCloudSyncEnabled = enabled
        defaults.set(enabled, forKey: cloudSyncEnabledKey)
        cloudSyncTask?.cancel()
        if enabled {
            cloudSyncStatus = .idle
            scheduleCloudSync(states.values.compactMap(\.snapshot), additional: apiCloudSnapshots)
        } else {
            cloudSyncStatus = .disabled
        }
    }

    var cursorIndividualLimitDollars: Double? {
        cursorIndividualLimitCents.map { Double($0) / 100 }
    }

    private func setArchivedProviders(_ providers: Set<ProviderKind>) {
        archivedProviders = providers
        publishSharedSnapshot()
        guard simulationCategory == nil else { return }
        defaults.set(ProviderArchive.encode(providers), forKey: archivedProvidersKey)
    }

    private var apiCloudSnapshots: [CloudUsageSnapshot] {
        apiAccounts.compactMap { account in
            let state = apiState(for: account)
            guard !state.isStale, let snapshot = state.snapshot else { return nil }
            return CloudUsageSnapshot(snapshot: snapshot, providerID: account.displayID, name: account.name)
        }
    }

    private func scheduleCloudSync(_ snapshots: [ProviderSnapshot], additional: [CloudUsageSnapshot] = []) {
        let payloads = snapshots.map { CloudUsageSnapshot(snapshot: $0) } + additional
        guard isCloudSyncEnabled, !payloads.isEmpty else { return }
        cloudSyncTask?.cancel()
        cloudSyncTask = Task { [weak self] in
            guard let self else { return }
            self.cloudSyncStatus = .syncing
            do {
                try await self.cloudSync.save(payloads)
                guard !Task.isCancelled else { return }
                self.cloudSyncStatus = .synced(Date())
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                self.cloudSyncStatus = .unavailable(
                    (error as? LocalizedError)?.errorDescription
                        ?? error.localizedDescription
                )
            }
        }
    }

    func menuBarText(for providers: [ProviderKind]) -> String {
        providers.map { provider in
            let snapshot = state(for: provider).snapshot
            guard let metric = snapshot?.primaryMetric else {
                return isRefreshing
                    ? L10n.format("menu.updating", provider.title)
                    : L10n.format("menu.no_data", provider.title)
            }
            if !metric.showsProgress, let snapshot {
                let value = UsageMetricDisplayFormatter.valueText(metric, provider: provider, snapshot: snapshot) ?? "–"
                return "\(provider.title) \(L10n.userFacing(metric.title)) \(value)"
            }
            if provider == .cursor, metric.id == "on_demand_personal" {
                return L10n.format(
                    metric.allowsLimitEditing
                        ? "menu.cursor.personal_budget_remaining"
                        : (snapshot?.subscriptionCategory == .enterprise
                            ? "menu.cursor.personal_spend_limit_remaining"
                            : "menu.cursor.personal_limit_remaining"),
                    Int(metric.remainingPercent.rounded())
                )
            }
            if provider == .cursor, metric.id == "total", metric.value == nil {
                return L10n.format(
                    "menu.cursor.reported_progress",
                    Int(metric.clampedPercent.rounded())
                )
            }
            return L10n.format(
                "menu.provider_remaining_metric",
                provider.title,
                L10n.userFacing(metric.title),
                Int(metric.remainingPercent.rounded())
            )
        }.joined(separator: " · ")
    }

    func remainingText(for provider: ProviderKind) -> String {
        let state = state(for: provider)
        if let metric = state.snapshot?.primaryMetric {
            if !metric.showsProgress {
                return UsageMetricDisplayFormatter.compactValueText(metric) ?? "–"
            }
            return "\(Int(metric.remainingPercent.rounded()))%"
        }
        return isRefreshing ? "…" : "–"
    }

    var lowestRemainingText: String {
        let percentages: [Double] = visibleMenuBarProviders.compactMap {
            guard let metric = state(for: $0).snapshot?.primaryMetric, metric.showsProgress else { return nil }
            return metric.remainingPercent
        }
        let accountPercentages = visibleAPIAccounts.compactMap { account -> Double? in
            guard let metric = apiState(for: account).snapshot?.primaryMetric, metric.showsProgress else { return nil }
            return metric.remainingPercent
        }
        if let minimum = (percentages + accountPercentages).min() {
            return "\(Int(minimum.rounded()))%"
        }
        return isRefreshing ? "…" : "–"
    }

    private func publishSharedSnapshot() {
        var providers = displayedProviders.map { provider in
            let displayState = state(for: provider)
            let snapshot = displayState.snapshot
            let primaryMetric = snapshot?.widgetPrimaryMetric
            let sharedMetrics: [SharedUsageMetric]
            if let snapshot {
                sharedMetrics = snapshot.metrics.map { metric in
                    SharedUsageMetric(
                        id: metric.id,
                        title: L10n.userFacing(metric.title),
                        groupTitle: metric.group.map {
                            UsageMetricDisplayFormatter.groupTitle(
                                $0,
                                provider: provider,
                                snapshot: snapshot
                            )
                        },
                        usedPercent: metric.showsProgress ? metric.clampedPercent : nil,
                        remainingPercent: metric.showsProgress
                            ? Int(metric.remainingPercent.rounded())
                            : nil,
                        deadlineText: metric.deadlineDescription(),
                        valueText: UsageMetricDisplayFormatter.valueText(
                            metric,
                            provider: provider,
                            snapshot: snapshot
                        ),
                        suggestedUsedPercent: metric.showsProgress
                            ? metric.suggestedUsedPercent()
                            : nil,
                        showsProgress: metric.showsProgress,
                        isPrimary: metric.id == primaryMetric?.id
                    )
                }
            } else {
                sharedMetrics = []
            }
            return SharedUsageProvider(
                id: provider.rawValue,
                title: provider.title,
                planName: snapshot?.planName,
                metricTitle: primaryMetric.map { L10n.userFacing($0.title) },
                remainingPercent: primaryMetric.flatMap {
                    $0.showsProgress ? Int($0.remainingPercent.rounded()) : nil
                },
                isStale: displayState.isStale,
                metrics: sharedMetrics,
                errorMessage: displayState.errorMessage.map(L10n.userFacing)
            )
        }
        providers += apiAccounts.map { sharedAPIProvider($0) }
        let sharedSnapshot = SharedUsageSnapshot(
            providers: providers,
            updatedAt: lastUpdated,
            isRefreshing: isRefreshing
        )
        do {
            try SharedUsageSnapshotStore.write(sharedSnapshot)
            widgetSyncError = nil
        } catch {
            widgetSyncError = error.localizedDescription
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func sharedAPIProvider(_ account: APIAccount) -> SharedUsageProvider {
        let state = apiState(for: account)
        let snapshot = state.snapshot
        let primary = snapshot?.widgetPrimaryMetric
        let metrics = snapshot?.metrics.map { metric in
            SharedUsageMetric(id: metric.id, title: L10n.userFacing(metric.title), groupTitle: nil,
                              usedPercent: metric.showsProgress ? metric.clampedPercent : nil,
                              remainingPercent: metric.showsProgress ? Int(metric.remainingPercent.rounded()) : nil,
                              deadlineText: metric.deadlineDescription(),
                              valueText: snapshot.flatMap { UsageMetricDisplayFormatter.valueText(metric, provider: $0.provider, snapshot: $0) },
                              suggestedUsedPercent: nil, showsProgress: metric.showsProgress, isPrimary: metric.id == primary?.id)
        }
        return SharedUsageProvider(id: account.displayID, title: account.name, planName: account.preset.title,
                                   metricTitle: primary.map { L10n.userFacing($0.title) },
                                   remainingPercent: primary.flatMap { $0.showsProgress ? Int($0.remainingPercent.rounded()) : nil },
                                   isStale: state.isStale, metrics: metrics, errorMessage: state.errorMessage.map(L10n.userFacing))
    }

    private struct CapturedFailure: Sendable {
        let provider: ProviderKind
        let message: String
        let requiresSignIn: Bool
    }

    private enum CapturedResult: Sendable {
        case success(ProviderSnapshot)
        case failure(CapturedFailure)
    }

    private func capture(
        provider: ProviderKind,
        _ operation: @escaping @Sendable () async throws -> ProviderSnapshot
    ) async -> CapturedResult {
        do {
            return .success(try await operation())
        } catch {
            let usageError = error as? UsageError
            return .failure(CapturedFailure(
                provider: provider,
                message: (error as? LocalizedError)?.errorDescription ?? error.localizedDescription,
                requiresSignIn: usageError?.requiresSignIn ?? false
            ))
        }
    }
}
