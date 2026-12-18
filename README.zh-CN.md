# CodeUsage

[English](README.md) | 简体中文

<p align="center">
  <img src="Assets/AppIcon-1024.png" width="112" alt="CodeUsage 应用图标">
</p>

CodeUsage 是一款轻量、原生的 macOS 菜单栏应用，集中查看 Codex、Grok Build、Claude Code、Antigravity（agy）、Kiro、Qoder、Devin、DeepSeek 客户端，以及可配置的 DeepSeek、OpenAI、OpenRouter 和自定义 API 账户用量。

[下载最新版](https://github.com/van-fe/code-usage/releases/latest) · [状态栏设置](#状态栏显示什么) · [节假日与调休](#设置节假日和调休) · [更新说明](https://github.com/van-fe/code-usage/releases)

> CodeUsage 是非官方第三方工具，与 OpenAI、Grok Build、Anthropic、AWS、Kiro、Qoder、Cognition 或 DeepSeek 没有隶属或背书关系。各名称与标识归其权利人所有。

## 应用截图

以下界面中的用量与消费金额均为示例数据。

<table>
  <tr>
    <th>个人用量总览</th>
    <th>团队消费明细</th>
  </tr>
  <tr>
    <td><img src="Assets/Screenshots/individual-plan-zh-CN.png" width="340" alt="CodeUsage 个人套餐面板，展示 Codex、Grok Build、Claude Code 的额度进度、重置时间和消费金额"></td>
    <td><img src="Assets/Screenshots/team-spending-zh-CN.png" width="340" alt="CodeUsage 团队面板，分别展示 Grok Build 个人消费与团队总消费，以及 Claude Code 和 Kiro 用量"></td>
  </tr>
</table>

## 快速上手

1. [下载通用版 DMG](https://github.com/van-fe/code-usage/releases/latest)，把 CodeUsage 拖到「应用程序」并打开。
2. 先在对应工具里登录，再点面板右上角的刷新按钮。要查 API 用量，点「添加 API 账户」。需要读取已保存的密钥时，点面板底部的「授权钥匙串」。
3. 用卡片上的眼睛按钮选择哪些工具和账户出现在状态栏。用量每 5 分钟刷新一次，请求失败时保留上次成功的数据。

### 状态栏显示什么

打开齿轮菜单 →「状态栏展示」，分别开关 CodeUsage Logo、工具图标和用量数值。API 账户的图标下方有 API 标记。选择「显示剩余」或「显示已用」，百分比和点数会一起切换。

Codex、Devin、Kiro、Qoder 的套餐额度用完后，如果还有额外点数可用，状态栏会改为显示点数。以 Codex 为例，个人上限为 12,500，已用 975.88，选择「显示剩余」会看到 11,524.12。如果工作区余额更低，则显示工作区余额。选择「显示已用」会看到 975.88。无法确定已用点数时显示「–」。

### 按工作日计算建议用量

在工具卡片的「…」菜单勾选「休息日不使用」。设置了额度上限的 API 账户也可以单独开启。默认跳过周六、周日。

多日额度的建议用量按本周期截至今天结束的工作日占比计算，首尾不足一天的部分按时长折算。例如周期从周一零点开始，共有五个工作日，周二的建议用量就是 40%。实际用量、重置时间和 5 小时额度保持不变。

### 设置节假日和调休

1. 打开齿轮菜单 →「休息日设置」，从「各地区节假日」选择日历。紫色表示周末，红色表示休息日，蓝色表示补班。
2. 要自己排班，点「复制日历」图标，给副本改名。按住 ⌘ 点选多个日期，或按住 ⇧ 连选一段日期，再选「上班」或「休息」。
3. 点「保存」后可继续编辑，点「今天」回到当前日期。选择「跟随原日历」可撤销指定日期的自定义安排。开启「iCloud 同步」后，日历选择、自定义安排和各工具的开关会同步到其他 Mac。

地区日历每周联网更新今年和明年的数据。弹窗显示数据来源和上次成功更新的时间。点「手动更新」只刷新当前地区和年份。离线时使用本地缓存。今年和明年的数据更新失败后，应用会在 6 小时后重试。你改过的日期始终优先。

| 地区 | 在线数据来源 |
| --- | --- |
| 中国大陆 | [holiday-cn](https://github.com/NateScarlet/holiday-cn)，含调休补班 |
| 台湾 | [TaiwanCalendar](https://github.com/ruyut/TaiwanCalendar) |
| 香港 | [Nager.Date](https://date.nager.at/) 的香港公众假期 |
| 澳门 | [澳门政府日历](https://www.gov.mo/zh-hant/public-holidays/ical/)，只计全天假期 |
| 美国、法国、德国、日本、韩国 | [Nager.Date](https://date.nager.at/) 的全国公共假日 |

### 软件更新

每个新版本首次打开「查看更新」后，面板底部的按钮会隐藏。之后可从齿轮菜单 →「软件更新」→「更新说明」再次查看，也可以阅读 [GitHub 发布记录](https://github.com/van-fe/code-usage/releases)。

默认每 6 小时检查一次软件更新，后台下载并校验，退出时安装。你也可以在「软件更新」中手动检查更新或关闭自动更新。

## 支持的工具

| 工具 | 显示内容 | 本机要求 |
| --- | --- | --- |
| Codex | 服务端返回的 5 小时、7 天、月度等套餐窗口，以及可用的额外 Credits | 安装并登录 Codex CLI、Codex App，或包含 Codex 的 ChatGPT App |
| Grok Build | 个人套餐额度或服务端进度、个人消费；支持时另列团队或组织汇总 | 安装并登录 Grok Build |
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
| Grok Build Team / Enterprise | 个人套餐额度、个人消费、团队汇总和共享池 |
| Claude Code Team / Enterprise | 当前成员的 5 小时与 7 天额度 |
| Kiro Enterprise | 当前成员的月度套餐 Credits |
| Qoder 团队 / 企业 | 套餐 Credits、Add-on 和组织共享 Credits |
| Devin Teams / Enterprise | 日／周额度、ACU、美元用量、Credits 和共享额外消费余额 |

## 用量口径

### Grok Build

Grok Build 显示套餐额度、个人消费和团队共享用量。旧计费方式展示综合、Auto 和其他模型进度；新 Team 方式展示个人基础额度与第三方模型进度。

在 CodeUsage 中设置“显示预算”，可查看个人消费进度。状态栏优先显示套餐额度，套餐用完后显示服务端提供的按量付费额度。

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
3. 打开 CodeUsage，点击状态栏图标查看用量。

从齿轮菜单可设置登录时启动、切换语言或打开 GitHub 主页。添加系统小组件时，在 macOS 小组件图库中选择 CodeUsage，再按需要选择尺寸。在 macOS 14 或更新版本中，右键点击小组件并选择“编辑小组件”：小号可选 1 个指标，中号最多可选 3 个指标，大号始终按工具分组显示全部指标。

Universal 构建同时支持：

- Apple Silicon：`arm64`
- Intel：`x86_64`

应用系统要求：macOS 13 Ventura 或更新版本；可编辑的系统小组件要求 macOS 14 Sonoma 或更新版本。

### 签名与安全

官方发布包使用 Apple Developer ID 签名和 Apple 公证。可从 [Releases](https://github.com/van-fe/code-usage/releases) 下载安装包。

## 数据来源与隐私

| 工具 | 本机数据来源 |
| --- | --- |
| Codex | `codex app-server` 的 `account/rateLimits/read` |
| Grok Build | 客户端状态数据库和钥匙串中的 `Cursor Safe Storage` |
| Claude Code | Claude Code 保存的 OAuth 登录态 |
| Antigravity（agy） | 临时 agy 进程的本机只读用量接口，认证由 agy 自行处理 |
| Kiro | IDE 或 CLI 登录记录 |
| Qoder | CLI 用量接口或 IDE 本机 JSON-RPC 服务 |
| Devin Desktop | 客户端 SQLite 登录态 |
| DeepSeek Harness | `~/.dsh/.credentials.yaml` 或 `$DSH_HOME/.credentials.yaml` |
| API 账户 | CodeUsage 的统一钥匙串条目 |

用量请求发往对应工具的服务或账户配置的接口。Grok Build 凭据在本机解密，登录令牌缓存在应用内存中。

系统小组件读取本机 App Group 用量快照。iCloud 同步默认关闭，开启后，工具名称、套餐、用量、金额、刷新时间、日历选择、自定义日历名称和日期安排、各模型的休息日开关会同步到用户的 CloudKit 私有数据库。

API 账户可在面板底部或卡片菜单中授权读取钥匙串。Grok Build 和 Claude 的授权入口在各自的卡片菜单中。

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
