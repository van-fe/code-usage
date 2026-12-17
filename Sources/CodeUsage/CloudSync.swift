import CloudKit
import Foundation
import Security

struct CloudUsageMetric: Codable, Equatable, Sendable {
    enum Value: Codable, Equatable, Sendable {
        case usd(usedCents: Int64, limitCents: Int64?)
        case quantity(used: Double?, limit: Double?, remaining: Double?, unit: String)
    }

    let id: String
    let title: String
    let usedPercent: Double
    let deadlineAt: Date?
    let deadlineKind: String
    let windowDuration: TimeInterval?
    let group: String?
    let value: Value?
    let showsProgress: Bool
    let allowsLimitEditing: Bool

    init(metric: UsageMetric) {
        id = metric.id
        title = metric.title
        usedPercent = metric.usedPercent
        deadlineAt = metric.deadlineAt
        deadlineKind = metric.deadlineKind == .expiration ? "expiration" : "reset"
        windowDuration = metric.windowDuration
        group = metric.group?.rawValue
        switch metric.value {
        case .usd(let usedCents, let limitCents):
            value = .usd(usedCents: usedCents, limitCents: limitCents)
        case .quantity(let used, let limit, let remaining, let unit):
            value = .quantity(used: used, limit: limit, remaining: remaining, unit: unit)
        case nil:
            value = nil
        }
        showsProgress = metric.showsProgress
        allowsLimitEditing = metric.allowsLimitEditing
    }
}

/// The complete payload shared with the user's private CloudKit database.
/// Keep this model limited to derived display data. Authentication material,
/// local file paths, raw command output, and provider response bodies must
/// never be added here.
struct CloudUsageSnapshot: Codable, Equatable, Sendable {
    static let schemaVersion = 1

    let schemaVersion: Int
    let provider: String
    let planName: String?
    let subscriptionCategory: String
    let metrics: [CloudUsageMetric]
    let fetchedAt: Date

    init(snapshot: ProviderSnapshot, providerID: String? = nil, name: String? = nil) {
        schemaVersion = Self.schemaVersion
        provider = providerID ?? snapshot.provider.rawValue
        planName = name ?? snapshot.planName
        subscriptionCategory = snapshot.subscriptionCategory.rawValue
        metrics = snapshot.metrics.map(CloudUsageMetric.init)
        fetchedAt = snapshot.fetchedAt
    }

    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(self)
    }
}

enum CloudSyncStatus: Equatable, Sendable {
    case disabled
    case idle
    case syncing
    case synced(Date)
    case unavailable(String)
}

enum CloudSyncError: LocalizedError {
    case missingEntitlement
    case accountUnavailable(CKAccountStatus)

    var errorDescription: String? {
        switch self {
        case .missingEntitlement:
            return "当前 App 未包含 iCloud 签名权限，请安装正式签名版本。"
        case .accountUnavailable(let status):
            switch status {
            case .noAccount:
                return "这台 Mac 尚未登录 iCloud。"
            case .restricted:
                return "当前 iCloud 账号受到系统限制。"
            case .temporarilyUnavailable:
                return "iCloud 暂时不可用，请稍后重试。"
            case .couldNotDetermine, .available:
                return "暂时无法确认 iCloud 账号状态。"
            @unknown default:
                return "当前 iCloud 账号不可用。"
            }
        }
    }
}

protocol CalendarRecordStore {
    func loadCalendarRecord(_ id: CKRecord.ID) async throws -> CKRecord
    func saveCalendarRecord(_ record: CKRecord) async throws
}

extension CKDatabase: CalendarRecordStore {
    func loadCalendarRecord(_ id: CKRecord.ID) async throws -> CKRecord {
        try await record(for: id)
    }

    func saveCalendarRecord(_ record: CKRecord) async throws {
        _ = try await save(record)
    }
}

actor CloudUsageSyncService {
    static let containerIdentifier = "iCloud.com.van-fe.CodeUsage"
    static let recordType = "UsageSnapshot"

    // Keep the index small and fetch calendar bodies only when their revisions differ.
    private struct CalendarIndex: Codable, Equatable {
        let selectedID: String
        let selectedAt: Date
        let switches: [String: WeekendPreferences.Switch]
        let revisions: [String: Date]

        init(_ prefs: WeekendPreferences) {
            selectedID = prefs.library.selectedID
            selectedAt = prefs.library.selectedAt
            switches = prefs.switches
            revisions = prefs.library.entries.mapValues(\.modified)
        }
    }

    func syncCalendars(_ local: WeekendPreferences) async throws -> WeekendPreferences {
        try await syncCalendars(local, in: privateDatabase())
    }

    func syncCalendars(_ local: WeekendPreferences, in database: CalendarRecordStore) async throws -> WeekendPreferences {
        for attempt in 0...2 {
            try Task.checkCancellation()
            do {
                return try await reconcile(local, in: database)
            } catch let error as CKError where error.code == .serverRecordChanged && attempt < 2 {
                continue
            }
        }
        throw CKError(.serverRecordChanged)
    }

    private func calendarRecord(_ key: String, in database: CalendarRecordStore) async throws -> CKRecord {
        try Task.checkCancellation()
        let id = CKRecord.ID(recordName: key)
        do {
            return try await database.loadCalendarRecord(id)
        } catch let error as CKError where error.code == .unknownItem {
            return CKRecord(recordType: Self.recordType, recordID: id)
        }
    }

    private func write<T: Encodable>(_ value: T, to record: CKRecord, in database: CalendarRecordStore) async throws {
        try Task.checkCancellation()
        record["provider"] = record.recordID.recordName as CKRecordValue
        record["schemaVersion"] = 1 as CKRecordValue
        record["updatedAt"] = Date() as CKRecordValue
        record["payload"] = try JSONEncoder().encode(value) as CKRecordValue
        try await database.saveCalendarRecord(record)
    }

    private func reconcile(_ local: WeekendPreferences, in database: CalendarRecordStore) async throws -> WeekendPreferences {
        let record = try await calendarRecord("weekend-index-v1", in: database)
        let index = try (record["payload"] as? Data).map { try JSONDecoder().decode(CalendarIndex.self, from: $0) }
        var merged = local
        var remote = CalendarLibrary(selectedID: index?.selectedID ?? WeekendRule.saturdaySunday.rawValue,
                                     selectedAt: index?.selectedAt ?? .distantPast)
        let revisions = index?.revisions ?? [:]
        let ids = Set(revisions.keys).union(local.library.entries.keys)
        for id in ids where revisions[id] != local.library.entries[id]?.modified {
            let body = try await calendarRecord("weekend-calendar-\(id)", in: database)
            let item = try (body["payload"] as? Data).map { try JSONDecoder().decode(CustomCalendar.self, from: $0) }
            if let item {
                guard item.id == id else { throw CKError(.invalidArguments) }
                remote.entries[id] = item
            } else if revisions[id] != nil {
                throw CKError(.unknownItem)
            }
            if let mine = local.library.entries[id], item.map({ mine.modified > $0.modified }) ?? true {
                try await write(mine, to: body, in: database)
            }
        }
        merged.merge(WeekendPreferences(library: remote, switches: index?.switches ?? [:]))
        let result = CalendarIndex(merged)
        if result != index {
            try await write(result, to: record, in: database)
        }
        return merged
    }

    private func privateDatabase() async throws -> CKDatabase {
        guard Self.hasRequiredEntitlement() else {
            throw CloudSyncError.missingEntitlement
        }

        let container = CKContainer(identifier: Self.containerIdentifier)
        let accountStatus = try await accountStatus(for: container)
        guard accountStatus == .available else {
            throw CloudSyncError.accountUnavailable(accountStatus)
        }

        return container.privateCloudDatabase
    }

    func save(_ snapshots: [CloudUsageSnapshot]) async throws {
        guard !snapshots.isEmpty else { return }
        let database = try await privateDatabase()
        for snapshot in snapshots {
            try Task.checkCancellation()
            let recordID = CKRecord.ID(recordName: "usage-\(snapshot.provider)")
            let record: CKRecord
            do {
                record = try await database.record(for: recordID)
            } catch let error as CKError where error.code == .unknownItem {
                record = CKRecord(recordType: Self.recordType, recordID: recordID)
            }
            record["provider"] = snapshot.provider as CKRecordValue
            record["schemaVersion"] = snapshot.schemaVersion as CKRecordValue
            record["updatedAt"] = snapshot.fetchedAt as CKRecordValue
            record["payload"] = try snapshot.encoded() as CKRecordValue
            _ = try await database.save(record)
        }
    }

    private func accountStatus(for container: CKContainer) async throws -> CKAccountStatus {
        try await withCheckedThrowingContinuation { continuation in
            container.accountStatus { status, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: status)
                }
            }
        }
    }

    private static func hasRequiredEntitlement() -> Bool {
        guard let task = SecTaskCreateFromSelf(nil),
              let value = SecTaskCopyValueForEntitlement(
                  task,
                  "com.apple.developer.icloud-container-identifiers" as CFString,
                  nil
              ) as? [String]
        else { return false }
        return value.contains(containerIdentifier)
    }
}
