import AppKit
import SwiftUI

struct APIAccountEditorView: View {
    @ObservedObject var store: UsageStore
    let existing: APIAccount?
    let close: () -> Void
    @State private var draft: APIAccount
    @State private var key = ""
    @State private var budget = ""
    @State private var multiplier = "1"
    @State private var error: String?
    @State private var preview: ProviderSnapshot?
    @State private var isTesting = false
    @State private var testTask: Task<Void, Never>?

    init(store: UsageStore, account: APIAccount?, close: @escaping () -> Void) {
        self.store = store
        self.existing = account
        self.close = close
        let initial = account ?? APIAccount(preset: .deepseek)
        _draft = State(initialValue: initial)
        _budget = State(initialValue: initial.monthlyBudget.map { String($0) } ?? "")
        _multiplier = State(initialValue: String(initial.multiplier))
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 5) {
                        Label(L10n.text(existing == nil ? "添加 API 账户" : "编辑 API 账户"), systemImage: "key")
                            .font(.title3.weight(.semibold))
                        Text("选择平台预设，或连接自己的用量接口。")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        formRow("平台") {
                            Picker("平台", selection: $draft.preset) {
                                ForEach(APIAccountPreset.allCases) { preset in Text(preset.title).tag(preset) }
                            }.labelsHidden().accessibilityLabel("平台")
                        }
                        .disabled(existing != nil)
                        .onChange(of: draft.preset) { preset in
                            draft.name = preset == .custom ? "" : preset.title
                            draft.endpoint = preset.endpoint
                            key = ""
                            preview = nil
                            error = nil
                        }
                        Text(draft.preset.detail).font(.caption).foregroundStyle(.secondary)
                            .padding(.leading, labelWidth + 12)
                        formRow("账户名称") {
                            TextField("如：个人开发账户", text: $draft.name).accessibilityLabel("账户名称")
                        }
                        formRow("API Key") {
                            SecureField(existing == nil ? "API Key" : L10n.text("留空保留已保存密钥"), text: $key)
                                .accessibilityLabel("API Key")
                        }
                        Text("API Key 统一保存在本机钥匙串，可通过“钥匙串访问”管理。")
                            .font(.caption2).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.leading, labelWidth + 12)
                    }
                    .textFieldStyle(.roundedBorder)
                    if draft.preset == .custom { customFields }
                    else {
                        formRow("用量接口") {
                            Text(draft.preset.endpoint).font(.system(.caption, design: .monospaced))
                                .textSelection(.enabled).foregroundStyle(.secondary)
                        }
                        if draft.preset == .openai {
                            VStack(alignment: .leading, spacing: 7) {
                                Link("创建 Admin API Key", destination: URL(string: "https://platform.openai.com/settings/organization/admin-keys")!)
                                    .font(.caption)
                                    .padding(.leading, labelWidth + 12)
                            }
                        }
                    }
                    cycleFields
                    Toggle("在菜单栏显示", isOn: $draft.showsInMenuBar)
                        .padding(.leading, labelWidth + 12)
                    if let preview { previewContent(preview) }
                    if let error {
                        Label(L10n.userFacing(error), systemImage: "exclamationmark.circle")
                            .font(.caption).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .disabled(isTesting)
                .padding(22)
            }
            Divider()
            HStack {
                Button {
                    error = nil
                    preview = nil
                    do {
                        let account = try configuration()
                        let entered = key
                        isTesting = true
                        testTask = Task { @MainActor in
                            defer { isTesting = false }
                            do { preview = try await store.testAPIAccount(account, enteredKey: entered) }
                            catch { self.error = error.localizedDescription }
                        }
                    } catch { self.error = error.localizedDescription }
                } label: {
                    if isTesting { ProgressView().controlSize(.small) }
                    else { Text("测试查询") }
                }
                .disabled(isTesting)
                Spacer()
                Button("取消") { key = ""; close() }.keyboardShortcut(.cancelAction)
                Button("保存") {
                    do {
                        try store.saveAPIAccount(configuration(), enteredKey: key)
                        key = ""
                        close()
                    } catch { self.error = error.localizedDescription }
                }
                .keyboardShortcut(.defaultAction).disabled(isTesting)
            }
            .padding(16)
        }
        .frame(width: 500, height: 650)
        .onChange(of: draft) { _ in preview = nil; error = nil }
        .onChange(of: key) { _ in preview = nil; error = nil }
        .onChange(of: budget) { _ in preview = nil; error = nil }
        .onChange(of: multiplier) { _ in preview = nil; error = nil }
        .onDisappear { testTask?.cancel(); key = "" }
    }

    private var customFields: some View {
        VStack(alignment: .leading, spacing: 10) {
            formRow("用量接口（GET）") {
                TextField("https://api.example.com/usage", text: $draft.endpoint).accessibilityLabel("用量 API 地址")
            }
            formRow("认证方式") {
                Picker("认证方式", selection: $draft.header) {
                    ForEach(APIKeyHeader.allCases, id: \.self) { header in Text(header.title).tag(header) }
                }.labelsHidden().accessibilityLabel("认证方式")
            }
            Divider().padding(.vertical, 2)
            Text("返回字段").font(.caption.weight(.semibold))
            formRow("余额字段") { TextField("data.balance（可选）", text: $draft.remainingPath).accessibilityLabel("余额字段") }
            formRow("已用字段") { TextField("data.used（可选）", text: $draft.usedPath).accessibilityLabel("已用字段") }
            formRow("总额字段") { TextField("data.total（可选）", text: $draft.limitPath).accessibilityLabel("总额字段") }
            Text("至少填写一项。用点号访问 JSON 字段，数组示例：data.0.balance。")
                .font(.caption2).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, labelWidth + 12)
            formRow("单位") { TextField("USD / CNY / Credits", text: $draft.unit).accessibilityLabel("单位") }
            formRow("倍率") { TextField("1", text: $multiplier).accessibilityLabel("倍率") }
            Text("显示值 = 接口数值 × 倍率，例如美分转美元填 0.01。")
                .font(.caption2).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, labelWidth + 12)
        }
        .textFieldStyle(.roundedBorder)
    }

    private var cycleFields: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("周期额度").font(.caption.weight(.semibold))
            formRow("额度上限") {
                HStack(spacing: 8) {
                    TextField(L10n.text("可选"), text: $budget).textFieldStyle(.roundedBorder)
                        .accessibilityLabel("额度上限")
                    if draft.preset == .deepseek {
                        Picker("币种", selection: $draft.unit) {
                            Text("CNY").tag("CNY")
                            Text("USD").tag("USD")
                        }.labelsHidden().frame(width: 80).accessibilityLabel("币种")
                    } else {
                        Text(draft.preset == .custom ? draft.unit : "USD").foregroundStyle(.secondary)
                    }
                }
            }
            formRow("每月更新日") {
                Picker("每月更新日", selection: Binding(get: { draft.updateDay }, set: { draft.cycleResetDay = $0 })) {
                    ForEach(1...31, id: \.self) { day in Text(L10n.format("api.cycle.day", day)).tag(day) }
                }.labelsHidden().accessibilityLabel("每月更新日")
            }
        }
    }

    private var labelWidth: CGFloat {
        let labels = ["平台", "账户名称", "API Key", "用量接口", "用量接口（GET）", "认证方式", "余额字段", "已用字段", "总额字段", "单位", "倍率", "额度上限", "每月更新日"]
        let font = NSFont.systemFont(ofSize: NSFont.systemFontSize)
        let widest = labels.map { (L10n.text($0) as NSString).size(withAttributes: [.font: font]).width }.max() ?? 80
        return min(160, max(80, ceil(widest)))
    }

    private func formRow<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(L10n.text(title))
                .frame(width: labelWidth, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            content().frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .contain)
    }

    private func configuration() throws -> APIAccount {
        var account = draft
        if account.preset == .custom {
            guard let value = Double(multiplier) else { throw UsageError.requestFailed("请填写有效的单位和大于 0 的换算倍率") }
            account.multiplier = value
        }
        let raw = budget.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.isEmpty { account.monthlyBudget = nil }
        else if let value = Double(raw) { account.monthlyBudget = value }
        else { throw UsageError.requestFailed("额度上限请输入 0.01 至 1,000,000,000，或留空清除") }
        account.cycleResetDay = draft.updateDay
        return try account.validated()
    }

    private func previewContent(_ snapshot: ProviderSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Label("查询成功", systemImage: "checkmark.circle").foregroundStyle(.green)
            ForEach(snapshot.metrics) { metric in
                HStack {
                    Text(L10n.userFacing(metric.title))
                    Spacer()
                    Text(UsageMetricDisplayFormatter.valueText(metric, provider: snapshot.provider, snapshot: snapshot) ?? "–")
                        .monospacedDigit()
                }
            }
            if let note = snapshot.note { Text(L10n.userFacing(note)).foregroundStyle(.secondary) }
        }
        .font(.caption)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
    }
}

struct APIAccountCard: View {
    let account: APIAccount
    let state: ProviderDisplayState
    @Binding var skipsWeekends: Bool
    let weekendRule: WorkSchedule
    let isAuthorizing: Bool
    let authorize: () -> Void
    let edit: () -> Void
    let toggleMenuBar: () -> Void
    let delete: () throws -> Void
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                if let provider = account.preset.iconProvider { ProviderAppIcon(provider: provider, size: 20) }
                else { Image(systemName: "key.horizontal").frame(width: 20) }
                Text(account.name).font(.headline).lineLimit(1)
                PlanBadge(text: "API")
                Spacer(minLength: 0)
                CardHeaderActions(
                    isShownInMenuBar: account.showsInMenuBar,
                    toggleMenuBarVisibility: toggleMenuBar,
                    accessibilityLabel: L10n.text("API 账户操作") + " " + account.name
                ) {
                    Button(action: authorize) {
                        Label("授权钥匙串读取", systemImage: "key")
                    }
                    .disabled(isAuthorizing)
                    Button(action: edit) {
                        Label("编辑账户…", systemImage: "pencil")
                    }
                    Divider()
                    if account.monthlyBudget != nil {
                        Toggle("休息日不使用", isOn: $skipsWeekends)
                        Divider()
                    }
                    Button(role: .destructive) {
                        do { try delete() } catch { self.error = error.localizedDescription }
                    } label: {
                        Label("删除账户", systemImage: "trash")
                    }
                }
            }
            if let snapshot = state.snapshot {
                ForEach(snapshot.metrics) { metric in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(L10n.userFacing(metric.title)).foregroundStyle(.secondary)
                            Spacer()
                            Text(UsageMetricDisplayFormatter.valueText(metric, provider: snapshot.provider, snapshot: snapshot) ?? "–")
                                .monospacedDigit().multilineTextAlignment(.trailing)
                        }
                        .font(.caption)
                        if metric.showsProgress {
                            if skipsWeekends, let suggested = metric.suggestedUsedPercent(excluding: weekendRule) {
                                HStack {
                                    UsageProgressBar(usedPercent: metric.clampedPercent,
                                                     suggestedPercent: suggested, fillColor: .accentColor)
                                    Text(L10n.format("usage.suggested_percent", Int(suggested.rounded())))
                                        .font(.caption2).foregroundStyle(suggestedUsageColor)
                                }
                            } else {
                                ProgressView(value: metric.clampedPercent, total: 100).tint(.accentColor)
                            }
                        }
                        if metric.id == "cycle_allowance" {
                            HStack {
                                if let remaining = UsageMetricDisplayFormatter.remainingValueText(metric) { Text(remaining) }
                                Spacer()
                                if metric.deadlineAt != nil { MetricDeadlineText(metric: metric) }
                            }.font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                }
                if let note = snapshot.note { Text(L10n.userFacing(note)).font(.caption2).foregroundStyle(.secondary) }
            } else if state.errorMessage == nil {
                Label("正在读取…", systemImage: "arrow.clockwise").font(.caption).foregroundStyle(.secondary)
            }
            if let message = error ?? state.errorMessage {
                Text(L10n.userFacing(message)).font(.caption).foregroundStyle(.orange)
                if error != nil || !state.needsAPIKeychainAuthorization {
                    Button(action: edit) {
                        Label("编辑账户…", systemImage: "pencil")
                    }
                    .font(.caption2)
                    .buttonStyle(CompactActionButtonStyle())
                }
            }
        }
        .padding(12)
        .background(.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
    }
}
