# CodeUsage

English | [简体中文](README.zh-CN.md)

<p align="center">
  <img src="Assets/AppIcon-1024.png" width="112" alt="CodeUsage app icon">
</p>

CodeUsage is a lightweight, native macOS menu bar app for Codex, Grok Build, Claude Code, Antigravity (agy), Kiro, Qoder, Devin, and DeepSeek clients, plus configurable DeepSeek, OpenAI, OpenRouter, and custom API accounts.

[Download](https://github.com/van-fe/code-usage/releases/latest) · [Menu bar](#customize-the-menu-bar) · [Holidays](#set-holidays-and-make-up-days) · [Release notes](https://github.com/van-fe/code-usage/releases)

> CodeUsage is an unofficial third-party tool and is not affiliated with or endorsed by OpenAI, Grok Build, Anthropic, AWS, Kiro, Qoder, Cognition, or DeepSeek. All names and marks belong to their respective owners.

## Screenshots

The screenshots below use illustrative usage figures and spending amounts.

<table>
  <tr>
    <th>Personal usage</th>
    <th>Team spending breakdown</th>
  </tr>
  <tr>
    <td><img src="Assets/Screenshots/individual-plan-en.png" width="340" alt="CodeUsage personal plan panel showing Codex, Grok Build, and Claude Code quotas, reset times, and spending"></td>
    <td><img src="Assets/Screenshots/team-spending-en.png" width="340" alt="CodeUsage team panel showing personal Grok Build spending separately from the team total, alongside Claude Code and Kiro usage"></td>
  </tr>
</table>

## Quick start

1. [Download the Universal DMG](https://github.com/van-fe/code-usage/releases/latest), drag CodeUsage into Applications and open it.
2. Sign in to each tool, then click Refresh at the top right of the panel. For API usage, click **Add API account**. If macOS needs permission to read saved keys, click **Authorize Keychain** at the bottom of the panel.
3. Click the eye on each card to choose which tools and accounts appear in the menu bar. Usage refreshes every five minutes. If a request fails, the last successful reading stays visible.

### Customize the menu bar

Open the gear menu → **Menu Bar Display**. Toggle the CodeUsage logo, tool icons and usage numbers independently. API accounts have an API badge below the icon. **Show Remaining** and **Show Used** apply to both percentages and credits.

When a plan limit is reached in Codex, Devin, Kiro or Qoder, the menu bar switches to credits if any are available. For example, if your personal Codex limit is 12,500 and you’ve spent 975.88, **Show Remaining** displays 11,524.12 or the workspace balance, whichever is lower. **Show Used** displays 975.88. A dash means the tool did not provide enough information to calculate usage.

### Plan usage around workdays

Open a tool’s **…** menu and select **Skip days off**. You can also turn this on for each API account with an allowance limit. By default, Saturday and Sunday are days off.

For multi-day quotas, the suggested percentage counts workdays through the end of today as a share of all workdays in the cycle. Partial days at either end count proportionally. For a five-workday cycle starting at midnight on Monday, Tuesday’s suggestion is 40%. Actual usage, reset times and five-hour quotas stay the same.

### Set holidays and make-up days

1. Open the gear menu → **Days Off Settings** → **Regional holidays**. Purple marks weekends, red marks days off and blue marks make-up days.
2. To set your own schedule, click the **Duplicate calendar** icon and rename the copy. ⌘-click individual dates or ⇧-click a range, then choose **Work** or **Off**.
3. Click **Save** to keep editing or **Today** to return to the current date. Choose **Use base calendar** to reset selected dates. Enable iCloud sync to share the selected calendar, custom schedules and each tool’s days-off setting across Macs.

Regional calendars refresh weekly for this year and next. The window shows the data source and last successful update. **Update now** refreshes the selected region and year. The app keeps a local copy for offline use and retains it if an update fails. For this year and next, it retries after six hours. Your edits always take priority.

| Region | Online source |
| --- | --- |
| Mainland China | [holiday-cn](https://github.com/NateScarlet/holiday-cn), including make-up workdays |
| Taiwan | [TaiwanCalendar](https://github.com/ruyut/TaiwanCalendar) |
| Hong Kong | Hong Kong public holidays from [Nager.Date](https://date.nager.at/) |
| Macao | [Macao government calendar](https://www.gov.mo/zh-hant/public-holidays/ical/), full days only |
| United States, France, Germany, Japan and South Korea | Nationwide public holidays from [Nager.Date](https://date.nager.at/) |

### Software updates

The **What’s New** button disappears from the footer after you read the notes for each version. Reopen them from the gear menu → **Software Update** → **What’s New**, or browse [GitHub Releases](https://github.com/van-fe/code-usage/releases).

By default, CodeUsage checks every six hours, downloads and verifies updates in the background, and installs them when you quit. Open **Software Update** to check manually or turn off automatic updates.

## Supported Tools

| Tool | Data shown | Local requirement |
| --- | --- | --- |
| Codex | Server-provided 5-hour, 7-day, monthly, and other plan windows, plus available extra Credits | Install and sign in to Codex CLI, Codex App, or ChatGPT App with Codex |
| Grok Build | Personal plan allowance or reported progress and personal spending; team or organization totals when available | Install and sign in to Grok Build |
| Claude Code | The current Claude account's shared 5-hour and 7-day subscription quotas | Install and sign in to Claude Code CLI |
| Antigravity (agy) | Per-model-group 5-hour and weekly remaining quota and reset times | Install and sign in to agy; the helper bundled in Gemini App is also supported |
| Kiro | Monthly plan Credits and purchased Add-ons when supported by the sign-in method and returned by the API | Install and sign in to Kiro IDE or Kiro CLI |
| Qoder | Plan Credits, Add-ons returned by the API, and shared organization Credits | Install and sign in to Qoder IDE or Qoder CLI; keep the IDE running if only the IDE is installed |
| Devin Desktop | Daily/weekly quotas, extra-usage balances, ACU, dollar usage, or legacy Credits returned by the service | Install and sign in to Devin Desktop |
| DeepSeek Harness | Recharge and bonus wallets in account mode; available, granted, and topped-up balances in API-key mode | Install DeepSeek Harness and sign in or configure a DeepSeek API key in the client |
| DeepSeek API | Available, granted, and topped-up balances; configurable cycle allowance | Add an account with a DeepSeek API key |
| OpenAI API | Organization costs and model tokens for the configured cycle | Add an account with an Admin API Key |
| OpenRouter API | Key spending, server-reported limits, and monthly spending when returned | Add an account with an OpenRouter API key |
| Custom API | Balance, used, and total values extracted from a JSON response | Add an HTTPS GET endpoint, key, and JSON field paths |

For client tools, CodeUsage detects installed applications and reads their configured account. Sign in through the client, then refresh CodeUsage. For API accounts, use **Add API account** at the bottom of the panel and enter the key directly in CodeUsage.

The panel shows detected clients and manually added API accounts. Use the upper-right refresh button after installing a client or changing its sign-in state.

### Team and enterprise accounts

| Tool | Displayed metrics |
| --- | --- |
| Codex Business / Enterprise | Plan windows, personal limits, and workspace Credits |
| Grok Build Team / Enterprise | Personal allowance, personal spending, team totals, and shared pools |
| Claude Code Team / Enterprise | Current member’s 5-hour and 7-day quotas |
| Kiro Enterprise | Current member’s monthly plan Credits |
| Qoder Team / Enterprise | Plan Credits, Add-ons, and shared organization Credits |
| Devin Teams / Enterprise | Daily/weekly quotas, ACU, dollar usage, Credits, and shared extra-usage balances |

## Usage Semantics

### Grok Build

Grok Build shows plan allowances, personal spending, and shared team usage. Older billing modes show overall, Auto, and third-party model progress; newer Team billing shows the personal base allowance and third-party model progress.

Set a display budget in CodeUsage to track personal spending. The menu bar shows the plan allowance first, then any on-demand limit reported by Grok Build.

### Codex

Shows 5-hour, 7-day, monthly, and other plan windows. Business and Enterprise personal limits and workspace balances appear under Extra Credits.

### Claude Code

Shows the current Claude account’s 5-hour and 7-day subscription quotas. Claude and Claude Code share these quotas.

### Antigravity (agy)

Run `agy` and sign in, then refresh CodeUsage. If Gemini App is installed, its bundled `Contents/Helpers/agy` is detected automatically. The card displays Gemini and other model groups separately, with their 5-hour and weekly windows. The current agy account appears below the metrics.

CodeUsage starts a temporary agy process and queries its local `RetrieveUserQuotaSummary` RPC, the source used by `/usage`. agy handles authentication itself. The process exits after the query; CodeUsage does not read Chrome, import login tokens, submit model prompts, or grant workspace trust.

[Official agy usage guide](https://antigravity.google/docs/cli/commands/usage/).

### Kiro

Shows monthly plan Credits and active purchased Add-ons for supported social sign-in and AWS Builder ID accounts.

### Qoder

Uses the signed-in Qoder CLI to read plan Credits, Add-ons, and shared organization Credits, with the local Qoder IDE service as a fallback.

Plan Credits display the expiration time returned in `expiresAt`.

### Devin Desktop

Reads the client’s SQLite sign-in state and queries its official service for daily/weekly quotas, extra-usage balances, ACU, dollar usage, and Credits. Supports Free, Pro, Max, Teams, and Enterprise response formats.

Credit protocol values are divided by 100; extra-usage microdollars by 1,000,000. See [Devin plans and usage](https://docs.devin.ai/desktop/accounts/usage).

### DeepSeek Harness

Reads `~/.dsh/.credentials.yaml` (or `$DSH_HOME/.credentials.yaml`), preferring a Platform account grant over `refs.DEEPSEEK_API_KEY`. Account mode shows recharge and bonus wallets; API-key mode shows available, granted, and topped-up balances through [DeepSeek’s balance API](https://api-docs.deepseek.com/api/get-user-balance/).

### API accounts

Click the centered **Add API account** button below the archived tools. It opens a separate settings window with aligned labels and controls. Choose DeepSeek, OpenAI, OpenRouter, or Custom endpoint, enter an account name and API key, then use **Test query** to preview results and **Save** to add the account. Each platform supports multiple accounts. Card menus provide editing, deletion, and menu bar visibility.

For a custom endpoint, enter its complete HTTPS GET URL and choose Bearer or x-api-key authentication. Configure at least one balance, used, or total field, such as `data.balance` or `data.0.balance`, then set its unit and multiplier. For example, a response value of `1250` with a multiplier of `0.01` displays `12.5`. Re-enter the key after changing the endpoint or authentication method.

All API presets share **Allowance limit** and **Monthly reset day** settings. Leave the limit blank to clear it. Reset days range from 1 to 31 and use UTC midnight; months with fewer days use their last day. For example, day 17 gives a November 17–December 17 cycle on December 1. Existing OpenAI budgets keep their amount and default to day 1.

| Preset | Cycle calculation |
| --- | --- |
| OpenAI | Query Costs and Completions Usage from the configured cycle start through the current day; subtract costs from the configured limit. Costs queries include the complete current UTC day. |
| DeepSeek | Use the selected CNY or USD balance as remaining allowance and compare it with the configured limit. The Harness client account remains separate. |
| OpenRouter | Use the server-reported key allowance window; otherwise use `usage_monthly` for a day-1 cycle. Other cycles without a matching server window show an unavailable cycle value. |
| Custom | Use the configured used field, or derive usage from the configured limit and balance field. Match the endpoint's returned usage period to the selected reset day. |

Cards show used/limit, remaining allowance, time until reset, and model input/output tokens.

All API keys share one local Keychain item, managed through **Keychain Access**: service `com.van-fe.CodeUsage.api-accounts`, account `api-key-vault-v1`. The app reads saved keys silently at startup and caches them in memory until it quits. If access is required, click **Authorize Keychain** at the bottom of the panel. Adding, replacing, or deleting a key also updates the cache. Existing account keys merge into this item when read.

Account settings are stored in local preferences. The app supports macOS 13 Ventura and later and uses the system Keychain.

Endpoint references: [DeepSeek balance](https://api-docs.deepseek.com/api/get-user-balance/), [OpenAI Usage](https://developers.openai.com/api/reference/resources/admin/subresources/organization/subresources/usage), [OpenRouter current key](https://openrouter.ai/docs/api/api-reference/api-keys/get-current-api-key).

## Subscription Simulation Mode

Use simulation mode to preview the interface for each subscription type:

```bash
open -a CodeUsage --args --subscription-simulation
```

After opening it, switch among Free Trial, Individual, Team, and Enterprise at the top of the panel. Quit and launch CodeUsage normally to return to real data automatically.

## Installation

### Use the DMG (Recommended)

1. Go to [Releases](https://github.com/van-fe/code-usage/releases) and download the latest `CodeUsage-*-macos-universal.dmg`.
2. Open the DMG and drag `CodeUsage.app` into the Applications folder.
3. Open CodeUsage and click its menu bar icon to see usage.

Use the gear menu to launch at login, switch languages or open the GitHub repository. To add the system widget, edit the macOS widget gallery, choose CodeUsage, and select the size you need. On macOS 14 or later, right-click the widget and choose Edit Widget: small widgets can show 1 selected metric, medium widgets up to 3, and large widgets always show every metric grouped by provider.

The Universal build supports:

- Apple Silicon: `arm64`
- Intel: `x86_64`

App requirement: macOS 13 Ventura or later. The configurable system widget requires macOS 14 Sonoma or later.

### Signing and Security

Official builds use Apple Developer ID signing and Apple notarization. Download installers from the project's [Releases](https://github.com/van-fe/code-usage/releases) page.

## Data Sources and Privacy

| Tool | Local data source |
| --- | --- |
| Codex | `codex app-server`, using `account/rateLimits/read` |
| Grok Build | Client state database and `Cursor Safe Storage` in Keychain |
| Claude Code | OAuth sign-in state saved by Claude Code |
| Antigravity (agy) | Read-only quota RPC in a temporary local agy process; authentication handled by agy |
| Kiro | IDE or CLI sign-in records |
| Qoder | CLI usage interface or the local IDE JSON-RPC service |
| Devin Desktop | Client SQLite sign-in state |
| DeepSeek Harness | `~/.dsh/.credentials.yaml` or `$DSH_HOME/.credentials.yaml` |
| API accounts | CodeUsage’s shared Keychain item |

Usage requests go to the corresponding service or the account’s configured endpoint. Grok Build credentials are decrypted locally, and sign-in tokens are cached in app memory.

Widgets read a local App Group usage snapshot. Optional iCloud sync sends provider names, plans, usage, amounts, refresh times, the selected calendar, custom calendar names and schedules, and per-model days-off settings to the user’s private CloudKit database.

Authorize API key access from the footer or an account’s menu. For Grok Build and Claude, use the menu on the corresponding card.

## Build from Source

Requirements:

- macOS 13 or later
- Swift 6 toolchain
- Xcode Command Line Tools

Run tests and build for the current architecture:

```bash
./Scripts/test.sh
./Scripts/package.sh
open dist/CodeUsage.app
```

Build a Universal app and ZIP for both Apple Silicon and Intel:

```bash
./Scripts/package_universal.sh
```

Package `dist/CodeUsage.app` as a language-neutral drag-to-install DMG written directly to `dist/`:

```bash
./Scripts/package_dmg.sh
```

When creating a DMG for the first time, macOS may ask for permission to let Terminal control Finder so it can configure icon positions and the window background.

Create a source archive:

```bash
./Scripts/package_source.sh
```

The DMG is written to the project's `dist/` directory by default. Universal ZIP and source archives are written to `outputs/`. Set `CODEUSAGE_OUTPUT_DIR` to use another output directory.

Regular local packaging scripts such as `package.sh` and `package_universal.sh` use ad-hoc signing by default. Official release builds use the local release process with Developer ID Application, Hardened Runtime, and secure timestamp signing, followed by Apple notarization.

See [RELEASING.md](RELEASING.md) for GitHub Actions, Release Please version automation, and the official signing workflow that keeps Apple credentials only in the local Keychain.

## Project Structure

```text
CodeUsage/
├── Sources/CodeUsage/   # SwiftUI interface, menu bar, client/API providers, and cycle calculations
├── Assets/              # App icon, provider icons, and DMG background
├── Scripts/             # Tests and single-architecture, Universal, DMG, and source packaging
├── dist/                # Current-architecture App and DMG (not committed)
├── outputs/             # Local release artifacts (not committed)
├── LICENSE              # CodeUsage proprietary source-available license
├── Package.swift
├── README.md
├── README.zh-CN.md
└── THIRD_PARTY_NOTICES.md
```

## FAQ

### A tool is installed but not shown

Confirm that the corresponding tool is signed in, then click the refresh button in the upper-right corner of the panel. If a CLI is signed out or its session has expired, the card shows the appropriate sign-in command and a copy button. Refresh after signing in. If only Qoder IDE is installed, keep Qoder IDE running.

## Third-Party Notices

Tool names and monochrome marks are used only to identify the corresponding services. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for complete source, license, and trademark notices.

## License

CodeUsage is distributed under a [proprietary source-available license](LICENSE), not an open-source license.

Users may download, install, and use official unmodified builds published by the author free of charge. Without the author's written permission, you may not modify, create derivative works, repackage, redistribute, sell, commercialize, or publish official or modified builds to any app store, software marketplace, package repository, or download platform. Third-party materials remain subject to the separate terms listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
