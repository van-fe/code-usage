import AppKit
import Combine
import Sparkle

/// Sparkle owns version comparison, authenticated downloads, installation,
/// authorization when needed, and relaunching the menu bar app.
@MainActor
final class AppUpdateManager: ObservableObject {
    @Published private(set) var canCheckForUpdates = false
    @Published private(set) var automaticallyChecksForUpdates = false
    @Published private(set) var automaticallyDownloadsUpdates = false
    @Published private(set) var isStarted = false
    @Published private(set) var startupError: String?

    @Published private(set) var hasUnreadNotes: Bool
    private let notes: ReleaseNotesHistory
    var version: String { notes.version }

    func markNotesViewed() {
        guard hasUnreadNotes else { return }
        notes.markViewed()
        hasUnreadNotes = false
    }

    var willShowUpdateUI: (() -> Void)?
    private let controller: SPUStandardUpdaterController

    init() {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString")
            as? String ?? "—"
        let notes = ReleaseNotesHistory(version: version, defaults: .standard)
        self.notes = notes
        hasUnreadNotes = notes.isUnread
        controller = SPUStandardUpdaterController(
            startingUpdater: false,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )

        controller.updater.publisher(for: \.canCheckForUpdates)
            .assign(to: &$canCheckForUpdates)
        controller.updater.publisher(for: \.automaticallyChecksForUpdates)
            .assign(to: &$automaticallyChecksForUpdates)
        controller.updater.publisher(for: \.automaticallyDownloadsUpdates)
            .assign(to: &$automaticallyDownloadsUpdates)
    }

    func start() {
        guard !isStarted else { return }
        // `swift run` has no packaged Info.plist or installation destination.
        guard Bundle.main.bundleURL.pathExtension == "app" else { return }
        do {
            try controller.updater.start()
            isStarted = true
            startupError = nil
        } catch {
            startupError = L10n.text("无法启动应用更新")
        }
    }

    func checkForUpdates() {
        guard canCheckForUpdates else { return }
        willShowUpdateUI?()
        NSApplication.shared.activate(ignoringOtherApps: true)
        controller.checkForUpdates(nil)
    }

    func setAutomaticallyChecksForUpdates(_ enabled: Bool) {
        guard isStarted else { return }
        controller.updater.automaticallyChecksForUpdates = enabled
    }

    func setAutomaticallyDownloadsUpdates(_ enabled: Bool) {
        guard isStarted else { return }
        controller.updater.automaticallyDownloadsUpdates = enabled
    }
}
