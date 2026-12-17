# CodeUsage

English | [简体中文](README.zh-CN.md)

<p align="center">
  <img src="Assets/AppIcon-1024.png" width="112" alt="CodeUsage app icon">
</p>

CodeUsage is a lightweight, native macOS menu bar app for Codex, Cursor, Claude Code, Antigravity (agy), Kiro, Qoder, Devin, and DeepSeek clients, plus configurable DeepSeek, OpenAI, OpenRouter, and custom API accounts.

Project homepage: <https://github.com/van-fe/code-usage>

> CodeUsage is an unofficial third-party tool and is not affiliated with or endorsed by OpenAI, Cursor, Anthropic, AWS, Kiro, Qoder, Cognition, or DeepSeek. All names and marks belong to their respective owners.

## Screenshots

The screenshots below use illustrative usage figures and spending amounts.

<table>
  <tr>
    <th>Personal usage</th>
    <th>Team spending breakdown</th>
  </tr>
  <tr>
    <td><img src="Assets/Screenshots/individual-plan-en.png" width="340" alt="CodeUsage personal plan panel showing Codex, Cursor, and Claude Code quotas, reset times, and spending"></td>
    <td><img src="Assets/Screenshots/team-spending-en.png" width="340" alt="CodeUsage team panel showing personal Cursor spending separately from the team total, alongside Claude Code and Kiro usage"></td>
  </tr>
</table>

## Features

- In Menu Bar Display, independently toggle the CodeUsage logo, tool icons and usage values. Show Remaining and Show Used apply to both percentages and credits.
- Add one adaptive system widget to Notification Center on macOS 13+, or place it on the desktop on macOS 14+, and choose its small, medium, or large size.
- Open a right-aligned panel from the menu bar while preserving the native selected state.
- Refresh usage or open the corresponding app with one click; action buttons provide hover feedback.
- Refresh automatically every five minutes; when a request fails, retain the most recent successful data and mark it as stale.
- Add multiple API accounts with provider presets or a custom HTTPS endpoint, and store each key in macOS Keychain.
- Configure an allowance limit and monthly reset day for every API account; view cycle progress, remaining allowance, and the next reset.
- Distinguish Cursor's base plan allowance, personal spending, and team or organization totals; show Enterprise shared pools according to the service's billing mode.
- Provide an isolated subscription simulation mode for checking free, personal, team, and enterprise layouts.
- Launch automatically at login, with an option to disable it at any time from the bottom of the panel.
- Check for app updates every six hours and automatically download verified updates. Install when quitting, or choose to install and relaunch immediately; both automatic checks and installation can be disabled in Settings.
- In Weekend calendar, duplicate any calendar, rename it, and select dates to mark as workdays or days off. Enable Skip weekends for a model to calculate suggested usage for multi-day quotas using workdays.
- Regional holidays for this year and next update weekly and stay available offline. Your edits take priority until you reset those dates to the original calendar.
- What’s New disappears from the footer once you read it. Reopen it from Software Update at any time.
- Turn on iCloud sync to share calendars and per-model weekend settings across Macs.
- Open the CodeUsage project homepage from the GitHub button at the bottom of the panel.
- Show a clear empty state and guidance when no supported tools are detected.
- No telemetry; login tokens are not written to CodeUsage logs or usage snapshots.

## Supported Tools

| Tool | Data shown | Local requirement |
| --- | --- | --- |
| Codex | Server-provided 5-hour, 7-day, monthly, and other plan windows, plus available extra Credits | Install and sign in to Codex CLI, Codex App, or ChatGPT App with Codex |
| Cursor | Personal plan allowance or reported progress and personal spending; team or organization totals when available | Install and sign in to Cursor |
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
| Cursor Team / Enterprise | Personal allowance, personal spending, team totals, and shared pools |
| Claude Code Team / Enterprise | Current member’s 5-hour and 7-day quotas |
| Kiro Enterprise | Current member’s monthly plan Credits |
| Qoder Team / Enterprise | Plan Credits, Add-ons, and shared organization Credits |
| Devin Teams / Enterprise | Daily/weekly quotas, ACU, dollar usage, Credits, and shared extra-usage balances |

## Usage Semantics

### Cursor

Cursor shows plan allowances, personal spending, and shared team usage. Older billing modes show overall, Auto, and third-party model progress; newer Team billing shows the personal base allowance and third-party model progress.

Set a display budget in CodeUsage to track personal spending. The menu bar shows the remaining personal spending percentage when available, or the primary plan metric.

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
3. Launch CodeUsage. A dashboard icon and the remaining percentage of each enabled tool's primary metric will appear in the menu bar.

Use the gear menu to customize the menu bar. To add the system widget, edit the macOS widget gallery, choose CodeUsage, and select the size you need. On macOS 14 or later, right-click the widget and choose Edit Widget: small widgets can show 1 selected metric, medium widgets up to 3, and large widgets always show every metric grouped by provider.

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
| Cursor | Client state database and `Cursor Safe Storage` in Keychain |
| Claude Code | OAuth sign-in state saved by Claude Code |
| Antigravity (agy) | Read-only quota RPC in a temporary local agy process; authentication handled by agy |
| Kiro | IDE or CLI sign-in records |
| Qoder | CLI usage interface or the local IDE JSON-RPC service |
| Devin Desktop | Client SQLite sign-in state |
| DeepSeek Harness | `~/.dsh/.credentials.yaml` or `$DSH_HOME/.credentials.yaml` |
| API accounts | CodeUsage’s shared Keychain item |

Usage requests go to the corresponding service or the account’s configured endpoint. Cursor credentials are decrypted locally, and sign-in tokens are cached in app memory.

Widgets read a local App Group usage snapshot. Optional iCloud sync sends provider names, plans, usage, amounts, refresh times, the selected calendar, custom calendar names and schedules, and per-model weekend settings to the user’s private CloudKit database.

Authorize Keychain access for API accounts, Cursor and Claude from their card menus.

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
