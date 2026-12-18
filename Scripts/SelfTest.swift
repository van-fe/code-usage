import AppKit
import CloudKit
import Darwin
import Foundation
import Security

@main
struct SelfTest {
    static func main() async throws {
        precondition(ProviderKind.cursor.id == "cursor" && ProviderKind.cursor.title == "Grok Build")
        if ProcessInfo.processInfo.arguments.contains("--live-antigravity") {
            let snapshot = try await AntigravityProvider().fetch()
            print("Antigravity live: " + snapshot.metrics.map { "\($0.id)=\(String(format: "%.2f", $0.remainingPercent))% remaining" }.joined(separator: ", "))
            print("AGY quota query completed")
            return
        }
        try codexSelectsWeeklyWindow()
        try codexMapsWorkspaceLimits()
        try menuBarFallsBackToCredits()
        usageErrorsIdentifySignInFailures()
        codexIdentifiesSignInFailures()
        providerArchiveRoundTripsKnownProviders()
        try cloudSnapshotContainsOnlyDisplayData()
        try await calendarSyncRoundTrip()
        try await holidayUpdates()
        releaseNotesHistory()
        try sharedUsageSnapshotRoundTripsDisplayData()
        sharedUsageSnapshotResolvesLocalWidgetContainer()
        sharedUsageSnapshotMirrorsLocalWidgetAlongsideAppGroup()
        sharedUsageSnapshotReadsHostSupportFromSandbox()
        sharedUsageSnapshotUsesOnlyAppGroupInProduction()
        try cursorMapsReportedMetrics()
        try cursorDecodesEncryptedCredentials()
        try await cursorCachesCredentials()
        try cursorPreservesOriginalBillingFields()
        try cursorCalculatesTotalWhenMissing()
        try cursorUsesPersonalSummaryWhenTeamOmitsIndividualSpend()
        try cursorMapsOnDemandUsage()
        try cursorPrefersProviderIndividualLimit()
        try cursorKeepsSpendWithoutIndividualLimit()
        try cursorMapsSpendWithoutPlanUsage()
        try cursorLabelsPersonalAndTeamUsage()
        try claudeMapsWeeklyAndSessionWindows()
        try antigravityMapsGroupedQuotaAndRuntime()
        try await antigravityQueriesOnlyLocalQuota()
        kiroParsesCLIAuthRows()
        try kiroMergesRefreshedIDECredential()
        try kiroMergesRefreshedCLICredential()
        try kiroRejectsMalformedRefreshResponse()
        try kiroMapsPreciseCreditsAndExtras()
        try kiroFallsBackToLegacyLimits()
        try kiroRejectsMissingQuota()
        try qoderMapsPlanAddOnAndSharedCredits()
        try qoderPreservesCLISmallPercentages()
        try qoderRejectsNotificationFlood()
        try qoderRejectsUnsafeDiscoveryPermissions()
        try qoderBinarySelectionRejectsExecutableDirectories()
        qoderInstallationRecognizesOverrides()
        try devinCoversPlanBillingModels()
        try apiCycleDatesAndProviderAllowances()
        try keychainInteractionIsScoped()
        try apiKeysShareVaultAndMigrateSafely()
        try apiKeysMigrateTogetherAndStopAfterCancellation()
        try await claudeCredentialsAreReadOnce()
        try apiAccountCredentialsReadOnce()
        try apiAccountsMigrateAndPreserveCorruptSettings()
        try apiAccountCustomMappingAndIsolation()
        try openAIReportsAndCredentials()
        try await openAIPaginatesAndHandlesFailures()
        try clientProvidersMapUsage()
        try clientProvidersValidateCredentialsAndRequests()
        subscriptionSimulationBuildsFourCategories()
        deadlineDescriptionsUseMinutesBelowOneHour()
        deadlineHoverShowsPreciseTime()
        suggestedUsageTracksElapsedWindow()
        providerIconsFitSameBox()
        apiStatusBadgeHasTransparentLetters()
        menuBarPreferencesRoundTrip()
        menuBarQuotasRespectAllProviderConstraints()
        try menuBarMapperFlagsAndBudgets()
        print("CodeUsage mapper tests passed")
    }

    private static func keychainInteractionIsScoped() throws {
        enum FixtureError: Error { case denied }
        var allowed = true
        var changes: [Bool] = []
        let result = try KeychainAccess.perform(false, get: { allowed }, set: {
            allowed = $0; changes.append($0)
        }, operation: {
            precondition(!allowed)
            return 42
        })
        precondition(result == 42 && allowed && changes == [false, true])
        allowed = false
        do {
            try KeychainAccess.perform(true, get: { allowed }, set: { allowed = $0 }, operation: {
                precondition(allowed)
                throw FixtureError.denied
            })
            preconditionFailure("Expected authorization failure")
        } catch FixtureError.denied { precondition(!allowed) }
        var attemptedRead = false
        do {
            try KeychainAccess.perform(false, get: { true }, set: { _ in throw FixtureError.denied }, operation: {
                attemptedRead = true
            })
            preconditionFailure("Must not read when interaction cannot be disabled")
        } catch FixtureError.denied { precondition(!attemptedRead) }
    }

    private static func apiCycleDatesAndProviderAllowances() throws {
        func date(_ value: String) -> Date { ISO8601DateFormatter().date(from: value)! }
        var account = APIAccount(preset: .openai)
        account.monthlyBudget = 200
        account.cycleResetDay = 17
        let now = date("2026-12-01T10:00:00Z")
        let period = account.cycleInterval(at: now)
        precondition(period.start == date("2026-11-17T00:00:00Z"))
        precondition(period.end == date("2026-12-17T00:00:00Z"))
        precondition(account.cycleInterval(at: period.end).start == period.end)
        precondition(account.cycleInterval(at: period.end).end == date("2027-01-17T00:00:00Z"))
        account.cycleResetDay = 31
        let february = account.cycleInterval(at: date("2026-02-20T00:00:00Z"))
        precondition(february.start == date("2026-01-31T00:00:00Z") && february.end == date("2026-02-28T00:00:00Z"))
        let march = account.cycleInterval(at: date("2026-03-01T00:00:00Z"))
        precondition(march.start == february.end && march.end == date("2026-03-31T00:00:00Z"))
        precondition(account.cycleInterval(at: date("2028-02-10T00:00:00Z")).end == date("2028-02-29T00:00:00Z"))
        account.cycleResetDay = 17
        let cost = try OpenAIProvider.costMetrics([.init(amount: .init(value: 4.93, currency: "usd"))], budget: nil)
        let openAI = ProviderSnapshot(provider: .openai, planName: "API", metrics: cost, fetchedAt: now, note: nil)
        let allowance = try APICycleAllowance.apply(to: openAI, account: account, now: now)
        precondition(allowance.primaryMetric?.id == "cycle_allowance")
        precondition(allowance.menuBarDisplayText == "98%")
        precondition(abs(allowance.metrics[0].remainingPercent - 97.535) < 0.000001)
        precondition(allowance.metrics[0].deadlineAt == period.end)
        guard case .quantity(let used?, let limit?, let remaining?, let unit) = allowance.metrics[0].value else { preconditionFailure("Missing allowance values") }
        precondition(used == 4.93 && limit == 200 && abs(remaining - 195.07) < 0.000001 && unit == "USD")
        var decoded = try JSONDecoder().decode(APIAccount.self, from: JSONEncoder().encode(account))
        precondition(decoded == account)
        let encoded = try JSONEncoder().encode(account)
        var legacy = try JSONSerialization.jsonObject(with: encoded) as! [String: Any]
        legacy.removeValue(forKey: "cycleResetDay")
        decoded = try JSONDecoder().decode(APIAccount.self, from: JSONSerialization.data(withJSONObject: legacy))
        precondition(decoded.updateDay == 1 && decoded.monthlyBudget == 200)
        var deepseek = APIAccount(preset: .deepseek)
        deepseek.monthlyBudget = 100
        deepseek.cycleResetDay = 15
        let balance = try DeepSeekProvider.mapAPI(data: Data("{\"is_available\":true,\"balance_infos\":[{\"currency\":\"CNY\",\"total_balance\":\"80\",\"granted_balance\":\"10\",\"topped_up_balance\":\"70\"}]}".utf8))
        let wallet = try APICycleAllowance.apply(to: balance, account: deepseek, now: now)
        precondition(wallet.metrics[0].usedPercent == 20)
        precondition(wallet.menuBarDisplayText == "80%", "Reported balance is divided by the configured limit")
        precondition(wallet.metrics[0].deadlineAt == date("2026-12-15T00:00:00Z"))
        precondition(wallet.metrics[0].value == .quantity(used: 20, limit: 100, remaining: 80, unit: "CNY"))
        var custom = APIAccount(preset: .custom)
        custom.name = "Fixture"
        custom.endpoint = "https://usage.example.com/report"
        custom.usedPath = "data.used"
        custom.remainingPath = ""
        custom.monthlyBudget = 50
        custom.cycleResetDay = 20
        let response = try APIAccountProvider.mapCustom(data: Data("{\"data\":{\"used\":10}}".utf8), account: custom)
        let customAllowance = try APICycleAllowance.apply(to: response, account: custom, now: now)
        precondition(customAllowance.metrics[0].value == .quantity(used: 10, limit: 50, remaining: 40, unit: "USD"))
        precondition(customAllowance.menuBarDisplayText == "80%")
        var router = APIAccount(preset: .openrouter)
        router.monthlyBudget = 100
        let usage = try APIAccountProvider.mapOpenRouter(data: Data("{\"data\":{\"usage\":250,\"usage_monthly\":12.5,\"limit\":null,\"limit_remaining\":null}}".utf8))
        let routerAllowance = try APICycleAllowance.apply(to: usage, account: router, now: now)
        precondition(routerAllowance.metrics[0].usedPercent == 12.5)
        precondition(routerAllowance.menuBarDisplayText == "88%")
        router.cycleResetDay = 20
        let unknownPeriod = try APICycleAllowance.apply(to: usage, account: router, now: now)
        precondition(unknownPeriod.metrics[0].value == nil && !unknownPeriod.metrics[0].showsProgress)
        precondition(unknownPeriod.menuBarDisplayText == nil, "Unknown usage must not invent budget remaining")
        for invalid in [0, 32] {
            account.cycleResetDay = invalid
            do { _ = try account.validated(); preconditionFailure("Invalid reset day accepted") }
            catch is UsageError { }
        }
    }

    private static func apiAccountsMigrateAndPreserveCorruptSettings() throws {
        let defaults = APIAccountTestDefaults()
        let loadedEmpty = try APIAccountArchive.load(defaults: defaults)
        precondition(loadedEmpty.isEmpty)
        defaults.values["openai.api.configured.v1"] = true
        defaults.values["openai.api.monthlyBudget.v1"] = 20.0
        let migrated = try APIAccountArchive.load(defaults: defaults)
        precondition(migrated.count == 1 && migrated[0].id == APIAccount.legacyOpenAIID)
        precondition(migrated[0].preset == .openai && migrated[0].monthlyBudget == 20)
        let reloaded = try APIAccountArchive.load(defaults: defaults)
        precondition(reloaded == migrated)
        defaults.values[APIAccount.storageKey] = Data("invalid-settings".utf8)
        do { _ = try APIAccountArchive.load(defaults: defaults); preconditionFailure("Corrupt settings ignored") }
        catch { precondition(defaults.data(forKey: APIAccount.storageKey) == Data("invalid-settings".utf8)) }
        defaults.values[APIAccount.storageKey] = try JSONEncoder().encode([migrated[0], migrated[0]])
        do { _ = try APIAccountArchive.load(defaults: defaults); preconditionFailure("Duplicate account identifiers accepted") }
        catch is UsageError { }
        defaults.values[APIAccount.storageKey] = try JSONEncoder().encode([APIAccount]())
        let deleted = try APIAccountArchive.load(defaults: defaults)
        precondition(deleted.isEmpty)
    }

    private static func apiKeysShareVaultAndMigrateSafely() throws {
        enum FixtureError: Error { case denied }
        func check(_ condition: Bool) { precondition(condition) }
        let first = UUID(), second = APIAccount.legacyOpenAIID
        var data: Data?
        var reads = 0, writes = 0
        var legacy: [UUID: String] = [first: "fixture-first", second: "sk-admin-fixture-second"]
        var removed: Set<UUID> = []
        func makeVault() -> APIKeyVault {
            APIKeyVault(load: { _ in reads += 1; return data }, write: { value, _ in
                writes += 1; data = value
            }, legacyRead: { id, _ in
                guard let key = legacy[id] else { throw FixtureError.denied }
                return key
            }, legacyDelete: { removed.insert($0); legacy.removeValue(forKey: $0) })
        }
        let vault = makeVault()
        check(try vault.read(for: first) == "fixture-first")
        check(try vault.read(for: second) == "sk-admin-fixture-second")
        precondition(reads == 1 && writes == 2 && removed == [first, second] && legacy.isEmpty)
        let restarted = makeVault()
        for _ in 0..<10 {
            check(try restarted.read(for: first) == "fixture-first")
            check(try restarted.read(for: second) == "sk-admin-fixture-second")
        }
        precondition(reads == 2) // One shared Keychain read, regardless of account count.
        try restarted.save("fixture-replaced", for: first)
        check(try restarted.read(for: second) == "sk-admin-fixture-second")
        try restarted.delete(for: first)
        legacy[first] = "fixture-stale-protected-record"
        let afterDeletion = makeVault()
        do { _ = try afterDeletion.read(for: first); preconditionFailure("Deleted key resurrected") }
        catch is UsageError { }
        check(try afterDeletion.read(for: second) == "sk-admin-fixture-second")

        var deniedReads = 0
        let denied = APIKeyVault(load: { interactive in
            deniedReads += 1
            if !interactive { throw FixtureError.denied }
            return data
        }, write: { _, _ in preconditionFailure("Unexpected write") },
           legacyRead: { _, _ in preconditionFailure("Must not enumerate old keys after vault denial") }, legacyDelete: { _ in })
        for id in [first, second, UUID()] {
            do { _ = try denied.read(for: id); preconditionFailure("Denied read succeeded") }
            catch FixtureError.denied { }
        }
        precondition(deniedReads == 1)
        check(try denied.read(for: second, allowInteraction: true) == "sk-admin-fixture-second")
        check(try denied.read(for: second) == "sk-admin-fixture-second")
        precondition(deniedReads == 2)

        var startupReads = 0
        let startup = APIKeyVault(load: { interactive in
            precondition(!interactive); startupReads += 1; return data
        }, write: { _, _ in preconditionFailure("Unexpected write") },
           legacyRead: { _, _ in preconditionFailure("Unexpected legacy read") }, legacyDelete: { _ in })
        let initial = startup.readAtStartup([second])
        check(try initial[second]!.get() == "sk-admin-fixture-second")
        for _ in 0..<10 {
            check(try startup.read(for: second) == "sk-admin-fixture-second")
            check(try startup.read(for: second, allowInteraction: true) == "sk-admin-fixture-second")
        }
        precondition(startupReads == 1)
        var canceledReads = 0
        let canceled = APIKeyVault(load: { interactive in
            precondition(!interactive); canceledReads += 1; throw FixtureError.denied
        }, write: { _, _ in preconditionFailure("Unexpected write") },
           legacyRead: { _, _ in preconditionFailure("Unexpected legacy read") }, legacyDelete: { _ in })
        _ = canceled.readAtStartup([first, second])
        _ = canceled.readAtStartup([first, second])
        precondition(canceledReads == 1)


        precondition(!KeychainAccess.ReadFailure(status: errSecNotAvailable).needsAuthorization)
        precondition(!KeychainAccess.ReadFailure(status: errSecItemNotFound).needsAuthorization)
        precondition(KeychainAccess.ReadFailure(status: errSecUserCanceled).needsAuthorization)
        precondition(KeychainAccess.ReadFailure(status: errSecAuthFailed).needsAuthorization)
        var interactions: [Bool] = []
        let protected = APIKeyVault(load: { interactive in
            interactions.append(interactive)
            guard interactive, interactions.count > 2 else {
                throw KeychainAccess.ReadFailure(status: interactive ? errSecUserCanceled : errSecInteractionNotAllowed)
            }
            return data
        }, write: { _, _ in preconditionFailure("Unexpected write") },
           legacyRead: { _, _ in preconditionFailure("Unexpected legacy read") }, legacyDelete: { _ in })
        var cache = APIAccountCredentialCache()
        cache.loadAtStartup([second], load: protected.readAtStartup)
        for _ in 0..<3 {
            do { _ = try cache.read(for: second) { try protected.read(for: $0) }; preconditionFailure() }
            catch let failure as KeychainAccess.ReadFailure { precondition(failure.needsAuthorization) }
        }
        do { _ = try protected.read(for: second, allowInteraction: true); preconditionFailure() }
        catch is KeychainAccess.ReadFailure {}
        _ = protected.readAtStartup([second])
        precondition(interactions == [false, true])
        check(try protected.read(for: second, allowInteraction: true) == "sk-admin-fixture-second")
        cache.allowRetry()
        check(try cache.read(for: second) { try protected.read(for: $0) } == "sk-admin-fixture-second")
        precondition(interactions == [false, true, true])

        var legacyInteractions: [Bool] = []
        let protectedLegacy = APIKeyVault(load: { _ in nil }, write: { _, interactive in
            precondition(interactive)
        }, legacyRead: { _, interactive in
            legacyInteractions.append(interactive)
            guard interactive else { throw KeychainAccess.ReadFailure(status: errSecInteractionNotAllowed) }
            return "fixture-legacy"
        }, legacyDelete: { _ in })
        _ = protectedLegacy.readAtStartup([first])
        _ = protectedLegacy.readAtStartup([first])
        check(try protectedLegacy.read(for: first, allowInteraction: true) == "fixture-legacy")
        check(try protectedLegacy.read(for: first) == "fixture-legacy")
        precondition(legacyInteractions == [false, true])

        var removedOnFailure = false
        var migrationReads = 0
        let failedMigration = APIKeyVault(load: { _ in nil }, write: { _, _ in throw FixtureError.denied },
            legacyRead: { _, interactive in precondition(!interactive); migrationReads += 1; return "fixture-readable" },
            legacyDelete: { _ in removedOnFailure = true })
        check(try failedMigration.read(for: first) == "fixture-readable")
        check(try failedMigration.read(for: first, allowInteraction: true) == "fixture-readable")
        precondition(!removedOnFailure && migrationReads == 1)
        var rejectedWrites = 0
        let rejectedSave = APIKeyVault(load: { _ in data }, write: { _, _ in
            rejectedWrites += 1; throw FixtureError.denied
        }, legacyRead: { _, _ in preconditionFailure("Unexpected legacy access") }, legacyDelete: { _ in
            preconditionFailure("Legacy key removed before a successful write")
        })
        do { try rejectedSave.save("fixture-uncommitted", for: second); preconditionFailure("Failed save accepted") }
        catch FixtureError.denied { }
        check(try rejectedSave.read(for: second) == "sk-admin-fixture-second")
        precondition(rejectedWrites == 1)
        let corrupt = APIKeyVault(load: { _ in Data("invalid-payload".utf8) },
            write: { _, _ in preconditionFailure("Corrupt vault overwritten") },
            legacyRead: { _, _ in preconditionFailure("Corrupt vault bypassed") }, legacyDelete: { _ in })
        do { try corrupt.save("fixture-new", for: UUID()); preconditionFailure("Corrupt payload accepted") }
        catch is DecodingError { }
    }

    private static func apiAccountCredentialsReadOnce() throws {
        var startupCache = APIAccountCredentialCache()
        let startupID = UUID()
        var startupRequests = 0
        for _ in 0..<2 {
            startupCache.loadAtStartup([startupID]) { _ in
                startupRequests += 1
                return [startupID: .success("fixture-startup")]
            }
        }
        let startupKey = try startupCache.read(for: startupID) { _ in preconditionFailure("Startup key re-read") }
        precondition(startupRequests == 1 && startupKey == "fixture-startup")
        var editedDuringStartup = APIAccountCredentialCache()
        editedDuringStartup.remember("fixture-newly-saved", for: startupID)
        editedDuringStartup.loadAtStartup([startupID]) { _ in [startupID: .success("fixture-old-startup")] }
        let latestKey = try editedDuringStartup.read(for: startupID)
        precondition(latestKey == "fixture-newly-saved")
        var cache = APIAccountCredentialCache()
        let first = UUID()
        let second = UUID()
        var reads = 0
        for _ in 0..<10 {
            let value = try cache.read(for: first) { _ in reads += 1; return "fixture-first" }
            precondition(value == "fixture-first")
        }
        precondition(reads == 1)
        for _ in 0..<10 {
            do {
                _ = try cache.read(for: second) { _ in reads += 1; throw UsageError.requestFailed("Fixture Keychain denied") }
                preconditionFailure("Denied read accepted")
            } catch is UsageError { }
        }
        precondition(reads == 2)
        cache.allowRetry()
        let retried = try cache.read(for: second) { _ in reads += 1; return "fixture-second" }
        precondition(retried == "fixture-second" && reads == 3)
        cache.remember("fixture-replacement", for: first)
        let replacement = try cache.read(for: first) { _ in preconditionFailure("Saved key was read again") }
        precondition(replacement == "fixture-replacement")
        cache.remove(for: first)
        let reloaded = try cache.read(for: first) { _ in reads += 1; return "fixture-reloaded" }
        precondition(reloaded == "fixture-reloaded" && reads == 4)
    }

    private static func apiKeysMigrateTogetherAndStopAfterCancellation() throws {
        func check(_ condition: Bool) { precondition(condition) }
        let ids = [UUID(), UUID(), UUID()]
        var stored: Data?
        var loads = 0, writes = 0, legacyReads = 0
        var removed = Set<UUID>()
        func makeVault() -> APIKeyVault {
            APIKeyVault(load: { interactive in precondition(!interactive); loads += 1; return stored }, write: { data, interactive in
                precondition(!interactive)
                writes += 1; stored = data
            }, legacyRead: { id, interactive in precondition(!interactive); legacyReads += 1; return "fixture-\(id.uuidString)" },
            legacyDelete: { removed.insert($0) })
        }
        let vault = makeVault()
        let initial = vault.readAtStartup(ids + ids)
        for id in ids { check(try initial[id]!.get() == "fixture-\(id.uuidString)") }
        precondition(loads == 1 && writes == 1 && legacyReads == 3 && removed == Set(ids))
        let restarted = makeVault()
        for _ in 0..<5 {
            let keys = restarted.readAtStartup(ids)
            for id in ids { check(try keys[id]!.get() == "fixture-\(id.uuidString)") }
        }
        precondition(loads == 2 && writes == 1 && legacyReads == 3,
                     "After migration, any number of accounts share one vault read per process")

        var attempts: [UUID] = []
        var partialWrites = 0, partialDeletes: [UUID] = []
        let canceled = APIKeyVault(load: { _ in nil }, write: { _, interactive in
            precondition(!interactive, "Canceling must not trigger another authorization prompt")
            partialWrites += 1
        }, legacyRead: { id, _ in
            attempts.append(id)
            if id == ids[1] { throw KeychainAccess.ReadFailure(status: errSecUserCanceled) }
            return "fixture-readable"
        }, legacyDelete: { partialDeletes.append($0) })
        let partial = canceled.readAtStartup(ids)
        check(try partial[ids[0]]!.get() == "fixture-readable")
        for id in ids.dropFirst() {
            guard case .failure = partial[id]! else { preconditionFailure("Canceled key was read") }
        }
        _ = canceled.readAtStartup(ids)
        precondition(attempts == Array(ids.prefix(2)) && partialWrites == 1 && partialDeletes == [ids[0]])

        var deniedWrites = 0, deniedReads = 0
        let failedSave = APIKeyVault(load: { _ in nil }, write: { _, _ in
            deniedWrites += 1; throw KeychainAccess.ReadFailure(status: errSecAuthFailed)
        }, legacyRead: { _, _ in deniedReads += 1; return "fixture-retained" },
        legacyDelete: { _ in preconditionFailure("Old item deleted after a failed aggregate write") })
        for _ in 0..<2 {
            let keys = failedSave.readAtStartup(ids)
            for id in ids { check(try keys[id]!.get() == "fixture-retained") }
        }
        precondition(deniedWrites == 1 && deniedReads == 3)
    }

    private static func claudeCredentialsAreReadOnce() async throws {
        final class Reader: @unchecked Sendable {
            private let lock = NSLock()
            private var reads = 0
            let failsBackground: Bool
            init(failsBackground: Bool = false) { self.failsBackground = failsBackground }
            var count: Int { lock.lock(); defer { lock.unlock() }; return reads }
            func read(_ interactive: Bool) throws -> ClaudeOAuth {
                lock.lock(); defer { lock.unlock() }
                reads += 1
                if failsBackground && !interactive { throw KeychainAccess.ReadFailure(status: errSecAuthFailed) }
                return ClaudeOAuth(accessToken: "fixture-access", refreshToken: "fixture-refresh", expiresAt: nil,
                                   subscriptionType: "pro", rateLimitTier: nil, scopes: nil)
            }
        }
        let reader = Reader()
        let provider = ClaudeCodeProvider(credentialReader: { try reader.read($0) })
        async let first = provider.loadCredentials()
        async let second = provider.loadCredentials()
        _ = try await (first, second)
        for _ in 0..<10 { _ = try await provider.loadCredentials() }
        precondition(reader.count == 1)
        let deniedReader = Reader(failsBackground: true)
        let denied = ClaudeCodeProvider(credentialReader: { try deniedReader.read($0) })
        for _ in 0..<5 {
            do { _ = try await denied.loadCredentials(); preconditionFailure("Denied credentials accepted") }
            catch is KeychainAccess.ReadFailure { }
        }
        precondition(deniedReader.count == 1)
        try await denied.authorizeKeychain()
        _ = try await denied.loadCredentials()
        precondition(deniedReader.count == 2)
    }

    private static func apiAccountCustomMappingAndIsolation() throws {
        var account = APIAccount(preset: .custom)
        account.name = "Fixture account"
        account.endpoint = "https://usage.example.com/report?period=month"
        account.remainingPath = "data.0.remaining"
        account.usedPath = "data.0.used"
        account.limitPath = "data.0.total"
        account.multiplier = 0.01
        let data = Data("{\"data\":[{\"remaining\":\"750\",\"used\":250,\"total\":1000}]}".utf8)
        let snapshot = try APIAccountProvider.mapCustom(data: data, account: account)
        precondition(snapshot.metrics[0].value == .quantity(used: 2.5, limit: 10, remaining: 7.5, unit: "USD"))
        precondition(snapshot.metrics[0].usedPercent == 25)
        account.usedPath = ""
        let inferred = try APIAccountProvider.mapCustom(data: data, account: account)
        precondition(inferred.metrics[0].usedPercent == 25)
        account.limitPath = ""
        let balanceOnly = try APIAccountProvider.mapCustom(data: data, account: account)
        precondition(!balanceOnly.metrics[0].showsProgress)
        precondition(balanceOnly.metrics[0].value == .quantity(used: nil, limit: nil, remaining: 7.5, unit: "USD"))
        let zero = try APIAccountProvider.mapCustom(data: Data("{\"status\":0,\"error\":null,\"data\":[{\"remaining\":0}]}".utf8), account: account)
        precondition(zero.metrics[0].value == .quantity(used: nil, limit: nil, remaining: 0, unit: "USD"))
        for invalid in ["{\"data\":[]}", "{\"data\":[{\"remaining\":true}]}",
                        "{\"data\":[{\"remaining\":null}]}", "{\"data\":[{\"remaining\":\"NaN\"}]}",
                        "{\"success\":false,\"data\":[{\"remaining\":0}]}",
                        "{\"error\":\"denied\",\"data\":[{\"remaining\":0}]}"] {
            do { _ = try APIAccountProvider.mapCustom(data: Data(invalid.utf8), account: account); preconditionFailure("Malformed balance accepted") }
            catch is UsageError { }
        }
        for endpoint in ["http://usage.example.com/report", "https://user:pass@usage.example.com/report",
                         "https://usage.example.com/report?api_key=fixture", "https://usage.example.com/report#fragment"] {
            do { _ = try APIAccount.endpointURL(endpoint); preconditionFailure("Unsafe endpoint accepted") }
            catch is UsageError { }
        }
        account.header = .xAPIKey
        let request = try APIAccountProvider.request(account, key: "fixture-key-only")
        precondition(request.httpMethod == "GET")
        precondition(request.value(forHTTPHeaderField: "x-api-key") == "fixture-key-only")
        precondition(request.value(forHTTPHeaderField: "Authorization") == nil)
        precondition(!request.url!.absoluteString.contains("fixture-key-only"))
        let encoded = try JSONEncoder().encode([account])
        precondition(!String(decoding: encoded, as: UTF8.self).contains("fixture-key-only"))
        let restored = try JSONDecoder().decode([APIAccount].self, from: encoded)
        precondition(restored == [account])
        var second = APIAccount(preset: .custom)
        second.name = account.name
        precondition(second.id != account.id && second.displayID != account.displayID)
        let cloud = CloudUsageSnapshot(snapshot: snapshot, providerID: account.displayID, name: account.name)
        let cloudText = String(decoding: try cloud.encoded(), as: UTF8.self)
        precondition(cloud.provider == account.displayID && !cloudText.contains("usage.example.com") && !cloudText.contains("fixture-key-only"))
        let unlimited = try APIAccountProvider.mapOpenRouter(data: Data("{\"data\":{\"usage\":2.5,\"limit\":null,\"limit_remaining\":null}}".utf8))
        precondition(unlimited.metrics.count == 1 && !unlimited.metrics[0].showsProgress)
        let capped = try APIAccountProvider.mapOpenRouter(data: Data("{\"data\":{\"usage\":25,\"limit\":10,\"limit_remaining\":7}}".utf8))
        precondition(capped.metrics[0].usedPercent == 30)
        precondition(capped.metrics[1].value == .quantity(used: 25, limit: nil, remaining: nil, unit: "USD"))
    }

    private static func openAIPaginatesAndHandlesFailures() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [OpenAIReportProtocol.self]
        let http = ProviderHTTPClient(session: URLSession(configuration: configuration))
        let provider = OpenAIProvider(http: http, readKey: { "fixture-only" })
        let now = ISO8601DateFormatter().date(from: "2026-12-02T12:00:00Z")!
        for scenario in ["complete", "cycle-period", "tokens-denied", "repeated-cursor", "costs-denied"] {
            OpenAIReportProtocol.scenario = scenario
            do {
                let period: DateInterval? = scenario == "cycle-period" ? DateInterval(
                    start: ISO8601DateFormatter().date(from: "2026-11-17T00:00:00Z")!,
                    end: ISO8601DateFormatter().date(from: "2026-12-17T00:00:00Z")!) : nil
                let snapshot = try await provider.fetch(budget: 10, period: period, now: now)
                precondition(scenario == "complete" || scenario == "cycle-period" || scenario == "tokens-denied")
                precondition(snapshot.metrics[0].value == .quantity(used: 5, limit: 10, remaining: nil, unit: "USD"))
                precondition(snapshot.metrics[0].usedPercent == 50)
                if scenario == "complete" || scenario == "cycle-period" {
                    precondition(snapshot.metrics.count == 3)
                    precondition(snapshot.metrics[1].value == .quantity(used: 150, limit: nil, remaining: nil, unit: "tokens"))
                } else {
                    precondition(snapshot.metrics.count == 1)
                    precondition(snapshot.note?.contains("Token") == true)
                }
            } catch let error as UsageError {
                precondition(scenario == "repeated-cursor" || scenario == "costs-denied")
                precondition(error.requiresSignIn == (scenario == "costs-denied"))
            }
        }
    }

    private static func openAIReportsAndCredentials() throws {
        let data = Data("""
        {"data":[{"results":[{"amount":{"value":1.25,"currency":"usd"}},{"amount":{"value":2.5,"currency":"usd"}}]}],"has_more":false,"next_page":null}
        """.utf8)
        let page = try OpenAIProvider.decodePage(data, as: OpenAIProvider.Cost.self)
        let costs = page.data.flatMap(\.results)
        let withoutBudget = try OpenAIProvider.costMetrics(costs, budget: nil)[0]
        precondition(!withoutBudget.showsProgress)
        precondition(withoutBudget.value == .quantity(used: 3.75, limit: nil, remaining: nil, unit: "USD"))
        let budget = try OpenAIProvider.costMetrics(costs, budget: 5)[0]
        precondition(budget.usedPercent == 75 && budget.showsProgress)
        let empty = try OpenAIProvider.costMetrics([], budget: nil)[0]
        precondition(empty.value == nil && !empty.showsProgress)
        let emptyBudget = try OpenAIProvider.costMetrics([], budget: 200)[0]
        precondition(emptyBudget.value == nil && !emptyBudget.showsProgress)
        let reported = try OpenAIProvider.costMetrics([.init(amount: .init(value: 4.93, currency: "usd"))], budget: 200)[0]
        precondition(abs(reported.remainingPercent - 97.535) < 0.000001)
        precondition(Int(reported.remainingPercent.rounded()) == 98)
        let explicitZero = try OpenAIProvider.costMetrics([.init(amount: .init(value: 0, currency: "usd"))], budget: 200)[0]
        precondition(explicitZero.showsProgress && explicitZero.remainingPercent == 100)
        let tokens = try OpenAIProvider.decodePage(Data("""
        {"data":[{"results":[{"input_tokens":100,"output_tokens":20},{"input_tokens":50,"output_tokens":10}]}],"has_more":false}
        """.utf8), as: OpenAIProvider.Completion.self)
        let metrics = try OpenAIProvider.tokenMetrics(tokens.data.flatMap(\.results))
        precondition(metrics[0].value == .quantity(used: 150, limit: nil, remaining: nil, unit: "tokens"))
        precondition(metrics[1].value == .quantity(used: 30, limit: nil, remaining: nil, unit: "tokens"))
        for invalid in ["{}", "{\"data\":[],\"has_more\":null}", "{\"data\":[{\"results\":[{\"amount\":{\"value\":null,\"currency\":\"usd\"}}]}],\"has_more\":false}"] {
            do { _ = try OpenAIProvider.decodePage(Data(invalid.utf8), as: OpenAIProvider.Cost.self); preconditionFailure("Malformed cost report accepted") }
            catch is UsageError { }
        }
        do {
            _ = try OpenAIProvider.costMetrics([.init(amount: .init(value: 1, currency: "eur"))], budget: nil)
            preconditionFailure("Wrong currency accepted")
        } catch is UsageError { }
        do {
            _ = try OpenAIProvider.tokenMetrics([.init(input_tokens: Int64.max, output_tokens: 0), .init(input_tokens: 1, output_tokens: 0)])
            preconditionFailure("Token overflow accepted")
        } catch is UsageError { }
        let key = try OpenAIKeychain.validated("  sk-admin-fixture-only  ")
        precondition(key == "sk-admin-fixture-only")
        for invalid in ["", "sk-proj-fixture-only", "sk-admin-a\nb", "sk-admin- "] {
            do { _ = try OpenAIKeychain.validated(invalid); preconditionFailure("Invalid admin key accepted") }
            catch is UsageError { }
        }
        let now = ISO8601DateFormatter().date(from: "2026-12-01T00:01:00Z")!
        let interval = OpenAIProvider.monthInterval(now: now)
        precondition(ISO8601DateFormatter().string(from: interval.start) == "2026-12-01T00:00:00Z")
        precondition(ISO8601DateFormatter().string(from: interval.end) == "2027-01-01T00:00:00Z")
        precondition(ISO8601DateFormatter().string(from: OpenAIProvider.costQueryEnd(now: now)) == "2026-12-02T00:00:00Z")
        let monthEnd = ISO8601DateFormatter().date(from: "2026-12-31T23:59:59Z")!
        precondition(ISO8601DateFormatter().string(from: OpenAIProvider.costQueryEnd(now: monthEnd)) == "2027-01-01T00:00:00Z")
        let allowed = "https://api.openai.com/v1/organization/costs?start_time=1&limit=31&page=fixture"
        try ProviderHTTPClient.validateDestination(URLRequest(url: URL(string: allowed)!), provider: .openai)
        for url in [allowed.replacingOccurrences(of: "api.openai.com", with: "other.example"),
                    allowed + "&redirect=external", allowed + "&limit=2",
                    "https://api.openai.com/v1/responses?start_time=1",
                    "http://api.openai.com/v1/organization/costs"] {
            do { try ProviderHTTPClient.validateDestination(URLRequest(url: URL(string: url)!), provider: .openai); preconditionFailure("Unsafe OpenAI destination accepted") }
            catch is UsageError { }
        }
        for status in [401, 403] {
            do { try ProviderHTTPClient.validateStatus(status, provider: .openai); preconditionFailure("Auth error accepted") }
            catch let error as UsageError { precondition(error.requiresSignIn) }
        }
    }

    private static func devinCoversPlanBillingModels() throws {
        func snapshot(_ name: String, _ fields: [String: Any], info: [String: Any] = [:]) throws -> ProviderSnapshot {
            var info = info
            info["planName"] = name
            var plan = fields
            plan["planInfo"] = info
            let data = try JSONSerialization.data(withJSONObject: ["userStatus": ["planStatus": plan]])
            return try DevinProvider.map(data: data)
        }
        func quantity(_ metric: UsageMetric, used: Double?, limit: Double?, remaining: Double?, unit: String) {
            precondition(metric.value == .quantity(used: used, limit: limit, remaining: remaining, unit: unit))
        }
        let reset = 2_030_000_000.0
        let pro = try snapshot("Pro", ["dailyQuotaRemainingPercent": 100, "weeklyQuotaRemainingPercent": 25,
            "dailyQuotaResetAtUnix": String(Int(reset)), "weeklyQuotaResetAtUnix": reset + 86400,
            "overageBalanceMicros": "12505000", "acuConsumed": 2.5, "acuLimit": 10,
            "dollarsConsumed": 4.25, "dollarsLimit": 20], info: ["billingStrategy": "BILLING_STRATEGY_QUOTA"])
        precondition(pro.metrics.map(\.id) == ["daily", "weekly", "acu", "dollars", "overage_balance"])
        precondition(pro.metrics.map(\.usedPercent) == [0, 75, 25, 21.25, 0])
        quantity(pro.metrics.last!, used: nil, limit: nil, remaining: 12.505, unit: "USD")
        precondition(!pro.metrics.last!.showsProgress && pro.metrics.last!.deadlineAt == nil)
        let max = try snapshot("Max", ["weeklyQuotaRemainingPercent": 70],
            info: ["billingStrategy": 2, "hideDailyQuota": true])
        precondition(max.metrics.map(\.id) == ["weekly", "overage_balance"])
        precondition(max.metrics.first?.usedPercent == 30 && max.metrics.first?.deadlineAt == nil)
        let teams = try snapshot("Teams", ["overageBalanceMicros": "80000000", "dollarsConsumed": 15, "dollarsLimit": 100],
            info: ["isTeams": true, "billingStrategy": "BILLING_STRATEGY_QUOTA", "hideDailyQuota": true, "hideWeeklyQuota": true])
        precondition(teams.subscriptionCategory == .team && teams.metrics.map(\.id) == ["dollars", "overage_balance"])
        precondition(teams.metrics.last?.title == "共享按量余额" && teams.metrics.last?.group == .organizationShared)
        quantity(teams.metrics.last!, used: nil, limit: nil, remaining: 80, unit: "USD")
        let enterprise = try snapshot("Enterprise", ["acuConsumed": 125.5, "acuLimit": 500,
            "dollarsConsumed": 31.25, "dollarsLimit": 200], info: ["isEnterprise": true, "billingStrategy": 3])
        precondition(enterprise.subscriptionCategory == .enterprise && enterprise.metrics.map(\.id) == ["acu", "dollars"])
        let limited = try snapshot("Enterprise", ["acuLimit": 500, "dollarsLimit": 200], info: ["billingStrategy": 3])
        precondition(limited.metrics.allSatisfy { !$0.showsProgress })
        quantity(limited.metrics[0], used: nil, limit: 500, remaining: nil, unit: "ACU")
        let unlimited = try snapshot("Enterprise", ["acuConsumed": 12, "acuLimit": -1, "dollarsConsumed": 5, "dollarsLimit": -1], info: ["billingStrategy": 3])
        precondition(unlimited.metrics.allSatisfy { !$0.showsProgress && $0.title.contains("不限量") })
        quantity(unlimited.metrics[0], used: 12, limit: nil, remaining: nil, unit: "ACU")
        let credits = try snapshot("Enterprise", ["availablePromptCredits": 100000, "usedPromptCredits": 25025,
            "availableFlowCredits": 50000, "usedFlowCredits": 12500,
            "availableFlexCredits": 20000, "usedFlexCredits": 5025,
            "planStart": "2030-01-01T00:00:00Z", "planEnd": "2030-02-01T00:00:00Z"],
            info: ["isEnterprise": true, "billingStrategy": "BILLING_STRATEGY_CREDITS"])
        precondition(credits.metrics.map(\.id) == ["prompt_credits", "flow_credits", "add_on_credits"])
        quantity(credits.metrics[0], used: 250.25, limit: 1000, remaining: 749.75, unit: "Credits")
        quantity(credits.metrics[2], used: 50.25, limit: 200, remaining: 149.75, unit: "Credits")
        precondition(credits.metrics[0].usedPercent == 25.025)
        precondition(credits.metrics[0].deadlineAt == DateParsing.date(from: "2030-02-01T00:00:00Z"))
        precondition(credits.metrics[2].deadlineAt == nil && credits.metrics[2].windowDuration == nil)
        precondition(credits.metrics[2].group == .organizationShared)
        let legacyUnlimited = try snapshot("Enterprise", ["availablePromptCredits": -1, "usedPromptCredits": 100,
            "availableFlexCredits": 0], info: ["billingStrategy": 1])
        quantity(legacyUnlimited.metrics[0], used: 1, limit: nil, remaining: nil, unit: "Credits")
        precondition(!legacyUnlimited.metrics[0].showsProgress)
        let overLimit = try snapshot("Enterprise", ["availablePromptCredits": 100, "usedPromptCredits": 125], info: ["billingStrategy": 1])
        quantity(overLimit.metrics[0], used: 1.25, limit: 1, remaining: 0, unit: "Credits")
        precondition(overLimit.metrics[0].usedPercent == 125 && overLimit.metrics[0].clampedPercent == 100)
        let zeroes = try snapshot("Legacy", ["availablePromptCredits": 10000], info: ["billingStrategy": 1])
        quantity(zeroes.metrics[0], used: 0, limit: 100, remaining: 100, unit: "Credits")
        let free = try snapshot("Free", [:])
        precondition(free.subscriptionCategory == .freeTrial && free.metrics.isEmpty && free.note != nil)
        let unknown = try snapshot("Custom", [:])
        precondition(unknown.planName == "Custom" && unknown.metrics.isEmpty)
        let staleCredits = try snapshot("Pro", ["availablePromptCredits": 100, "usedPromptCredits": 50,
            "dailyQuotaRemainingPercent": 80], info: ["billingStrategy": 2, "hideWeeklyQuota": true])
        precondition(!staleCredits.metrics.contains { $0.id.contains("credits") })
        for original in [pro, max, teams, enterprise, limited, unlimited, credits, legacyUnlimited, free] {
            _ = try CloudUsageSnapshot(snapshot: original).encoded()
        }
        for fields: [String: Any] in [["acuConsumed": true], ["acuLimit": -2], ["dollarsConsumed": "NaN"],
            ["dollarsLimit": "inf"], ["overageBalanceMicros": false], ["availablePromptCredits": -2],
            ["weeklyQuotaRemainingPercent": "bad"], ["dailyQuotaResetAtUnix": -1], ["planEnd": "not-a-date"]] {
            do { _ = try snapshot("Test", fields, info: ["billingStrategy": 1]); preconditionFailure("Invalid Devin field accepted: \(fields.keys.sorted())") }
            catch is UsageError { }
        }
    }

    private static func clientProvidersMapUsage() throws {
        let data = Data("""
        {"is_available":true,"balance_infos":[
          {"currency":"CNY","total_balance":"110.25","granted_balance":"10.25","topped_up_balance":"100.00"},
          {"currency":"USD","total_balance":"0.00","granted_balance":"0.00","topped_up_balance":"0.00"}
        ]}
        """.utf8)
        let snapshot = try DeepSeekProvider.mapAPI(data: data)
        precondition(snapshot.metrics.count == 6 && snapshot.metrics.allSatisfy { !$0.showsProgress })
        precondition(snapshot.primaryMetric?.id == "balance_CNY")
        precondition(snapshot.widgetPrimaryMetric?.id == "balance_CNY")
        precondition(UsageMetricDisplayFormatter.compactValueText(snapshot.metrics[0]) == "¥110.25")
        precondition(UsageMetricDisplayFormatter.compactValueText(snapshot.metrics[3]) == "$0")
        let unavailable = try DeepSeekProvider.mapAPI(data: Data("""
        {"is_available":false,"balance_infos":[{"currency":"USD","total_balance":"0","granted_balance":"0","topped_up_balance":"0"}]}
        """.utf8))
        precondition(unavailable.note != nil && unavailable.metrics.count == 3)
        let devin = try DevinProvider.map(data: Data("""
        {"userStatus":{"planStatus":{"planInfo":{"planName":"Pro"},"dailyQuotaRemainingPercent":100,"weeklyQuotaRemainingPercent":27,"dailyQuotaResetAtUnix":"2030000000","weeklyQuotaResetAtUnix":"2030500000"}}}
        """.utf8))
        precondition(devin.subscriptionCategory == .individual && devin.planName == "Pro")
        precondition(devin.metrics.map(\.usedPercent) == [0, 73])
        precondition(devin.metrics.map(\.id) == ["daily", "weekly"])
        precondition(devin.metrics[1].deadlineAt == Date(timeIntervalSince1970: 2030500000))
        let exhausted = try DevinProvider.map(data: Data("""
        {"userStatus":{"planStatus":{"planInfo":{"planName":"Teams","isTeams":true,"hideDailyQuota":true},"dailyQuotaRemainingPercent":50,"dailyQuotaResetAtUnix":"2030000000","weeklyQuotaResetAtUnix":"2030500000"}}}
        """.utf8))
        precondition(exhausted.metrics.count == 1 && exhausted.primaryMetric?.usedPercent == 100)
        precondition(exhausted.subscriptionCategory == .team)
        let acu = try DevinProvider.map(data: Data("""
        {"userStatus":{"planStatus":{"planInfo":{"planName":"Enterprise","isEnterprise":true},"acuConsumed":12.5,"acuLimit":50}}}
        """.utf8))
        precondition(acu.primaryMetric?.usedPercent == 25 && acu.subscriptionCategory == .enterprise)
        let account = try DeepSeekProvider.mapAccount(data: Data("""
        {"code":0,"data":{"biz_code":0,"biz_data":{"normal_wallets":[{"currency":"CNY","balance":"100.25"}],"bonus_wallets":[{"currency":"CNY","balance":"10"}]}}}
        """.utf8))
        precondition(account.metrics.count == 2 && account.metrics.allSatisfy { !$0.showsProgress })
        precondition(account.metrics.map(\.id) == ["topped_up_CNY", "granted_CNY"])
        let cloud = String(decoding: try CloudUsageSnapshot(snapshot: account).encoded(), as: UTF8.self)
        precondition(!cloud.contains("apiKey") && !cloud.contains("token") && !cloud.contains("credentials"))
        for invalid in ["{}", "{\"is_available\":true,\"balance_infos\":[]}", "{\"is_available\":true,\"balance_infos\":[{\"currency\":\"USD\",\"total_balance\":\"nan\",\"granted_balance\":\"0\",\"topped_up_balance\":\"0\"}]}"] {
            do { _ = try DeepSeekProvider.mapAPI(data: Data(invalid.utf8)); preconditionFailure("Invalid balance accepted") }
            catch is UsageError { }
        }
        do {
            _ = try DevinProvider.map(data: Data("{\"userStatus\":{\"planStatus\":{\"planInfo\":{},\"dailyQuotaRemainingPercent\":101,\"dailyQuotaResetAtUnix\":2030000000}}}".utf8))
            preconditionFailure("Invalid Devin quota accepted")
        } catch is UsageError { }
        do {
            _ = try DeepSeekProvider.mapAccount(data: Data("{\"code\":40003}".utf8))
            preconditionFailure("Expired Harness login accepted")
        } catch let error as UsageError { precondition(error.requiresSignIn) }
    }

    private static func clientProvidersValidateCredentialsAndRequests() throws {
        let yaml = """
        version: 1
        records:
          client-connection/browser-session:
            kind: grant
            payload:
              version: 1
              secret: unrelated-fixture
        refs:
          OPENAI_API_KEY: unrelated-fixture
          DEEPSEEK_API_KEY: 'fixture-key'
        """
        let parsedKey = try DeepSeekProvider.parse(document: yaml)
        precondition(parsedKey == .apiKey("fixture-key"))
        let grant = """
        version: 1
        records:
          deepseek-account-platform/default:
            kind: grant
            payload:
              version: 1
              token: "fixture-account-token"
              issuer: https://platform.deepseek.com
        refs:
          DEEPSEEK_API_KEY: fallback-fixture
        """
        let parsedGrant = try DeepSeekProvider.parse(document: grant)
        precondition(parsedGrant == .accountToken("fixture-account-token"))
        for invalid in [yaml.replacingOccurrences(of: "version: 1", with: "version: 9"),
                        yaml + "  DEEPSEEK_API_KEY: duplicate\n",
                        grant.replacingOccurrences(of: "https://platform.deepseek.com", with: "https://other.example"),
                        "version: 1\nrefs:\n  DEEPSEEK_API_KEY: |\n    block\n"] {
            do { _ = try DeepSeekProvider.parse(document: invalid); preconditionFailure("Unsafe credentials accepted") }
            catch is UsageError { }
        }
        let request = try DevinProvider.request(apiKey: "fixture-secret", version: "1.2.3")
        try ProviderHTTPClient.validateDestination(request, provider: .devin)
        precondition(request.value(forHTTPHeaderField: "X-Api-Key") == "fixture-secret")
        precondition(!request.url!.absoluteString.contains("fixture-secret"))
        let body = try JSONSerialization.jsonObject(with: request.httpBody!) as! [String: Any]
        precondition(body.dictionary("metadata")?["ideName"] as? String == "windsurf")
        var invalidRequest = request
        invalidRequest.url = URL(string: "https://other.example/exa.seat_management_pb.SeatManagementService/GetUserStatus")!
        do { try ProviderHTTPClient.validateDestination(invalidRequest, provider: .devin); preconditionFailure("External credential destination accepted") }
        catch is UsageError { }
        for status in [301, 401, 403, 429, 500] {
            do { try ProviderHTTPClient.validateStatus(status, provider: .devin); preconditionFailure("HTTP error accepted") }
            catch let error as UsageError { precondition(error.requiresSignIn == (status == 401)) }
        }
    }

    private static func cursorCachesCredentials() async throws {
        let encrypted = "cursor-safe-storage:v1:djEwJLNOsxGboBLJL/oIMN4YkptVYFS59+ZUz0KktjwmOXo="
        let initial = CursorStoredAuth(accessToken: encrypted, refreshToken: encrypted, sessionAccountId: "account-a")
        let fixture = CursorCredentialFixture(initial)
        let store = CursorCredentialStore(readStored: { try fixture.read() }, readPassword: { try fixture.password() })
        let first = try await store.load()
        precondition(first.accessToken == "fixture.header.signature")
        precondition(fixture.passwordReads == 1, "Both encrypted tokens share one Keychain read")
        for _ in 0..<3 {
            let cached = try await store.load()
            precondition(cached == first)
        }
        precondition(fixture.passwordReads == 1, "Ordinary refreshes must not access Keychain")
        fixture.denyStoredRead = true
        do {
            _ = try await store.load()
            preconditionFailure("Unavailable database must fail without using cached credentials")
        } catch let error as UsageError { precondition(!error.requiresSignIn) }
        fixture.denyStoredRead = false
        let afterDatabaseRecovery = try await store.load()
        precondition(afterDatabaseRecovery == first && fixture.passwordReads == 1)
        await store.useRefreshedAccessToken("renewed-access", for: first)
        let renewed = try await store.load()
        precondition(renewed.accessToken == "renewed-access")
        precondition(fixture.passwordReads == 1)
        let reloaded = try await store.load(forceReload: true)
        precondition(reloaded == first)
        precondition(fixture.passwordReads == 2, "Authentication failure must reload Keychain")
        fixture.set(CursorStoredAuth(accessToken: encrypted, refreshToken: "rotated-refresh", sessionAccountId: "account-a"))
        let rotated = try await store.load()
        precondition(rotated.refreshToken == "rotated-refresh" && fixture.passwordReads == 3)
        fixture.set(CursorStoredAuth(accessToken: encrypted, refreshToken: "rotated-refresh", sessionAccountId: "account-b"))
        let switched = try await store.load()
        precondition(switched.sessionAccountId == "account-b" && fixture.passwordReads == 4)
        await store.useRefreshedAccessToken("old-account-token", for: first)
        let stillSwitched = try await store.load()
        precondition(stillSwitched == switched, "Stale refresh must not overwrite another account")
        fixture.set(CursorStoredAuth(accessToken: nil, refreshToken: nil, sessionAccountId: nil))
        do {
            _ = try await store.load()
            preconditionFailure("Signed-out account reused cached credentials")
        } catch let error as UsageError { precondition(error.requiresSignIn) }
        precondition(fixture.passwordReads == 4, "Logout must not access Keychain")
        fixture.set(initial)
        fixture.denyPassword = true
        do {
            _ = try await store.load()
            preconditionFailure("Keychain denial reused old credentials")
        } catch let error as UsageError { precondition(!error.requiresSignIn) }
        fixture.denyPassword = false
        let afterDenial = try await store.load()
        precondition(afterDenial == first && fixture.passwordReads == 6)
        let afterRetry = try await store.load()
        precondition(afterRetry == first && fixture.passwordReads == 6)
        fixture.set(CursorStoredAuth(accessToken: "new-access", refreshToken: "new-refresh", sessionAccountId: "account-c"))
        let plaintext = try await store.load()
        precondition(plaintext.accessToken == "new-access" && fixture.passwordReads == 6)
    }

    private static func cursorDecodesEncryptedCredentials() throws {
        let plain = try CursorCredentialCodec.decode("legacy.token.value") {
            preconditionFailure("Plaintext credentials must not access Keychain")
        }
        precondition(plain == "legacy.token.value")
        // Independently generated with OpenSSL AES-128-CBC and PBKDF2-SHA1.
        let encrypted = "cursor-safe-storage:v1:djEwJLNOsxGboBLJL/oIMN4YkptVYFS59+ZUz0KktjwmOXo="
        let decoded = try CursorCredentialCodec.decode(encrypted) { Data("fixture-password".utf8) }
        precondition(decoded == "fixture.header.signature")
        for malformed in ["cursor-safe-storage:v2:unknown", "cursor-safe-storage:v1:???",
                          "cursor-safe-storage:v1:djEwAA=="] {
            do {
                _ = try CursorCredentialCodec.decode(malformed) {
                    preconditionFailure("Invalid envelopes must not access Keychain")
                }
                preconditionFailure("Malformed ciphertext was accepted")
            } catch let error as UsageError {
                if case .invalidResponse = error {} else { preconditionFailure("Incorrect format error") }
            }
        }
        do {
            _ = try CursorCredentialCodec.decode(encrypted) { Data("wrong-password".utf8) }
            preconditionFailure("Wrong key was accepted")
        } catch let error as UsageError {
            precondition(!error.requiresSignIn)
        }
    }

    private static func codexSelectsWeeklyWindow() throws {
        let envelope: [String: Any] = [
            "result": [
                "rateLimits": [
                    "planType": "pro",
                    "primary": [
                        "usedPercent": 18,
                        "windowDurationMins": 300,
                        "resetsAt": 1_800_000_000
                    ],
                    "secondary": [
                        "usedPercent": 42,
                        "windowDurationMins": 10_080,
                        "resetsAt": 1_800_100_000
                    ]
                ]
            ]
        ]
        let snapshot = try CodexProvider.map(envelope)
        precondition(snapshot.primaryMetric?.usedPercent == 42)
        precondition(snapshot.primaryMetric?.windowDuration == 7 * 24 * 60 * 60)
        precondition(snapshot.metrics.map(\.id) == ["weekly", "session"])
        precondition(snapshot.metrics.allSatisfy { $0.group == .included })
        precondition(snapshot.planName == "Pro")
    }

    private static func codexMapsWorkspaceLimits() throws {
        let envelope: [String: Any] = [
            "result": [
                "rateLimits": [
                    "planType": "business",
                    "primary": [
                        "usedPercent": 20,
                        "windowDurationMins": 43_200,
                        "resetsAt": 1_900_000_000
                    ],
                    "individualLimit": [
                        "limit": 25_000,
                        "used": 8_000,
                        "remainingPercent": 68,
                        "resetsAt": 1_900_000_000
                    ],
                    "credits": [
                        "hasCredits": true,
                        "unlimited": false,
                        "balance": "1200.5"
                    ]
                ]
            ]
        ]
        let snapshot = try CodexProvider.map(envelope)
        precondition(snapshot.planName == "Business")
        precondition(snapshot.metrics.map(\.id) == [
            "window_43200", "individual_limit", "workspace_credits"
        ])
        precondition(snapshot.metrics[0].title == "30 天额度")
        precondition(snapshot.metrics[1].usedPercent == 32)
        precondition(snapshot.metrics[1].group == .credits)
        precondition(snapshot.metrics[2].showsProgress == false)
        guard case .quantity(_, _, let balance, _) = snapshot.metrics[2].value else {
            preconditionFailure("Expected workspace credits quantity")
        }
        precondition(balance == 1200.5)
    }

    private static func menuBarFallsBackToCredits() throws {
        var bucket: [String: Any] = [
            "primary": ["usedPercent": 100, "windowDurationMins": 300],
            "secondary": ["usedPercent": 33, "windowDurationMins": 10_080],
            "individualLimit": ["limit": 12_500, "used": 746.63, "remainingPercent": 94]
        ]
        func codex() throws -> ProviderSnapshot {
            try CodexProvider.map(["result": ["rateLimits": bucket]])
        }
        func checkBalance(_ snapshot: ProviderSnapshot, _ amount: Double) {
            for mode in [MenuBarValue.remaining, .used] {
                guard let metric = mode.metric(for: snapshot) else { preconditionFailure() }
                precondition(!metric.showsProgress && abs((metric.remainingAmount ?? -1) - amount) < 0.00001)
                let number = (mode == .used ? 746.63 : amount).formatted(.number.locale(L10n.locale).precision(.fractionLength(0...2)))
                precondition(mode.text(for: metric) == number)
                precondition(metric.usedQuantity == 746.63)
            }
        }
        try checkBalance(codex(), 11_753.37)
        bucket["credits"] = ["hasCredits": true, "balance": "25000"]
        try checkBalance(codex(), 11_753.37)
        bucket["credits"] = ["hasCredits": true, "balance": "120.5"]
        try checkBalance(codex(), 120.5)
        bucket["primary"] = ["usedPercent": 100, "windowDurationMins": 10_080]
        bucket["secondary"] = ["usedPercent": 33, "windowDurationMins": 300]
        try checkBalance(codex(), 120.5)
        bucket["credits"] = ["hasCredits": true, "balance": "0"]
        let empty = try codex()
        precondition(empty.menuBarDisplayText == "0%")
        bucket.removeValue(forKey: "credits")
        bucket["spendControlReached"] = true
        let blocked = try codex()
        precondition(blocked.menuBarDisplayText == "0%")
        bucket["spendControlReached"] = false
        bucket["primary"] = ["usedPercent": 40, "windowDurationMins": 10_080]
        let restored = try codex()
        precondition(restored.menuBarDisplayText == "60%")
    }

    private static func usageErrorsIdentifySignInFailures() {
        precondition(UsageError.notSignedIn("login").requiresSignIn)
        precondition(!UsageError.requestFailed("network").requiresSignIn)
    }

    private static func codexIdentifiesSignInFailures() {
        let authFailure = CodexProvider.requestFailure(message: "Login required")
        precondition(authFailure.requiresSignIn)
        let networkFailure = CodexProvider.requestFailure(message: "Connection reset")
        precondition(!networkFailure.requiresSignIn)
    }

    private static func providerArchiveRoundTripsKnownProviders() {
        let decoded = ProviderArchive.decode(["qoder", "codex", "gemini", "antigravity", "removed-provider"])
        precondition(decoded == Set([.codex, .antigravity, .qoder]))
        precondition(ProviderArchive.encode(decoded) == ["codex", "antigravity", "qoder"])
    }

    private static func cloudSnapshotContainsOnlyDisplayData() throws {
        let fetchedAt = Date(timeIntervalSince1970: 1_900_000_000)
        let source = ProviderSnapshot(
            provider: .cursor,
            planName: "Pro",
            metrics: [UsageMetric(
                id: "total",
                title: "套餐总用量",
                usedPercent: 25,
                deadlineAt: fetchedAt.addingTimeInterval(86_400),
                group: .included,
                value: .usd(usedCents: 2500, limitCents: 10_000)
            )],
            fetchedAt: fetchedAt,
            note: "raw-token-must-not-sync",
            subscriptionCategory: .individual
        )
        let snapshot = CloudUsageSnapshot(snapshot: source)
        let data = try snapshot.encoded()
        let encoded = String(decoding: data, as: UTF8.self)
        precondition(!encoded.contains("raw-token-must-not-sync"))

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        let decoded = try decoder.decode(CloudUsageSnapshot.self, from: data)
        precondition(decoded == snapshot)
        precondition(decoded.provider == "cursor")
        precondition(decoded.metrics.first?.usedPercent == 25)
    }

    private static func sharedUsageSnapshotRoundTripsDisplayData() throws {
        let snapshot = SharedUsageSnapshot(
            providers: [
                SharedUsageProvider(
                    id: "codex",
                    title: "Codex",
                    planName: "Pro",
                    metricTitle: "5 小时额度",
                    remainingPercent: 64,
                    isStale: false,
                    metrics: [
                        SharedUsageMetric(
                            id: "weekly",
                            title: "周额度",
                            groupTitle: "套餐额度",
                            usedPercent: 36,
                            remainingPercent: 64,
                            deadlineText: "4 天后重置",
                            valueText: nil,
                            suggestedUsedPercent: 43,
                            showsProgress: true,
                            isPrimary: true
                        ),
                        SharedUsageMetric(
                            id: "session",
                            title: "5 小时额度",
                            groupTitle: "套餐额度",
                            usedPercent: 18,
                            remainingPercent: 82,
                            deadlineText: "2 小时后重置",
                            valueText: nil,
                            suggestedUsedPercent: 40,
                            showsProgress: true,
                            isPrimary: false
                        )
                    ]
                ),
                SharedUsageProvider(
                    id: "cursor",
                    title: "Grok Build",
                    planName: nil,
                    metricTitle: "套餐内用量",
                    remainingPercent: 38,
                    isStale: true
                )
            ],
            updatedAt: Date(timeIntervalSince1970: 1_900_000_000),
            isRefreshing: false
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(SharedUsageSnapshot.self, from: data)
        precondition(decoded == snapshot)
        precondition(decoded.lowestRemainingPercent == 38)
        precondition(decoded.providers[0].primaryMetric?.title == "周额度")
        precondition(decoded.providers[0].primaryMetric?.usedPercent == 36)
        precondition(decoded.providers[0].primaryMetric?.deadlineText == "4 天后重置")
        precondition(decoded.providers[0].displayMetrics.map(\.id) == [
            "weekly", "session"
        ])
        let encoded = String(decoding: data, as: UTF8.self)
        precondition(!encoded.localizedCaseInsensitiveContains("token"))
        precondition(!encoded.localizedCaseInsensitiveContains("cookie"))
    }

    private static func sharedUsageSnapshotResolvesLocalWidgetContainer() {
        let homeDirectory = URL(fileURLWithPath: "/Users/example", isDirectory: true)
        let url = SharedUsageSnapshotStore.localWidgetContainerSnapshotURL(
            homeDirectory: homeDirectory,
            hostBundleIdentifier: "com.example.CodeUsage"
        )
        precondition(url?.path == "/Users/example/Library/Containers/com.example.CodeUsage.widgets/Data/Library/Application Support/CodeUsage/widget-snapshot-v1.json")
        precondition(SharedUsageSnapshotStore.localWidgetContainerSnapshotURL(
            homeDirectory: homeDirectory,
            hostBundleIdentifier: "com.example.CodeUsage.widgets"
        ) == nil)
        precondition(SharedUsageSnapshotStore.localWidgetContainerSnapshotURL(
            homeDirectory: homeDirectory,
            hostBundleIdentifier: nil
        ) == nil)
    }

    private static func sharedUsageSnapshotMirrorsLocalWidgetAlongsideAppGroup() {
        let homeDirectory = URL(fileURLWithPath: "/Users/example", isDirectory: true)
        let groupContainerURL = homeDirectory
            .appendingPathComponent("Library/Group Containers", isDirectory: true)
            .appendingPathComponent("group.com.example.CodeUsage", isDirectory: true)
        let urls = SharedUsageSnapshotStore.resolvedWritableSnapshotURLs(
            homeDirectory: homeDirectory,
            groupContainerURL: groupContainerURL,
            hostBundleIdentifier: "com.example.CodeUsage",
            localFallbackEnabled: true
        )
        precondition(urls.contains(
            groupContainerURL.appendingPathComponent("widget-snapshot-v1.json")
        ))
        precondition(urls.contains(URL(fileURLWithPath: "/Users/example/Library/Containers/com.example.CodeUsage.widgets/Data/Library/Application Support/CodeUsage/widget-snapshot-v1.json")))
    }

    private static func sharedUsageSnapshotReadsHostSupportFromSandbox() {
        let sandboxHome = URL(
            fileURLWithPath: "/Users/example/Library/Containers/com.example.CodeUsage.widgets/Data",
            isDirectory: true
        )
        let accountHome = URL(fileURLWithPath: "/Users/example", isDirectory: true)
        let urls = SharedUsageSnapshotStore.resolvedReadableSnapshotURLs(
            homeDirectory: sandboxHome,
            userAccountHomeDirectory: accountHome,
            groupContainerURL: nil,
            localFallbackEnabled: true
        )
        precondition(urls.first?.path == "/Users/example/Library/Containers/com.example.CodeUsage.widgets/Data/Library/Application Support/CodeUsage/widget-snapshot-v1.json")
        precondition(urls.contains(URL(fileURLWithPath: "/Users/example/Library/Containers/com.example.CodeUsage.widgets/Data/Library/Application Support/CodeUsage/widget-snapshot-v1.json")))
        precondition(urls.contains(URL(fileURLWithPath: "/Users/example/Library/Application Support/CodeUsage/widget-snapshot-v1.json")))
    }

    private static func sharedUsageSnapshotUsesOnlyAppGroupInProduction() {
        let homeDirectory = URL(fileURLWithPath: "/Users/example", isDirectory: true)
        let groupContainerURL = homeDirectory
            .appendingPathComponent("Library/Group Containers", isDirectory: true)
            .appendingPathComponent("group.com.example.CodeUsage", isDirectory: true)
        let readURLs = SharedUsageSnapshotStore.resolvedReadableSnapshotURLs(
            homeDirectory: homeDirectory,
            userAccountHomeDirectory: homeDirectory,
            groupContainerURL: groupContainerURL,
            localFallbackEnabled: false
        )
        let writeURLs = SharedUsageSnapshotStore.resolvedWritableSnapshotURLs(
            homeDirectory: homeDirectory,
            groupContainerURL: groupContainerURL,
            hostBundleIdentifier: "com.example.CodeUsage",
            localFallbackEnabled: false
        )
        let expected = [groupContainerURL.appendingPathComponent(
            "widget-snapshot-v1.json"
        )]
        precondition(readURLs == expected)
        precondition(writeURLs == expected)
    }

    private static func cursorMapsReportedMetrics() throws {
        let usage = """
        {
          "enabled": true,
          "billingCycleStart": "2029-12-01T00:00:00Z",
          "billingCycleEnd": "2030-01-01T00:00:00Z",
          "planUsage": {
            "totalPercentUsed": 23.5,
            "autoPercentUsed": 10,
            "apiPercentUsed": 31
          }
        }
        """.data(using: .utf8)!
        let snapshot = try CursorProvider.map(usageData: usage)
        precondition(snapshot.metrics.map(\.id) == ["total", "auto", "api"])
        precondition(snapshot.metrics[0].usedPercent == 23.5)
        precondition(snapshot.metrics[0].windowDuration == 31 * 24 * 60 * 60)
        precondition(snapshot.metrics.allSatisfy { $0.group == .included })
    }

    private static func cursorPreservesOriginalBillingFields() throws {
        let usage = """
        {
          "enabled": true,
          "planUsage": {
            "limit": 2000,
            "includedSpend": 2000,
            "totalPercentUsed": 97.225
          },
          "spendLimitUsage": {
            "individualUsed": 350,
            "individualLimit": 1000,
            "limitType": "team"
          }
        }
        """.data(using: .utf8)!
        let summary = """
        {"individualUsage":{"plan":{"used":2000,"limit":2000},
                            "onDemand":{"used":0,"limit":5000}}}
        """.data(using: .utf8)!
        let snapshot = try CursorProvider.map(
            usageData: usage,
            personalSummaryData: summary
        )
        let total = snapshot.metrics.first { $0.id == "total" }!
        precondition(total.usedPercent == 97.225 && total.value == nil)
        let personal = snapshot.metrics.first { $0.id == "on_demand_personal" }!
        precondition(personal.usedPercent == 35)
        guard case .usd(let used, let limit) = personal.value else {
            preconditionFailure("Expected original personal spend")
        }
        precondition(used == 350 && limit == 1000)
    }

    private static func cursorCalculatesTotalWhenMissing() throws {
        let usage = """
        {
          "enabled": true,
          "billingCycleEnd": "2030-01-01T00:00:00Z",
          "planUsage": {"limit": 10000, "includedSpend": 2500, "totalSpend": 8000}
        }
        """.data(using: .utf8)!
        let snapshot = try CursorProvider.map(usageData: usage)
        precondition(snapshot.primaryMetric?.usedPercent == 25)
        precondition(snapshot.primaryMetric?.windowDuration == nil)
    }

    private static func cursorUsesPersonalSummaryWhenTeamOmitsIndividualSpend() throws {
        let usage = """
        {
          "enabled": true,
          "planUsage": {
            "limit": 2000,
            "includedSpend": 2000,
            "totalSpend": 7778,
            "totalPercentUsed": 97.225,
            "apiPercentUsed": 97.225
          },
          "spendLimitUsage": {
            "pooledLimit": "45800000",
            "pooledUsed": 1243372,
            "limitType": "team"
          }
        }
        """.data(using: .utf8)!
        let summary = """
        {
          "individualUsage": {
            "plan": {"used": 2000, "limit": 2000, "remaining": 0},
            "onDemand": {"enabled": true, "used": 0, "limit": null}
          }
        }
        """.data(using: .utf8)!
        let snapshot = try CursorProvider.map(
            usageData: usage,
            personalSummaryData: summary
        )
        let total = snapshot.metrics.first { $0.id == "total" }!
        precondition(total.usedPercent == 100)
        guard case .usd(let includedUsed, let includedLimit) = total.value else {
            preconditionFailure("Expected personal plan amount")
        }
        precondition(includedUsed == 2000 && includedLimit == 2000)
        precondition(snapshot.metrics.contains { $0.id == "auto" } == false)
        precondition(snapshot.metrics.first { $0.id == "api" }?.title == "第三方模型（API）")
        precondition(snapshot.metrics.first { $0.id == "api" }?.usedPercent == 97.225)
        let personal = snapshot.metrics.first { $0.id == "on_demand_personal" }!
        precondition(personal.title == "我的消费")
        precondition(personal.showsProgress == false)
        guard case .usd(let used, let limit) = personal.value else {
            preconditionFailure("Expected personal USD usage")
        }
        precondition(used == 0 && limit == nil)
        precondition(snapshot.metrics.contains { $0.id == "on_demand_team" })
        precondition(snapshot.metrics.first { $0.id == "on_demand_team" }?
            .suggestedUsedPercent() == nil)

        let withoutSummary = try CursorProvider.map(usageData: usage)
        precondition(withoutSummary.metrics.contains { $0.id == "on_demand_personal" } == false)
    }

    private static func cursorMapsOnDemandUsage() throws {
        let usage = """
        {
          "enabled": true,
          "billingCycleStart": "2029-12-01T00:00:00Z",
          "billingCycleEnd": "2030-01-01T00:00:00Z",
          "planUsage": {
            "totalPercentUsed": 28,
            "autoPercentUsed": 14.2,
            "apiPercentUsed": 100
          },
          "spendLimitUsage": {
            "individualUsed": 3020,
            "pooledLimit": 31550000,
            "pooledUsed": 1328490,
            "limitType": "team"
          }
        }
        """.data(using: .utf8)!
        let snapshot = try CursorProvider.map(
            usageData: usage,
            individualLimitCents: 50_000
        )
        precondition(snapshot.metrics.map(\.id) == [
            "total", "auto", "api", "on_demand_personal", "on_demand_team"
        ])
        let personal = snapshot.metrics[3]
        let team = snapshot.metrics[4]
        precondition(abs(personal.usedPercent - 6.04) < 0.000_001)
        precondition(abs(team.usedPercent - 4.210744849445325) < 0.000_001)
        precondition(personal.group == .onDemand && team.group == .onDemand)
        precondition(personal.title == "我的消费")
        precondition(team.title == "团队总消费")
        precondition(snapshot.subscriptionCategory == .team)
        precondition(personal.allowsLimitEditing)
        precondition(snapshot.primaryMetric?.id == "on_demand_personal")
        precondition(snapshot.widgetPrimaryMetric?.id == "total")
        guard case .usd(let used, let limit) = personal.value else {
            preconditionFailure("Expected personal USD usage")
        }
        precondition(used == 3020 && limit == 50_000)
    }

    private static func cursorPrefersProviderIndividualLimit() throws {
        let usage = """
        {
          "enabled": true,
          "planUsage": {"totalPercentUsed": 28},
          "spendLimitUsage": {"individualUsed": 3020, "individualLimit": 10000}
        }
        """.data(using: .utf8)!
        let snapshot = try CursorProvider.map(
            usageData: usage,
            individualLimitCents: 50_000
        )
        let personal = snapshot.metrics.first { $0.id == "on_demand_personal" }!
        precondition(abs(personal.usedPercent - 30.2) < 0.000_001)
        precondition(personal.allowsLimitEditing == false)
        guard case .usd(_, let limit) = personal.value else {
            preconditionFailure("Expected personal USD usage")
        }
        precondition(limit == 10_000)
    }

    private static func cursorKeepsSpendWithoutIndividualLimit() throws {
        let usage = """
        {
          "enabled": true,
          "planUsage": {"totalPercentUsed": 28},
          "spendLimitUsage": {"individualUsed": 3020}
        }
        """.data(using: .utf8)!
        let snapshot = try CursorProvider.map(usageData: usage)
        let personal = snapshot.metrics.first { $0.id == "on_demand_personal" }!
        precondition(personal.showsProgress == false)
        precondition(personal.allowsLimitEditing)
        precondition(snapshot.primaryMetric?.id == "total")
    }

    private static func cursorMapsSpendWithoutPlanUsage() throws {
        let usage = """
        {
          "enabled": true,
          "billingCycleEnd": "2030-01-01T00:00:00Z",
          "spendLimitUsage": {
            "individualUsed": 3020,
            "individualLimit": 10000,
            "pooledUsed": 125000,
            "pooledLimit": 500000
          }
        }
        """.data(using: .utf8)!
        let snapshot = try CursorProvider.map(usageData: usage)
        precondition(snapshot.metrics.map(\.id) == [
            "on_demand_personal", "on_demand_team"
        ])
        precondition(abs(snapshot.metrics[0].usedPercent - 30.2) < 0.000_001)
        precondition(snapshot.metrics[1].usedPercent == 25)
        precondition(snapshot.primaryMetric?.id == "on_demand_personal")
        precondition(snapshot.widgetPrimaryMetric?.id == "on_demand_personal")
    }

    private static func cursorLabelsPersonalAndTeamUsage() throws {
        let personalUsage = """
        {
          "enabled": true,
          "planUsage": {"totalPercentUsed": 28},
          "spendLimitUsage": {
            "individualUsed": 1240,
            "individualLimit": 5000,
            "limitType": "individual"
          }
        }
        """.data(using: .utf8)!
        let personalPlan = """
        {"planInfo":{"planName":"Pro"}}
        """.data(using: .utf8)!
        let personal = try CursorProvider.map(
            usageData: personalUsage,
            planData: personalPlan
        )
        precondition(personal.subscriptionCategory == .individual)
        precondition(
            personal.metrics.first { $0.id == "on_demand_personal" }?.title
                == "本期消费"
        )
        precondition(personal.metrics.contains { $0.id == "on_demand_team" } == false)

        let enterpriseUsage = """
        {
          "enabled": true,
          "planUsage": {"totalPercentUsed": 20},
          "spendLimitUsage": {
            "individualUsed": 1000,
            "individualLimit": 10000,
            "pooledUsed": 30000,
            "pooledLimit": 100000,
            "limitType": "team"
          }
        }
        """.data(using: .utf8)!
        let enterprisePlan = """
        {"planInfo":{"planName":"Enterprise"}}
        """.data(using: .utf8)!
        let enterprise = try CursorProvider.map(
            usageData: enterpriseUsage,
            planData: enterprisePlan
        )
        precondition(enterprise.subscriptionCategory == .enterprise)
        precondition(
            enterprise.metrics.first { $0.id == "on_demand_personal" }?.title
                == "我的消费"
        )
        precondition(
            enterprise.metrics.first { $0.id == "on_demand_team" }?.title
                == "组织总消费"
        )
    }

    private static func subscriptionSimulationBuildsFourCategories() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        for category in [
            SubscriptionCategory.freeTrial,
            .individual,
            .team,
            .enterprise
        ] {
            let states = SubscriptionSimulation.states(for: category, now: now)
            precondition(states.count == ProviderKind.allCases.count)
            precondition(states.values.allSatisfy {
                $0.snapshot?.subscriptionCategory == category
            })
        }

        let personalCursor = SubscriptionSimulation.states(
            for: .individual,
            now: now
        )[.cursor]?.snapshot
        precondition(personalCursor?.metrics.contains {
            $0.id == "on_demand_personal" && $0.title == "本期消费"
        } == true)
        precondition(personalCursor?.metrics.contains {
            $0.id == "on_demand_team"
        } == false)

        let teamCursor = SubscriptionSimulation.states(
            for: .team,
            now: now
        )[.cursor]?.snapshot
        precondition(teamCursor?.metrics.contains {
            $0.id == "on_demand_personal" && $0.title == "我的消费"
        } == true)
        precondition(teamCursor?.metrics.contains {
            $0.id == "on_demand_team" && $0.title == "团队总消费"
        } == true)

        precondition(SubscriptionSimulation.launchCategory(
            arguments: ["CodeUsage", "--subscription-simulation", "--subscription=team"],
            environment: [:]
        ) == .team)
        precondition(SubscriptionSimulation.launchCategory(
            arguments: ["CodeUsage"],
            environment: [:]
        ) == nil)
    }

    private static func claudeMapsWeeklyAndSessionWindows() throws {
        let usage = """
        {
          "seven_day": {
            "utilization": 37.5,
            "resets_at": "2030-01-07T00:00:00Z"
          },
          "five_hour": {
            "utilization": 12,
            "resets_at": "2030-01-01T05:00:00Z"
          }
        }
        """.data(using: .utf8)!
        let snapshot = try ClaudeCodeProvider.map(usageData: usage)
        precondition(snapshot.provider == .claude)
        precondition(snapshot.metrics.map(\.id) == ["weekly", "session"])
        precondition(snapshot.primaryMetric?.usedPercent == 37.5)
        precondition(snapshot.metrics[0].windowDuration == 7 * 24 * 60 * 60)
        precondition(snapshot.metrics[1].windowDuration == 5 * 60 * 60)
    }

    private static func antigravityMapsGroupedQuotaAndRuntime() throws {
        let data = Data("""
        {"response":{"groups":[{"displayName":"Gemini Models","buckets":[
          {"bucketId":"gemini-weekly","window":"weekly","remainingFraction":0.98,"resetTime":"2030-01-08T00:00:00Z"},
          {"bucketId":"gemini-5h","window":"5h","remainingFraction":0.95,"resetTime":"2030-01-01T05:00:00Z"}
        ]},{"displayName":"Claude and GPT models","buckets":[
          {"bucketId":"3p-weekly","window":"weekly","remainingFraction":1},
          {"bucketId":"3p-5h","window":"5h","remainingFraction":0}
        ]}]}}
        """.utf8)
        let snapshot = try AntigravityProvider.map(data: data, account: "fixture@example.com")
        precondition(snapshot.provider == .antigravity && snapshot.note == "fixture@example.com")
        precondition(snapshot.metrics.map(\.id) == ["gemini-5h", "gemini-weekly", "3p-5h", "3p-weekly"])
        precondition(abs(snapshot.metrics[0].usedPercent - 5) < 0.000001)
        precondition(snapshot.metrics[0].windowDuration == 18000 && snapshot.metrics[1].windowDuration == 604800)
        precondition(snapshot.metrics[0].deadlineAt == DateParsing.date(from: "2030-01-01T05:00:00Z"))
        precondition(snapshot.metrics[2].usedPercent == 100 && snapshot.metrics[3].usedPercent == 0)
        precondition(snapshot.metrics[3].deadlineAt == nil, "A full quota without a reset must not invent one")
        precondition(snapshot.primaryMetric?.id == "gemini-5h" && snapshot.widgetPrimaryMetric?.id == "gemini-5h")
        precondition(abs((snapshot.menuBarMetric?.remainingPercent ?? -1) - 95) < 0.000001)
        let exhaustedData = Data(String(decoding: data, as: UTF8.self)
            .replacingOccurrences(of: "\"remainingFraction\":0.98", with: "\"remainingFraction\":0")
            .replacingOccurrences(of: "\"remainingFraction\":1", with: "\"remainingFraction\":0").utf8)
        let exhausted = try AntigravityProvider.map(data: exhaustedData)
        precondition(exhausted.menuBarMetric?.remainingPercent == 0,
                     "Available short windows must not hide exhausted weekly quotas")
        let recoveredData = Data(String(decoding: exhaustedData, as: UTF8.self)
            .replacingOccurrences(of: "\"remainingFraction\":0,\"resetTime\":\"2030-01-08", with: "\"remainingFraction\":0.4,\"resetTime\":\"2030-01-08").utf8)
        let recovered = try AntigravityProvider.map(data: recoveredData)
        precondition(abs((recovered.menuBarMetric?.remainingPercent ?? -1) - 40) < 0.000001,
                     "A usable model pool must remain available when another is exhausted")
        let alternateData = Data(String(decoding: data, as: UTF8.self)
            .replacingOccurrences(of: "\"remainingFraction\":0.98", with: "\"remainingFraction\":0")
            .replacingOccurrences(of: "\"remainingFraction\":0}", with: "\"remainingFraction\":0.64}").utf8)
        let alternate = try AntigravityProvider.map(data: alternateData)
        precondition(abs((alternate.menuBarMetric?.remainingPercent ?? -1) - 64) < 0.000001)
        let cloud = String(decoding: try CloudUsageSnapshot(snapshot: snapshot).encoded(), as: UTF8.self)
        precondition(!cloud.contains("fixture@example.com") && !cloud.contains("csrf"))
        for fraction in ["null", "true", "-0.01", "1.01", "\"NaN\"", "\"0.5\""] {
            let invalid = Data("{\"response\":{\"groups\":[{\"displayName\":\"Gemini Models\",\"buckets\":[{\"bucketId\":\"gemini-5h\",\"window\":\"5h\",\"remainingFraction\":\(fraction)}]}]}}".utf8)
            do { _ = try AntigravityProvider.map(data: invalid); preconditionFailure("Invalid agy quota accepted") }
            catch is UsageError { }
        }
        for invalid in ["{}", "{\"response\":{}}", "{\"response\":{\"groups\":[]}}"] {
            do { _ = try AntigravityProvider.map(data: Data(invalid.utf8)); preconditionFailure("Missing agy quota accepted") }
            catch is UsageError { }
        }
        let startup = """
        I0000 server.go:1115] Language server listening on random port at 32100 for HTTP
        I0000 server_oauth.go:221] applyAuthResult: email=fixture@example.com, authMethod=consumer, quotaProject=
        """
        precondition(AntigravityProvider.runtime(from: startup) == .init(port: 32100, account: "fixture@example.com"))
        precondition(AntigravityProvider.runtime(from: startup.replacingOccurrences(of: "32100", with: "70000")) == nil)
        precondition(AntigravityProvider.runtime(from: "Language server listening on random port at 32100 for HTTP") == nil)
        precondition(AntigravityProvider.runtime(from: startup.replacingOccurrences(of: "for HTTP", with: "for HTTPS")) == nil)
        for port in [-1, 0, 65536] {
            do { _ = try AntigravityProvider.quotaRequest(port: port, csrf: "fixture-csrf"); preconditionFailure("Invalid local port accepted") }
            catch is UsageError { }
        }
        for csrf in ["", "fixture\r\nCookie: bad", "bad/token"] {
            do { _ = try AntigravityProvider.quotaRequest(port: 32100, csrf: csrf); preconditionFailure("Invalid CSRF accepted") }
            catch is UsageError { }
        }
        precondition(ProviderArchive.decode(["antigravity"]) == [.antigravity])
    }

    private static func antigravityQueriesOnlyLocalQuota() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [AGYQuotaProtocol.self]
        let provider = AntigravityProvider(session: URLSession(configuration: configuration))
        for status in [200, 302, 401, 403, 429, 500] {
            AGYQuotaProtocol.status = status
            do {
                let data = try await provider.readQuota(port: 32100, csrf: "fixture-csrf")
                precondition(status == 200 && data == Data("{}".utf8))
            } catch let error as UsageError {
                precondition(status != 200)
                precondition(error.requiresSignIn == (status == 401 || status == 403))
                precondition(!error.localizedDescription.contains("private-fixture-body"))
            }
        }
    }

    private static func kiroMapsPreciseCreditsAndExtras() throws {
        let usage = """
        {
          "nextDateReset": "2030-02-01T00:00:00Z",
          "subscriptionInfo": {"subscriptionTitle": "KIRO PRO+"},
          "usageBreakdownList": [
            {
              "resourceType": "AGENTIC_REQUEST",
              "displayNamePlural": "credits",
              "currentUsage": 123,
              "currentUsageWithPrecision": 123.45,
              "usageLimit": 1000,
              "usageLimitWithPrecision": 1000,
              "bonuses": [
                {"status": "ACTIVE", "currentUsage": 10, "usageLimit": 50}
              ],
              "overageCredits": [
                {"currentUsage": 5, "usageLimit": 100}
              ]
            }
          ]
        }
        """.data(using: .utf8)!
        let snapshot = try KiroProvider.map(usageData: usage)
        precondition(snapshot.provider == .kiro)
        precondition(snapshot.planName == "Pro+")
        precondition(snapshot.metrics.map(\.id) == ["credits", "add_on"])
        precondition(abs((snapshot.primaryMetric?.usedPercent ?? -1) - 12.345) < 0.0001)
        precondition(snapshot.primaryMetric?.windowDuration == 31 * 24 * 60 * 60)
        precondition(snapshot.note?.contains("Bonus 剩余 40") == true)
        precondition(abs((snapshot.menuBarMetric?.remainingAmount ?? -1) - 1011.55) < 0.000001)
        precondition(snapshot.metrics[1].group == .personalAddOn)
        guard case .quantity(let used, let limit, _, _) = snapshot.metrics[1].value else {
            preconditionFailure("Expected Kiro Add-on quantity")
        }
        precondition(used == 5 && limit == 100)
    }

    private static func kiroParsesCLIAuthRows() {
        let output = "kirocli:social:token|7B226163636573735F746F6B656E223A2274227D\n"
        let rows = KiroProvider.parseCLIAuthRows(output)
        precondition(rows.count == 1)
        precondition(rows[0].key == "kirocli:social:token")
        let object = try? JSONSerialization.jsonObject(with: rows[0].data) as? [String: String]
        precondition(object?["access_token"] == "t")
    }

    private static func kiroMergesRefreshedIDECredential() throws {
        let original = """
        {
          "accessToken": "old-access",
          "refreshToken": "old-refresh",
          "expiresAt": "2020-01-01T00:00:00Z",
          "profileArn": "old-profile",
          "provider": "Google",
          "authMethod": "social"
        }
        """.data(using: .utf8)!
        let response = """
        {
          "accessToken": "new-access",
          "refreshToken": "new-refresh",
          "profileArn": "new-profile",
          "expiresIn": 3600
        }
        """.data(using: .utf8)!
        let now = Date(timeIntervalSince1970: 2_000_000_000)
        let mergedData = try KiroProvider.mergedRefreshedCredentialData(
            originalData: original,
            responseData: response,
            now: now
        )
        let merged = try JSONSerialization.jsonObject(with: mergedData) as! [String: Any]
        precondition(merged["accessToken"] as? String == "new-access")
        precondition(merged["refreshToken"] as? String == "new-refresh")
        precondition(merged["profileArn"] as? String == "new-profile")
        precondition(merged["provider"] as? String == "Google")
        let expiry = DateParsing.date(from: merged["expiresAt"])
        precondition(expiry == now.addingTimeInterval(3600))
    }

    private static func kiroMergesRefreshedCLICredential() throws {
        let original = """
        {
          "access_token": "old-access",
          "refresh_token": "keep-refresh",
          "expires_at": "2020-01-01T00:00:00Z",
          "profile_arn": "profile",
          "provider": "google"
        }
        """.data(using: .utf8)!
        let response = """
        {
          "accessToken": "new-access",
          "expiresIn": "1800"
        }
        """.data(using: .utf8)!
        let now = Date(timeIntervalSince1970: 2_000_000_000)
        let mergedData = try KiroProvider.mergedRefreshedCredentialData(
            originalData: original,
            responseData: response,
            now: now
        )
        let merged = try JSONSerialization.jsonObject(with: mergedData) as! [String: Any]
        precondition(merged["access_token"] as? String == "new-access")
        precondition(merged["refresh_token"] as? String == "keep-refresh")
        precondition(merged["accessToken"] == nil)
        let expiry = DateParsing.date(from: merged["expires_at"])
        precondition(expiry == now.addingTimeInterval(1800))
    }

    private static func kiroRejectsMalformedRefreshResponse() throws {
        let original = """
        {"accessToken":"old","refreshToken":"refresh","expiresAt":"2020-01-01T00:00:00Z"}
        """.data(using: .utf8)!
        let response = """
        {"accessToken":"new"}
        """.data(using: .utf8)!
        do {
            _ = try KiroProvider.mergedRefreshedCredentialData(
                originalData: original,
                responseData: response
            )
            preconditionFailure("Kiro malformed refresh response should fail")
        } catch let error as UsageError {
            guard case .invalidResponse = error else {
                preconditionFailure("Unexpected Kiro refresh error: \(error)")
            }
        }
    }

    private static func kiroFallsBackToLegacyLimits() throws {
        let usage = """
        {
          "nextDateReset": 1896134400,
          "subscriptionInfo": {"subscriptionTitle": "Kiro Free"},
          "limits": [
            {"type": "CODE_COMPLETIONS", "currentUsage": 90, "totalUsageLimit": 100},
            {"type": "AGENTIC_REQUEST", "currentUsage": 12, "totalUsageLimit": 50, "percentUsed": 24}
          ]
        }
        """.data(using: .utf8)!
        let snapshot = try KiroProvider.map(usageData: usage)
        precondition(snapshot.planName == "Free")
        precondition(snapshot.primaryMetric?.usedPercent == 24)
        guard case .quantity(let used, let limit, _, _) = snapshot.primaryMetric?.value else {
            preconditionFailure("Expected Kiro credits quantity")
        }
        precondition(used == 12 && limit == 50)
    }

    private static func kiroRejectsMissingQuota() throws {
        let usage = "{\"subscriptionInfo\":{\"subscriptionTitle\":\"Kiro Pro\"}}"
            .data(using: .utf8)!
        do {
            _ = try KiroProvider.map(usageData: usage)
            preconditionFailure("Kiro missing quota should fail")
        } catch let error as UsageError {
            guard case .invalidResponse = error else {
                preconditionFailure("Unexpected Kiro error: \(error)")
            }
        }
    }

    private static func qoderMapsPlanAddOnAndSharedCredits() throws {
        let snapshot = try QoderProvider.map(usageObject: [
            "userType": "teams",
            "expiresAt": 1_893_456_000_000 as Double,
            "userQuota": [
                "total": 2_000,
                "used": 500,
                "remaining": 1_500,
                "percentage": 0.25,
                "unit": "credits"
            ],
            "addOnQuota": [
                "total": 1_500,
                "used": 150,
                "remaining": 1_350,
                "percentage": 0.10,
                "unit": "credits"
            ],
            "orgResourcePackage": [
                "cap": 2_000,
                "used": 10,
                "remaining": 1_990,
                "percentage": 0.005,
                "available": true,
                "unit": "credits"
            ]
        ], planObject: [
            "plan_tier_name": "Teams"
        ], percentageRepresentation: .ratio)
        precondition(snapshot.provider == .qoder)
        precondition(snapshot.planName == "Teams")
        precondition(snapshot.metrics.map(\.id) == ["included", "add_on", "shared"])
        precondition(snapshot.metrics.map(\.group) == [
            .included, .personalAddOn, .organizationShared
        ])
        precondition(snapshot.metrics[0].usedPercent == 25)
        precondition(snapshot.metrics[0].deadlineKind == .expiration)
        guard let qoderDeadline = snapshot.metrics[0].deadlineAt else {
            preconditionFailure("Expected Qoder Credits expiration")
        }
        precondition(snapshot.metrics[0].deadlineDescription(
            at: qoderDeadline.addingTimeInterval(-24 * 60 * 60)
        ) == "1 天后到期")
        precondition(snapshot.metrics[1].usedPercent == 10)
        precondition(snapshot.metrics[2].usedPercent == 0.5)
        precondition(snapshot.primaryMetric?.id == "included")
        guard case .quantity(let used, let limit, _, let unit) = snapshot.metrics[2].value else {
            preconditionFailure("Expected Qoder shared Credits quantity")
        }
        precondition(used == 10 && limit == 2_000 && unit == "credits")
    }

    private static func qoderPreservesCLISmallPercentages() throws {
        let halfPercent = try QoderProvider.map(usageObject: [
            "userQuota": [
                "total": 10_000,
                "used": 50,
                "remaining": 9_950,
                "percentage": 0.5,
                "unit": "credits"
            ]
        ], percentageRepresentation: .percent)
        precondition(halfPercent.primaryMetric?.usedPercent == 0.5)

        let onePercent = try QoderProvider.map(usageObject: [
            "userQuota": [
                "total": 10_000,
                "used": 100,
                "remaining": 9_900,
                "percentage": 1,
                "unit": "credits"
            ]
        ], percentageRepresentation: .percent)
        precondition(onePercent.primaryMetric?.usedPercent == 1)
    }

    private static func qoderRejectsNotificationFlood() throws {
        var descriptors: [Int32] = [-1, -1]
        precondition(socketpair(AF_UNIX, SOCK_STREAM, 0, &descriptors) == 0)
        defer {
            Darwin.close(descriptors[0])
            Darwin.close(descriptors[1])
        }

        var flood = Data()
        for index in 0..<32 {
            let body = try JSONSerialization.data(withJSONObject: [
                "jsonrpc": "2.0",
                "method": "test/notification/\(index)"
            ])
            flood.append(Data("Content-Length: \(body.count)\r\n\r\n".utf8))
            flood.append(body)
        }
        let written = flood.withUnsafeBytes { rawBuffer in
            Darwin.write(descriptors[1], rawBuffer.baseAddress, rawBuffer.count)
        }
        precondition(written == flood.count)

        do {
            _ = try QoderProvider.sendIDERequest(
                descriptor: descriptors[0],
                id: 99,
                method: "credit/usage",
                params: nil
            )
            preconditionFailure("Qoder notification flood should be rejected")
        } catch let error as UsageError {
            guard case .invalidResponse = error else {
                preconditionFailure("Unexpected Qoder notification flood error: \(error)")
            }
        }
    }

    private static func qoderRejectsUnsafeDiscoveryPermissions() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("codeusage-qoder-safety-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: false,
            attributes: [.posixPermissions: 0o700]
        )
        defer { try? FileManager.default.removeItem(at: directory) }

        let info = directory.appendingPathComponent(".info.json")
        let socket = directory.appendingPathComponent("qoder.sock")
        let payload = try JSONSerialization.data(withJSONObject: [
            "ipcServerPath": socket.path
        ])
        try payload.write(to: info)
        try FileManager.default.setAttributes([.posixPermissions: 0o666], ofItemAtPath: info.path)

        do {
            _ = try QoderProvider.validatedIDESocketPath(
                infoFile: info.path,
                expectedDirectory: directory.path
            )
            preconditionFailure("World-writable Qoder discovery file should be rejected")
        } catch let error as UsageError {
            guard case .invalidResponse = error else {
                preconditionFailure("Unexpected Qoder discovery error: \(error)")
            }
        }
    }

    private static func qoderInstallationRecognizesOverrides() {
        let explicitCLI = "/private/tmp/codeusage-test-qodercli"
        precondition(ProviderInstallation.isQoderInstalled(
            environment: ["QODERCLI_PATH": explicitCLI],
            fileExists: { _ in false },
            isExecutable: { $0 == explicitCLI }
        ))

        let cliHome = "/private/tmp/codeusage-test-qoder-home"
        precondition(ProviderInstallation.isQoderInstalled(
            environment: ["QODER_CLI_HOME": cliHome],
            fileExists: { _ in false },
            isExecutable: { $0 == "\(cliHome)/.qoder/local/qoder" }
        ))

        precondition(ProviderInstallation.isQoderInstalled(
            environment: [:],
            fileExists: {
                $0.hasSuffix("/Library/Application Support/Qoder/SharedClientCache/.info.json")
            },
            isExecutable: { _ in false }
        ))
    }

    private static func qoderBinarySelectionRejectsExecutableDirectories() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("codeusage-qoder-binary-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: false,
            attributes: [.posixPermissions: 0o700]
        )
        defer { try? FileManager.default.removeItem(at: directory) }

        let misleadingDirectory = directory.appendingPathComponent("qodercli", isDirectory: true)
        try FileManager.default.createDirectory(
            at: misleadingDirectory,
            withIntermediateDirectories: false,
            attributes: [.posixPermissions: 0o700]
        )
        let executable = directory.appendingPathComponent("qodercli-1.1.31", isDirectory: false)
        try Data("#!/bin/sh\nexit 0\n".utf8).write(to: executable, options: .atomic)
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o700],
            ofItemAtPath: executable.path
        )
        let symlink = directory.appendingPathComponent("qodercli-link", isDirectory: false)
        try FileManager.default.createSymbolicLink(
            atPath: symlink.path,
            withDestinationPath: executable.path
        )

        precondition(!ProcessUtils.isExecutableRegularFile(atPath: misleadingDirectory.path))
        precondition(ProcessUtils.isExecutableRegularFile(atPath: symlink.path))
        precondition(QoderProvider.firstExecutableBinary(in: [
            misleadingDirectory.path,
            symlink.path
        ]) == symlink.path)
    }

    private static func deadlineDescriptionsUseMinutesBelowOneHour() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let minuteCases: [(TimeInterval, String)] = [
            (1, "1 分钟"), (60, "1 分钟"), (61, "2 分钟"),
            (2_520, "42 分钟"), (3_540, "59 分钟"),
            (3_599, "60 分钟")
        ]
        let hourCases: [(TimeInterval, String)] = [
            (3_600, "1 小时"), (7_200, "2 小时"),
            (86_399, "23 小时"), (86_400, "1 天"),
            (90_000, "1 天 1 小时")
        ]
        let dayCases: [(TimeInterval, String)] = [
            (204_360, "2 天 8 小时"), (259_199, "2 天 23 小时"), (259_200, "3 天")
        ]
        for kind in [UsageMetric.DeadlineKind.reset, .expiration] {
            let action = kind == .reset ? "重置" : "到期"
            for (interval, duration) in minuteCases + hourCases + dayCases {
                let metric = UsageMetric(id: "countdown", title: "额度", usedPercent: 0,
                    deadlineAt: now.addingTimeInterval(interval), deadlineKind: kind)
                precondition(metric.deadlineDescription(at: now) == duration + "后" + action)
            }
            let past = UsageMetric(id: "past", title: "额度", usedPercent: 0,
                deadlineAt: now.addingTimeInterval(-1), deadlineKind: kind)
            precondition(past.deadlineDescription(at: now) == "即将" + action)
        }
    }

    private static func deadlineHoverShowsPreciseTime() {
        let now = DateParsing.date(from: "2030-01-01T00:00:00Z")!
        // 2 days, 3 hours, 4 minutes, and 1 second.
        let deadline = now.addingTimeInterval(183_841)
        let metric = UsageMetric(id: "weekly", title: "周额度", usedPercent: 0, deadlineAt: deadline)
        let utc = TimeZone(secondsFromGMT: 0)!
        precondition(metric.deadlineHelp(at: now, timeZone: utc)
            == "剩余 2 天 3 小时 5 分钟\n重置时间：2030-01-03 03:04")
        precondition(metric.deadlineHelp(at: now, timeZone: TimeZone(secondsFromGMT: 8 * 3_600)!)?
            .hasSuffix("2030-01-03 11:04") == true)
        precondition(metric.deadlineHelp(at: deadline.addingTimeInterval(1), timeZone: utc)
            == "剩余 0 天 0 小时 0 分钟\n重置时间：2030-01-03 03:04")
        let expiration = UsageMetric(id: "trial", title: "试用", usedPercent: 0,
                                     deadlineAt: deadline, deadlineKind: .expiration)
        precondition(expiration.deadlineHelp(at: deadline.addingTimeInterval(-1), timeZone: utc)
            == "剩余 0 天 0 小时 1 分钟\n到期时间：2030-01-03 03:04")
        let unknown = UsageMetric(id: "unknown", title: "额度", usedPercent: 0, deadlineAt: nil)
        precondition(unknown.deadlineHelp(at: now) == nil)
    }

    private static func providerIconsFitSameBox() {
        let assets = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Assets")
        for provider in ProviderKind.allCases {
            let url = assets.appendingPathComponent("provider-\(provider.rawValue).svg")
            guard let image = ProviderIconMetrics.icon(at: url) else { preconditionFailure(url.path) }
            precondition(image.isTemplate && image.size.width == image.size.height)
            guard let bounds = ProviderIconMetrics.visibleBounds(of: image, in: CGRect(origin: .zero, size: image.size))
            else { preconditionFailure("Empty icon: \(provider.rawValue)") }
            precondition(abs(max(bounds.width, bounds.height) - 80) <= 0.5)
            precondition(abs(bounds.midX - 50) <= 0.5 && abs(bounds.midY - 50) <= 0.5)
        }
    }

    private static func apiStatusBadgeHasTransparentLetters() {
        for width in [13, 20] {
            let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width * 2, pixelsHigh: 40,
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 32)!
            let context = NSGraphicsContext(bitmapImageRep: bitmap)!
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = context
            context.cgContext.scaleBy(x: 2, y: 2)
            let frame = CGRect(x: 0, y: 0, width: width, height: 20)
            context.cgContext.clear(frame)
            APIStatusIcon.draw(nil, in: frame)
            NSGraphicsContext.restoreGraphicsState()
            let pixels = bitmap.bitmapData!
            let center = (width - 10)..<(width + 10)
            let alpha = (29..<36).flatMap { row in
                center.map { pixels[row * bitmap.bytesPerRow + $0 * 4 + 3] }
            }
            precondition(alpha.contains { $0 < 32 } && alpha.contains { $0 > 220 })
            precondition(pixels[20 * bitmap.bytesPerRow + width * 4 + 3] == 0)
        }
    }

    private static func menuBarPreferencesRoundTrip() {
        let suite = "MenuBarTests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set("full", forKey: "presentation.menuBar.mode.v1")
        var prefs = MenuBarPreferences(defaults: defaults)
        precondition(prefs.showsLogo && prefs.showsIcons && prefs.showsValues && prefs.value == .remaining)
        for flags in 0..<8 {
            prefs.showsLogo = flags & 1 != 0
            prefs.showsIcons = flags & 2 != 0
            prefs.showsValues = flags & 4 != 0
            for value in [MenuBarValue.used, .remaining] {
                prefs.value = value
                prefs.save(to: defaults)
                let restored = MenuBarPreferences(defaults: defaults)
                precondition(restored == prefs)
                let expectedSize: CGFloat = prefs.showsIcons ? (prefs.showsLogo ? 13 : 20) : 0
                precondition(restored.toolIconSize == expectedSize)
            }
        }
        let quotas = [0.3, 35, 83].map {
            UsageMetric(id: "week", title: "Week", usedPercent: $0, deadlineAt: nil)
        }
        let balance = UsageMetric(id: "wallet", title: "Wallet", usedPercent: 0, deadlineAt: nil,
                                  value: .quantity(used: nil, limit: nil, remaining: 20, unit: "USD"),
                                  showsProgress: false)
        precondition(MenuBarValue.used.text(for: quotas[0]) == "<1%")
        precondition(MenuBarValue.used.text(for: quotas[1]) == "35%")
        precondition(MenuBarValue.remaining.text(for: quotas[1]) == "65%")
        precondition(MenuBarValue.used.text(for: balance) == balance.menuBarRemainingText)
        let budget = UsageMetric(id: "cycle_allowance", title: "Budget", usedPercent: 20, deadlineAt: nil,
                                 value: .quantity(used: 20, limit: 100, remaining: 80, unit: "USD"))
        let snapshot = ProviderSnapshot(provider: .deepseek, planName: nil, metrics: [budget],
                                        fetchedAt: Date(), note: nil, menuBarMetrics: [balance])
        precondition(MenuBarValue.remaining.metric(for: snapshot)?.remainingPercent == 20)
        precondition(MenuBarValue.used.metric(for: snapshot)?.clampedPercent == 20)
    }

    private static func menuBarMapperFlagsAndBudgets() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let codex = try CodexProvider.map(["result": ["rateLimits": [
            "primary": ["usedPercent": 1, "windowDurationMins": 300],
            "spendControlReached": true
        ]]])
        precondition(codex.menuBarMetric?.menuBarRemainingText == "0%")
        let sharedUnavailable = try QoderProvider.map(usageObject: [
            "userQuota": ["used": 100, "total": 100],
            "orgResourcePackage": ["used": 0, "cap": 200, "available": false]
        ])
        precondition(sharedUnavailable.menuBarMetric?.menuBarRemainingText == "0%")
        let exceeded = try QoderProvider.map(usageObject: [
            "userQuota": ["used": 0, "total": 100], "isQuotaExceeded": true
        ])
        precondition(exceeded.menuBarMetric?.menuBarRemainingText == "0%")
        let disabledDeepSeek = try DeepSeekProvider.mapAPI(data: Data("""
        {"is_available":false,"balance_infos":[{"currency":"CNY","total_balance":"8","granted_balance":"3","topped_up_balance":"5"}]}
        """.utf8))
        var deepseekAccount = APIAccount(preset: .deepseek)
        deepseekAccount.monthlyBudget = 100
        let disabledWallet = try APICycleAllowance.apply(to: disabledDeepSeek, account: deepseekAccount, now: now)
        precondition(disabledWallet.menuBarMetric?.menuBarRemainingText == "0%")
        precondition(disabledWallet.menuBarDisplayText == "0%", "A disabled API must not fall back to a positive budget")
        var router = APIAccount(preset: .openrouter)
        router.monthlyBudget = 1_000
        let key = try APIAccountProvider.mapOpenRouter(data: Data("""
        {"data":{"usage":99,"limit":100,"limit_remaining":1}}
        """.utf8))
        let budget = try APICycleAllowance.apply(to: key, account: router, now: now)
        precondition(budget.menuBarDisplayText == "<1%",
                     "Actual Key remaining is divided by the configured limit")
        let zeroKey = try APIAccountProvider.mapOpenRouter(data: Data("""
        {"data":{"usage":0,"limit":0,"limit_remaining":0}}
        """.utf8))
        precondition(zeroKey.menuBarMetric?.menuBarRemainingText == "0%")
        var custom = APIAccount(preset: .custom)
        custom.name = "Quota fixture"
        custom.endpoint = "https://usage.example.com/report"
        custom.usedPath = "used"
        custom.remainingPath = "remaining"
        custom.limitPath = "limit"
        let exhausted = try APIAccountProvider.mapCustom(data: Data("""
        {"used":5,"remaining":0,"limit":100}
        """.utf8), account: custom)
        precondition(exhausted.menuBarMetric?.menuBarRemainingText == "0%",
                     "An explicit remaining balance takes precedence over usage estimates")
        precondition(L10n.format("menu.provider_available_metric", "Codex", "周额度", "<1%")
            == "Codex · 周额度剩余 <1%")
    }

    private static func menuBarQuotasRespectAllProviderConstraints() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        func quota(_ id: String, _ used: Double, value: UsageMetricValue? = nil,
                   displayBudget: Bool = false, available: Bool = true) -> UsageMetric {
            UsageMetric(id: id, title: id, usedPercent: used, deadlineAt: nil,
                        value: value, allowsLimitEditing: displayBudget, isAvailable: available)
        }
        func balance(_ id: String, _ amount: Double, unit: String = "credits") -> UsageMetric {
            UsageMetric(id: id, title: id, usedPercent: 0, deadlineAt: nil,
                        value: .quantity(used: nil, limit: nil, remaining: amount, unit: unit), showsProgress: false)
        }
        func snapshot(_ provider: ProviderKind, _ metrics: [UsageMetric], blocked: Bool = false) -> ProviderSnapshot {
            ProviderSnapshot(provider: provider, planName: nil, metrics: metrics, fetchedAt: now, note: nil,
                             isUsageBlocked: blocked)
        }
        func check(_ provider: ProviderKind, _ metrics: [UsageMetric], _ expected: String?, blocked: Bool = false) {
            let actual = snapshot(provider, metrics, blocked: blocked).menuBarMetric?.menuBarRemainingText
            precondition(actual == expected, "\(provider): expected \(expected ?? "nil"), got \(actual ?? "nil")")
        }
        for provider in [ProviderKind.codex, .claude, .devin] {
            let first = provider == .devin ? "daily" : "weekly"
            let second = provider == .devin ? "weekly" : "session"
            check(provider, [quota(first, 10), quota(second, 100)], "0%")
            check(provider, [quota(first, 100), quota(second, 10)], "0%")
            check(provider, [quota(first, 20), quota(second, 95)], "5%")
            check(provider, [quota(first, 99.6)], "<1%")
        }
        check(.codex, [quota("weekly", 100), balance("workspace_credits", 12)], "12")
        check(.codex, [quota("weekly", 100), quota("individual_limit", 100), balance("workspace_credits", 12)], "0%")
        check(.codex, [quota("weekly", 1), balance("workspace_credits", 12)], "0%", blocked: true)

        let included = quota("total", 100, value: .usd(usedCents: 2_000, limitCents: 2_000))
        let personal = quota("on_demand_personal", 10, value: .usd(usedCents: 1_000, limitCents: 10_000))
        let team = quota("on_demand_team", 100, value: .usd(usedCents: 20_000, limitCents: 20_000))
        check(.cursor, [included, personal, team], "0%")
        check(.cursor, [included, personal], "90%")
        check(.cursor, [quota("total", 20, value: .usd(usedCents: 400, limitCents: 2_000)), team], "80%")
        check(.cursor, [quota("total", 20)], nil)
        check(.cursor, [quota("on_demand_personal", 10, displayBudget: true)], nil)
        check(.cursor, [quota("auto", 100), quota("api", 40)], "60%")

        let exhaustedCredits = quota("credits", 100,
            value: .quantity(used: 100, limit: 100, remaining: nil, unit: "credits"))
        let exhaustedIncluded = quota("included", 100,
            value: .quantity(used: 100, limit: 100, remaining: nil, unit: "credits"))
        let addOn = quota("add_on", 20,
            value: .quantity(used: 10, limit: 50, remaining: nil, unit: "credits"))
        check(.kiro, [exhaustedCredits], "0%")
        check(.kiro, [exhaustedCredits, addOn], "40")
        check(.kiro, [exhaustedCredits, balance("bonus", 25)], "25")
        check(.qoder, [exhaustedIncluded, addOn], "40")
        check(.qoder, [exhaustedIncluded, quota("shared", 0, available: false)], "0%")
        check(.qoder, [addOn], "0%", blocked: true)
        let flex = quota("add_on_credits", 25, value: .quantity(used: 10, limit: 40, remaining: 30, unit: "Credits"))
        func checkUsed(_ provider: ProviderKind, _ metrics: [UsageMetric], _ expected: String) {
            guard let metric = MenuBarValue.used.metric(for: snapshot(provider, metrics)) else { preconditionFailure() }
            precondition(MenuBarValue.used.showsUsed(for: metric))
            precondition(MenuBarValue.used.text(for: metric) == expected)
        }
        let bonus = quota("bonus", 50, value: .quantity(used: nil, limit: 50, remaining: 25, unit: "credits"))
        checkUsed(.codex, [quota("weekly", 100), balance("workspace_credits", 12)], "–")
        checkUsed(.devin, [quota("daily", 100), flex], "10")
        checkUsed(.kiro, [exhaustedCredits, addOn, bonus], "35")
        checkUsed(.qoder, [exhaustedIncluded, addOn, balance("shared", 15)], "–")
        checkUsed(.qoder, [exhaustedIncluded, addOn], "10")
        check(.devin, [quota("daily", 100), flex], "30")
        check(.devin, [quota("daily", 10), flex], "90%")
        check(.kiro, [quota("credits", 100), addOn, balance("bonus", 25)], "65")
        check(.qoder, [quota("included", 100), addOn, balance("shared", 15)], "55")
        check(.devin, [quota("daily", 100), quota("weekly", 10), balance("overage_balance", 12, unit: "USD")], "$12")
        check(.devin, [quota("daily", 100), quota("weekly", 10), balance("overage_balance", 0, unit: "USD")], "0%")

        check(.deepseek, [balance("topped_up_CNY", 5, unit: "CNY"), balance("granted_CNY", 3, unit: "CNY")], "¥8")
        check(.deepseek, [balance("balance_CNY", 8, unit: "CNY"), balance("topped_up_CNY", 5, unit: "CNY"), balance("granted_CNY", 3, unit: "CNY")], "¥8")
        check(.deepseek, [balance("topped_up_CNY", -2, unit: "CNY"), balance("granted_CNY", 5, unit: "CNY")], "¥3")
        check(.deepseek, [balance("balance_CNY", 8, unit: "CNY")], "0%", blocked: true)
        check(.openai, [quota("monthly_cost", 20, value: .quantity(used: 20, limit: 100, remaining: nil, unit: "USD"))], nil)
        check(.openai, [quota("key_limit", 100)], "0%")
        check(.openai, [balance("usage", 12, unit: "USD")], "$12")
        let costsOnly = UsageMetric(id: "usage", title: "用量", usedPercent: 0, deadlineAt: nil,
                                   value: .quantity(used: 12, limit: nil, remaining: nil, unit: "USD"), showsProgress: false)
        check(.openai, [costsOnly], nil)

        let ready = snapshot(.codex, [quota("weekly", 20)])
        precondition(ProviderDisplayState(snapshot: ready).menuBarSnapshot != nil)
        precondition(ProviderDisplayState(snapshot: ready, isStale: true).menuBarSnapshot == nil)
        precondition(ProviderDisplayState(snapshot: ready, requiresSignIn: true).menuBarSnapshot == nil)
        precondition(ProviderDisplayState(snapshot: ready, errorMessage: "失败").menuBarSnapshot == nil)
    }

    private actor CalendarDatabase: CalendarRecordStore {
        private var records: [CKRecord.ID: CKRecord] = [:]
        private var retry = true

        func loadCalendarRecord(_ id: CKRecord.ID) throws -> CKRecord {
            guard let record = records[id] else { throw CKError(.unknownItem) }
            return record.copy() as! CKRecord
        }

        func saveCalendarRecord(_ record: CKRecord) throws {
            if retry && record.recordID.recordName == "weekend-index-v1" {
                retry = false
                throw CKError(.serverRecordChanged)
            }
            records[record.recordID] = record
        }
    }

    private static func calendarSyncRoundTrip() async throws {
        let database = CalendarDatabase()
        let service = CloudUsageSyncService()
        let empty = WeekendPreferences(library: CalendarLibrary(), switches: [:])
        var first = empty
        var draft = first.library
        draft.duplicate()
        let id = draft.selectedID
        draft.entries[id]?.name = "My calendar"
        draft.entries[id]?.schedule.overrides[20260701] = false
        first.library.apply(draft, original: empty.library)
        first.setExcluded(true, for: "codex")
        _ = try await service.syncCalendars(first, in: database)
        var second = try await service.syncCalendars(empty, in: database)
        precondition(second == first)
        second.setExcluded(false, for: "codex", now: .distantFuture)
        first.setExcluded(true, for: "cursor")
        _ = try await service.syncCalendars(second, in: database)
        first = try await service.syncCalendars(first, in: database)
        precondition(first.excludedIDs == ["cursor"])
        draft = first.library
        draft.deleteCurrent()
        first.library.apply(draft, original: first.library, now: .distantFuture)
        _ = try await service.syncCalendars(first, in: database)
        second = try await service.syncCalendars(second, in: database)
        precondition(second == first && second.library.custom.isEmpty)
    }

    private static func releaseNotesHistory() {
        let suite = "test.notes." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let first = ReleaseNotesHistory(version: "1.0.0", defaults: defaults)
        precondition(first.isUnread)
        first.markViewed()
        precondition(!ReleaseNotesHistory(version: "1.0.0", defaults: defaults).isUnread)
        precondition(ReleaseNotesHistory(version: "1.0.1", defaults: defaults).isUnread)
    }

    private static func holidayUpdates() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appendingPathComponent("holidays.json")
        let now = ISO8601DateFormatter().date(from: "2026-06-10T00:00:00Z")!
        let work = ISO8601DateFormatter().date(from: "2026-06-13T00:00:00Z")!
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let feed = HolidayCache.source(.cn, year: 2026)
        var days = (1...20).map { String(format: "2026-10-%02d", $0) }
        days.append("2026-06-10")
        var entries: [[String: Any]] = days.map { ["date": $0, "name": "假日", "isOffDay": true] }
        entries.append(["date": "2026-06-13", "name": "补班", "isOffDay": false])
        let data = try JSONSerialization.data(withJSONObject: ["year": 2026, "days": entries])
        let cache = await HolidayCache().refreshed(now: now, file: file) { url in
            guard url == feed else { throw URLError(.notConnectedToInternet) }
            return data
        }
        let saved = HolidayCache.load(from: file)
        precondition(saved.years[.cn]?[2026]?.holidays.count == 21 && saved.years == cache.years)
        precondition(saved.years[.tw] == nil && saved.years[.cn]?[2027] == nil)
        let base = WorkSchedule(base: .cn)
        var custom = base
        custom.setWorkday(true, on: now, calendar: calendar)
        custom.setWorkday(false, on: work, calendar: calendar)
        precondition(base.applying(saved).dayKind(now, calendar: calendar) == .holiday("假日"))
        precondition(base.applying(saved).dayKind(work, calendar: calendar) == .makeup)
        var applied = custom.applying(saved)
        precondition(applied.dayKind(now, calendar: calendar).isWorkday)
        precondition(!applied.dayKind(work, calendar: calendar).isWorkday)
        let decoded = try JSONDecoder().decode(WorkSchedule.self, from: JSONEncoder().encode(applied))
        precondition(decoded == custom)
        applied.setWorkday(nil, on: now, calendar: calendar)
        precondition(applied.dayKind(now, calendar: calendar) == .holiday("假日"))
        _ = await saved.refreshed(now: now.addingTimeInterval(3600), file: file) { _ in
            preconditionFailure("Not due yet")
        }
        _ = await saved.refreshed(now: now.addingTimeInterval(86400), file: file) { url in
            precondition(url != feed)
            throw URLError(.notConnectedToInternet)
        }
        let stale = await saved.refreshed(now: now.addingTimeInterval(7 * 86400), file: file) { _ in Data("{}".utf8) }
        precondition(stale.years == saved.years && HolidayCache.load(from: file).years == saved.years)
        precondition(stale.years[.cn]?[2026]?.updatedAt == now)
        let forcedAt = now.addingTimeInterval(90)
        let manual = await saved.refreshed(now: forcedAt, file: file, manual: (.cn, 2026)) { url in
            precondition(url == feed)
            return data
        }
        precondition(manual.years[.cn]?[2026]?.updatedAt == forcedAt)
        let offline = await manual.refreshed(now: forcedAt.addingTimeInterval(30), file: file, manual: (.cn, 2026)) { _ in
            throw URLError(.notConnectedToInternet)
        }
        precondition(offline.years == manual.years && HolidayCache.load(from: file).years == manual.years)
        precondition(custom.applying(offline).dayKind(now, calendar: calendar).isWorkday)
        let legacy = try JSONDecoder().decode(HolidayYear.self, from: Data(#"{"holidays":{},"workdays":[]}"#.utf8))
        precondition(legacy.updatedAt == nil)
        let replacement = Data(String(decoding: data, as: UTF8.self).replacingOccurrences(of: "假日", with: "新假日").utf8)
        let retry = await stale.refreshed(now: now.addingTimeInterval(7 * 86400 + 21600), file: file) { _ in replacement }
        precondition(base.applying(retry).dayKind(now, calendar: calendar) == .holiday("新假日"))
        precondition(custom.applying(retry).dayKind(now, calendar: calendar).isWorkday)
        try Data("invalid".utf8).write(to: file)
        precondition(HolidayCache.load(from: file).years.isEmpty)
    }

    private static func weekendUsage() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        func day(_ month: Int, _ day: Int) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: month, day: day))!
        }
        let regions: [WeekendRule] = [.cn, .tw, .hk, .mo]
        func working(_ date: Date) -> [WeekendRule] {
            regions.filter { $0.isWorkday(date, calendar: calendar) }
        }
        precondition(WeekendRule.cn.dayKind(day(10, 10), calendar: calendar) == .makeup)
        precondition(WeekendRule.cn.dayKind(day(10, 4), calendar: calendar) == .holiday("国庆节"))
        precondition(WeekendRule.saturdaySunday.dayKind(day(10, 3), calendar: calendar) == .weekend)
        precondition(WeekendRule.hk.dayKind(day(7, 1), calendar: calendar) == .holiday("香港特別行政區成立紀念日"))
        precondition(working(day(10, 10)) == [.cn])
        precondition(working(day(10, 9)) == [.cn, .hk, .mo])
        precondition(working(day(7, 1)) == [.cn, .tw, .mo])
        precondition(working(day(12, 21)) == [.cn, .tw, .hk])
        precondition(working(day(4, 7)) == [.cn, .tw])
        for rule in WeekendRule.allCases where rule != .saturdaySunday {
            precondition(!rule.isWorkday(day(1, 1), calendar: calendar))
        }
        let week = UsageMetric(id: "week", title: "周额度", usedPercent: 35,
                               deadlineAt: day(7, 8), windowDuration: 7 * 86400)
        func suggestion(_ date: Date, rule: WeekendRule = .saturdaySunday) -> Double? {
            week.suggestedUsedPercent(at: date, excluding: WorkSchedule(base: rule), calendar: calendar)
        }
        precondition(suggestion(day(7, 1), rule: .hk) == 0)
        precondition(suggestion(day(7, 1), rule: .mo) == 20)
        precondition(suggestion(day(7, 3)) == 60)
        precondition(suggestion(day(7, 4)) == 60)
        precondition(suggestion(day(7, 5)) == 60)
        precondition(suggestion(day(7, 6)) == 80)
        precondition(suggestion(day(7, 7)) == 100)
        precondition(week.clampedPercent == 35)
        precondition(WorkSchedule(base: .cn).suggestedPercent(from: day(10, 1), to: day(10, 8),
                                                    at: day(10, 5), calendar: calendar) == nil)

        var selection = CalendarDaySelection()
        selection.select(day(6, 30), calendar: calendar)
        selection.select(day(7, 3), calendar: calendar, additive: true)
        selection.select(day(7, 5), calendar: calendar, additive: true)
        selection.select(day(7, 3), calendar: calendar, additive: true)
        precondition(selection.dates == [day(6, 30), day(7, 5)])
        var batch = WorkSchedule(base: .hk)
        batch.setWorkday(false, on: selection.dates, calendar: calendar)
        precondition(batch.overrides == [20260630: false, 20260705: false])
        batch.setWorkday(true, on: selection.dates, calendar: calendar)
        precondition(batch.dayKind(day(7, 5), calendar: calendar) == .makeup)
        precondition(batch.overrides == [20260630: true, 20260705: true])
        batch.setWorkday(nil, on: selection.dates, calendar: calendar)
        precondition(batch.overrides.isEmpty)
        selection.select(day(7, 2), calendar: calendar)
        selection.select(day(6, 29), calendar: calendar, range: true)
        precondition(selection.dates == [day(6, 29), day(6, 30), day(7, 1), day(7, 2)])
        selection.select(day(7, 4), calendar: calendar, additive: true, range: true)
        precondition(selection.dates.count == 6)
        selection.select(day(7, 1), calendar: calendar)
        selection.select(day(7, 1), calendar: calendar, additive: true)
        precondition(selection.dates.isEmpty)

        let suite = "CodeUsageTests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        var prefs = WeekendPreferences(defaults: defaults)
        precondition(prefs.rule.base == .saturdaySunday && prefs.excludedIDs.isEmpty)
        prefs.library.selectedID = WeekendRule.mo.rawValue
        prefs.setExcluded(true, for: "codex")
        var draft = prefs.library
        draft.duplicate()
        let first = draft.selectedID
        draft.entries[first]?.name = "  Team A "
        draft.entries[first]?.schedule.setWorkday(true, on: day(12, 21), calendar: calendar)
        draft.entries[first]?.schedule.setWorkday(false, on: day(7, 1), calendar: calendar)
        precondition(draft.schedule.dayKind(day(12, 21), calendar: calendar).isWorkday)
        precondition(!draft.schedule.dayKind(day(7, 1), calendar: calendar).isWorkday)
        precondition(week.suggestedUsedPercent(at: day(7, 2), excluding: draft.schedule, calendar: calendar) == 25)
        draft.duplicate()
        let second = draft.selectedID
        precondition(second != first && draft.schedule == draft.entries[first]?.schedule)
        draft.entries[second]?.schedule.setWorkday(nil, on: day(7, 1), calendar: calendar)
        precondition(draft.schedule.dayKind(day(7, 1), calendar: calendar).isWorkday)
        precondition(draft.schedule != draft.entries[first]?.schedule)
        prefs.library.apply(draft, original: prefs.library, now: day(1, 1))
        prefs.save(to: defaults)
        let restored = WeekendPreferences(defaults: defaults)
        precondition(restored == prefs && restored.library.entries[first]?.name == "Team A")
        precondition(restored.rule(for: "codex")?.base == .mo && restored.rule(for: "claude") == nil)

        // The next save in the same dialog can undo the first without
        // overwriting an unrelated calendar updated by another device.
        var saved = restored.library
        var next = saved
        next.selectedID = first
        next.entries[first]?.schedule.setWorkday(true, on: day(7, 1), calendar: calendar)
        saved.apply(next, original: restored.library, now: day(1, 2))
        let baseline = saved
        next = baseline
        next.selectedID = second
        next.entries[first]?.schedule.setWorkday(false, on: day(7, 1), calendar: calendar)
        saved.entries[second]?.name = "Remote edit"
        saved.apply(next, original: baseline, now: day(1, 3))
        precondition(saved.selectedID == second && saved.entries[second]?.name == "Remote edit")
        precondition(saved.entries[first]?.schedule == restored.library.entries[first]?.schedule)

        var other = restored
        other.setExcluded(true, for: "claude")
        other.setExcluded(false, for: "codex", now: Date.distantFuture)
        draft = other.library
        draft.deleteCurrent()
        other.library.apply(draft, original: other.library, now: day(1, 2))
        prefs.library.entries[first]?.name = "Team B"
        prefs.library.entries[first]?.modified = day(1, 3)
        prefs.merge(other)
        other.merge(prefs)
        precondition(prefs == other && prefs.excludedIDs == ["claude"])
        precondition(prefs.library.custom.map(\.name) == ["Team B"])
        precondition(prefs.library.selectedID == WeekendRule.mo.rawValue)
        prefs.merge(restored)
        precondition(prefs == other)
    }

    private static func suggestedUsageTracksElapsedWindow() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let metric = UsageMetric(
            id: "weekly",
            title: "周额度",
            usedPercent: 35,
            deadlineAt: now.addingTimeInterval(7 * 24 * 60 * 60),
            windowDuration: 7 * 24 * 60 * 60
        )
        let suggested = metric.suggestedUsedPercent(at: now)
        precondition(abs((suggested ?? -1) - (100.0 / 7.0)) < 0.001)
        precondition(metric.deadlineDescription(at: now) == "7 天后重置")

        let endOfFirstDay = metric.suggestedUsedPercent(
            at: now.addingTimeInterval(24 * 60 * 60 - 1)
        )
        precondition(abs((endOfFirstDay ?? -1) - (100.0 / 7.0)) < 0.001)

        let secondDay = metric.suggestedUsedPercent(
            at: now.addingTimeInterval(24 * 60 * 60)
        )
        precondition(abs((secondDay ?? -1) - (200.0 / 7.0)) < 0.001)

        let beforeWindow = metric.suggestedUsedPercent(
            at: now.addingTimeInterval(-1)
        )
        precondition(beforeWindow == 0)

        let expired = metric.suggestedUsedPercent(
            at: now.addingTimeInterval(7 * 24 * 60 * 60)
        )
        precondition(expired == 100)

        let session = UsageMetric(
            id: "session",
            title: "5 小时会话",
            usedPercent: 10,
            deadlineAt: now.addingTimeInterval(4.75 * 60 * 60),
            windowDuration: 5 * 60 * 60
        )
        precondition(session.suggestedUsedPercent(at: now) == 20)

        precondition(session.suggestedUsedPercent(at: now, excluding: WorkSchedule(base: .cn)) == 20)
        weekendUsage()

        let dstMonth = UsageMetric(
            id: "total",
            title: "总用量",
            usedPercent: 0,
            deadlineAt: now.addingTimeInterval(30 * 24 * 60 * 60 + 60 * 60),
            windowDuration: 30 * 24 * 60 * 60 + 60 * 60
        )
        let firstDay = dstMonth.suggestedUsedPercent(at: now)
        precondition(abs((firstDay ?? -1) - (100.0 / 30.0)) < 0.001)
    }
}

private final class CursorCredentialFixture: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: CursorStoredAuth
    private var reads = 0
    private var denied = false
    private var storedReadDenied = false

    init(_ stored: CursorStoredAuth) { self.stored = stored }
    func read() throws -> CursorStoredAuth {
        lock.lock(); defer { lock.unlock() }
        if storedReadDenied { throw UsageError.requestFailed("Database temporarily unavailable") }
        return stored
    }
    func set(_ value: CursorStoredAuth) { lock.lock(); defer { lock.unlock() }; stored = value }
    var passwordReads: Int { lock.lock(); defer { lock.unlock() }; return reads }
    var denyPassword: Bool {
        get { lock.lock(); defer { lock.unlock() }; return denied }
        set { lock.lock(); defer { lock.unlock() }; denied = newValue }
    }
    var denyStoredRead: Bool {
        get { lock.lock(); defer { lock.unlock() }; return storedReadDenied }
        set { lock.lock(); defer { lock.unlock() }; storedReadDenied = newValue }
    }
    func password() throws -> Data {
        lock.lock(); defer { lock.unlock() }
        reads += 1
        if denied { throw UsageError.requestFailed("Keychain access denied by test") }
        return Data("fixture-password".utf8)
    }
}

/// Intercepts all test traffic; fixture credentials never leave the process.
private final class OpenAIReportProtocol: URLProtocol, @unchecked Sendable {
    static var scenario = "complete"
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let url = request.url!
        precondition(url.host == "api.openai.com")
        precondition(request.value(forHTTPHeaderField: "Authorization") == "Bearer fixture-only")
        let query = URLComponents(url: url, resolvingAgainstBaseURL: false)!.queryItems!
        precondition(query.first { $0.name == "limit" }?.value == "31")
        let second = query.contains { $0.name == "page" && $0.value == "next" }
        let isCosts = url.path.hasSuffix("/costs")
        let expectedStart = ISO8601DateFormatter().date(from: Self.scenario == "cycle-period" ? "2026-11-17T00:00:00Z" : "2026-12-01T00:00:00Z")!
        precondition(query.first { $0.name == "start_time" }?.value == String(Int(expectedStart.timeIntervalSince1970)))
        let expectedEnd = ISO8601DateFormatter().date(from: isCosts ? "2026-12-03T00:00:00Z" : "2026-12-02T12:00:01Z")!
        precondition(query.first { $0.name == "end_time" }?.value == String(Int(expectedEnd.timeIntervalSince1970)))
        let denied = (isCosts && Self.scenario == "costs-denied") || (!isCosts && Self.scenario == "tokens-denied")
        let status = denied ? 403 : 200
        let body: String
        if denied { body = "fixture response body must never become an error message" }
        else if isCosts {
            let more = !second || Self.scenario == "repeated-cursor"
            body = "{\"data\":[{\"results\":[{\"amount\":{\"value\":\(second ? 3 : 2),\"currency\":\"usd\"}}]}],\"has_more\":\(more),\"next_page\":\"next\"}"
        } else {
            body = "{\"data\":[{\"results\":[{\"input_tokens\":\(second ? 50 : 100),\"output_tokens\":20}]}],\"has_more\":\(!second),\"next_page\":\"next\"}"
        }
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

private final class APIAccountTestDefaults: UserDefaults {
    var values: [String: Any] = [:]
    override func data(forKey key: String) -> Data? { values[key] as? Data }
    override func bool(forKey key: String) -> Bool { values[key] as? Bool ?? false }
    override func double(forKey key: String) -> Double { values[key] as? Double ?? 0 }
    override func object(forKey key: String) -> Any? { values[key] }
    override func set(_ value: Any?, forKey key: String) { values[key] = value }
}

private final class AGYQuotaProtocol: URLProtocol, @unchecked Sendable {
    static var status = 200
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let url = request.url!
        precondition(url.scheme == "http" && url.host == "127.0.0.1" && url.port == 32100)
        precondition(url.path == AntigravityProvider.quotaPath && request.httpMethod == "POST")
        precondition(request.value(forHTTPHeaderField: "X-Codeium-Csrf-Token") == "fixture-csrf")
        precondition(request.value(forHTTPHeaderField: "Authorization") == nil && request.value(forHTTPHeaderField: "Cookie") == nil)
        // URLSession may move an HTTP body into a stream before handing it to URLProtocol.
        var body = request.httpBody
        if body == nil, let stream = request.httpBodyStream {
            stream.open(); defer { stream.close() }
            var bytes = [UInt8](repeating: 0, count: 1024)
            let count = stream.read(&bytes, maxLength: bytes.count)
            if count > 0 { body = Data(bytes.prefix(count)) }
        }
        let payload = try! JSONSerialization.jsonObject(with: body!) as! [String: Any]
        precondition(payload["forceRefresh"] as? Bool == true && payload.dictionary("request")?.isEmpty == true)
        let data = Data((Self.status == 200 ? "{}" : "private-fixture-body").utf8)
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: url, statusCode: Self.status, httpVersion: nil, headerFields: nil)!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}
