# CodeUsage

[English](README.md) | 简体中文

<p align="center">
  <img src="Assets/AppIcon-1024.png" width="112" alt="CodeUsage 应用图标">
</p>

CodeUsage 是一款轻量、原生的 macOS 菜单栏应用，集中查看 Codex、Cursor、Claude Code、Antigravity（agy）、Kiro、Qoder、Devin、DeepSeek 客户端，以及可配置的 DeepSeek、OpenAI、OpenRouter 和自定义 API 账户用量。

项目主页：<https://github.com/van-fe/code-usage>

> CodeUsage 是非官方第三方工具，与 OpenAI、Cursor、Anthropic、AWS、Kiro、Qoder、Cognition 或 DeepSeek 没有隶属或背书关系。各名称与标识归其权利人所有。

## 应用截图

以下界面中的用量与消费金额均为示例数据。

<table>
  <tr>
    <th>个人用量总览</th>
    <th>团队消费明细</th>
  </tr>
  <tr>
    <td><img src="Assets/Screenshots/individual-plan-zh-CN.png" width="340" alt="CodeUsage 个人套餐面板，展示 Codex、Cursor、Claude Code 的额度进度、重置时间和消费金额"></td>
    <td><img src="Assets/Screenshots/team-spending-zh-CN.png" width="340" alt="CodeUsage 团队面板，分别展示 Cursor 个人消费与团队总消费，以及 Claude Code 和 Kiro 用量"></td>
  </tr>
</table>

## 功能

- 每六小时自动检查应用更新，后台下载并验证签名，退出时安装；也可手动检查、立即安装并重启，自动检查和安装均可在设置中关闭。

- 在「状态栏展示」中可分别开关 CodeUsage Logo、工具图标和用量数值，选择「显示剩余」或「显示已用」。百分比和点数会一起切换。
- 提供一个随小、中、大尺寸自动调整内容的系统小组件；macOS 13+ 可放入通知中心，macOS 14+ 也可直接放到桌面。
- 点击状态栏打开右对齐面板，面板打开期间保持原生选中状态。
- 一键刷新用量、一键打开对应应用；操作按钮提供悬浮反馈。
- 每 5 分钟自动刷新；请求失败时保留上次成功数据并标记为旧数据。
- 通过平台预设或自定义 HTTPS 接口添加多个 API 账户，密钥按账户保存在 macOS 钥匙串。
- 所有 API 账户均可配置额度上限与每月更新日，查看周期进度、剩余额度和重置时间。
- 区分 Cursor 的基础套餐额度、个人消费与团队或组织汇总；Enterprise 共享池按服务端口径显示。
- 提供隔离的订阅模拟模式，可依次检查免费、个人、团队与企业订阅的界面分组。
- 支持登录 Mac 后自动启动，可随时在面板底部关闭。
- 在「周末定义」中复制任意日历并改名，点击日期设置上班或休息。为模型勾选「周末不使用」后，多日额度的建议用量按工作日计算。
- 每周自动更新今年和明年的地区节假日，离线时使用本地缓存。自定义日期优先，选择「跟随原日历」可恢复地区安排。
- 新版本的「查看更新」按钮在打开说明后隐藏。之后可从「软件更新」里查看更新说明。
- 开启 iCloud 同步后，可在多台 Mac 之间同步日历和各模型的周末开关。
- 底部 GitHub 按钮可直接打开 CodeUsage 项目主页。
- 未检测到受支持工具时显示清晰的空白状态和操作提示。
- 无遥测，不把登录令牌写入 CodeUsage 的日志或用量快照。

## 支持的工具

| 工具 | 显示内容 | 本机要求 |
| --- | --- | --- |
| Codex | 服务端返回的 5 小时、7 天、月度等套餐窗口，以及可用的额外 Credits | 安装并登录 Codex CLI、Codex App，或包含 Codex 的 ChatGPT App |
| Cursor | 个人套餐额度或服务端进度、个人消费；支持时另列团队或组织汇总 | 安装并登录 Cursor |
| Claude Code | 当前 Claude 账号共用的 5 小时与 7 天订阅额度 | 安装并登录 Claude Code CLI |
| Antigravity（agy） | 按模型组显示 5 小时、每周剩余额度与重置时间 | 安装并登录 agy，也支持 Gemini App 内置的 agy |
| Kiro | 月度套餐 Credits，以及登录方式支持且接口返回的已购 Add-on | 安装并登录 Kiro IDE 或 Kiro CLI |
| Qoder | 套餐 Credits、接口返回的 Add-on 与组织共享 Credits | 安装并登录 Qoder IDE 或 Qoder CLI；仅安装 IDE 时需保持 IDE 运行 |
| Devin Desktop | 接口返回的日／周额度、额外消费余额、ACU、美元用量或旧版 Credits | 安装并登录 Devin 桌面端 |
| DeepSeek Harness | 账号模式下的充值与赠金钱包；API Key 模式下的可用、赠金与充值余额 | 安装 DeepSeek Harness，并在客户端登录或配置 DeepSeek API Key |
| DeepSeek API | 可用、赠金、充值余额，以及可配置的周期额度 | 添加账户并填写 DeepSeek API Key |
| OpenAI API | 配置周期内的组织消费和模型 Token | 添加账户并填写 Admin API Key |
| OpenRouter API | Key 消费、服务端限额，以及接口返回的本月消费 | 添加账户并填写 OpenRouter API Key |
| 自定义 API | 从 JSON 响应提取余额、已用量和总额 | 配置 HTTPS GET 地址、密钥与 JSON 字段路径 |

客户端工具通过自动检测接入：先在客户端完成登录，再刷新 CodeUsage。API 账户通过面板底部“添加 API 账户”接入，在 CodeUsage 中填写密钥。

面板显示已检测到的客户端和手动添加的 API 账户。安装客户端或登录状态发生变化后，可点击右上角刷新按钮重新检测。

### 团队与企业账号

| 工具 | 显示内容 |
| --- | --- |
| Codex Business / Enterprise | 5 小时、7 天等套餐窗口、个人上限、工作区 Credits |
| Cursor Team / Enterprise | 个人套餐额度、个人消费、团队汇总和共享池 |
| Claude Code Team / Enterprise | 当前成员的 5 小时与 7 天额度 |
| Kiro Enterprise | 当前成员的月度套餐 Credits |
| Qoder 团队 / 企业 | 套餐 Credits、Add-on 和组织共享 Credits |
| Devin Teams / Enterprise | 日／周额度、ACU、美元用量、Credits 和共享额外消费余额 |

## 用量口径

### Cursor

Cursor 显示套餐额度、个人消费和团队共享用量。旧计费方式展示综合、Auto 和其他模型进度；新 Team 方式展示个人基础额度与第三方模型进度。

在 CodeUsage 中设置“显示预算”，可查看个人消费进度。有个人消费进度时，状态栏默认显示其剩余比例；其余情况显示套餐主指标。

### Codex

显示 5 小时、7 天、月度等套餐额度。Business 和 Enterprise 的个人上限、工作区余额列在“额外 Credits”中。

### Claude Code

显示当前 Claude 账号的 5 小时与 7 天订阅额度。Claude 与 Claude Code 共用这些额度。

### Antigravity（agy）

运行 `agy` 完成登录，再刷新 CodeUsage。已安装 Gemini App 时会自动识别其内置的 `Contents/Helpers/agy`。卡片分别显示 Gemini 和其他模型组的 5 小时、每周额度及重置时间，并显示当前 agy 账号。

CodeUsage 临时启动 agy，查询 `/usage` 使用的本机 `RetrieveUserQuotaSummary` 接口。认证由 agy 自行处理，查询结束后退出进程；不读取 Chrome、不导入登录令牌、不发送模型提示，也不授予工作区信任。

[agy 官方用量说明](https://antigravity.google/docs/cli/commands/usage/)。

### Kiro

显示月度套餐 Credits，以及社交登录或 AWS Builder ID 账号的有效已购 Add-on。

### Qoder

优先通过已登录的 Qoder CLI 读取套餐 Credits、Add-on 和组织共享 Credits；也支持 Qoder IDE 本机服务。

套餐 Credits 按接口的 `expiresAt` 显示到期时间。

### Devin Desktop

读取客户端 SQLite 登录态，向官方服务查询日／周额度、额外消费余额、ACU、美元用量和 Credits。支持 Free、Pro、Max、Teams 和 Enterprise 的返回格式。

协议内 Credits 除以 100，额外消费微美元除以 1,000,000。参见[官方套餐与用量说明](https://docs.devin.ai/desktop/accounts/usage)。

### DeepSeek Harness

读取 `~/.dsh/.credentials.yaml`（或 `$DSH_HOME/.credentials.yaml`）。优先使用开放平台账号授权，其次使用 `refs.DEEPSEEK_API_KEY`。账号授权模式显示充值和赠金钱包；API Key 模式通过[官方余额接口](https://api-docs.deepseek.com/zh-cn/api/get-user-balance/)显示可用、赠金和充值余额。

### API 账户

点击已归档列表下方居中的“添加 API 账户”按钮，在独立设置窗口中选择 DeepSeek、OpenAI、OpenRouter 或自定义接口，填写账户名称和 API Key。“测试查询”预览结果，“保存”添加账户。表单标签和控件按统一列宽对齐。同一平台可添加多个账户，卡片菜单支持编辑、删除和菜单栏显示开关。

自定义接口填写完整的 HTTPS GET 地址，选择 Bearer 或 x-api-key 认证。配置余额、已用、总额 JSON 路径中的至少一项，例如 `data.balance`、`data.0.balance`，并设置单位和换算倍率。例如接口返回 `1250`，倍率填 `0.01`，显示值就是 `12.5`。修改地址或认证方式后重新填写密钥。

所有预设共用“额度上限”和“每月更新日”配置；上限留空可清除。更新日支持 1–31 日，以 UTC 零点为边界，短月取当月最后一天。例如更新日为 17 日，12 月 1 日所在周期为 11 月 17 日至 12 月 17 日。已有 OpenAI 月预算会保留金额，更新日默认为 1 日。

| 预设 | 周期计算 |
| --- | --- |
| OpenAI | 从配置的周期起点查询 Costs 和 Completions Usage，以额度上限减去消费计算剩余量；消费查询包含完整的当前 UTC 日。需要 Admin API Key。 |
| DeepSeek | 选择 CNY 或 USD，以对应余额作为剩余额度，与配置上限计算进度；与 Harness 客户端账户独立。 |
| OpenRouter | 优先使用服务端返回的 Key 额度窗口，否则在每月 1 日更新时使用 `usage_monthly`；其他更新日缺少匹配窗口时，周期值显示为暂无数据。 |
| 自定义接口 | 使用配置的已用字段，或用额度上限与余额字段计算已用量；接口返回的用量周期应与所选更新日对应。 |

卡片显示已用／上限、剩余额度、距重置时间和模型输入／输出 Token。

所有 API Key 统一保存在本机钥匙串的一个条目中，可通过“钥匙串访问”管理：服务名 `com.van-fe.CodeUsage.api-accounts`，账户名 `api-key-vault-v1`。应用启动时静默读取密钥，并在内存中缓存到退出。需要授权时，点击面板底部的「授权钥匙串」。新增、替换和删除密钥时同步更新缓存。旧账户密钥在读取时自动合并。

账户配置保存在本机偏好设置。支持 macOS 13 Ventura 及更新系统，使用系统钥匙串。

接口依据：[DeepSeek 余额](https://api-docs.deepseek.com/api/get-user-balance/)、[OpenAI Usage](https://developers.openai.com/api/reference/resources/admin/subresources/organization/subresources/usage)、[OpenRouter 当前 Key](https://openrouter.ai/docs/api/api-reference/api-keys/get-current-api-key)。

## 订阅模拟模式

模拟模式用于查看不同订阅类型的示例界面：

```bash
open -a CodeUsage --args --subscription-simulation
```

打开后可在面板顶部依次切换“免费试用”“个人用户”“团队用户”“企业用户”。退出并正常启动 CodeUsage 后，会自动恢复真实数据模式。

## 安装

### 使用 DMG（推荐）

1. 前往 [Releases](https://github.com/van-fe/code-usage/releases) 下载最新的 `CodeUsage-*-macos-universal.dmg`。
2. 打开 DMG，将 `CodeUsage.app` 拖入“应用程序”文件夹。
3. 启动 CodeUsage，状态栏会出现仪表盘图标和已启用工具主指标的剩余比例。

可从齿轮菜单配置状态栏展示。添加系统小组件时，在 macOS 小组件图库中选择 CodeUsage，再按需要选择尺寸。在 macOS 14 或更新版本中，右键点击小组件并选择“编辑小组件”：小号可选 1 个指标，中号最多可选 3 个指标，大号始终按工具分组显示全部指标。

Universal 构建同时支持：

- Apple Silicon：`arm64`
- Intel：`x86_64`

应用系统要求：macOS 13 Ventura 或更新版本；可编辑的系统小组件要求 macOS 14 Sonoma 或更新版本。

### 签名与安全

官方发布包使用 Apple Developer ID 签名和 Apple 公证。安装包见本项目的 [Releases](https://github.com/van-fe/code-usage/releases) 页面下载安装包。

## 数据来源与隐私

| 工具 | 本机数据来源 |
| --- | --- |
| Codex | `codex app-server` 的 `account/rateLimits/read` |
| Cursor | 客户端状态数据库和钥匙串中的 `Cursor Safe Storage` |
| Claude Code | Claude Code 保存的 OAuth 登录态 |
| Antigravity（agy） | 临时 agy 进程的本机只读用量接口，认证由 agy 自行处理 |
| Kiro | IDE 或 CLI 登录记录 |
| Qoder | CLI 用量接口或 IDE 本机 JSON-RPC 服务 |
| Devin Desktop | 客户端 SQLite 登录态 |
| DeepSeek Harness | `~/.dsh/.credentials.yaml` 或 `$DSH_HOME/.credentials.yaml` |
| API 账户 | CodeUsage 的统一钥匙串条目 |

用量请求发往对应工具的服务或账户配置的接口。Cursor 凭据在本机解密，登录令牌缓存在应用内存中。

系统小组件读取本机 App Group 用量快照。iCloud 同步默认关闭，开启后，工具名称、套餐、用量、金额、刷新时间、日历选择、自定义日历名称和日期安排、各模型的周末开关会同步到用户的 CloudKit 私有数据库。

API 账户、Cursor 和 Claude 的钥匙串授权入口位于各自的卡片菜单。

## 从源码构建

需要：

- macOS 13 或更新版本
- Swift 6 工具链
- Xcode Command Line Tools

运行测试并构建当前架构版本：

```bash
./Scripts/test.sh
./Scripts/package.sh
open dist/CodeUsage.app
```

构建同时支持 Apple Silicon 与 Intel 的 Universal 应用和 ZIP：

```bash
./Scripts/package_universal.sh
```

将 `dist/CodeUsage.app` 打包为带语言中立拖拽安装界面的 DMG，并直接写入 `dist/`：

```bash
./Scripts/package_dmg.sh
```

首次生成 DMG 时，macOS 可能请求允许终端控制 Finder，以写入图标位置和窗口背景。

生成源码压缩包：

```bash
./Scripts/package_source.sh
```

DMG 默认写入项目内的 `dist/`；Universal ZIP 和源码压缩包默认写入 `outputs/`。如需写入其它目录，可设置 `CODEUSAGE_OUTPUT_DIR`。

`package.sh`、`package_universal.sh` 等常规本地打包脚本默认使用 ad-hoc 签名；官方发布包通过本机发布流程使用 Developer ID Application、Hardened Runtime 和安全时间戳签名，并完成 Apple 公证。

GitHub Actions、Release Please 自动版本维护，以及“Apple 凭证只保留在本机 Keychain”的正式签名发布流程见 [RELEASING.md](RELEASING.md)。

## 项目结构

```text
CodeUsage/
├── Sources/CodeUsage/   # SwiftUI 界面、状态栏、客户端/API Provider 与周期计算
├── Assets/              # 应用图标、工具图标和 DMG 背景
├── Scripts/             # 测试、单架构、Universal、DMG 与源码打包脚本
├── dist/                # 当前架构的 App 与 DMG（不提交到 Git）
├── outputs/             # 本地生成的发布包（不提交到 Git）
├── LICENSE              # CodeUsage 专有源码可见许可证
├── Package.swift
├── README.md
├── README.zh-CN.md
└── THIRD_PARTY_NOTICES.md
```

## 常见问题

### 安装了工具但没有显示

确认对应工具已经登录，然后点击面板右上角刷新。检测到 CLI 未登录或登录过期时，卡片会显示对应登录命令并提供复制按钮；登录完成后刷新即可。Qoder 如果只安装了 IDE，需要保持 Qoder IDE 正在运行。

## 第三方说明

工具名称和单色标识仅用于识别对应服务。完整来源、许可和商标说明见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 许可证

CodeUsage 采用[专有源码可见许可证](LICENSE)，不是开源软件。

允许用户免费下载、安装和使用由作者发布的官方未修改版本。未经作者书面授权，不得修改、二次开发、重新打包、再分发、销售或商业化，也不得将官方或修改后的版本上架任何应用商店、软件市场、包仓库或下载平台。第三方材料仍分别适用 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) 中列明的许可条款。
