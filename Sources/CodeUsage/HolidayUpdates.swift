import Foundation

// A successful download replaces one region/year. Personal dates live in WorkSchedule.
struct HolidayYear: Codable, Equatable, Sendable {
    var updatedAt: Date?
    var holidays: [Int: String] = [:]
    var workdays: Set<Int> = []

    private struct Mainland: Decodable {
        struct Day: Decodable { let date, name: String; let isOffDay: Bool }
        let year: Int
        let days: [Day]
    }
    private struct TaiwanDay: Decodable { let date, description: String; let isHoliday: Bool }
    private struct PublicDay: Decodable {
        let date, countryCode, localName: String
        let global: Bool
        let types: [String]
    }

    static func decode(_ data: Data, region: WeekendRule, year: Int) throws -> Self {
        let invalid = URLError(.cannotParseResponse)
        guard !data.isEmpty, data.count <= 512_000 else { throw invalid }
        let decoder = JSONDecoder()
        var result = Self()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        var seen = Set<Int>()
        func add(_ date: String, _ name: String, off: Bool, complete: Bool = false) throws {
            let digits = date.replacingOccurrences(of: "-", with: "")
            guard digits.count == 8, let key = Int(digits), key / 10000 == year,
                  name.count <= 180 else { throw invalid }
            let parts = DateComponents(year: year, month: key / 100 % 100, day: key % 100)
            guard parts.isValidDate(in: calendar), let day = calendar.date(from: parts) else { throw invalid }
            let weekend = [1, 7].contains(calendar.component(.weekday, from: day))
            if complete {
                guard seen.insert(key).inserted else { throw invalid }
                if off == weekend && (!off || name.isEmpty) { return }
            }
            if off {
                guard !result.workdays.contains(key) else { throw invalid }
                result.holidays[key] = name.isEmpty ? "休假" : name
            } else {
                guard result.holidays[key] == nil else { throw invalid }
                result.workdays.insert(key)
            }
        }

        switch region {
        case .saturdaySunday: throw invalid
        case .cn:
            let source = try decoder.decode(Mainland.self, from: data)
            guard source.year == year else { throw invalid }
            for day in source.days { try add(day.date, day.name, off: day.isOffDay) }
            guard result.holidays.count >= 20, result.holidays[year * 10000 + 1001] != nil else { throw invalid }
        case .tw:
            for day in try decoder.decode([TaiwanDay].self, from: data) {
                try add(day.date, day.description, off: day.isHoliday, complete: true)
            }
            guard seen.count == (DateComponents(year: year, month: 2, day: 29).isValidDate(in: calendar) ? 366 : 365)
            else { throw invalid }
        case .mo:
            // The government feed also contains timed half-days. Only use all-day events.
            guard let text = String(data: data, encoding: .utf8), text.contains("END:VCALENDAR") else { throw invalid }
            let prefix = "DTSTART;VALUE=DATE:"
            for event in text.components(separatedBy: "BEGIN:VEVENT").dropFirst() {
                let lines = event.split(whereSeparator: \.isNewline)
                guard let line = lines.first(where: { $0.hasPrefix(prefix) }) else { continue }
                let date = String(line.dropFirst(prefix.count))
                guard date.hasPrefix(String(year)) else { continue }
                guard let title = lines.first(where: { $0.hasPrefix("SUMMARY:") }) else { throw invalid }
                try add(date, String(title.dropFirst(8)), off: true)
            }
            guard result.holidays.count >= 15 else { throw invalid }
        default:
            for day in try decoder.decode([PublicDay].self, from: data) {
                guard day.countryCode == region.rawValue else { throw invalid }
                if day.global && day.types.contains("Public") {
                    try add(day.date, day.localName, off: true)
                }
            }
        }
        guard (7...90).contains(result.holidays.count), result.workdays.count <= 30,
              result.holidays.keys.contains(where: { $0 % 10000 >= 1001 }) else { throw invalid }
        return result
    }
}

struct HolidayCache: Codable, Sendable {
    typealias Fetch = @Sendable (URL) async throws -> Data
    private(set) var years: [WeekendRule: [Int: HolidayYear]] = [:]
    private var nextCheck: [String: Date] = [:]
    static let file = URL.applicationSupportDirectory
        .appendingPathComponent("CodeUsage/holidays-v1.json")

    static func load(from url: URL = file) -> Self {
        guard let data = try? Data(contentsOf: url),
              let cache = try? JSONDecoder().decode(Self.self, from: data) else { return Self() }
        return cache
    }

    static func sourceName(_ region: WeekendRule) -> String {
        switch region {
        case .cn: return "holiday-cn"
        case .tw: return "TaiwanCalendar"
        case .mo: return L10n.text("澳门政府")
        case .saturdaySunday: return L10n.text("内置规则")
        default: return "Nager.Date"
        }
    }

    static func source(_ region: WeekendRule, year: Int) -> URL {
        let address: String
        switch region {
        case .cn: address = "https://raw.githubusercontent.com/NateScarlet/holiday-cn/master/\(year).json"
        case .tw: address = "https://raw.githubusercontent.com/ruyut/TaiwanCalendar/master/data/\(year).json"
        case .mo: address = "https://www.gov.mo/zh-hant/public-holidays/ical/"
        default: address = "https://date.nager.at/api/v3/PublicHolidays/\(year)/\(region.rawValue)"
        }
        return URL(string: address)!
    }

    static func download(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.httpShouldHandleCookies = false
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              response.url?.scheme == "https" else { throw URLError(.badServerResponse) }
        return data
    }

    // Run off the main actor. Cache retry times too, so restarting does not hammer missing years.
    func refreshed(now: Date = Date(), file: URL = file,
                   manual: (region: WeekendRule, year: Int)? = nil,
                   fetch: @escaping Fetch = { try await download($0) }) async -> Self {
        let year = Calendar(identifier: .gregorian).component(.year, from: now)
        var result = self
        await withTaskGroup(of: (WeekendRule, [Int], Data?).self) { group in
            for region in WeekendRule.allCases where region != .saturdaySunday {
                if let manual, region != manual.region { continue }
                let due = (manual.map { [$0.year] } ?? [year, year + 1]).filter { y in
                    if manual != nil { return true }
                    guard let next = nextCheck["\(region.rawValue)-\(y)"] else { return true }
                    return next <= now || next.timeIntervalSince(now) > 7 * 86400
                }
                for (url, years) in Dictionary(grouping: due, by: { Self.source(region, year: $0) }) {
                    group.addTask { (region, years, try? await fetch(url)) }
                }
            }
            for await (region, years, data) in group {
                for y in years {
                    let parsed = data.flatMap { try? HolidayYear.decode($0, region: region, year: y) }
                    if var parsed {
                        parsed.updatedAt = now
                        result.years[region, default: [:]][y] = parsed
                    }
                    result.nextCheck["\(region.rawValue)-\(y)"] = now.addingTimeInterval(parsed == nil ? 6 * 3600 : 7 * 86400)
                }
            }
        }
        guard !Task.isCancelled, nextCheck != result.nextCheck || years != result.years else { return self }
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(result).write(to: file, options: .atomic)
        } catch {
            NSLog("CodeUsage holiday cache: %@", error.localizedDescription)
            return self
        }
        return result
    }
}
