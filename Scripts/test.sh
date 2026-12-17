#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h:h}"
CACHE_DIR="$PROJECT_DIR/.cache/self-test"
mkdir -p "$CACHE_DIR"

DISPLAY_LABEL_KEYS=(
  "数据来源"
  "上次更新"
  "手动更新"
  "内置规则"
  "澳门政府"
  "无需更新"
  "使用内置数据"
  "暂无记录"
  "已更新"
  "更新失败，已保留原数据"
  "更新说明"
  "更新说明…"
  "查看更新"
  "显示剩余"
  "显示已用"
  "notes.display"
  "notes.credits.title"
  "notes.credits"
  "休息日不使用"
  "休息日设置"
  "notes.weekends"
  "notes.calendar"
  "notes.keychain"
  "基础套餐额度"
  "其他模型（API）"
  "综合额度进度"
  "消费与共享额度"
  "menu.provider_remaining_metric"
  "menu.cursor.reported_progress"
  "menu.cursor.personal_spend_limit_remaining"
)

WIDGET_CONFIGURATION_KEYS=(
  "用量指标"
  "选择用量指标"
  "小号可选择 1 个指标，中号最多 3 个；大号始终显示全部指标。"
  "显示指标"
  "第二个指标"
  "第三个指标"
  "显示全部指标"
  "小号选 1 个，中号最多选 3 个。"
  "小号和中号可自选指标，大号显示全部用量。"
)

for LOCALIZATION in "$PROJECT_DIR/Sources/CodeUsage/Resources"/*.lproj/Localizable.strings; do
  /usr/bin/plutil -lint "$LOCALIZATION" >/dev/null
  for KEY in "${DISPLAY_LABEL_KEYS[@]}"; do
    if ! /usr/bin/grep -Fq "\"$KEY\" =" "$LOCALIZATION"; then
      print -u2 "Missing display label translation in $LOCALIZATION: $KEY"
      exit 1
    fi
  done
  for KEY in "${WIDGET_CONFIGURATION_KEYS[@]}"; do
    if ! /usr/bin/grep -Fq "\"$KEY\" =" "$LOCALIZATION"; then
      print -u2 "Missing widget configuration translation in $LOCALIZATION: $KEY"
      exit 1
    fi
  done
done

swiftc \
  -module-cache-path "$CACHE_DIR" \
  -parse-as-library \
  "$PROJECT_DIR/Sources/CodeUsageDisplay/SharedUsageSnapshot.swift" \
  "$PROJECT_DIR/Sources/CodeUsageDisplay/ProviderIconMetrics.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/ReleaseNotesHistory.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/Localization.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/Models.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/PresentationMode.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/WeekendRule.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/HolidayDates.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/HolidayUpdates.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/CloudSync.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/SubscriptionSimulation.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/ProcessUtils.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/CodexProvider.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/CursorProvider.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/ClaudeProvider.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/KiroProvider.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/AntigravityProvider.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/QoderProvider.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/ProviderHTTPClient.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/DevinProvider.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/DeepSeekProvider.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/KeychainAccess.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/OpenAIKeychain.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/APIAccount.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/APIStatusIcon.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/APICycleAllowance.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/APIAccountKeychain.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/APIAccountProvider.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/OpenAIProvider.swift" \
  "$PROJECT_DIR/Sources/CodeUsage/UsageMetricDisplayFormatter.swift" \
  "$PROJECT_DIR/Scripts/SelfTest.swift" \
  -framework CloudKit \
  -framework Security \
  -o "$CACHE_DIR/CodeUsageSelfTest"

"$CACHE_DIR/CodeUsageSelfTest"
