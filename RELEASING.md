# CodeUsage 发布流程

PR 和 `main` 分支会运行测试并生成 ad-hoc 签名的 App 与带完整拖拽安装界面的 CI DMG。Release Please 创建 GitHub Release 后，发布工作会自动构建并上传 ad-hoc 签名的 Universal DMG、Universal ZIP 和源码 ZIP。正式 Developer ID 签名和 Apple 公证仍只在发布者自己的 Mac 上进行。

## GitHub 设置

1. 在仓库的 Actions 设置中允许工作流读取仓库，并允许 Release Please 创建 Pull Request。
2. 为 `main` 开启分支保护，要求 `CI / test-and-package` 通过后才能合并。
3. 使用 Conventional Commits 或相同格式的 Squash PR 标题：
   - `fix:` 触发 PATCH 版本。
   - `feat:` 触发 MINOR 版本。
   - `feat!:` 或提交正文中的 `BREAKING CHANGE:` 触发 MAJOR 版本。
4. Release Please 会维护 Release PR、`version.json`、Git Tag 和 GitHub Release；Release 创建成功后，`publish-assets` 作业会自动上传 ad-hoc 签名的发布产物。

## GitHub 自动发布产物

只有当 Release Please 真正创建新的 GitHub Release 时，`publish-assets` 作业才会运行。它会检出 Release Tag，在 `macos-15` arm64 runner 上构建 arm64 与 x86_64 双架构 App，并向对应 Release 上传：

- `CodeUsage-<version>-macos-universal.dmg`
- `CodeUsage-<version>-macos-universal.zip`
- `CodeUsage-<version>-source.zip`

自动 DMG 在后台写入原背景、窗口尺寸和图标位置，并重新挂载压缩后的安装包校验图片与布局。打包脚本会将 `Scripts/dmg-layout-requirements.txt` 中固定版本的 Python 依赖安装到 `.cache/dmg-layout-deps`。CI 产物使用 ad-hoc 签名。

如果 Release 已经存在但产物上传失败，或需要为旧 Release 补齐产物，可在 GitHub 的 **Actions → Release Please → Run workflow** 中输入 `release_tag`（例如 `v0.10.0`）。手动模式不会创建新版本，只会重新构建并覆盖指定 Release 的同名产物。

## 本地 Apple 凭证

不要把证书、私钥、Apple ID、App 专用密码或 App Store Connect API Key 放进仓库。

1. 在“钥匙串访问”中安装包含私钥的 `Developer ID Application` 证书。
2. 把公证凭证保存在本机 Keychain：

   ```bash
   xcrun notarytool store-credentials CodeUsage-notary
   ```

   根据提示输入 Apple ID、Team ID 和 App 专用密码。也可以按照 `notarytool store-credentials --help` 使用 App Store Connect 团队 API Key。

3. 只设置非秘密的标识信息：

   ```bash
   export CODEUSAGE_SIGNING_IDENTITY='Developer ID Application: Your Name (TEAMID)'
   export CODEUSAGE_BUNDLE_IDENTIFIER='com.example.CodeUsage'
   export CODEUSAGE_NOTARY_PROFILE='CodeUsage-notary'
   export CODEUSAGE_PROVISIONING_PROFILE="$HOME/Downloads/CodeUsage_Developer_ID.provisionprofile"
   export CODEUSAGE_WIDGET_PROVISIONING_PROFILE="$HOME/Downloads/CodeUsage_Widgets_Developer_ID.provisionprofile"
   ```

## CloudKit 发布前配置

CodeUsage 的正式 Bundle ID 是 `com.van-fe.CodeUsage`，Widget 扩展 Bundle ID 是 `com.van-fe.CodeUsage.widgets`，iCloud Container 是 `iCloud.com.van-fe.CodeUsage`，App Group 是 `group.com.van-fe.CodeUsage.shared`。Apple Developer 后台需让主 App ID 启用 iCloud/CloudKit 与 App Groups，让 Widget App ID 启用 App Groups，并分别创建对应的 **Developer ID provisioning profile**。两个 Profile 只保存在发布者本机，不提交到 GitHub。

CloudKit Production 环境需要先存在 `UsageSnapshot` Record Type，字段如下：

| 字段 | CloudKit 类型 |
| --- | --- |
| `provider` | String |
| `schemaVersion` | Int(64) |
| `updatedAt` | Date/Time |
| `payload` | Bytes |

在 CloudKit Console 中确认 Development schema 后，将 schema 部署到 Production。正式发布脚本固定使用 `Config/CodeUsage.entitlements` 与 `Config/CodeUsageWidgets.entitlements`；如果主 Profile 缺少 Bundle ID、CloudKit、iCloud Container、App Group 或 Production 环境，或 Widget Profile 缺少扩展 Bundle ID 与 App Group，脚本会在签名前终止。

GitHub Actions 不持有 provisioning profile，因此 CI 构建仍为 ad-hoc 签名，运行时不会获得 iCloud 权限。本机正式签名发布包启用 CloudKit。
ad-hoc 构建仍使用正式 Bundle ID `com.van-fe.CodeUsage`，以确保本机偏好设置和后续升级路径一致，但不会附带受限的 iCloud entitlements。

首次配置或更换 Profile 后，可在不构建、不签名、不提交公证的情况下验证环境：

```bash
./Scripts/release_local.sh --validate-config
```

## 正式发布

### API 账户发布前检查

先运行 `./Scripts/test.sh`，覆盖 JSON 字段与倍率解析、账户配置迁移、密钥缓存、OpenAI 请求时间边界，以及周期更新日、短月和闰年计算。凭据与网络场景使用测试数据。

本机检查以下界面与行为，再执行正式发布流程：

| 场景 | 检查内容 |
| --- | --- |
| 添加入口 | 面板底部按钮居中、按内容宽度显示；齿轮菜单中没有重复入口。 |
| 设置窗口 | 平台、名称、密钥、接口和周期配置标签同宽，控件左侧对齐；复制、粘贴、切换应用后窗口保持。 |
| 多账户 | 同一平台可添加多个账户；编辑、删除、菜单栏显示开关按账户生效。 |
| 周期额度 | 所有预设都有额度上限和每月更新日；1–31 日可选，短月按月末处理。 |
| 用量展示 | 核对上限、使用量、剩余量及重置时间；OpenAI 按配置周期查询，包含当前 UTC 日。 |
| 自定义接口 | 检查 Bearer / x-api-key、JSON 数值与字符串、数组路径、倍率，以及缺失字段或接口错误。 |
| 钥匙串 | 启动时自动请求已保存 API 密钥访问；启动后复用内存缓存直到退出。 |
| macOS 13／14 | 在没有独立“密码”App 的系统上验收账户保存、读取、替换和删除；保存位置提示指向“钥匙串访问”。 |
| 小组件与同步 | 多个 API 账户具有独立标识，显示数据与主面板一致。 |
| 本地包 | App、Widget 和源码包包含 `provider-openai.svg`；App 中的 README 与仓库一致。 |

中英文使用说明维护在 [README.md](README.md) 和 [README.zh-CN.md](README.zh-CN.md)。未发布变更记录到 [CHANGELOG.md](CHANGELOG.md) 的 Unreleased 段，版本号由 Release Please 更新。

### 执行发布

Release Please 创建版本 Tag 和 GitHub Release 后，推荐在对应的发布提交上运行一键脚本：

```bash
./Scripts/publish_signed_release.sh
```

脚本会自动执行以下完整流程：

1. 同步远端分支和 Tag，并要求工作区干净。
2. 校验 `version.json`、`HEAD`、本地/远端 Tag 和 GitHub Release target 指向同一提交。
3. 等待该提交的 `CI` 与 `Release Please` 工作流成功，并确认三个自动发布资产已生成。
4. 校验 Developer ID、CloudKit provisioning profile 和 notarytool Keychain profile。
5. 构建 Universal App，完成 Hardened Runtime 签名、App/DMG 双重公证、Staple 和 Gatekeeper 校验。
6. 覆盖 GitHub Release 的正式 DMG、Universal ZIP 和源码 ZIP。
7. 从 GitHub 重新下载全部资产，逐字节比对本地产物，并再次验证签名、公证、DMG 内容和源码内容。

该脚本发布 Release Please 已创建的版本，并校验版本与提交一致。

默认从 `version.json` 推导 Tag，也可以显式指定相同版本：

```bash
./Scripts/publish_signed_release.sh --tag v0.11.1
```

如果正式资产已经上传，只需重新执行远端下载和严格校验：

```bash
./Scripts/publish_signed_release.sh --verify-only
```

在已单独确认 CI 和自动资产的特殊情况下，可以跳过 GitHub Actions 等待：

```bash
./Scripts/publish_signed_release.sh --skip-workflow-wait
```

`Scripts/release_local.sh` 仍作为底层构建、签名与公证脚本保留，可在不上传 GitHub 时单独运行。Apple 私钥和公证凭证始终留在本机 Keychain。

## 应用内自动更新

macOS 应用使用 Sparkle，默认每六小时检查更新，自动下载并在退出时安装。设置菜单提供手动检查、自动检查和自动下载/安装开关。用户选择立即安装时，Sparkle 会替换应用并重新启动；需要写入授权时由 Sparkle 显示系统授权界面。应用版本仍只从 `version.json` 生成，更新比较使用单调递增的 `CFBundleVersion`。

更新源是 `https://github.com/van-fe/code-usage/releases/latest/download/appcast.xml`。首次包含此功能的版本需要手动安装一次，此后才能自动更新。Release Please 和 CI 不生成更新源；只有本机正式签名、公证完成的 Universal DMG 才能进入更新源。发布新 Release 到本机签名完成之间，最新 Release 暂时没有更新源，后台检查会等待后续重试。

`Config/Updates.plist` 保存更新公钥和默认设置。应用强制验证更新源签名，并在解压前校验更新包的 Ed25519 签名；签名校验失败不会超时降级。私钥使用 Sparkle 的 `com.van-fe.CodeUsage.updates` Keychain account，只保存在发布者的本机钥匙串。不要上传私钥、放进 CI 或为已发布的更新通道重新生成密钥。

首次在新的发布机上，先解析依赖取得 Sparkle 工具，再通过安全方式迁移已有的 Keychain 密钥：

```bash
swift package --scratch-path .build-package resolve
./Scripts/generate_appcast.sh --validate-key
```

保留该钥匙串的安全备份。`--validate-key` 只读取公钥并与仓库比对，不会新建或覆盖密钥。

`release_local.sh` 按顺序签名 Sparkle 的辅助程序、框架、小组件和主应用，完成 App/DMG 公证与 Staple 后，再调用 `generate_appcast.sh` 为最终 DMG 和更新源签名。上传时先替换正式 DMG/ZIP，再上传 `appcast.xml`。`publish_signed_release.sh` 会重新下载更新源，验证签名、版本、下载 URL、文件长度和 DMG 签名。重建后重新执行本机签名发布流程。

本地验证更新管理器和签名拒绝场景：`./Scripts/test_updates.sh`。应用包也会在 `package.sh` 中自动检查框架、辅助程序、双架构、运行库路径、更新配置和代码签名。

- 钥匙串回归：未授权或锁定时，API 启动时请求授权，后续刷新使用内存缓存；Cursor／Claude 菜单授权和 API 启动授权允许弹窗。检查授权取消、单次允许、重启与替换本地构建。

- 统一 API 密钥条目：多个账户共用 `com.van-fe.CodeUsage.api-accounts` / `api-key-vault-v1`；确认重启只读取一次集合，替换和删除单个账户保留其他密钥；确认旧账户密钥合并到统一条目。
