import AppKit
import CodeUsageDisplay
import Combine
import SwiftUI

extension Notification.Name {
    static let codeUsagePanelWillHide = Notification.Name(
        "CodeUsage.PanelWillHide"
    )
}

@MainActor
final class CodeUsageAppDelegate: NSObject, NSApplicationDelegate {
    private let store = UsageStore()
    private let launchAtLogin = LaunchAtLoginManager()
    private let appUpdates = AppUpdateManager()
    private let localization = LocalizationManager()
    private let launchAtLoginPromptKey = "launchAtLogin.didOffer.v1"
    private let panel: StatusMenuPanel = {
        let panel = StatusMenuPanel(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 420),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .popUpMenu
        panel.isFloatingPanel = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary, .transient]
        panel.animationBehavior = .none
        return panel
    }()
    private var apiAccountWindow: SettingsWindowController?
    private var notesWindow: SettingsWindowController?
    private var weekendWindow: SettingsWindowController?
    private var statusItem: NSStatusItem?
    private var storeCancellable: AnyCancellable?
    private var localizationCancellable: AnyCancellable?
    private var localEventMonitor: Any?
    private var globalEventMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.accessory)
        configureEditingMenu()

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem = item
        if let button = item.button {
            button.target = self
            button.action = #selector(togglePanel(_:))
            button.imagePosition = .imageOnly
            button.imageScaling = .scaleNone
        }

        panel.contentViewController = NSHostingController(
            rootView: StatusPanelRootView(
                store: store,
                launchAtLogin: launchAtLogin,
                appUpdates: appUpdates,
                localization: localization,
                showReleaseNotes: { [weak self] in self?.openReleaseNotes() },
                editWeekendRule: { [weak self] in self?.openWeekendEditor() },
                editAPIAccount: { [weak self] account in self?.openAPIAccountEditor(account) }
            )
        )
        panel.onCancel = { [weak self] in
            self?.hidePanel()
        }
        appUpdates.willShowUpdateUI = { [weak self] in
            self?.hidePanel()
        }
        storeCancellable = store.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async {
                guard let self else { return }
                self.updateStatusItem()
                if !self.panel.isVisible {
                    self.updatePanelSize()
                }
            }
        }
        localizationCancellable = localization.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async {
                guard let self else { return }
                self.updateStatusItem()
                self.updatePanelSize()
            }
        }

        updateStatusItem()
        updatePanelSize()
        store.start()
        if store.isSimulationMode {
            DispatchQueue.main.async { [weak self] in
                guard let self, let button = self.statusItem?.button else { return }
                self.showPanel(relativeTo: button)
            }
        } else {
            appUpdates.start()
            offerLaunchAtLoginIfNeeded()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        storeCancellable?.cancel()
        localizationCancellable?.cancel()
        stopDismissMonitoring()
    }

    /// AppKit text fields resolve Command shortcuts through the main menu even
    /// in an accessory app without a Dock icon.
    private func configureEditingMenu() {
        let menu = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: L10n.text("退出 CodeUsage"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        menu.addItem(appItem)
        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: L10n.text("编辑"))
        editMenu.addItem(withTitle: L10n.text("撤销"), action: Selector(("undo:")), keyEquivalent: "z")
        let redo = editMenu.addItem(withTitle: L10n.text("重做"), action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: L10n.text("剪切"), action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: L10n.text("复制"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: L10n.text("粘贴"), action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: L10n.text("全选"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu
        menu.addItem(editItem)
        NSApplication.shared.mainMenu = menu
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard urls.contains(where: { $0.scheme == "codeusage" }) else { return }
        showPanelFromStatusItem()
    }

    func applicationShouldHandleReopen(
        _ sender: NSApplication,
        hasVisibleWindows flag: Bool
    ) -> Bool {
        showPanelFromStatusItem()
        return true
    }

    @objc private func togglePanel(_ sender: NSStatusBarButton) {
        if let sheet = panel.attachedSheet {
            sheet.makeKeyAndOrderFront(nil)
            return
        }
        if panel.isVisible {
            hidePanel()
        } else {
            showPanel(relativeTo: sender)
        }
    }

    private func showPanel(relativeTo sender: NSStatusBarButton) {
        launchAtLogin.refreshStatus()
        updatePanelSize()
        sender.layoutSubtreeIfNeeded()
        positionPanel()
        panel.makeKeyAndOrderFront(nil)
        setStatusItemHighlighted(true)
        startDismissMonitoring()
    }

    private func openAPIAccountEditor(_ account: APIAccount?) {
        hidePanel()
        if let existing = apiAccountWindow { existing.present(); return }
        let title = L10n.text(account == nil ? "添加 API 账户" : "编辑 API 账户")
        let controller = SettingsWindowController(title: title, locale: localization.language.locale) { close in
            APIAccountEditorView(store: store, account: account, close: close)
        }
        apiAccountWindow = controller
        controller.onClose = { [weak self] in self?.apiAccountWindow = nil }
        controller.present()
    }

    private func openReleaseNotes() {
        hidePanel()
        if let existing = notesWindow { existing.present(); return }
        let controller = SettingsWindowController(title: L10n.text("更新说明"), locale: localization.language.locale) { close in
            ReleaseNotesView(version: appUpdates.version, close: close)
                .onAppear { [appUpdates] in appUpdates.markNotesViewed() }
        }
        notesWindow = controller
        controller.onClose = { [weak self] in self?.notesWindow = nil }
        controller.present()
    }

    private func openWeekendEditor() {
        hidePanel()
        if let existing = weekendWindow { existing.present(); return }
        let controller = SettingsWindowController(title: L10n.text("休息日设置"), locale: localization.language.locale) { close in
            WeekendEditor(store: store, save: { [store] draft, baseline in
                store.weekends.library.apply(draft, original: baseline)
                return store.weekends.library
            }, close: close)
        }
        weekendWindow = controller
        controller.onClose = { [weak self] in self?.weekendWindow = nil }
        controller.present()
    }

    private func showPanelFromStatusItem() {
        guard let button = statusItem?.button else { return }
        showPanel(relativeTo: button)
    }

    private func offerLaunchAtLoginIfNeeded() {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: launchAtLoginPromptKey) == nil else { return }
        if launchAtLogin.isRegistered {
            defaults.set(true, forKey: launchAtLoginPromptKey)
            return
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { [weak self] in
            guard let self else { return }
            defaults.set(true, forKey: self.launchAtLoginPromptKey)

            let alert = NSAlert()
            alert.alertStyle = .informational
            alert.messageText = L10n.text("登录时自动启动 CodeUsage？")
            alert.informativeText = L10n.text(
                "开启后，CodeUsage 会在你登录 Mac 时自动出现在状态栏。之后可在面板底部随时关闭。"
            )
            alert.addButton(withTitle: L10n.text("开启"))
            alert.addButton(withTitle: L10n.text("暂不"))
            NSApplication.shared.activate(ignoringOtherApps: true)

            guard alert.runModal() == .alertFirstButtonReturn else { return }
            if let message = self.launchAtLogin.setEnabled(true) {
                let errorAlert = NSAlert()
                errorAlert.alertStyle = .warning
                errorAlert.messageText = L10n.text("无法开启开机启动")
                errorAlert.informativeText = L10n.userFacing(message)
                errorAlert.addButton(withTitle: L10n.text("好"))
                errorAlert.runModal()
            }
        }
    }

    private func updateStatusItem() {
        guard let item = statusItem, let button = item.button else { return }
        let entries = store.menuBarEntries
        button.image = makeStatusImage(entries)
        let detail = entries.map(\.tooltip).joined(separator: " · ")
        button.toolTip = detail.isEmpty ? L10n.text("打开 CodeUsage") : L10n.format("menu.tooltip", detail)
        item.length = NSStatusItem.variableLength
        button.invalidateIntrinsicContentSize()
        if panel.isVisible {
            setStatusItemHighlighted(true)
        }
    }

    private func updatePanelSize() {
        guard let view = panel.contentViewController?.view else { return }
        view.layoutSubtreeIfNeeded()
        let fitting = view.fittingSize
        let desiredSize = NSSize(
            width: 360,
            height: min(max(fitting.height, 220), 720)
        )
        if abs(panel.frame.width - desiredSize.width) > 0.5
            || abs(panel.frame.height - desiredSize.height) > 0.5 {
            panel.setContentSize(desiredSize)
        }
    }

    private func positionPanel() {
        guard let button = statusItem?.button,
              let statusWindow = button.window else { return }

        statusWindow.layoutIfNeeded()
        button.layoutSubtreeIfNeeded()

        let buttonWindowRect = button.convert(button.bounds, to: nil)
        let buttonScreenRect = statusWindow.convertToScreen(buttonWindowRect)
        let screenFrame = (statusWindow.screen ?? NSScreen.main)?.visibleFrame
            ?? buttonScreenRect
        let panelSize = panel.frame.size
        let leftScreenMargin: CGFloat = 8
        let verticalGap: CGFloat = 4

        let idealX = buttonScreenRect.maxX - panelSize.width
        let minX = screenFrame.minX + leftScreenMargin
        let maxX = screenFrame.maxX - panelSize.width
        let x = min(max(idealX, minX), maxX)

        let idealY = buttonScreenRect.minY - verticalGap - panelSize.height
        let minY = screenFrame.minY + leftScreenMargin
        let maxY = screenFrame.maxY - panelSize.height
        let y = min(max(idealY, minY), maxY)

        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    private func hidePanel() {
        guard panel.isVisible else { return }
        NotificationCenter.default.post(
            name: .codeUsagePanelWillHide,
            object: panel
        )
        panel.orderOut(nil)
        setStatusItemHighlighted(false)
        stopDismissMonitoring()
        updatePanelSize()
    }

    private func setStatusItemHighlighted(_ highlighted: Bool) {
        guard let button = statusItem?.button else { return }
        button.highlight(highlighted)
        button.needsDisplay = true

        guard highlighted else { return }
        DispatchQueue.main.async { [weak self, weak button] in
            guard let self, let button, self.panel.isVisible else { return }
            button.highlight(true)
            button.needsDisplay = true
        }
    }

    private func startDismissMonitoring() {
        stopDismissMonitoring()

        localEventMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown, .keyDown]
        ) { [weak self] event in
            guard let self else { return event }

            // Sheets have their own NSWindow, so their keystrokes (including
            // paste) must not be classified as events outside the status panel.
            // Leave Escape and field shortcuts to the sheet's own responder chain.
            guard self.panel.attachedSheet == nil else { return event }

            if event.type == .keyDown, event.keyCode == 53 {
                self.hidePanel()
                return nil
            }

            if event.window === self.panel || self.isInsideStatusButton(event) {
                return event
            }

            self.hidePanel()
            return event
        }

        globalEventMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] _ in
            DispatchQueue.main.async {
                // Keep an open form alive while the user copies a key from
                // another app or interacts with a system Keychain prompt.
                guard let self, self.panel.attachedSheet == nil else { return }
                self.hidePanel()
            }
        }
    }

    private func stopDismissMonitoring() {
        if let localEventMonitor {
            NSEvent.removeMonitor(localEventMonitor)
            self.localEventMonitor = nil
        }
        if let globalEventMonitor {
            NSEvent.removeMonitor(globalEventMonitor)
            self.globalEventMonitor = nil
        }
    }

    private func isInsideStatusButton(_ event: NSEvent) -> Bool {
        guard let button = statusItem?.button,
              let buttonWindow = button.window,
              let eventWindow = event.window else { return false }

        let eventScreenPoint = eventWindow.convertToScreen(
            NSRect(origin: event.locationInWindow, size: .zero)
        ).origin
        let buttonWindowRect = button.convert(button.bounds, to: nil)
        let buttonScreenRect = buttonWindow.convertToScreen(buttonWindowRect)
        return buttonScreenRect.contains(eventScreenPoint)
    }

    private func makeStatusImage(_ entries: [UsageStore.MenuBarEntry]) -> NSImage {
        let preferences = store.menuBar
        if entries.isEmpty {
            // Keep the menu accessible even when every tool and the app logo are hidden.
            return (preferences.showsLogo ? appLogoImage(size: 20) : nil)
                ?? NSImage(systemSymbolName: "gearshape", accessibilityDescription: L10n.text("打开 CodeUsage"))!
        }
        let height: CGFloat = 20
        let appLogoSize: CGFloat = 20
        let providerLogoSize = preferences.toolIconSize
        let groupSpacing: CGFloat = 7
        let valueSpacing: CGFloat = preferences.showsIcons && preferences.showsValues ? 3 : 0
        let font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.black
        ]

        let valueSizes: [NSSize] = entries.map {
            preferences.showsValues ? ($0.value as NSString).size(withAttributes: attributes) : .zero
        }
        let providerWidths = valueSizes.map {
            providerLogoSize + valueSpacing + ceil($0.width)
        }
        let leadingWidth = preferences.showsLogo ? appLogoSize + groupSpacing : 0
        let width = leadingWidth + providerWidths.reduce(0, +) + CGFloat(entries.count - 1) * groupSpacing

        let image = NSImage(size: NSSize(width: ceil(width), height: height))
        image.lockFocus()
        NSColor.black.set()

        if preferences.showsLogo {
            draw(appLogoImage(size: appLogoSize), atX: 0, size: appLogoSize, canvasHeight: height)
        }
        var x = leadingWidth
        for (index, entry) in entries.enumerated() {
            if index > 0 { x += groupSpacing }
            if preferences.showsIcons {
                let logo = entry.provider.flatMap { providerLogoImage($0, size: providerLogoSize) }
                    ?? NSImage(systemSymbolName: "key.horizontal", accessibilityDescription: nil)
                if entry.isAPI {
                    APIStatusIcon.draw(logo, in: CGRect(x: x, y: 0, width: providerLogoSize, height: height))
                } else {
                    draw(logo, atX: x, size: providerLogoSize, canvasHeight: height)
                }
                x += providerLogoSize + valueSpacing
            }
            guard preferences.showsValues else { continue }
            let value = entry.value as NSString
            let valueSize = valueSizes[index]
            value.draw(
                at: NSPoint(
                    x: x,
                    y: floor((height - valueSize.height) / 2) - 1
                ),
                withAttributes: attributes
            )
            x += ceil(valueSize.width)
        }

        image.unlockFocus()
        image.isTemplate = true
        return image
    }

    private func appLogoImage(size: CGFloat) -> NSImage? {
        if let url = Bundle.main.resourceURL?
            .appendingPathComponent("statusbar-logo.svg"),
           let image = NSImage(contentsOf: url) {
            image.size = NSSize(width: size, height: size)
            image.isTemplate = true
            return image
        }

        return NSImage(
            systemSymbolName: "gauge.with.dots.needle.67percent",
            accessibilityDescription: "CodeUsage"
        )?.withSymbolConfiguration(
            NSImage.SymbolConfiguration(pointSize: size, weight: .semibold)
        )
    }

    private func providerLogoImage(_ provider: ProviderKind, size: CGFloat) -> NSImage? {
        if let url = Bundle.main.resourceURL?
            .appendingPathComponent("provider-\(provider.rawValue).svg"),
           let image = ProviderIconMetrics.icon(at: url) {
            return image
        }

        let fallback: String
        switch provider {
        case .codex: fallback = "sparkles"
        case .cursor: fallback = "cube"
        case .claude: fallback = "asterisk"
        case .antigravity: fallback = "sparkles"
        case .kiro: fallback = "wand.and.stars"
        case .qoder: fallback = "q.square"
        case .devin: fallback = "d.circle"
        case .deepseek: fallback = "water.waves"
        case .openai: fallback = "sparkles"
        }
        return NSImage(
            systemSymbolName: fallback,
            accessibilityDescription: provider.title
        )?.withSymbolConfiguration(
            NSImage.SymbolConfiguration(pointSize: size, weight: .regular)
        )
    }

    private func draw(
        _ image: NSImage?,
        atX x: CGFloat,
        size: CGFloat,
        canvasHeight: CGFloat
    ) {
        image?.draw(
            in: NSRect(
                x: x,
                y: floor((canvasHeight - size) / 2),
                width: size,
                height: size
            ),
            from: .zero,
            operation: .sourceOver,
            fraction: 1
        )
    }
}

private final class StatusMenuPanel: NSPanel {
    var onCancel: (() -> Void)?

    override var canBecomeKey: Bool {
        true
    }

    override var canBecomeMain: Bool {
        false
    }

    override func cancelOperation(_ sender: Any?) {
        onCancel?()
    }
}

private struct StatusPanelRootView: View {
    @ObservedObject var store: UsageStore
    @ObservedObject var launchAtLogin: LaunchAtLoginManager
    @ObservedObject var appUpdates: AppUpdateManager
    @ObservedObject var localization: LocalizationManager
    let showReleaseNotes: () -> Void
    let editWeekendRule: () -> Void
    let editAPIAccount: (APIAccount?) -> Void

    var body: some View {
        DashboardView(
            store: store,
            launchAtLogin: launchAtLogin,
            appUpdates: appUpdates,
            localization: localization,
            showReleaseNotes: showReleaseNotes,
            editWeekendRule: editWeekendRule,
            editAPIAccount: editAPIAccount
        )
            .environment(\.locale, localization.language.locale)
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.2), lineWidth: 1)
            }
    }
}
