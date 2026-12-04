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
    private var apiAccountWindow: APIAccountWindowController?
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
        let controller = APIAccountWindowController(store: store, account: account, locale: localization.language.locale)
        apiAccountWindow = controller
        controller.onClose = { [weak self] in self?.apiAccountWindow = nil }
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
        let image = makeStatusImage()
        button.image = image
        button.toolTip = statusToolTip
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

    private var statusToolTip: String {
        let providers = store.visibleMenuBarProviders
        let api = store.visibleAPIAccounts.map { $0.name + " " + store.apiRemainingText(for: $0) }
        let detail = ([store.menuBarText(for: providers)] + api).filter { !$0.isEmpty }.joined(separator: " · ")
        guard !detail.isEmpty else { return L10n.text("打开 CodeUsage") }
        return L10n.format("menu.tooltip", detail)
    }

    private func makeStatusImage() -> NSImage {
        let providers = store.visibleMenuBarProviders
        if store.menuBarPresentationMode == .brief {
            return makeBriefStatusImage(hasVisibleProviders: !providers.isEmpty || !store.visibleAPIAccounts.isEmpty)
        }

        let height: CGFloat = 20
        let appLogoSize: CGFloat = 20
        let providerLogoSize: CGFloat = 13
        let groupSpacing: CGFloat = 7
        let valueSpacing: CGFloat = 3
        let font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.black
        ]

        let entries: [(title: String, provider: ProviderKind?, value: String)] = providers.map {
            ($0.title, $0, store.remainingText(for: $0))
        } + store.visibleAPIAccounts.map {
            ($0.name, $0.preset.iconProvider, store.apiRemainingText(for: $0))
        }
        let values = entries.map { entry in
            store.menuBarPresentationMode == .full ? "\(entry.title) \(entry.value)" : entry.value
        }
        let valueSizes = values.map {
            ($0 as NSString).size(withAttributes: attributes)
        }
        let providerWidths = valueSizes.map {
            providerLogoSize + valueSpacing + ceil($0.width)
        }
        let contentWidth = appLogoSize + providerWidths.reduce(0) {
            $0 + groupSpacing + $1
        }
        let width = contentWidth

        let image = NSImage(size: NSSize(width: ceil(width), height: height))
        image.lockFocus()
        NSColor.black.set()

        var x: CGFloat = 0
        draw(
            appLogoImage(size: appLogoSize),
            atX: x,
            size: appLogoSize,
            canvasHeight: height
        )
        x += appLogoSize

        for (index, entry) in entries.enumerated() {
            x += groupSpacing
            let logoDrawSize = providerLogoSize * (entry.provider.map { ProviderIconMetrics.visualScale(for: $0) } ?? 1)
            let logo = entry.provider.flatMap { providerLogoImage($0, size: providerLogoSize) }
                ?? NSImage(systemSymbolName: "key.horizontal", accessibilityDescription: entry.title)
            draw(
                logo,
                atX: x - (logoDrawSize - providerLogoSize) / 2,
                size: logoDrawSize,
                canvasHeight: height
            )
            x += providerLogoSize + valueSpacing

            let value = values[index] as NSString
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

    private func makeBriefStatusImage(hasVisibleProviders: Bool) -> NSImage {
        let height: CGFloat = 20
        let logoSize: CGFloat = 20
        let spacing: CGFloat = 5
        let value = store.lowestRemainingText as NSString
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: NSColor.black
        ]
        let valueSize = value.size(withAttributes: attributes)
        let width = logoSize + (hasVisibleProviders ? spacing + ceil(valueSize.width) : 0)
        let image = NSImage(size: NSSize(width: ceil(width), height: height))
        image.lockFocus()
        draw(
            appLogoImage(size: logoSize),
            atX: 0,
            size: logoSize,
            canvasHeight: height
        )
        if hasVisibleProviders {
            value.draw(
                at: NSPoint(
                    x: logoSize + spacing,
                    y: floor((height - valueSize.height) / 2) - 1
                ),
                withAttributes: attributes
            )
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
           let image = NSImage(contentsOf: url) {
            image.size = NSSize(width: size, height: size)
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
    let editAPIAccount: (APIAccount?) -> Void

    var body: some View {
        DashboardView(
            store: store,
            launchAtLogin: launchAtLogin,
            appUpdates: appUpdates,
            localization: localization,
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
