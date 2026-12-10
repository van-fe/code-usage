import CoreFoundation
import Darwin
import Foundation

actor AntigravityProvider {
    static let quotaPath = "/exa.language_server_pb.LanguageServerService/RetrieveUserQuotaSummary"
    private let session: URLSession

    init(session: URLSession? = nil) {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 25
        configuration.timeoutIntervalForResource = 30
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        self.session = session ?? URLSession(configuration: configuration, delegate: AGYNoRedirects(), delegateQueue: nil)
    }

    func fetch() async throws -> ProviderSnapshot {
        guard let executable = ProviderInstallation.cliExecutable(for: .antigravity) else {
            throw UsageError.notInstalled("未找到 agy，请先安装 Antigravity CLI 或 Gemini App")
        }
        let process = try await Task.detached(priority: .utility) { try AGYQuotaProcess(executable: executable) }.value
        defer { process.stop() }
        let deadline = Date().addingTimeInterval(35)
        var runtime: Runtime?
        while Date() < deadline {
            try Task.checkCancellation()
            let log = process.readLog()
            if let state = Self.runtime(from: log) { runtime = state; break }
            guard process.isRunning else { throw Self.signInError }
            try await Task.sleep(nanoseconds: 150_000_000)
        }
        guard let runtime else {
            throw UsageError.timedOut("agy 用量查询超时，请先运行 agy 确认登录后重试")
        }
        let data = try await readQuota(port: runtime.port, csrf: process.csrf)
        return try Self.map(data: data, account: runtime.account)
    }

    func readQuota(port: Int, csrf: String) async throws -> Data {
        let request = try Self.quotaRequest(port: port, csrf: csrf)
        let data: Data
        let response: URLResponse
        do { (data, response) = try await session.data(for: request) }
        catch { throw UsageError.requestFailed("无法连接 agy 本机用量接口，请稍后重试") }
        guard let http = response as? HTTPURLResponse else {
            throw UsageError.invalidResponse("agy 用量响应格式不正确")
        }
        switch http.statusCode {
        case 200: break
        case 401, 403: throw Self.signInError
        case 429: throw UsageError.requestFailed("用量请求过于频繁，请稍后重试")
        default: throw UsageError.requestFailed("Antigravity HTTP \(http.statusCode)")
        }
        guard data.count <= 8 * 1024 * 1024 else { throw UsageError.invalidResponse("用量接口响应过大") }
        return data
    }

    static func quotaRequest(port: Int, csrf: String) throws -> URLRequest {
        guard (1...65535).contains(port), !csrf.isEmpty,
              csrf.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }) else {
            throw UsageError.invalidResponse("agy 本机接口地址不正确")
        }
        var request = URLRequest(url: URL(string: "http://127.0.0.1:\(port)\(quotaPath)")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(csrf, forHTTPHeaderField: "X-Codeium-Csrf-Token")
        request.httpBody = Data(#"{"request":{},"forceRefresh":true}"#.utf8)
        return request
    }

    struct Runtime: Equatable, Sendable {
        let port: Int
        let account: String
    }

    static func runtime(from log: String) -> Runtime? {
        guard let portExpression = try? NSRegularExpression(pattern: #"Language server listening on random port at (\d+) for HTTP\b"#),
              let accountExpression = try? NSRegularExpression(pattern: #"applyAuthResult: email=([^\s,]+), authMethod="#),
              let portMatch = portExpression.firstMatch(in: log, range: NSRange(log.startIndex..., in: log)),
              let portRange = Range(portMatch.range(at: 1), in: log), let port = Int(log[portRange]),
              (1...65535).contains(port),
              let accountMatch = accountExpression.matches(in: log, range: NSRange(log.startIndex..., in: log)).last,
              let accountRange = Range(accountMatch.range(at: 1), in: log) else { return nil }
        let account = String(log[accountRange])
        guard account.contains("@"), !account.contains("\r"), !account.contains("\n") else { return nil }
        return Runtime(port: port, account: account)
    }

    static func map(data: Data, account: String? = nil, now: Date = Date()) throws -> ProviderSnapshot {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let response = root.dictionary("response"),
              let groups = response["groups"] as? [[String: Any]] else {
            throw UsageError.invalidResponse("agy 用量响应格式不正确")
        }
        var metrics: [UsageMetric] = []
        var identifiers = Set<String>()
        for group in groups {
            guard let name = group["displayName"] as? String, !name.isEmpty,
                  let buckets = group["buckets"] as? [[String: Any]] else { continue }
            let groupTitle: String
            switch name {
            case "Gemini Models": groupTitle = "Gemini"
            case "Claude and GPT models": groupTitle = "Claude / GPT"
            default: groupTitle = name
            }
            let sorted = buckets.sorted { windowOrder($0["window"] as? String) < windowOrder($1["window"] as? String) }
            for bucket in sorted {
                guard let id = bucket["bucketId"] as? String, !id.isEmpty,
                      let remaining = bucket["remainingFraction"] as? NSNumber,
                      CFGetTypeID(remaining) != CFBooleanGetTypeID(), remaining.doubleValue.isFinite,
                      (0...1).contains(remaining.doubleValue), identifiers.insert(id).inserted else { continue }
                let window = bucket["window"] as? String
                let title: String
                let duration: TimeInterval?
                switch window {
                case "5h": title = L10n.text("5 小时额度"); duration = 18000
                case "weekly": title = L10n.text("7 天额度"); duration = 604800
                case "daily": title = L10n.text("日额度"); duration = 86400
                default:
                    guard let reported = bucket["displayName"] as? String, !reported.isEmpty else { continue }
                    title = reported; duration = nil
                }
                metrics.append(UsageMetric(id: id, title: "\(groupTitle) · \(title)",
                                           usedPercent: (1 - remaining.doubleValue) * 100,
                                           deadlineAt: DateParsing.date(from: bucket["resetTime"]),
                                           windowDuration: duration, group: .included,
                                           quotaPoolID: name))
            }
        }
        guard !metrics.isEmpty else { throw UsageError.requestFailed("agy 未返回可用额度，请运行 agy 并检查 /usage") }
        return ProviderSnapshot(provider: .antigravity, planName: nil, metrics: metrics, fetchedAt: now,
                                note: account, subscriptionCategory: .unknown)
    }

    private static func windowOrder(_ window: String?) -> Int {
        switch window { case "5h": return 0; case "daily": return 1; case "weekly": return 2; default: return 3 }
    }

    private static var signInError: UsageError {
        .notSignedIn("请先运行 agy 完成登录，再刷新 CodeUsage")
    }
}

/// Owns an isolated CLI process used only for its read-only quota RPC. The CLI
/// loads its own saved login. CodeUsage never reads its tokens or submits prompts.
private final class AGYQuotaProcess: @unchecked Sendable {
    let csrf = UUID().uuidString
    private let process = Process()
    private let directory: URL
    private let logURL: URL
    private let terminal: FileHandle
    private let slave: FileHandle
    private var stopped = false

    var isRunning: Bool { process.isRunning }

    init(executable: String) throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("CodeUsage-agy-\(UUID().uuidString)")
        logURL = directory.appendingPathComponent("usage.log")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false,
                                                attributes: [.posixPermissions: 0o700])
        var masterDescriptor: Int32 = -1
        var slaveDescriptor: Int32 = -1
        var size = winsize(ws_row: 40, ws_col: 160, ws_xpixel: 0, ws_ypixel: 0)
        guard openpty(&masterDescriptor, &slaveDescriptor, nil, nil, &size) == 0 else {
            try? FileManager.default.removeItem(at: directory)
            throw UsageError.requestFailed("无法启动 agy 用量查询")
        }
        terminal = FileHandle(fileDescriptor: masterDescriptor, closeOnDealloc: true)
        slave = FileHandle(fileDescriptor: slaveDescriptor, closeOnDealloc: true)
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = ["--csrf_token=\(csrf)", "--log-file=\(logURL.path)"]
        // The empty directory remains untrusted: no workspace permission is granted.
        process.currentDirectoryURL = directory
        var environment = ProcessInfo.processInfo.environment
        environment["TERM"] = "xterm-256color"
        environment["BROWSER"] = "/usr/bin/false"
        // Select the CLI's documented browserless login flow if reauthentication
        // is required. Background refresh must never open a sign-in browser.
        environment["SSH_CONNECTION"] = "127.0.0.1 1 127.0.0.1 1"
        process.environment = environment
        process.standardInput = slave
        process.standardOutput = slave
        process.standardError = slave
        // Drain terminal rendering without retaining account or conversation text.
        terminal.readabilityHandler = { handle in
            if (try? handle.read(upToCount: 65536))?.isEmpty != false { handle.readabilityHandler = nil }
        }
        do { try process.run() }
        catch {
            terminal.readabilityHandler = nil
            try? terminal.close(); try? slave.close()
            try? FileManager.default.removeItem(at: directory)
            throw UsageError.requestFailed("无法启动 agy 用量查询")
        }
    }

    func readLog() -> String {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: logURL.path),
              (attributes[.size] as? NSNumber)?.intValue ?? 0 <= 4 * 1024 * 1024 else { return "" }
        return (try? String(contentsOf: logURL, encoding: .utf8)) ?? ""
    }

    func stop() {
        guard !stopped else { return }
        stopped = true
        if process.isRunning {
            process.terminate()
            for _ in 0..<20 {
                if !process.isRunning { break }
                usleep(25_000)
            }
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
            process.waitUntilExit()
        }
        terminal.readabilityHandler = nil
        try? terminal.close(); try? slave.close()
        try? FileManager.default.removeItem(at: directory)
    }

    deinit { stop() }
}

private final class AGYNoRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
