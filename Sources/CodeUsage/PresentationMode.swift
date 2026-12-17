import Foundation

enum MenuBarValue: String {
    case remaining
    case used

    func metric(for snapshot: ProviderSnapshot?) -> UsageMetric? {
        guard let metric = snapshot?.menuBarMetric else { return nil }
        // The available balance can cap remaining quota independently of actual spending.
        if self == .used, metric.id == "cycle_allowance" {
            return snapshot?.metrics.first { $0.id == metric.id && $0.showsProgress } ?? metric
        }
        return metric
    }

    func showsUsed(for metric: UsageMetric) -> Bool {
        guard self == .used else { return false }
        if metric.showsProgress { return true }
        guard case .quantity(_, _, _, let unit) = metric.value else { return false }
        return unit.lowercased() == "credits"
    }

    func text(for metric: UsageMetric) -> String {
        if !metric.showsProgress && showsUsed(for: metric) {
            guard let used = metric.usedQuantity, used.isFinite else { return "–" }
            return UsageMetricDisplayFormatter.decimal(used)
        }
        guard metric.showsProgress else { return metric.menuBarRemainingText }
        return Self.percentText(self == .used ? metric.clampedPercent : metric.remainingPercent)
    }

    static func percentText(_ value: Double) -> String {
        if value > 0 && value < 1 { return "<1%" }
        return "\(Int(value.rounded()))%"
    }
}

struct MenuBarPreferences: Equatable {
    var showsIcons: Bool
    var showsValues: Bool
    var value: MenuBarValue
    var showsLogo: Bool

    var toolIconSize: CGFloat {
        guard showsIcons else { return 0 }
        return showsLogo ? 13 : 20
    }

    init(defaults: UserDefaults) {
        showsIcons = defaults.object(forKey: "presentation.menuBar.icons.v1") as? Bool ?? true
        showsValues = defaults.object(forKey: "presentation.menuBar.values.v1") as? Bool ?? true
        value = defaults.string(forKey: "presentation.menuBar.value.v1").flatMap(MenuBarValue.init) ?? .remaining
        showsLogo = defaults.object(forKey: "presentation.menuBar.logo.v1") as? Bool ?? true
    }

    func save(to defaults: UserDefaults) {
        defaults.set(showsIcons, forKey: "presentation.menuBar.icons.v1")
        defaults.set(showsValues, forKey: "presentation.menuBar.values.v1")
        defaults.set(value.rawValue, forKey: "presentation.menuBar.value.v1")
        defaults.set(showsLogo, forKey: "presentation.menuBar.logo.v1")
    }
}
