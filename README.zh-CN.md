<div align="center">

# <img src="docs/images/icon.png" width="60" align="absmiddle" alt=""> QuotaKite

**在 Mac 菜单栏或 Windows 托盘查看 AI 额度**

[![版本](https://img.shields.io/github/v/release/rootSunc/QuotaKite?style=flat-square&color=ff9429&label=)](https://github.com/rootSunc/QuotaKite/releases/latest)
[![macOS](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/macos.yml?branch=main&style=flat-square&label=macOS)](https://github.com/rootSunc/QuotaKite/actions/workflows/macos.yml)
[![Windows](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/windows.yml?branch=main&style=flat-square&label=Windows)](https://github.com/rootSunc/QuotaKite/actions/workflows/windows.yml)
[![MIT 许可证](https://img.shields.io/badge/MIT-40d16b?style=flat-square)](LICENSE)

**[下载 Mac 版](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg)** · **[下载 Windows 版](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe)**

[English](README.md) | **简体中文** | [日本語](README.ja.md) | [한국어](README.ko.md) | [Español](README.es.md)

双端原生 · [无遥测，不读取浏览器 Cookie，免注册](#隐私) · [开源](LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-zh-dark.png">
  <img src="docs/images/hero-zh-light.png" width="820" alt="Mac 菜单栏显示 Antigravity 已用 96%。面板中 Codex 的每周额度已用 85%，5 小时额度还有 41 分钟重置。">
</picture>

</div>

## 核心功能

- **对比额度**，查看已用比例和重置倒计时。
- **同时管理工作和个人账户**，展开[支持多账户的工具](#支持的工具)就能分别查看用量。
- **统计 Token 用量**，查看 Claude Code、Codex、Grok / Cursor、Kimi Code 和 WorkBuddy 今天、近 7 天和近 30 天的估算值。
- **资源占用低**，Mac 版通常占用约 25 MB 内存，平均 CPU 占用不到 0.1%。

<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/accounts-zh-dark.png">
  <img src="docs/images/accounts-zh-light.png" width="400" alt="macOS 上展开 Claude，分别查看工作和个人账户的 5 小时及每周额度。">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/windows-zh-dark.png">
  <img src="docs/images/windows-zh-light.png" width="400" alt="Windows 上的近 14 天 Token 用量图表，以及有无更新时的两种托盘图标。">
</picture>
<br>
<sub>macOS 多账户面板 · Windows Token 用量与托盘图标</sub>
</p>

## 支持的工具

| 工具 | 额度周期 | 多账户 |
|---|---|:---:|
| <img src="macos/Sources/QuotaKite/ProviderIcons/claude.png" width="20" align="absmiddle" alt="">&nbsp;**Claude** | 5 小时、每周 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openai.png" width="20" align="absmiddle" alt="">&nbsp;**Codex** | 5 小时、每周 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/cursor.png" width="20" align="absmiddle" alt="">&nbsp;**Grok / Cursor** | 每周、每月 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/antigravity.png" width="20" align="absmiddle" alt="">&nbsp;**Antigravity** | 5 小时、每周 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/copilot.png" width="20" align="absmiddle" alt="">&nbsp;**GitHub Copilot** | 每月 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/windsurf.png" width="20" align="absmiddle" alt="">&nbsp;**Windsurf**<sup>†</sup> | 每天、每周、每月 | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kiro.png" width="20" align="absmiddle" alt="">&nbsp;**Kiro**<sup>†</sup> | 每月 | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/amp.png" width="20" align="absmiddle" alt="">&nbsp;**Amp**<sup>†</sup> | 每天、每月 | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/grok.png" width="20" align="absmiddle" alt="">&nbsp;**Grok CLI**<sup>†</sup> | 每周、每月 | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kimi.png" width="20" align="absmiddle" alt="">&nbsp;**Kimi Code**<sup>†</sup> | 5 小时、每周、每月 | API 密钥 |
| <img src="macos/Sources/QuotaKite/ProviderIcons/workBuddy.png" width="20" align="absmiddle" alt="">&nbsp;**WorkBuddy**<sup>†</sup> | 仅统计 Token | 国内 / 国际 |
| <img src="macos/Sources/QuotaKite/ProviderIcons/glm.png" width="20" align="absmiddle" alt="">&nbsp;**GLM Coding Plan**<sup>†</sup> | 5 小时、每周、每月 | API 密钥 |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openCodeGo.png" width="20" align="absmiddle" alt="">&nbsp;**OpenCode Go**<sup>†</sup> | 5 小时、每周、每月 | API 密钥 |

具体显示哪些额度取决于你的套餐。可在 [macOS 源码](macos/Sources/QuotaKite/Providers) 和 [Windows 源码](windows/src/QuotaKite.Core/Providers) 中查看各工具的数据来源。

† 标有此符号的工具仅用示例数据测试过。如果你有对应的订阅，欢迎[反馈数字是否准确](https://github.com/rootSunc/QuotaKite/issues)。

新版套餐中，Grok 和 Cursor 共用每周额度，因此合并显示。Cursor 应用已更名为 Grok Build。

WorkBuddy 的登录信息已加密，目前只能统计 Token 用量。同系列的 CodeBuddy CLI 支持查询额度。

## 安装

**从 QuotaBar 升级？** 如果开启了 Claude Code 实时数据，请先在旧版中断开连接，关闭旧版的「登录时启动」并退出。安装 QuotaKite 后可按需重新开启这两项。识别到旧版配置时，QuotaKite 会沿用原位置的设置和账户。

### macOS

需要 macOS 14 或更高版本，Apple 芯片和 Intel 都可以。

1. **[下载 QuotaKite.dmg](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg)**，把 QuotaKite 拖到“应用程序”。
2. 打开 QuotaKite。它还没有经过 Apple 公证，所以首次打开会被 macOS 拦下。
3. 到 **系统设置 → 隐私与安全性**，点 **仍要打开**。

### Windows

需要 64 位的 Windows 10 或 11。

1. **[下载 QuotaKite-Setup.exe](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe)** 并运行。不需要管理员权限，也不用安装 .NET。
2. 如果出现 SmartScreen 提示，点 **更多信息 → 仍要运行**。安装包还没有代码签名。
3. 如果看不到图标，点任务栏上的 **^**，把 QuotaKite 拖到时钟旁边。

Windows 版刚推出，读取登录信息的部分只用示例数据测试过，没有用真实账户核对。发现不对的地方，欢迎[告诉我们](https://github.com/rootSunc/QuotaKite/issues)。

<details>
<summary>从源码构建</summary>

在仓库根目录运行对应平台的命令。

- **macOS** (Xcode 16 或更高版本) `make -C macos build`
- **Windows** (.NET 10 SDK 或更高版本) `dotnet build windows/src/QuotaKite`

</details>

## 使用说明

**单击图标**打开面板。每根竖条代表一个工具，最多显示最接近上限的四个。点击工具名称查看账户明细，点击刷新按钮旁的**柱状图**查看近 14 天的 Token 用量趋势。

**右键点击图标**，可以选择要显示的账户，或通过「添加工具或账户」补充未识别的工具。默认开启的「登录时启动」也可以在这里关闭。界面默认使用英文，选择 **Language / 语言 → 简体中文** 即可切换。

**橙色**表示已用 80% 以上，达到 95% 时变为**红色**。**紫色**表示仍有余量，即将重置。**绿色 0%** 表示尚未使用或刚刚重置。**蓝点**表示有新版本。“未开始”表示首次使用后才开始计时。

## 隐私

- **没有遥测，没有 QuotaKite 服务器，不用注册。**
- QuotaKite 通过官方工具的登录信息、命令和文件读取用量，不读取浏览器 Cookie。
- token 只发给它所属的服务，QuotaKite 不接触你的密码。
- 只保存百分比、重置时间、套餐名，以及账户 ID 和名称。添加第二个 Cursor 账户时，之前的 token 会存进 macOS 钥匙串或 Windows 凭据管理器。
- 会读取本机的 Claude Code、Codex、Grok Bot、Kimi Code 和 WorkBuddy 日志来统计 token。日志里有对话内容，但 QuotaKite 只保存每天的总数、每个日志读到的位置和最后一次请求的 ID。可以在菜单里关闭，关闭时会删除这些数字。
- Cursor 的 token 用量还会每小时向 `cursor.com` 查询一次，用的是查额度的同一份登录。
- 手动填写的 API 密钥只存进 macOS 钥匙串或 Windows 凭据管理器，只发给对应的官方服务。
- 每 6 小时向 GitHub 查询一次最新版本，可以在菜单里关闭。

如果 QuotaKite 帮你躲过了一次突然限流，点个 ⭐ 能让更多人看到它。

## 许可证

[MIT](LICENSE) © rootSunc
