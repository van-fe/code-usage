# Changelog

## Unreleased

### Bug Fixes

* Rename “Skip weekends” to “Skip days off” and “Weekend calendar” to “Days Off Settings” to match the selected work schedule. Existing settings and calculations stay the same.

### Features

* Refresh regional holidays weekly, keep them available offline and preserve custom workdays and days off.
* Show What’s New in the footer until you open it for each version. Include the same highlights on GitHub in seven languages.
* Open Software Update → What’s New to read the highlights in your chosen app language.
* Choose which icons and numbers appear in the menu bar and switch between remaining and used values for percentages and credits. API icons now have an API badge.
* See credit usage or balance when the plan quota runs out in Codex, Devin, Kiro, and Qoder.
* Turn on Skip days off for individual tools and API accounts to base multi-day usage suggestions on workdays.
* Pick a regional holiday calendar or duplicate one and edit several dates at once. iCloud sync includes calendars and each account’s days-off setting.

* Add Antigravity CLI quota tracking with per-model 5-hour and weekly windows.
* Show precise remaining time and the local reset or expiration date when hovering over a deadline.
* Use the shared plan badge for API accounts and move Quit into the settings menu.

* Add multiple API accounts with DeepSeek, OpenAI, OpenRouter, and custom HTTPS GET presets, a shared Keychain vault, and query previews.
* Add allowance limits and monthly reset days for every API account, including short-month handling, cycle progress, and remaining amounts.
* Add a centered API account button and align account form labels and controls.
* Read saved API keys silently on startup. If macOS needs permission, click Authorize Keychain at the bottom of the panel.
* Identify local Keychain storage below the API key field and document macOS 13/14 compatibility checks.

### Bug Fixes

* Share card header buttons and menus across tools and API accounts, with square icon buttons and a compact visibility toggle.
* Show days and hours instead of rounding partial days up in reset and expiration countdowns.
* Account for concurrent quota windows, enforced limits, available credit pools, and reported availability in menu bar values.
* Calculate API account percentages from remaining amounts and configured limits without a budget prefix.
* Batch legacy API key migration into one vault write, stop after authorization cancellation, and cache Claude credentials across refreshes.
* Preserve the designed DMG background and icon layout during background packaging and verify the final image contents.

* Display reset and expiration countdowns in minutes when less than one hour remains.
* Move precise remaining time and deadline details into the tooltip on a trailing exclamation icon.

* Include the current UTC day in OpenAI cost queries and use the configured cycle start for spending and token reports.
* Display empty cost reports as unavailable instead of zero spending or 100% remaining.
* Keep account settings open during paste and support standard editing shortcuts.
* Store all manually added API keys in one Keychain item, cache vault access once per app session, and safely migrate legacy per-account items.
* Simplify interface copy, shorten authorization messages, and remove defensive explanations from the English and Chinese documentation.

## [0.17.1](https://github.com/van-fe/code-usage/compare/v0.17.0...v0.17.1) (2026-12-17)


### Bug Fixes

* use days off instead of weekends for work schedule settings ([57fb7be](https://github.com/van-fe/code-usage/commit/57fb7be41b6970617acdb3eb01e819f3fd717ac6))

## [0.17.0](https://github.com/van-fe/code-usage/compare/v0.16.2...v0.17.0) (2026-12-17)


### Features

* add synced work calendars, customizable menu bar usage and localized release notes ([2a45ff8](https://github.com/van-fe/code-usage/commit/2a45ff88d8c5907f953a2e9170f27e992edbcb28))

## [0.16.2](https://github.com/van-fe/code-usage/compare/v0.16.1...v0.16.2) (2026-12-10)


### Bug Fixes

* simplify countdown fixtures for CI compilers ([1b199f0](https://github.com/van-fe/code-usage/commit/1b199f0adebb789bce9db66fd0bbd0fbe35b498c))
* unify quota availability, card controls and keychain reads ([0742a12](https://github.com/van-fe/code-usage/commit/0742a122e40933115b02b9d389b742a61098567f))

## [0.16.1](https://github.com/van-fe/code-usage/compare/v0.16.0...v0.16.1) (2026-12-04)


### Bug Fixes

* show minute countdowns and deadline detail tooltips ([f464b2b](https://github.com/van-fe/code-usage/commit/f464b2b5e10173b220bda0feea618bd7c385824e))

## [0.16.0](https://github.com/van-fe/code-usage/compare/v0.15.0...v0.16.0) (2026-12-04)


### Features

* add Antigravity quotas and precise reset details ([b645ad3](https://github.com/van-fe/code-usage/commit/b645ad3a2f0d1a528fea8f6c279c7c42e36dac08))


### Bug Fixes

* simplify deadline fixture for older Swift compilers ([82512f7](https://github.com/van-fe/code-usage/commit/82512f76372a39af6791a2fcafe7135f278b5eee))

## [0.15.0](https://github.com/van-fe/code-usage/compare/v0.14.0...v0.15.0) (2026-12-01)


### Features

* add configurable API accounts and shared Keychain storage ([509c10d](https://github.com/van-fe/code-usage/commit/509c10dfc937715e23084ffd6b4b03f53319a7fa))


### Bug Fixes

* drain otool output during widget entry point verification ([1edbbc2](https://github.com/van-fe/code-usage/commit/1edbbc28fb68516dc1caeb5b9bfa83994f502063))

## [0.14.0](https://github.com/van-fe/code-usage/compare/v0.13.3...v0.14.0) (2026-11-23)


### Features

* support Devin and DeepSeek client usage across billing plans ([88d53e7](https://github.com/van-fe/code-usage/commit/88d53e757661aee8dec6d68306fe55dbf146975e))

## [0.13.3](https://github.com/van-fe/code-usage/compare/v0.13.2...v0.13.3) (2026-11-03)


### Bug Fixes

* cache Cursor credentials and document local credential handling ([1e28a77](https://github.com/van-fe/code-usage/commit/1e28a77fe876f9a00cb16d59f5dfffe46e428ed7))

## [0.13.2](https://github.com/van-fe/code-usage/compare/v0.13.1...v0.13.2) (2026-11-03)


### Bug Fixes

* preserve installer symlinks during signed release verification ([d5fa00c](https://github.com/van-fe/code-usage/commit/d5fa00c40f64e6d07cb4d144a17bf41c38915ba6))

## [0.13.1](https://github.com/van-fe/code-usage/compare/v0.13.0...v0.13.1) (2026-11-03)


### Bug Fixes

* support Cursor encrypted authentication credentials ([ce3c507](https://github.com/van-fe/code-usage/commit/ce3c507f60f8f6ba2dc20d19e3bcf91b659e4999))

## [0.13.0](https://github.com/van-fe/code-usage/compare/v0.12.2...v0.13.0) (2026-10-26)


### Features

* add signed automatic macOS app updates ([6a72e2f](https://github.com/van-fe/code-usage/commit/6a72e2f34644c5e40acf51d73f9b31920789e5f3))

## [0.12.2](https://github.com/van-fe/code-usage/compare/v0.12.1...v0.12.2) (2026-09-24)


### Bug Fixes

* restore usage suggestions except team spending ([#10](https://github.com/van-fe/code-usage/issues/10)) ([d6d0828](https://github.com/van-fe/code-usage/commit/d6d08283538af2048af7316fbbe993ae4d46d8d6))

## [0.12.1](https://github.com/van-fe/code-usage/compare/v0.12.0...v0.12.1) (2026-09-24)


### Bug Fixes

* correct usage billing and widget layout ([#8](https://github.com/van-fe/code-usage/issues/8)) ([6418abc](https://github.com/van-fe/code-usage/commit/6418abca7be7739a07982a1be676855969c2dd3f))

## [0.12.0](https://github.com/van-fe/code-usage/compare/v0.11.2...v0.12.0) (2026-09-11)


### Features

* add configurable desktop usage widgets ([95220aa](https://github.com/van-fe/code-usage/commit/95220aab40dd52fd59aedd717d5927b3d00163b5))

## [0.11.2](https://github.com/van-fe/code-usage/compare/v0.11.1...v0.11.2) (2026-09-02)


### Bug Fixes

* update app and status bar logos ([77975fc](https://github.com/van-fe/code-usage/commit/77975fcecfc26d0d04db3b5b074b0216043d42cf))

## [0.11.1](https://github.com/van-fe/code-usage/compare/v0.11.0...v0.11.1) (2026-08-28)


### Bug Fixes

* make the DMG installer language neutral ([63e37a7](https://github.com/van-fe/code-usage/commit/63e37a7d0b1c24e0f1457548342d8f4855499df5))
* refresh expired Kiro sessions ([cafad6f](https://github.com/van-fe/code-usage/commit/cafad6fb814be5030b4fed76e15b0f29e0be5e3e))

## [0.11.0](https://github.com/van-fe/code-usage/compare/v0.10.1...v0.11.0) (2026-08-28)


### Features

* add multilingual interface ([fd33e72](https://github.com/van-fe/code-usage/commit/fd33e72d891354114bf1ef70a71fbe76c0a90728))
* add optional iCloud usage sync ([0ebf76b](https://github.com/van-fe/code-usage/commit/0ebf76bfa3a1318416cf4b70054fec51d94e5a79))

## [0.10.1](https://github.com/van-fe/code-usage/compare/v0.10.0...v0.10.1) (2026-08-27)


### Bug Fixes

* enlarge Qoder provider icon ([23d6396](https://github.com/van-fe/code-usage/commit/23d63969e3863637847a16e0d77d04e0507be360))
* publish designed release assets ([b2cc056](https://github.com/van-fe/code-usage/commit/b2cc056363c360f8f23a741bd8131e384a5cb67d))

## [0.10.0](https://github.com/van-fe/code-usage/compare/v0.9.0...v0.10.0) (2026-08-27)


### Features

* enhance usage views and release workflow ([ddea59a](https://github.com/van-fe/code-usage/commit/ddea59aa0b9e00ca8ea9b8249b26ee81a751eb00))
