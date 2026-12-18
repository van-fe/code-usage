import AppKit
import CodeUsageDisplay
import SwiftUI

let suggestedUsageColor = Color(red: 0.22, green: 0.78, blue: 0.53)

struct DashboardView: View {
    @ObservedObject var store: UsageStore
    @ObservedObject var launchAtLogin: LaunchAtLoginManager
    @ObservedObject var appUpdates: AppUpdateManager
    @ObservedObject var localization: LocalizationManager
    @State private var showsArchivedProviders = false
    let showReleaseNotes: () -> Void
    let editWeekendRule: () -> Void
    let editAPIAccount: (APIAccount?) -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if store.isSimulationMode {
                simulationSwitcher
                Divider()
            }
            ScrollView(.vertical) {
                providerContent
            }
            .frame(maxHeight: 600)
            Divider()
            footer
        }
        .frame(width: 360)
    }

    private func weekendBinding(_ id: String) -> Binding<Bool> {
        Binding(
            get: { store.weekends.excludedIDs.contains(id) },
            set: { enabled in
                store.weekends.setExcluded(enabled, for: id)
            }
        )
    }

    private var providerContent: some View {
        VStack(spacing: 12) {
            if store.installedProviders.isEmpty && store.apiAccounts.isEmpty {
                emptyState
            } else if store.displayedProviders.isEmpty && store.apiAccounts.isEmpty {
                allProvidersArchivedState
            } else {
                ForEach(store.displayedProviders) { provider in
                    ProviderCard(
                        provider: provider,
                        state: store.state(for: provider),
                        skipsWeekends: weekendBinding(provider.id),
                        weekendRule: store.activeSchedule,
                        showsSubscriptionGroups: store.isSimulationMode,
                        isShownInMenuBar: store.isShownInMenuBar(provider),
                        cursorIndividualLimitDollars: store.cursorIndividualLimitDollars,
                        toggleMenuBarVisibility: {
                            store.toggleMenuBarVisibility(provider)
                        },
                        authorizeKeychain: { Task { await store.authorizeClientKeychain(provider) } },
                        archiveProvider: {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                showsArchivedProviders = true
                                store.archive(provider)
                            }
                        },
                        setCursorIndividualLimitDollars: { value in
                            store.setCursorIndividualLimitDollars(value)
                        }
                    )
                }
            }
            ForEach(store.apiAccounts) { account in
                APIAccountCard(account: account, state: store.apiState(for: account),
                               skipsWeekends: weekendBinding(account.displayID),
                               weekendRule: store.activeSchedule,
                               isAuthorizing: store.isAuthorizingAPIKeychain,
                               authorize: { Task { await store.authorizeAPIKeychain(account) } },
                               edit: { editAPIAccount(account) },
                               toggleMenuBar: { store.toggleAPIMenuBar(account) },
                               delete: { try store.deleteAPIAccount(account) })
            }
            if !store.archivedProvidersList.isEmpty {
                archivedProvidersSection
            }
            if let error = store.apiAccountConfigurationError {
                Text(L10n.userFacing(error)).font(.caption).foregroundStyle(.orange)
            }
            if !store.isSimulationMode {
                Button { editAPIAccount(nil) } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "plus.circle")
                        Text("添加 API 账户")
                    }
                    .font(.caption.weight(.medium))
                    .padding(.horizontal, 12).padding(.vertical, 11)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .background(.secondary.opacity(0.045), in: RoundedRectangle(cornerRadius: 10))
                .frame(maxWidth: .infinity, alignment: .center)
                .accessibilityLabel("添加 API 账户")
            }
        }
        .padding(14)
    }

    private var allProvidersArchivedState: some View {
        VStack(spacing: 8) {
            Image(systemName: "archivebox")
                .font(.system(size: 25, weight: .regular))
                .foregroundStyle(.secondary)
            Text("所有已安装工具均已归档")
                .font(.headline)
            Text("可在下方的已归档列表中恢复显示。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 100)
    }

    private var archivedProvidersSection: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    showsArchivedProviders.toggle()
                }
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(showsArchivedProviders ? 90 : 0))
                        .animation(
                            .easeInOut(duration: 0.18),
                            value: showsArchivedProviders
                        )
                    Label("已归档", systemImage: "archivebox")
                        .font(.caption.weight(.semibold))
                    Text("\(store.archivedProvidersList.count)")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background(.primary.opacity(0.06), in: Capsule())
                    Spacer()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(11)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(L10n.text(showsArchivedProviders ? "收起已归档列表" : "展开已归档列表"))
            .accessibilityLabel(L10n.format(
                "archive.accessibility_count",
                store.archivedProvidersList.count
            ))
            .accessibilityValue(L10n.text(showsArchivedProviders ? "已展开" : "已收起"))
            .accessibilityHint(L10n.text(showsArchivedProviders ? "点击收起列表" : "点击展开列表"))

            if showsArchivedProviders {
                Divider()
                    .padding(.horizontal, 11)

                VStack(spacing: 0) {
                    ForEach(store.archivedProvidersList) { provider in
                        HStack(spacing: 8) {
                            ProviderAppIcon(provider: provider, size: 18)
                            Text(provider.title)
                                .font(.caption.weight(.medium))
                            if !store.installedProviders.contains(provider) {
                                Text("未检测到安装")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("取消归档") {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    store.unarchive(provider)
                                }
                            }
                            .buttonStyle(CompactActionButtonStyle())
                            .font(.caption2)
                            .accessibilityLabel(L10n.format(
                                "archive.unarchive_provider",
                                provider.title
                            ))
                        }
                        .padding(.vertical, 7)

                        if provider != store.archivedProvidersList.last {
                            Divider()
                        }
                    }
                }
                .padding(.horizontal, 11)
                .padding(.bottom, 4)
            }
        }
        .background(.secondary.opacity(0.045), in: RoundedRectangle(cornerRadius: 10))
    }

    private var emptyState: some View {
        VStack(spacing: 11) {
            Image(systemName: "gauge.with.dots.needle.67percent")
                .font(.system(size: 28, weight: .regular))
                .foregroundStyle(.secondary)

            Text("未检测到支持的工具")
                .font(.headline)

            Text(L10n.text("安装并登录支持的工具后刷新，支持 Devin 和 DeepSeek Harness。"))
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                Task { await store.refresh() }
            } label: {
                Label("重新检测", systemImage: "arrow.clockwise")
            }
            .buttonStyle(CompactActionButtonStyle())
            .font(.caption)
            .disabled(store.isRefreshing)
        }
        .frame(maxWidth: .infinity, minHeight: 150)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            CodeUsageLogo(size: 18)

            VStack(alignment: .leading, spacing: 2) {
                Text("CodeUsage")
                    .font(.headline)

                Text(L10n.text(store.isSimulationMode
                    ? "订阅模拟"
                    : "Codex、Grok Build、Claude 等 AI 编程工具用量一览"))
                    .font(.system(size: 9, weight: .regular))
                    .foregroundStyle(Color.secondary.opacity(0.82))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .allowsTightening(true)
            }

            Spacer(minLength: 4)

            ZStack {
                Button {
                    Task { await store.refresh() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 13, weight: .regular))
                        .frame(width: 14, height: 14)
                }
                .buttonStyle(CompactIconButtonStyle())
                .help(L10n.text(store.isSimulationMode
                    ? "重置当前模拟数据"
                    : "刷新所有工具的用量"))
                .accessibilityLabel(L10n.text(store.isSimulationMode
                    ? "重置当前模拟数据"
                    : "刷新所有工具的用量"))
                .opacity(store.isRefreshing ? 0 : 1)
                .disabled(store.isRefreshing)

                ProgressView()
                    .controlSize(.small)
                    .frame(width: 20, height: 20)
                    .opacity(store.isRefreshing ? 1 : 0)
            }
            .frame(width: 28, height: 28, alignment: .center)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var simulationSwitcher: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Label("按订阅类型预览", systemImage: "rectangle.3.group")
                    .font(.caption.weight(.semibold))
                Spacer()
                Text("模拟数据")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.accentColor.opacity(0.12), in: Capsule())
            }

            Picker(
                "订阅类型",
                selection: Binding(
                    get: { store.simulationCategory ?? .freeTrial },
                    set: { store.setSimulationCategory($0) }
                )
            ) {
                ForEach([
                    SubscriptionCategory.freeTrial,
                    .individual,
                    .team,
                    .enterprise
                ]) { category in
                    Text(category.title).tag(category)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .controlSize(.small)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(Color.accentColor.opacity(0.045))
    }

    private var footer: some View {
        HStack(spacing: 8) {
            if store.isSimulationMode {
                Text("模拟数据 · 不读取真实账号")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else if let widgetSyncError = store.widgetSyncError {
                Label("小组件同步失败", systemImage: "exclamationmark.triangle")
                    .font(.caption2)
                    .foregroundStyle(.orange)
                    .help(widgetSyncError)
            } else if let updated = store.lastUpdated {
                Text(L10n.format(
                    "updated_at",
                    L10n.shortTime(updated)
                ))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                Text("每 5 分钟自动刷新")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let account = store.pendingAPIKeychainAccount {
                Button {
                    Task { await store.authorizeAPIKeychain(account) }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "key")
                            .rotationEffect(.degrees(45))
                            .frame(width: 12, height: 12)
                        Text("授权钥匙串")
                    }
                    .font(.caption.weight(.medium))
                    .fixedSize()
                }
                .buttonStyle(CompactActionButtonStyle())
                .disabled(store.isAuthorizingAPIKeychain)
                .opacity(store.isAuthorizingAPIKeychain ? 0.45 : 1)
                .help("需要授权才能读取已保存的 API Key")
                .accessibilityLabel("授权钥匙串")
                .accessibilityHint("需要授权才能读取已保存的 API Key")
            }
            if appUpdates.hasUnreadNotes && !store.isSimulationMode {
                Button(action: showReleaseNotes) {
                    Text("查看更新")
                        .font(.caption.weight(.medium))
                        .fixedSize()
                }
                .buttonStyle(CompactActionButtonStyle())
            }
            Menu {
                Picker(
                    selection: Binding(
                        get: { localization.language },
                        set: { localization.setLanguage($0) }
                    )
                ) {
                    Text(LocalizedStringKey(AppLanguage.system.nativeTitle))
                        .tag(AppLanguage.system)

                    Divider()

                    ForEach(AppLanguage.allCases.dropFirst()) { language in
                        Text(verbatim: language.nativeTitle).tag(language)
                    }
                } label: {
                    Label("语言", systemImage: "globe")
                }
                .id(localization.language)

                Menu {
                    Toggle("显示 CodeUsage Logo", isOn: $store.menuBar.showsLogo)
                    Toggle("显示工具图标", isOn: $store.menuBar.showsIcons)
                    Toggle("显示用量数值", isOn: $store.menuBar.showsValues)
                    Divider()
                    Picker("显示用量数值", selection: $store.menuBar.value) {
                        Text("显示剩余").tag(MenuBarValue.remaining)
                        Text("显示已用").tag(MenuBarValue.used)
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                } label: {
                    Label("状态栏展示", systemImage: "menubar.rectangle")
                }

                Button(action: editWeekendRule) {
                    Label("休息日设置", systemImage: "calendar")
                }

                if !store.isSimulationMode {
                    Divider()

                    Toggle(isOn: Binding(
                        get: { store.isCloudSyncEnabled },
                        set: { store.setCloudSyncEnabled($0) }
                    )) {
                        Label("iCloud 同步", systemImage: "icloud")
                    }

                    Toggle(isOn: Binding(
                        get: { launchAtLogin.isEnabled },
                        set: { launchAtLogin.setEnabled($0) }
                    )) {
                        Label("登录时启动", systemImage: "arrow.right.square")
                    }

                    if launchAtLogin.requiresApproval {
                        Button {
                            launchAtLogin.openApprovalSettings()
                        } label: {
                            Label("打开登录项设置", systemImage: "exclamationmark.circle")
                        }
                    } else if let error = launchAtLogin.errorMessage {
                        Button {} label: {
                            Label(
                                L10n.userFacing(error),
                                systemImage: "exclamationmark.circle"
                            )
                        }
                        .disabled(true)
                    }
                }

                Divider()

                updateMenu

                Button {
                    openGitHubRepository()
                } label: {
                    Label {
                        Text("GitHub 主页")
                    } icon: {
                        GitHubMarkIcon(size: 12)
                            .frame(width: 14, height: 14)
                    }
                }

                Divider()

                Button {
                    NSApplication.shared.terminate(nil)
                } label: {
                    Label("退出", systemImage: "power")
                }
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 10, weight: .medium))
                    .frame(width: 12, height: 12)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .modifier(CompactMenuHoverStyle())
            .help(settingsMenuHelp)
            .accessibilityLabel("设置与链接")

        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var updateMenu: some View {
        Menu {
            Text(verbatim: "CodeUsage \(appUpdates.version)")
            if let error = appUpdates.startupError {
                Text(verbatim: error)
            }
            Button("更新说明…", action: showReleaseNotes)
            Button("检查更新…") { appUpdates.checkForUpdates() }
                .disabled(!appUpdates.canCheckForUpdates || store.isSimulationMode)

            Divider()

            Toggle(
                "自动检查更新",
                isOn: Binding(
                    get: { appUpdates.automaticallyChecksForUpdates },
                    set: { appUpdates.setAutomaticallyChecksForUpdates($0) }
                )
            )
            .disabled(!appUpdates.isStarted || store.isSimulationMode)

            Toggle(
                "自动下载并安装更新",
                isOn: Binding(
                    get: { appUpdates.automaticallyDownloadsUpdates },
                    set: { appUpdates.setAutomaticallyDownloadsUpdates($0) }
                )
            )
            .disabled(!appUpdates.isStarted
                || !appUpdates.automaticallyChecksForUpdates
                || store.isSimulationMode)
            .help(L10n.text("更新会在后台下载并校验，在退出时安装；也可选择立即安装并重新启动。"))
        } label: {
            Label("软件更新", systemImage: "arrow.triangle.2.circlepath")
        }
    }

    private var settingsMenuHelp: String {
        var details = [L10n.text("设置与链接")]
        if !store.isSimulationMode {
            details.append(cloudSyncHelp)
            details.append(launchAtLoginHelp)
            if let error = launchAtLogin.errorMessage {
                details.append(L10n.userFacing(error))
            }
        }
        return details.joined(separator: "\n")
    }

    private var launchAtLoginHelp: String {
        if launchAtLogin.requiresApproval {
            return L10n.text("开机启动还没生效。请到“系统设置 → 通用 → 登录项”允许 CodeUsage。")
        }
        if launchAtLogin.isEnabled {
            return L10n.text("关闭后，CodeUsage 将不再随 Mac 登录自动启动。")
        }
        return L10n.text("开启后，登录 Mac 时会自动启动 CodeUsage。")
    }

    private var cloudSyncHelp: String {
        switch store.cloudSyncStatus {
        case .disabled:
            return L10n.text("将用量快照、日历和各模型的休息日开关同步到 iCloud。")
        case .idle:
            return L10n.text("下次刷新时同步日历和用量。")
        case .syncing:
            return L10n.text("正在同步到 iCloud…")
        case .synced(let date):
            return L10n.format(
                "cloud.last_synced",
                L10n.shortTime(date)
            )
        case .unavailable(let message):
            return L10n.userFacing(message)
        }
    }

    private func openGitHubRepository() {
        guard let url = URL(string: "https://github.com/van-fe/code-usage") else { return }
        NSWorkspace.shared.open(url)
    }
}

private struct CodeUsageLogo: View {
    let size: CGFloat

    var body: some View {
        Group {
            if let icon = templateIcon {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .renderingMode(.template)
            } else {
                Image(systemName: "gauge.with.dots.needle.67percent")
                    .resizable()
                    .scaledToFit()
            }
        }
        .frame(width: size, height: size)
        .foregroundStyle(.primary)
        .accessibilityLabel("CodeUsage")
    }

    private var templateIcon: NSImage? {
        guard let resourceURL = Bundle.main.resourceURL?
            .appendingPathComponent("statusbar-logo.svg"),
              let image = NSImage(contentsOf: resourceURL) else { return nil }
        image.isTemplate = true
        return image
    }
}

private struct GitHubMarkIcon: View {
    let size: CGFloat

    var body: some View {
        Group {
            if let icon = templateIcon {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .renderingMode(.template)
            } else {
                Image(systemName: "link")
                    .resizable()
                    .scaledToFit()
            }
        }
        .frame(width: size, height: size)
        .foregroundStyle(.primary)
        .accessibilityHidden(true)
    }

    private var templateIcon: NSImage? {
        guard let resourceURL = Bundle.main.resourceURL?
            .appendingPathComponent("github-mark.svg"),
              let image = NSImage(contentsOf: resourceURL) else { return nil }
        image.size = NSSize(width: size, height: size)
        image.isTemplate = true
        return image
    }
}

struct PlanBadge: View {
    let text: String

    private let maximumTextWidth: CGFloat = 104

    var body: some View {
        Group {
            if needsTooltip {
                truncatedBadge.arrowHoverHelp(
                    L10n.format("plan.name", text),
                    width: tooltipWidth
                )
            } else {
                fullBadge
            }
        }
    }

    private var fullBadge: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.secondary.opacity(0.12), in: Capsule())
            .contentShape(Capsule())
            .accessibilityLabel(L10n.format("plan.name", text))
    }

    private var truncatedBadge: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .lineLimit(1)
            .truncationMode(.tail)
            .frame(width: maximumTextWidth, alignment: .leading)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.secondary.opacity(0.12), in: Capsule())
            .contentShape(Capsule())
            .accessibilityLabel(L10n.format("plan.name", text))
    }

    private var textWidth: CGFloat {
        (text as NSString).size(withAttributes: [
            .font: NSFont.systemFont(
                ofSize: NSFont.smallSystemFontSize,
                weight: .semibold
            )
        ]).width
    }

    private var needsTooltip: Bool {
        textWidth > maximumTextWidth
    }

    private var tooltipWidth: CGFloat {
        min(max(ceil(textWidth) + 28, 140), 280)
    }
}

struct MenuBarVisibilityButton: View {
    let isShownInMenuBar: Bool
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            Image(systemName: isShownInMenuBar ? "eye" : "eye.slash")
                .resizable()
                .scaledToFit()
                .frame(width: 11, height: 11)
                .frame(width: 12, height: 12)
                .foregroundStyle(.secondary)
        }
        .buttonStyle(CompactIconButtonStyle())
        .help(L10n.text(isShownInMenuBar ? "从状态栏隐藏" : "在状态栏显示"))
        .accessibilityLabel(L10n.text(isShownInMenuBar ? "从状态栏隐藏" : "在状态栏显示"))
    }
}

struct CardMoreActionsMenu<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        Menu {
            content
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 8, weight: .semibold))
                .frame(width: 12, height: 12)
                .foregroundStyle(.secondary)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .modifier(CompactMenuHoverStyle())
        .help("更多操作")
    }
}

struct CardHeaderActions<Content: View>: View {
    let isShownInMenuBar: Bool
    let toggleMenuBarVisibility: () -> Void
    let accessibilityLabel: String
    private let content: Content

    init(
        isShownInMenuBar: Bool,
        toggleMenuBarVisibility: @escaping () -> Void,
        accessibilityLabel: String,
        @ViewBuilder content: () -> Content
    ) {
        self.isShownInMenuBar = isShownInMenuBar
        self.toggleMenuBarVisibility = toggleMenuBarVisibility
        self.accessibilityLabel = accessibilityLabel
        self.content = content()
    }

    var body: some View {
        HStack(spacing: 4) {
            MenuBarVisibilityButton(isShownInMenuBar: isShownInMenuBar, toggle: toggleMenuBarVisibility)
            CardMoreActionsMenu { content }
                .accessibilityLabel(accessibilityLabel)
        }
        .fixedSize()
    }
}

private struct ProviderCard: View {
    let provider: ProviderKind
    let state: ProviderDisplayState
    @Binding var skipsWeekends: Bool
    let weekendRule: WorkSchedule
    private var excludedDays: WorkSchedule? { skipsWeekends ? weekendRule : nil }
    let showsSubscriptionGroups: Bool
    let isShownInMenuBar: Bool
    let cursorIndividualLimitDollars: Double?
    let toggleMenuBarVisibility: () -> Void
    let authorizeKeychain: () -> Void
    let archiveProvider: () -> Void
    let setCursorIndividualLimitDollars: (Double?) -> Void
    @State private var isEditingCursorLimit = false
    @State private var cursorLimitDraft = ""
    @State private var copiedLoginCommand: String?
    @State private var expandedMetricSectionIDs: Set<String> = []
    @FocusState private var cursorLimitFieldFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                ProviderAppIcon(provider: provider, size: 20)
                Text(provider.title).font(.headline)
                if let plan = state.snapshot?.planName, !plan.isEmpty {
                    PlanBadge(text: plan)
                }
                Spacer()
                CardHeaderActions(
                    isShownInMenuBar: isShownInMenuBar,
                    toggleMenuBarVisibility: toggleMenuBarVisibility,
                    accessibilityLabel: L10n.format("provider.more_actions", provider.title)
                ) {
                    if !showsSubscriptionGroups && (provider == .cursor || provider == .claude) {
                        Button(action: authorizeKeychain) {
                            Label("授权钥匙串读取", systemImage: "key")
                        }
                        Divider()
                    }
                    if hasOpenActions {
                        if let applicationTitle = ProviderAppLauncher.applicationTitle(for: provider) {
                            Button {
                                ProviderAppLauncher.openApplication(provider)
                            } label: {
                                Label(L10n.userFacing(applicationTitle), systemImage: applicationIcon)
                            }
                        }
                        if ProviderInstallation.cliExecutable(for: provider) != nil {
                            Button {
                                ProviderAppLauncher.openCLI(provider)
                            } label: {
                                Label(cliActionTitle, systemImage: "terminal")
                            }
                        }
                        Divider()
                    }
                    Toggle("休息日不使用", isOn: $skipsWeekends)
                    Divider()
                    Button(action: archiveProvider) {
                        Label("归档", systemImage: "archivebox")
                    }
                }
                if state.isStale {
                    Text("旧数据")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }

            if let snapshot = state.snapshot {
                metricsContent(snapshot.metrics)
                if let note = snapshot.note {
                    Text(L10n.userFacing(note))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                if let error = state.errorMessage {
                    errorContent(error, isStale: true)
                }
            } else if let error = state.errorMessage {
                errorContent(error, isStale: false)
            } else {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("正在读取…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(12)
        .background(.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder
    private func errorContent(_ error: String, isStale: Bool) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Label(
                L10n.userFacing(error),
                systemImage: isStale
                    ? "exclamationmark.triangle.fill"
                    : "exclamationmark.circle"
            )
            .font(isStale ? .caption2 : .caption)
            .foregroundStyle(isStale ? Color.orange : Color.secondary)
            .fixedSize(horizontal: false, vertical: true)

            if state.requiresSignIn {
                if provider == .openai {
                    Text("请从底部设置菜单打开 OpenAI API 设置，更换密钥后刷新。")
                        .font(.caption2).foregroundStyle(.secondary)
                } else if let command = ProviderInstallation.loginCommand(for: provider) {
                    Text("请在终端运行以下命令，登录完成后刷新：")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 6) {
                        Text(command)
                            .font(.system(size: 10.5, design: .monospaced))
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .textSelection(.enabled)
                        Spacer(minLength: 2)
                        Button {
                            copyLoginCommand(command)
                        } label: {
                            Label(
                                copiedLoginCommand == command ? "已复制" : "复制",
                                systemImage: copiedLoginCommand == command
                                    ? "checkmark"
                                    : "doc.on.doc"
                            )
                        }
                        .buttonStyle(CompactActionButtonStyle())
                        .font(.caption2)
                        .accessibilityLabel(L10n.format(
                            "provider.copy_login_command",
                            provider.title
                        ))
                    }
                    .padding(.vertical, 5)
                    .padding(.horizontal, 7)
                    .background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 6))
                } else {
                    Text("请从右上角菜单打开应用，完成登录后刷新。")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func copyLoginCommand(_ command: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(command, forType: .string)
        copiedLoginCommand = command
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            if copiedLoginCommand == command {
                copiedLoginCommand = nil
            }
        }
    }

    private var applicationIcon: String {
        switch provider {
        case .cursor, .kiro, .qoder:
            return "chevron.left.forwardslash.chevron.right"
        case .codex, .claude, .antigravity, .devin, .deepseek, .openai:
            return "macwindow"
        }
    }

    private var hasOpenActions: Bool {
        ProviderAppLauncher.applicationTitle(for: provider) != nil ||
            ProviderInstallation.cliExecutable(for: provider) != nil
    }

    private var cliActionTitle: String {
        switch provider {
        case .codex: return L10n.text("在终端启动 Codex")
        case .cursor: return L10n.text("在终端启动 Grok Build CLI")
        case .claude: return L10n.text("在终端启动 Claude Code")
        case .antigravity: return L10n.text("在终端启动 Antigravity CLI")
        case .kiro: return L10n.text("在终端启动 Kiro CLI")
        case .qoder: return L10n.text("在终端启动 Qoder CLI")
        case .devin: return "Devin"
        case .deepseek: return "DeepSeek Harness"
        case .openai: return "OpenAI API"
        }
    }

    private struct MetricSection: Identifiable {
        let id: String
        let group: UsageMetric.Group?
        var metrics: [UsageMetric]
    }

    private func metricsContent(_ metrics: [UsageMetric]) -> some View {
        let groups = metrics.compactMap(\.group)
        let showsGroupHeaders = showsSubscriptionGroups ||
            groups.dropFirst().contains { $0 != groups.first }
        let sections = metricSections(metrics)
        return VStack(alignment: .leading, spacing: 9) {
            ForEach(sections.indices, id: \.self) { index in
                let section = sections[index]
                let groupTimeline = sharedTimeline(for: section.metrics)
                if showsGroupHeaders,
                   let group = section.group {
                    metricGroupHeader(
                        group,
                        isFirst: index == 0,
                        timeline: groupTimeline
                    )
                }
                if let summaryMetric = section.metrics.first {
                    metricRow(
                        summaryMetric,
                        showsInlineTimeline: !showsGroupHeaders || groupTimeline == nil
                    )
                }
                if section.metrics.count > 1 {
                    metricDetails(
                        section,
                        showsInlineTimeline: !showsGroupHeaders || groupTimeline == nil
                    )
                }
            }
        }
    }

    private func metricSections(_ metrics: [UsageMetric]) -> [MetricSection] {
        var sections: [MetricSection] = []
        for metric in metrics {
            if let lastIndex = sections.indices.last,
               sections[lastIndex].group == metric.group {
                sections[lastIndex].metrics.append(metric)
            } else {
                let groupID = metric.group?.rawValue ?? "ungrouped"
                sections.append(MetricSection(
                    id: "\(groupID)-\(sections.count)",
                    group: metric.group,
                    metrics: [metric]
                ))
            }
        }
        return sections
    }

    @ViewBuilder
    private func metricDetails(
        _ section: MetricSection,
        showsInlineTimeline: Bool
    ) -> some View {
        let isExpanded = expandedMetricSectionIDs.contains(section.id)
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    if isExpanded {
                        expandedMetricSectionIDs.remove(section.id)
                    } else {
                        expandedMetricSectionIDs.insert(section.id)
                    }
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 8, weight: .semibold))
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                    Text(isExpanded
                        ? L10n.text("收起明细")
                        : L10n.format(
                            "metrics.additional_details",
                            section.metrics.count - 1
                        ))
                    Spacer(minLength: 0)
                }
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(L10n.text(isExpanded ? "收起用量明细" : "展开全部用量明细"))
            .accessibilityLabel(
                isExpanded
                    ? L10n.format("metrics.collapse_provider", provider.title)
                    : L10n.format(
                        "metrics.expand_provider",
                        provider.title,
                        section.metrics.count - 1
                    )
            )
            .accessibilityValue(L10n.text(isExpanded ? "已展开" : "已收起"))

            if isExpanded {
                ForEach(Array(section.metrics.dropFirst())) { metric in
                    metricRow(metric, showsInlineTimeline: showsInlineTimeline)
                }
            }
        }
        .padding(.leading, 8)
    }

    private struct SharedMetricTimeline: Equatable {
        let metric: UsageMetric
        let suggestedPercent: Int?
    }

    private func sharedTimeline(for metrics: [UsageMetric]) -> SharedMetricTimeline? {
        let progressMetrics = metrics.filter(\.showsProgress)
        guard !progressMetrics.isEmpty else { return nil }

        let deadlines = progressMetrics.compactMap { $0.deadlineDescription() }
        guard deadlines.count == progressMetrics.count,
              let deadline = deadlines.first,
              deadlines.dropFirst().allSatisfy({ $0 == deadline }),
              let first = progressMetrics.first,
              progressMetrics.allSatisfy({
                  $0.deadlineAt == first.deadlineAt && $0.deadlineKind == first.deadlineKind
              })
        else { return nil }

        let suggestions = progressMetrics.compactMap {
            $0.suggestedUsedPercent(excluding: excludedDays).map { Int($0.rounded()) }
        }
        let suggestedPercent: Int?
        if suggestions.count == progressMetrics.count,
           let suggested = suggestions.first,
           suggestions.dropFirst().allSatisfy({ $0 == suggested }) {
            suggestedPercent = suggested
        } else {
            suggestedPercent = nil
        }

        return SharedMetricTimeline(
            metric: first,
            suggestedPercent: suggestedPercent
        )
    }

    private func metricGroupHeader(
        _ group: UsageMetric.Group,
        isFirst: Bool,
        timeline: SharedMetricTimeline?
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if !isFirst {
                Divider()
            }
            HStack(spacing: 6) {
                Text(L10n.text(metricGroupTitle(group)))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 4)
                if let timeline {
                    HStack(spacing: 3) {
                        MetricDeadlineText(metric: timeline.metric)
                            .foregroundStyle(.secondary)
                        if let suggested = timeline.suggestedPercent {
                            Text("·")
                                .foregroundStyle(.secondary)
                            Text(L10n.format("usage.suggested_percent", suggested))
                                .foregroundStyle(suggestedUsageColor)
                        }
                    }
                    .font(.system(size: 9, weight: .medium))
                    .monospacedDigit()
                }
            }
        }
    }

    private func metricGroupTitle(_ group: UsageMetric.Group) -> String {
        guard let snapshot = state.snapshot else { return group.title }
        return UsageMetricDisplayFormatter.groupTitle(
            group,
            provider: provider,
            snapshot: snapshot
        )
    }

    private func metricRow(
        _ metric: UsageMetric,
        showsInlineTimeline: Bool
    ) -> some View {
        let suggested = metric.showsProgress ? metric.suggestedUsedPercent(excluding: excludedDays) : nil
        let isCursorSummary = provider == .cursor && metric.id == "total"
        let isCursorDetail = provider == .cursor && ["auto", "api"].contains(metric.id)
        return VStack(alignment: .leading, spacing: 5) {
            HStack {
                HStack(spacing: 4) {
                    Text(L10n.userFacing(metric.title))
                    if metric.allowsLimitEditing && !isEditingCursorLimit {
                        Button(action: beginEditingCursorLimit) {
                            Image(systemName: "arrow.up.to.line")
                                .font(.system(size: 9, weight: .regular))
                                .frame(width: 12, height: 12)
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(CompactIconButtonStyle())
                        .arrowHoverHelp(cursorLimitEditHelp, width: 280)
                        .accessibilityLabel(cursorLimitAccessibilityLabel)
                    }
                }
                .font(isCursorSummary ? .caption.weight(.semibold) : .caption)
                .foregroundStyle(isCursorSummary ? Color.primary : Color.secondary)
                Spacer()
                if metric.id == "on_demand_personal", isEditingCursorLimit {
                    cursorLimitEditor
                } else if metric.showsProgress {
                    Text(L10n.format(
                        "usage.used_percent",
                        Int(metric.clampedPercent.rounded())
                    ))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                        .monospacedDigit()
                    if showsInlineTimeline, metric.deadlineAt != nil {
                        MetricDeadlineText(metric: metric, prefix: "· ")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                } else if let valueText = metricValueText(metric) {
                    Text(valueText)
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                }
            }
            if metric.showsProgress {
                HStack(spacing: 7) {
                    UsageProgressBar(
                        usedPercent: metric.clampedPercent,
                        suggestedPercent: suggested,
                        fillColor: progressColor(metric.clampedPercent)
                    )
                    if showsInlineTimeline, let suggested {
                        HStack(spacing: 3) {
                            Circle()
                                .fill(suggestedUsageColor)
                                .frame(width: 4, height: 4)
                            Text(L10n.format(
                                "usage.suggested_percent",
                                Int(suggested.rounded())
                            ))
                        }
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(suggestedUsageColor)
                        .fixedSize()
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(progressAccessibilityLabel(metric, suggested: suggested))
                if let valueText = metricValueText(metric) {
                    Text(valueText)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
        }
        .padding(.leading, isCursorDetail ? 8 : 0)
    }

    private func progressAccessibilityLabel(_ metric: UsageMetric, suggested: Double?) -> String {
        var value = L10n.format(
            "usage.accessibility_used_percent",
            Int(metric.clampedPercent.rounded())
        )
        if let suggested {
            value += L10n.format(
                "usage.accessibility_suggested_percent",
                Int(suggested.rounded())
            )
        }
        return value
    }

    private var cursorLimitEditHelp: String {
        if let limit = cursorIndividualLimitDollars {
            return L10n.format("cursor.budget.accessibility", formattedLimit(limit))
        }
        return L10n.text("设置显示预算")
    }

    private var cursorLimitAccessibilityLabel: String {
        if let limit = cursorIndividualLimitDollars {
            return L10n.format("cursor.budget.accessibility", formattedLimit(limit))
        }
        return L10n.text("设置显示预算")
    }

    private var cursorLimitEditor: some View {
        HStack(spacing: 3) {
            Text("$")
                .font(.caption2)
                .foregroundStyle(.secondary)
            TextField("例如 500", text: $cursorLimitDraft)
                .textFieldStyle(.roundedBorder)
                .controlSize(.mini)
                .font(.caption.monospacedDigit())
                .multilineTextAlignment(.trailing)
                .frame(width: 76)
                .focused($cursorLimitFieldFocused)
                .onSubmit(saveCursorLimit)
                .onExitCommand(perform: cancelEditingCursorLimit)
                .accessibilityLabel("显示预算金额（美元）")
                .accessibilityHint("输入大于 0 的金额；留空会清除显示预算")
            Button(action: saveCursorLimit) {
                Image(systemName: "checkmark")
                    .font(.system(size: 8, weight: .semibold))
                    .frame(width: 10, height: 10)
            }
            .buttonStyle(CompactIconButtonStyle())
            .arrowHoverHelp("保存显示预算", width: 140)
            .accessibilityLabel("保存显示预算")
            Button(action: cancelEditingCursorLimit) {
                Image(systemName: "xmark")
                    .font(.system(size: 8, weight: .regular))
                    .frame(width: 10, height: 10)
            }
            .buttonStyle(CompactIconButtonStyle())
            .arrowHoverHelp("取消修改", width: 120)
            .accessibilityLabel("取消修改显示预算")
        }
    }

    private func beginEditingCursorLimit() {
        cursorLimitDraft = cursorIndividualLimitDollars.map(formattedLimit) ?? ""
        isEditingCursorLimit = true
        DispatchQueue.main.async {
            cursorLimitFieldFocused = true
        }
    }

    private func saveCursorLimit() {
        let cleaned = cursorLimitDraft
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.isEmpty {
            setCursorIndividualLimitDollars(nil)
            cancelEditingCursorLimit()
            return
        }
        guard let value = Double(cleaned), value.isFinite, value > 0 else {
            NSSound.beep()
            cursorLimitFieldFocused = true
            return
        }
        setCursorIndividualLimitDollars(value)
        cancelEditingCursorLimit()
    }

    private func cancelEditingCursorLimit() {
        cursorLimitFieldFocused = false
        isEditingCursorLimit = false
    }

    private func formattedLimit(_ value: Double) -> String {
        if value.rounded() == value {
            return String(format: "%.0f", value)
        }
        return String(format: "%.2f", value)
    }

    private func metricValueText(_ metric: UsageMetric) -> String? {
        guard let snapshot = state.snapshot else { return nil }
        return UsageMetricDisplayFormatter.valueText(
            metric,
            provider: provider,
            snapshot: snapshot
        )
    }

    private func progressColor(_ used: Double) -> Color {
        if used >= 90 { return .red }
        if used >= 70 { return .orange }
        return .accentColor
    }

}

struct UsageProgressBar: View {
    let usedPercent: Double
    let suggestedPercent: Double?
    let fillColor: Color

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.secondary.opacity(0.22))
                    .frame(height: 6)
                Capsule()
                    .fill(fillColor)
                    .frame(width: width * usedPercent / 100, height: 6)
                if let suggestedPercent {
                    RoundedRectangle(cornerRadius: 1)
                        .fill(suggestedUsageColor)
                        .frame(width: 2, height: 10)
                        .offset(x: markerOffset(width: width, percent: suggestedPercent))
                }
            }
            .frame(maxHeight: .infinity, alignment: .center)
        }
        .frame(height: 10)
    }

    private func markerOffset(width: CGFloat, percent: Double) -> CGFloat {
        let center = width * min(max(percent, 0), 100) / 100
        return min(max(center - 1, 0), max(width - 2, 0))
    }
}

struct CompactActionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        CompactActionButtonBody(configuration: configuration)
    }
}

struct CompactIconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        CompactIconButtonBody(configuration: configuration)
    }
}

private struct CompactMenuHoverStyle: ViewModifier {
    @State private var isHovering = false

    func body(content: Content) -> some View {
        content
            .frame(width: 22, height: 22)
            .contentShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(isHovering ? Color.primary.opacity(0.08) : .clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(
                        isHovering ? Color.primary.opacity(0.1) : .clear,
                        lineWidth: 0.7
                    )
            )
            .animation(.easeOut(duration: 0.12), value: isHovering)
            .onHover { isHovering = $0 }
    }
}

private struct CompactIconButtonBody: View {
    let configuration: ButtonStyleConfiguration
    @State private var isHovering = false

    var body: some View {
        configuration.label
            .frame(width: 22, height: 22)
            .contentShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(backgroundColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 0.7)
            )
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.12), value: isHovering)
            .onHover { isHovering = $0 }
    }

    private var backgroundColor: Color {
        if configuration.isPressed { return Color.primary.opacity(0.16) }
        if isHovering { return Color.primary.opacity(0.08) }
        return .clear
    }

    private var borderColor: Color {
        isHovering || configuration.isPressed
            ? Color.primary.opacity(0.1)
            : .clear
    }
}

private struct ArrowHoverHelpModifier: ViewModifier {
    let text: String
    let width: CGFloat
    @State private var isHovering = false
    @State private var isPresented = false
    @State private var hoverGeneration = 0

    func body(content: Content) -> some View {
        content
            .background {
                TooltipAnchorView(
                    isPresented: isPresented,
                    text: text,
                    width: width
                )
                .allowsHitTesting(false)
            }
            .onHover { hovering in
                isHovering = hovering
                hoverGeneration += 1
                let generation = hoverGeneration

                if hovering {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                        guard isHovering, generation == hoverGeneration else { return }
                        isPresented = true
                    }
                } else {
                    isPresented = false
                }
            }
            .onChange(of: text) { _ in
                isPresented = false
            }
    }
}

private enum TooltipPlacement {
    case above
    case below
}

private struct ArrowTooltipBubble: View {
    let text: String
    let width: CGFloat
    let placement: TooltipPlacement
    let arrowCenterX: CGFloat

    private let arrowWidth: CGFloat = 14
    private let arrowHeight: CGFloat = 7

    var body: some View {
        VStack(spacing: 0) {
            if placement == .below {
                TooltipArrowShape(pointsUp: true)
                    .fill(backgroundColor)
                    .frame(width: arrowWidth, height: arrowHeight)
                    .frame(width: width, alignment: .leading)
                    .offset(x: arrowLeadingOffset)
            }

            Text(text)
                .font(.caption)
                .foregroundStyle(.primary)
                .padding(10)
                .frame(width: width, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .background(backgroundColor, in: RoundedRectangle(
                    cornerRadius: 8,
                    style: .continuous
                ))
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(.primary.opacity(0.18), lineWidth: 0.7)
                }

            if placement == .above {
                TooltipArrowShape(pointsUp: false)
                    .fill(backgroundColor)
                    .frame(width: arrowWidth, height: arrowHeight)
                    .frame(width: width, alignment: .leading)
                    .offset(x: arrowLeadingOffset)
            }
        }
        .frame(width: width)
        .shadow(color: .black.opacity(0.28), radius: 8, y: 3)
        .accessibilityHidden(true)
    }

    private var backgroundColor: Color {
        Color(nsColor: .windowBackgroundColor).opacity(0.98)
    }

    private var arrowLeadingOffset: CGFloat {
        min(max(arrowCenterX - arrowWidth / 2, 10), width - arrowWidth - 10)
    }
}

private struct TooltipArrowShape: Shape {
    let pointsUp: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        if pointsUp {
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        } else {
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        }
        path.closeSubpath()
        return path
    }
}

private struct TooltipAnchorView: NSViewRepresentable {
    let isPresented: Bool
    let text: String
    let width: CGFloat

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> NSView {
        NSView(frame: .zero)
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.update(
            anchor: nsView,
            isPresented: isPresented,
            text: text,
            width: width
        )
    }

    static func dismantleNSView(_ nsView: NSView, coordinator: Coordinator) {
        coordinator.hide()
    }

    @MainActor
    final class Coordinator {
        private var panel: NSPanel?
        private var hostingView: NSHostingView<ArrowTooltipBubble>?
        private weak var parentWindow: NSWindow?
        private var observationTokens: [NSObjectProtocol] = []

        func update(anchor: NSView, isPresented: Bool, text: String, width: CGFloat) {
            guard isPresented,
                  let window = anchor.window,
                  window.isVisible else {
                hide()
                return
            }

            let windowRect = anchor.convert(anchor.bounds, to: nil)
            let anchorRect = window.convertToScreen(windowRect)
            let screen = NSScreen.screens.first(where: { $0.frame.intersects(anchorRect) })
                ?? window.screen
                ?? NSScreen.main
            guard let screen else {
                hide()
                return
            }

            let visibleFrame = screen.visibleFrame
            let gap: CGFloat = 5
            let initialBubble = ArrowTooltipBubble(
                text: text,
                width: width,
                placement: .above,
                arrowCenterX: width / 2
            )
            let hostingView = hostingView ?? NSHostingView(rootView: initialBubble)
            self.hostingView = hostingView
            hostingView.appearance = window.effectiveAppearance
            hostingView.rootView = initialBubble
            hostingView.layoutSubtreeIfNeeded()
            var contentSize = hostingView.fittingSize

            let aboveY = anchorRect.maxY + gap
            let belowY = anchorRect.minY - contentSize.height - gap
            let fitsAbove = aboveY + contentSize.height <= visibleFrame.maxY - 4
            let fitsBelow = belowY >= visibleFrame.minY + 4
            let placement: TooltipPlacement = fitsAbove || !fitsBelow ? .above : .below

            if placement == .below {
                hostingView.rootView = ArrowTooltipBubble(
                    text: text,
                    width: width,
                    placement: .below,
                    arrowCenterX: width / 2
                )
                hostingView.layoutSubtreeIfNeeded()
                contentSize = hostingView.fittingSize
            }

            let minimumX = visibleFrame.minX + 6
            let maximumX = max(minimumX, visibleFrame.maxX - contentSize.width - 6)
            let centeredX = anchorRect.midX - contentSize.width / 2
            let originX = min(max(centeredX, minimumX), maximumX)
            let preferredY = placement == .above
                ? anchorRect.maxY + gap
                : anchorRect.minY - contentSize.height - gap
            let minimumY = visibleFrame.minY + 4
            let maximumY = max(minimumY, visibleFrame.maxY - contentSize.height - 4)
            let originY = min(max(preferredY, minimumY), maximumY)
            let arrowCenterX = min(
                max(anchorRect.midX - originX, 17),
                contentSize.width - 17
            )

            hostingView.rootView = ArrowTooltipBubble(
                text: text,
                width: width,
                placement: placement,
                arrowCenterX: arrowCenterX
            )
            hostingView.layoutSubtreeIfNeeded()
            contentSize = hostingView.fittingSize

            let panel = panel ?? makePanel()
            self.panel = panel
            hostingView.frame = NSRect(origin: .zero, size: contentSize)
            if panel.contentView !== hostingView {
                panel.contentView = hostingView
            }
            panel.setFrame(
                NSRect(
                    origin: CGPoint(x: originX, y: originY),
                    size: contentSize
                ),
                display: true
            )
            attach(panel: panel, to: window, anchor: anchor)
            panel.orderFront(nil)
        }

        func hide() {
            stopObserving()
            if let panel, let parentWindow {
                parentWindow.removeChildWindow(panel)
            }
            parentWindow = nil
            panel?.orderOut(nil)
        }

        private func attach(panel: NSPanel, to window: NSWindow, anchor: NSView) {
            guard parentWindow !== window else { return }

            if let parentWindow {
                parentWindow.removeChildWindow(panel)
            }
            stopObserving()
            parentWindow = window
            window.addChildWindow(panel, ordered: .above)
            observeParentWindow(window)

            if let clipView = anchor.enclosingScrollView?.contentView {
                clipView.postsBoundsChangedNotifications = true
                observe(
                    name: NSView.boundsDidChangeNotification,
                    object: clipView
                )
            }
        }

        private func observeParentWindow(_ window: NSWindow) {
            for name in [
                NSWindow.didResignKeyNotification,
                NSWindow.willCloseNotification,
                NSWindow.didMoveNotification,
                NSWindow.didResizeNotification
            ] {
                observe(name: name, object: window)
            }
            observe(name: .codeUsagePanelWillHide, object: window)
        }

        private func observe(name: Notification.Name, object: AnyObject) {
            let token = NotificationCenter.default.addObserver(
                forName: name,
                object: object,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in
                    self?.hide()
                }
            }
            observationTokens.append(token)
        }

        private func stopObserving() {
            for token in observationTokens {
                NotificationCenter.default.removeObserver(token)
            }
            observationTokens.removeAll()
        }

        private func makePanel() -> NSPanel {
            let panel = NSPanel(
                contentRect: .zero,
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = false
            panel.ignoresMouseEvents = true
            panel.hidesOnDeactivate = false
            panel.isReleasedWhenClosed = false
            panel.level = .popUpMenu
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
            return panel
        }
    }
}

private extension View {
    func arrowHoverHelp(_ text: String, width: CGFloat) -> some View {
        modifier(ArrowHoverHelpModifier(text: text, width: width))
    }
}

private struct CompactActionButtonBody: View {
    let configuration: ButtonStyleConfiguration
    @State private var isHovering = false

    var body: some View {
        configuration.label
            .padding(.horizontal, 7)
            .padding(.vertical, 5)
            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(backgroundColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 0.75)
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.12), value: isHovering)
            .onHover { isHovering = $0 }
    }

    private var backgroundColor: Color {
        if configuration.isPressed { return Color.primary.opacity(0.16) }
        if isHovering { return Color.primary.opacity(0.09) }
        return .clear
    }

    private var borderColor: Color {
        isHovering || configuration.isPressed
            ? Color.primary.opacity(0.12)
            : .clear
    }
}

struct ProviderAppIcon: View {
    let provider: ProviderKind
    let size: CGFloat

    var body: some View {
        Group {
            if let icon = templateIcon {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .renderingMode(.template)
            } else {
                Image(systemName: fallbackSymbol)
                    .resizable()
                    .scaledToFit()
            }
        }
        .frame(width: size, height: size)
        .foregroundStyle(.primary)
        .accessibilityHidden(true)
    }

    private var templateIcon: NSImage? {
        guard let url = Bundle.main.resourceURL?.appendingPathComponent("provider-\(provider.rawValue).svg") else { return nil }
        return ProviderIconMetrics.icon(at: url)
    }

    private var fallbackSymbol: String {
        switch provider {
        case .codex: return "sparkles"
        case .cursor: return "cube"
        case .claude: return "asterisk"
        case .antigravity: return "sparkles"
        case .kiro: return "wand.and.stars"
        case .qoder: return "q.square"
        case .devin: return "d.circle"
        case .deepseek: return "water.waves"
        case .openai: return "sparkles"
        }
    }
}

enum ProviderAppLauncher {
    private struct ApplicationCandidate {
        let title: String
        let bundleIdentifiers: [String]
        let paths: [String]
    }

    static func applicationTitle(for provider: ProviderKind) -> String? {
        resolvedApplication(for: provider)?.candidate.title
    }

    static func openApplication(_ provider: ProviderKind) {
        guard let target = resolvedApplication(for: provider) else { return }
        NSWorkspace.shared.openApplication(
            at: target.url,
            configuration: NSWorkspace.OpenConfiguration()
        )
    }

    static func openCLI(_ provider: ProviderKind) {
        guard let executable = ProviderInstallation.cliExecutable(for: provider) else { return }
        let commandURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("codeusage-\(provider.rawValue)-\(UUID().uuidString)")
            .appendingPathExtension("command")
        let script = """
        #!/bin/zsh
        command_file="$0"
        rm -f "$command_file"
        cd \(shellQuoted(FileManager.default.homeDirectoryForCurrentUser.path)) || exit 1
        exec \(shellQuoted(executable))
        """

        do {
            try script.write(to: commandURL, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes(
                [.posixPermissions: 0o700],
                ofItemAtPath: commandURL.path
            )
            if !NSWorkspace.shared.open(commandURL) {
                try? FileManager.default.removeItem(at: commandURL)
            }
        } catch {
            try? FileManager.default.removeItem(at: commandURL)
        }
    }

    private static func candidates(for provider: ProviderKind) -> [ApplicationCandidate] {
        switch provider {
        case .openai, .antigravity: return []
        case .devin:
            return [ApplicationCandidate(title: "打开 Devin 客户端", bundleIdentifiers: ["com.exafunction.windsurf"],
                paths: ["/Applications/Devin.app", ProcessUtils.expandedHome("~/Applications/Devin.app")])]
        case .deepseek:
            return [ApplicationCandidate(title: "打开 DeepSeek Harness", bundleIdentifiers: ["com.deepseek.dsh"],
                paths: ["/Applications/DeepSeek Harness.app", ProcessUtils.expandedHome("~/Applications/DeepSeek Harness.app")])]
        case .codex:
            return [
                ApplicationCandidate(
                    title: "打开 Codex 桌面端",
                    bundleIdentifiers: [],
                    paths: [
                        "/Applications/Codex.app",
                        ProcessUtils.expandedHome("~/Applications/Codex.app")
                    ]
                ),
                ApplicationCandidate(
                    title: "打开 ChatGPT 桌面端",
                    bundleIdentifiers: ["com.openai.codex"],
                    paths: [
                        "/Applications/ChatGPT.app",
                        ProcessUtils.expandedHome("~/Applications/ChatGPT.app")
                    ]
                )
            ]
        case .cursor:
            return [ApplicationCandidate(
                title: "打开 Grok Build IDE",
                bundleIdentifiers: ["com.todesktop.230313mzl4w4u92"],
                paths: [
                    "/Applications/Grok Build.app",
                    ProcessUtils.expandedHome("~/Applications/Grok Build.app"),
                    "/Applications/Cursor.app",
                    ProcessUtils.expandedHome("~/Applications/Cursor.app")
                ]
            )]
        case .claude:
            return [ApplicationCandidate(
                title: "打开 Claude 桌面端",
                bundleIdentifiers: ["com.anthropic.claudefordesktop"],
                paths: [
                    "/Applications/Claude.app",
                    ProcessUtils.expandedHome("~/Applications/Claude.app")
                ]
            )]
        case .kiro:
            return [ApplicationCandidate(
                title: "打开 Kiro IDE",
                bundleIdentifiers: ["dev.kiro.desktop"],
                paths: [
                    "/Applications/Kiro.app",
                    ProcessUtils.expandedHome("~/Applications/Kiro.app")
                ]
            )]
        case .qoder:
            return [ApplicationCandidate(
                title: "打开 Qoder IDE",
                bundleIdentifiers: ["com.qoder.ide"],
                paths: [
                    "/Applications/Qoder IDE.app",
                    "/Applications/Qoder.app",
                    ProcessUtils.expandedHome("~/Applications/Qoder IDE.app"),
                    ProcessUtils.expandedHome("~/Applications/Qoder.app")
                ]
            )]
        }
    }

    private static func resolvedApplication(
        for provider: ProviderKind
    ) -> (candidate: ApplicationCandidate, url: URL)? {
        for candidate in candidates(for: provider) {
            if let path = candidate.paths.first(where: {
                FileManager.default.fileExists(atPath: $0)
            }) {
                return (candidate, URL(fileURLWithPath: path))
            }
            if let url = candidate.bundleIdentifiers.lazy.compactMap({
                NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0)
            }).first {
                return (candidate, url)
            }
        }
        return nil
    }

    private static func shellQuoted(_ value: String) -> String {
        guard !value.allSatisfy({ $0.isLetter || $0.isNumber || "/._-".contains($0) })
        else { return value }
        return "'\(value.replacingOccurrences(of: "'", with: "'\\''"))'"
    }
}

struct MetricDeadlineText: View {
    let metric: UsageMetric
    var prefix = ""
    @State private var hoverDate = Date()

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let date = max(hoverDate, context.date)
            HStack(spacing: 3) {
                Text(prefix + (metric.deadlineDescription(at: date) ?? ""))
                Image(systemName: "exclamationmark.circle")
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(L10n.text("deadline.details"))
                    .arrowHoverHelp(metric.deadlineHelp(at: date) ?? "", width: 260)
                    .onHover { hovering in
                        if hovering { hoverDate = Date() }
                    }
            }
        }
    }
}
