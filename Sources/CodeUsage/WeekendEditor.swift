import AppKit
import SwiftUI

struct WeekendEditor: View {
    @State private var draft: CalendarLibrary
    @State private var baseline: CalendarLibrary
    @State private var hasSaved = false
    let save: (CalendarLibrary, CalendarLibrary) -> CalendarLibrary
    @State private var confirmingDelete = false
    @State private var updateResult: (region: WeekendRule, year: Int, success: Bool)?

    @ObservedObject var store: UsageStore
    private var rule: WorkSchedule { draft.schedule.applying(store.holidayCache) }
    private var validNames: Bool {
        draft.custom.allSatisfy { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    let close: () -> Void
    @Environment(\.locale) private var locale
    @State private var year = Calendar(identifier: .gregorian).component(.year, from: Date())
    @State private var selection = CalendarDaySelection()

    init(store: UsageStore, save: @escaping (CalendarLibrary, CalendarLibrary) -> CalendarLibrary,
         close: @escaping () -> Void) {
        self.store = store
        let draft = store.weekends.library
        _draft = State(initialValue: draft)
        _baseline = State(initialValue: draft)
        self.save = save
        self.close = close
    }

    private func saveChanges() {
        let saved = save(draft, baseline)
        baseline = saved
        draft = saved
        hasSaved = true
    }

    private var calendar: Calendar {
        var result = Calendar(identifier: .gregorian)
        result.locale = locale
        return result
    }

    private var calendarMenu: some View {
        let standard = WeekendRule.saturdaySunday
        let defaultTitle = L10n.text("默认（周六日）")
        let custom = draft.custom
        let selectedTitle = draft.current?.name ?? (rule.base == standard ? defaultTitle : rule.base.title)
        return Menu {
            calendarOption(defaultTitle, id: standard.rawValue)
            Divider()
            Menu("各地区节假日") {
                ForEach(WeekendRule.allCases.filter { $0 != standard }, id: \.self) { region in
                    calendarOption(region.title, id: region.rawValue)
                }
            }
            Menu("自定义") {
                if custom.isEmpty {
                    Text("暂无自定义日历")
                }
                ForEach(custom) { item in
                    calendarOption(item.name, id: item.id)
                }
            }
        } label: {
            Text(selectedTitle.isEmpty ? L10n.text("日历名称") : selectedTitle).lineLimit(1)
        }
        .accessibilityLabel("休息日设置")
        .accessibilityValue(selectedTitle)
    }

    private func calendarOption(_ title: String, id: String) -> some View {
        Toggle(isOn: Binding(
            get: { draft.selectedID == id },
            set: { _ in draft.selectedID = id }
        )) {
            Text(title.isEmpty ? L10n.text("日历名称") : title)
        }
    }

    private func toolbar(_ proxy: ScrollViewProxy) -> some View {
        HStack(spacing: 10) {
            calendarMenu.frame(width: 185)
            Button { draft.duplicate() } label: {
                Label("复制日历", systemImage: "plus.square.on.square")
            }
            .labelStyle(.iconOnly)
            .help("复制日历")
            .disabled(!validNames)
            Button("今天") {
                let today = calendar.startOfDay(for: Date())
                year = calendar.component(.year, from: today)
                selection.select(today, calendar: calendar)
                withAnimation { proxy.scrollTo(calendar.component(.month, from: today), anchor: .center) }
            }
            Spacer()
            legend("周末", color: .purple)
            legend("节假日", color: .red)
            legend("补班", color: .blue)
        }
        .overlay {
            HStack(spacing: 12) {
                Button { changeYear(by: -1) } label: { Image(systemName: "chevron.left") }
                    .disabled(year <= HolidayDates.years.lowerBound).help("上一年")
                Text(String(year)).font(.title3.bold()).monospacedDigit()
                Button { changeYear(by: 1) } label: { Image(systemName: "chevron.right") }
                    .disabled(year >= max(HolidayDates.years.upperBound, calendar.component(.year, from: Date()) + 1)).help("下一年")
            }
        }
        .padding(16)
    }

    private var holidayInfo: some View {
        let region = rule.base
        let selectedYear = year
        let cached = store.holidayCache.years[region]?[year]
        let local = region == .saturdaySunday
        let name = HolidayCache.sourceName(region)
        return HStack(spacing: 8) {
            Text("数据来源").foregroundStyle(.secondary)
            if local {
                Text(name)
            } else {
                Link(name, destination: HolidayCache.source(region, year: year))
            }
            Divider().frame(height: 12).padding(.horizontal, 4)
            Text("上次更新").foregroundStyle(.secondary)
            if let date = cached?.updatedAt {
                Text(date, format: .dateTime.year().month().day().hour().minute())
            } else if local {
                Text("无需更新")
            } else if cached == nil {
                Text("使用内置数据")
            } else {
                Text("暂无记录")
            }
            Spacer()
            if store.refreshingHolidays && !local {
                ProgressView().controlSize(.small)
            } else if let result = updateResult, result.region == region, result.year == year {
                if result.success {
                    Text("已更新").foregroundStyle(.green)
                } else {
                    Text("更新失败，已保留原数据").foregroundStyle(.orange)
                }
            }
            Button {
                Task {
                    let success = await store.refreshHolidays(manual: (region, selectedYear))
                    updateResult = (region, selectedYear, success)
                }
            } label: {
                Label("手动更新", systemImage: "arrow.clockwise")
            }
            .disabled(local || store.refreshingHolidays || store.isSimulationMode)
            .controlSize(.small)
        }
        .font(.callout)
        .padding(.horizontal, 16).padding(.bottom, 10)
    }

    private func changeYear(by offset: Int) {
        year += offset
        selection = CalendarDaySelection()
    }

    var body: some View {
        ScrollViewReader { proxy in
            editor(proxy)
        }
    }

    private func editor(_ proxy: ScrollViewProxy) -> some View {
        VStack(spacing: 0) {
            toolbar(proxy)
            if let current = draft.current {
                HStack {
                    Text("日历名称")
                    TextField("日历名称", text: Binding(
                        get: { draft.entries[current.id]?.name ?? "" },
                        set: { draft.entries[current.id]?.name = $0 }
                    ))
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 270)
                    Text(rule.base.title).foregroundStyle(.secondary)
                    Spacer()
                    Button(role: .destructive) { confirmingDelete = true } label: {
                        Label("删除日历", systemImage: "trash")
                    }
                    .confirmationDialog("删除此日历？", isPresented: $confirmingDelete, titleVisibility: .visible) {
                        Button("删除日历", role: .destructive) { draft.deleteCurrent() }
                        Button("取消", role: .cancel) {}
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 12)
            }
            holidayInfo
            Divider()
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 194), spacing: 10)],
                          spacing: 10) {
                    ForEach(1...12, id: \.self) { month in
                        MonthGrid(calendar: calendar, year: year, month: month, rule: rule,
                                  editable: draft.current != nil, selection: $selection)
                            .id(month)
                    }
                }
                .padding(12)
            }
            Divider()
            HStack {
                if selection.dates.count > 1, let current = draft.current {
                    Text(L10n.format("已选 %d 天", selection.dates.count)).monospacedDigit()
                    Button("清空选择") { selection = CalendarDaySelection() }.buttonStyle(.link)
                    Divider().frame(height: 16)
                    Button("跟随原日历") { apply(nil, to: current.id) }
                    Button("上班") { apply(true, to: current.id) }
                    Button("休息") { apply(false, to: current.id) }
                } else if let selected = selection.dates.first {
                    let kind = rule.dayKind(selected, calendar: calendar)
                    Text(selected, format: .dateTime.month().day().weekday(.wide))
                    Text(kind.label).foregroundStyle(kind.color).lineLimit(2).help(kind.label)
                    if let current = draft.current {
                        Picker("日期安排", selection: Binding<Bool?>(
                            get: { draft.entries[current.id]?.schedule.override(for: selected, calendar: calendar) },
                            set: { apply($0, to: current.id) }
                        )) {
                            Text("跟随原日历").tag(nil as Bool?)
                            Text("上班").tag(Optional(true))
                            Text("休息").tag(Optional(false))
                        }
                        .labelsHidden().pickerStyle(.segmented).fixedSize()
                    }
                } else if draft.current != nil {
                    Text("⌘ 点击多选，⇧ 点击连续选择").foregroundStyle(.secondary)
                } else {
                    Text("点击日期查看详情").foregroundStyle(.secondary)
                }
                Spacer()
                let unchanged = draft == baseline
                Button(L10n.text(unchanged ? "关闭" : "取消"), action: close)
                    .keyboardShortcut(.cancelAction)
                Button(L10n.text(hasSaved && unchanged ? "已保存" : "保存"), action: saveChanges)
                    .keyboardShortcut(.defaultAction)
                    .disabled(unchanged || !validNames)
            }
            .padding(16)
        }
        .frame(width: 860, height: min(710, (NSScreen.main?.visibleFrame.height ?? 780) - 60))
        .onChange(of: draft.selectedID) { _ in selection = CalendarDaySelection() }
    }

    private func apply(_ workday: Bool?, to id: String) {
        draft.entries[id]?.schedule.setWorkday(workday, on: selection.dates, calendar: calendar)
    }

    private func legend(_ title: LocalizedStringKey, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(title).font(.caption)
        }
    }
}

private extension WeekendRule.DayKind {
    var color: Color {
        switch self {
        case .weekend: return .purple
        case .holiday: return .red
        case .makeup: return .blue
        case .workday: return .primary
        }
    }

    var label: String {
        switch self {
        case .weekend: return L10n.text("周末")
        case .holiday(let name): return name
        case .makeup: return L10n.text("补班")
        case .workday: return L10n.text("工作日")
        }
    }
}

private struct MonthGrid: View {
    let calendar: Calendar
    let year: Int
    let month: Int
    let rule: WorkSchedule
    let editable: Bool
    @Binding var selection: CalendarDaySelection

    var body: some View {
        let start = calendar.date(from: DateComponents(year: year, month: month, day: 1))!
        let offset = (calendar.component(.weekday, from: start) - calendar.firstWeekday + 7) % 7
        let days = calendar.range(of: .day, in: .month, for: start)!
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        VStack(spacing: 4) {
            Text(calendar.standaloneMonthSymbols[month - 1])
                .font(.headline).frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 5)
            Grid(horizontalSpacing: 2, verticalSpacing: 1) {
                GridRow {
                    ForEach(0..<7, id: \.self) { column in
                        Text(symbols[(calendar.firstWeekday - 1 + column) % 7])
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                }
                ForEach(0..<6, id: \.self) { week in
                    GridRow {
                        ForEach(0..<7, id: \.self) { column in
                            let day = week * 7 + column - offset + 1
                            if days.contains(day), let date = calendar.date(byAdding: .day, value: day - 1, to: start) {
                                cell(day, date: date)
                            } else {
                                Color.clear.frame(width: 24, height: 19)
                            }
                        }
                    }
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 7)
        .frame(maxWidth: .infinity)
        .background(.background, in: RoundedRectangle(cornerRadius: 9))
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(.secondary.opacity(0.16)))
    }

    private func cell(_ day: Int, date: Date) -> some View {
        let kind = rule.dayKind(date, calendar: calendar)
        let marked = kind != .workday
        let selected = selection.dates.contains(date)
        return Button {
            let flags = NSEvent.modifierFlags
            selection.select(date, calendar: calendar,
                             additive: editable && flags.contains(.command),
                             range: editable && flags.contains(.shift))
        } label: {
            Text(String(day))
                .font(.system(size: 11, weight: marked ? .bold : .regular))
                .monospacedDigit()
                .foregroundStyle(kind.color)
                .frame(width: 24, height: 19)
                .background(kind.color.opacity(marked ? 0.12 : 0), in: RoundedRectangle(cornerRadius: 5))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(
                    selected ? Color.accentColor : .clear, lineWidth: 2))
                .overlay(alignment: .bottom) {
                    if calendar.isDateInToday(date) {
                        Circle().fill(Color.accentColor).frame(width: 4, height: 4)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(kind.label)
        .accessibilityLabel(Text(date, style: .date))
        .accessibilityValue(kind.label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
