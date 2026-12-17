import Foundation

enum WeekendRule: String, CaseIterable, Codable, Sendable {
    case saturdaySunday
    case cn = "CN", tw = "TW", hk = "HK", mo = "MO"
    case us = "US", fr = "FR", de = "DE", jp = "JP", kr = "KR"

    var title: String {
        switch self {
        case .saturdaySunday: return L10n.text("周六、周日")
        case .cn: return L10n.text("中国大陆")
        case .tw: return L10n.text("台湾")
        case .hk: return L10n.text("香港")
        case .mo: return L10n.text("澳门")
        default: return L10n.locale.localizedString(forRegionCode: rawValue) ?? rawValue
        }
    }

    enum DayKind: Equatable {
        case workday, weekend, holiday(String), makeup

        var isWorkday: Bool { self == .workday || self == .makeup }
    }

    func dayKind(_ date: Date, calendar: Calendar, updates: [Int: HolidayYear] = [:]) -> DayKind {
        let parts = calendar.dateComponents([.year, .month, .day, .weekday], from: date)
        let ordinary: DayKind = parts.weekday == 1 || parts.weekday == 7 ? .weekend : .workday
        guard self != .saturdaySunday, let year = parts.year, let month = parts.month,
              let day = parts.day else { return ordinary }
        let key = year * 10000 + month * 100 + day
        if let updated = updates[year] {
            if updated.workdays.contains(key) { return .makeup }
            if let name = updated.holidays[key] { return .holiday(name) }
            // These feeds include the full work schedule. Public-only feeds may omit local observances.
            if self == .cn || self == .tw || self == .mo { return ordinary }
        }
        if HolidayDates.workdays[self]?.contains(key) == true { return .makeup }
        if let name = HolidayDates.names[self]?[key] { return .holiday(name) }
        return ordinary
    }

    func isWorkday(_ date: Date, calendar: Calendar) -> Bool {
        dayKind(date, calendar: calendar).isWorkday
    }

}

struct CalendarDaySelection {
    private(set) var dates: Set<Date> = []
    private var anchor: Date?

    mutating func select(_ date: Date, calendar: Calendar, additive: Bool = false, range: Bool = false) {
        if range, let anchor {
            if !additive { dates.removeAll() }
            var cursor = min(anchor, date)
            let end = max(anchor, date)
            while cursor <= end {
                dates.insert(cursor)
                guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
                cursor = next
            }
        } else if additive, dates.remove(date) != nil {
            if anchor == date { anchor = dates.max() }
        } else {
            if !additive { dates.removeAll() }
            dates.insert(date)
            anchor = date
        }
    }
}

struct WorkSchedule: Equatable, Codable, Sendable {
    let base: WeekendRule
    var overrides: [Int: Bool] = [:]

    // Derived only for rendering and calculations. Never encode feed data in user preferences.
    private enum CodingKeys: CodingKey { case base, overrides }
    private var updates: [Int: HolidayYear] = [:]

    init(base: WeekendRule, overrides: [Int: Bool] = [:]) {
        self.base = base
        self.overrides = overrides
    }

    func applying(_ cache: HolidayCache) -> Self {
        var copy = self
        copy.updates = cache.years[base] ?? [:]
        return copy
    }

    private func key(_ date: Date, calendar: Calendar) -> Int {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return parts.year! * 10000 + parts.month! * 100 + parts.day!
    }

    func override(for date: Date, calendar: Calendar) -> Bool? {
        overrides[key(date, calendar: calendar)]
    }

    mutating func setWorkday(_ value: Bool?, on date: Date, calendar: Calendar) {
        overrides[key(date, calendar: calendar)] = value
    }

    mutating func setWorkday(_ value: Bool?, on dates: Set<Date>, calendar: Calendar) {
        for date in dates { setWorkday(value, on: date, calendar: calendar) }
    }

    func dayKind(_ date: Date, calendar: Calendar) -> WeekendRule.DayKind {
        let original = base.dayKind(date, calendar: calendar, updates: updates)
        guard let work = override(for: date, calendar: calendar), work != original.isWorkday else {
            return original
        }
        return work ? .makeup : .holiday(L10n.text("自定义休息日"))
    }

    // Count through today's end, prorating partial days at the reset boundaries.
    func suggestedPercent(from start: Date, to end: Date, at now: Date,
                          calendar: Calendar) -> Double? {
        var cursor = start
        var total = 0.0
        var elapsed = 0.0
        while cursor < end {
            guard let day = calendar.dateInterval(of: .day, for: cursor),
                  day.end > cursor else { return nil }
            let next = min(day.end, end)
            if dayKind(cursor, calendar: calendar).isWorkday {
                let weight = next.timeIntervalSince(cursor) / day.duration
                total += weight
                if cursor <= now { elapsed += weight }
            }
            cursor = next
        }
        return total > 0 ? elapsed / total * 100 : nil
    }
}

struct CustomCalendar: Identifiable, Equatable, Codable, Sendable {
    let id: String
    var name: String
    var schedule: WorkSchedule
    var modified: Date
    var deleted = false
}

struct CalendarLibrary: Codable, Equatable, Sendable {
    var selectedID = WeekendRule.saturdaySunday.rawValue
    var selectedAt = Date.distantPast
    var entries: [String: CustomCalendar] = [:]

    var custom: [CustomCalendar] {
        entries.values.filter { !$0.deleted }.sorted {
            $0.name == $1.name ? $0.id < $1.id : $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    var current: CustomCalendar? {
        guard let entry = entries[selectedID], !entry.deleted else { return nil }
        return entry
    }

    var schedule: WorkSchedule {
        current?.schedule ?? WorkSchedule(base: WeekendRule(rawValue: selectedID) ?? .saturdaySunday)
    }

    mutating func duplicate() {
        let source = schedule
        let title = current?.name ?? source.base.title
        var number = 2
        let names = Set(custom.map(\.name))
        while names.contains("\(title) \(number)") { number += 1 }
        let id = UUID().uuidString
        entries[id] = CustomCalendar(id: id, name: "\(title) \(number)", schedule: source, modified: Date())
        selectedID = id
    }

    mutating func deleteCurrent() {
        guard let entry = current else { return }
        entries[selectedID]?.deleted = true
        entries[selectedID]?.name = ""
        entries[selectedID]?.schedule.overrides = [:]
        selectedID = entry.schedule.base.rawValue
    }

    // Only stamp edits made in this dialog, preserving newer unrelated cloud changes.
    mutating func apply(_ draft: Self, original: Self, now: Date = Date()) {
        for (id, var item) in draft.entries where item != original.entries[id] {
            item.name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
            item.modified = now
            entries[id] = item
        }
        if draft.selectedID != original.selectedID || draft.selectedAt == .distantPast {
            selectedID = draft.selectedID
            selectedAt = now
        }
    }

    mutating func merge(_ other: Self) {
        entries.merge(other.entries) { local, remote in
            local.modified >= remote.modified ? local : remote
        }
        if other.selectedAt > selectedAt || (other.selectedAt == selectedAt && selectedID == WeekendRule.saturdaySunday.rawValue) {
            selectedID = other.selectedID
            selectedAt = other.selectedAt
        }
        if let removed = entries[selectedID], removed.deleted {
            selectedID = removed.schedule.base.rawValue
        }
    }
}

struct WeekendPreferences: Equatable, Sendable {
    var library: CalendarLibrary
    struct Switch: Codable, Equatable, Sendable {
        var enabled: Bool
        var modified: Date
    }
    private(set) var switches: [String: Switch]
    var excludedIDs: Set<String> { Set(switches.compactMap { $0.value.enabled ? $0.key : nil }) }

    mutating func setExcluded(_ enabled: Bool, for id: String, now: Date = Date()) {
        switches[id] = Switch(enabled: enabled, modified: now)
    }

    mutating func merge(_ other: Self) {
        library.merge(other.library)
        switches.merge(other.switches) { local, remote in
            local.modified >= remote.modified ? local : remote
        }
    }

    init(library: CalendarLibrary, switches: [String: Switch]) {
        self.library = library
        self.switches = switches
    }

    var rule: WorkSchedule { library.schedule }

    init(defaults: UserDefaults) {
        library = defaults.data(forKey: "weekend.library.v1").flatMap {
            try? JSONDecoder().decode(CalendarLibrary.self, from: $0)
        } ?? CalendarLibrary(selectedID: defaults.string(forKey: "weekend.rule.v1") ?? WeekendRule.saturdaySunday.rawValue)
        switches = defaults.data(forKey: "weekend.switches.v1").flatMap {
            try? JSONDecoder().decode([String: Switch].self, from: $0)
        } ?? Dictionary(uniqueKeysWithValues: Set(defaults.stringArray(forKey: "weekend.excludedIDs.v1") ?? []).map {
            ($0, Switch(enabled: true, modified: .distantPast))
        })
    }

    func save(to defaults: UserDefaults) {
        if let data = try? JSONEncoder().encode(library) { defaults.set(data, forKey: "weekend.library.v1") }
        if let data = try? JSONEncoder().encode(switches) { defaults.set(data, forKey: "weekend.switches.v1") }
    }

    func rule(for id: String) -> WorkSchedule? {
        switches[id]?.enabled == true ? rule : nil
    }
}
