<div align="center">

<img src="docs/images/icon.png" width="96" alt="">

# QuotaBar

**所有 AI 编程额度，都在 macOS 菜单栏或 Windows 托盘里。**<br>
哪个快用完了，哪个快浪费了，一眼看清。<br>
轻到感觉不到：Mac 版内存约 25 MB，CPU 不到 0.1%。

[![版本](https://img.shields.io/github/v/release/rootSunc/QuotaBar?style=flat-square&color=ff9429&label=%E7%89%88%E6%9C%AC)](https://github.com/rootSunc/QuotaBar/releases/latest)
[![macOS](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaBar/macos.yml?branch=main&style=flat-square&label=macOS)](https://github.com/rootSunc/QuotaBar/actions/workflows/macos.yml)
[![Windows](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaBar/windows.yml?branch=main&style=flat-square&label=Windows)](https://github.com/rootSunc/QuotaBar/actions/workflows/windows.yml)
[![MIT 许可证](https://img.shields.io/badge/%E8%AE%B8%E5%8F%AF%E8%AF%81-MIT-40d16b?style=flat-square)](LICENSE)

**[下载 Mac 版](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg)** · **[下载 Windows 版](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar-Setup.exe)** · [支持的工具](#支持的工具) · [隐私](#隐私)

[English](README.md) | **简体中文** | [日本語](README.ja.md) | [한국어](README.ko.md) | [Español](README.es.md)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-zh-dark.png">
  <img src="docs/images/hero-zh-light.png" width="820" alt="QuotaBar 的菜单栏图标和面板（示例数据）：Claude 65%，Codex 85%，Grok / Cursor 70%，Antigravity 96%，Kimi Code 58%，WorkBuddy 今天 1.4M Token">
</picture>

</div>

任务做到一半突然被限流，另一个付了钱的订阅却没用多少就重置了？QuotaBar 把每个订阅的用量和重置时间放在一起，让你知道接下来该用哪个。

## 你会看到

| | | |
|---|---|---|
| 🟠 | **快用完** | 已用 80% 以上，到 95% 变红。 |
| 🟣 | **快重置** | 额度还有剩，但时间不多了，抓紧用。 |
| 🟢 | **0%** | 没用过，或刚重置。“未开始”表示用一次才开始计时。 |
| 🔵 | **蓝点** | QuotaBar 有新版本可以下载。 |

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/accounts-zh-dark.png">
  <img align="right" src="docs/images/accounts-zh-light.png" width="400" alt="展开 Claude 后，同时显示工作和个人账户">
</picture>

## 为什么用 QuotaBar

- **几乎不占资源**：Mac 版平均 CPU 占用不到 0.1%，内存通常约 25 MB。只在工具的文件有变化时才工作，另外每 5 分钟做一次轻量检查。
- **看一眼就够**：每个工具一根竖条，旁边写着最紧张的那个。
- **还能看 token 用量**：Claude Code、Codex、Grok / Cursor、Kimi Code 和 WorkBuddy 今天、近 7 天、近 30 天大约用了多少 token。
- **工作和个人账户放在一起**：点一下工具，就能看到它的所有账户。
- **不用设置**：自动检测本机已登录的工具，只显示检测到的。没检测到的可以从菜单手动添加。
- **不读浏览器 cookie**：只用官方工具自己的登录、命令和文件。
- **两个平台都是原生应用**：macOS 用 Swift + AppKit，Windows 用 C# + WinForms。不用 Electron，Mac 版下载约 1 MB。
- **English 和简体中文**：在菜单里切换。

<br clear="right">

## 安装

### macOS

需要 macOS 14 或更高版本，Apple 芯片和 Intel 都可以。

1. **[下载 QuotaBar.dmg](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg)**，把 QuotaBar 拖到“应用程序”。
2. 打开 QuotaBar。它还没有经过 Apple 公证，所以首次打开会被 macOS 拦下。
3. 到 **系统设置 → 隐私与安全性**，点 **仍要打开**。

### Windows

需要 64 位的 Windows 10 或 11。

1. **[下载 QuotaBar-Setup.exe](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar-Setup.exe)** 并运行。不需要管理员权限，也不用安装 .NET。
2. 如果出现 SmartScreen 提示，点 **更多信息 → 仍要运行**。安装包还没有代码签名。
3. 如果看不到图标，点任务栏上的 **^**，把 QuotaBar 拖到时钟旁边。

Windows 版刚推出，读取登录信息的部分只用示例数据测试过，没有用真实账户核对。发现不对的地方，欢迎[告诉我们](https://github.com/rootSunc/QuotaBar/issues)。

### 使用

左键点图标打开面板，右键管理账户和设置。QuotaBar 默认登录时启动，可以在菜单里关闭。

界面默认是英文：右键图标，选 **Language / 语言 → 简体中文**。

想自己编译，请看[从源码构建](docs/building.md)。

## 支持的工具

| 工具 | 5 小时 | 每天 | 每周 | 每月 | 多账户 |
|---|:-:|:-:|:-:|:-:|:-:|
| **Claude** | ● | | ● | | ✓ |
| **Codex** | ● | | ● | | ✓ |
| **Grok / Cursor** | | | ● | ● | ✓ |
| **Antigravity** | ● | | ● | | ✓ |
| **GitHub Copilot** | | | | ● | ✓ |
| **Windsurf** 🧪 | | ● | ● | ● | |
| **Kiro** 🧪 | | | | ● | |
| **Amp** 🧪 | | ● | | ● | |
| **Grok CLI** 🧪 | | | ● | ● | |
| **Kimi Code** 🧪 | ● | | ● | ● | |
| **WorkBuddy** 🧪 | | | | | |
| **GLM Coding Plan** 🧪 | ● | | ● | ● | ✓ |
| **OpenCode Go** 🧪 | ● | | ● | ● | |

具体显示哪些额度，取决于你的套餐。[查看每个数字从哪里来](docs/providers.zh-CN.md)。

Cursor 应用已改名 Grok Build，新套餐里 Grok 和 Cursor 共用一份每周额度，所以合并显示。

WorkBuddy 的登录是加密的，所以目前只显示 Token 用量，看不到剩余额度；同系的 CodeBuddy CLI 可以看到额度。

🧪 还没有用真实订阅核对。如果你在用，欢迎[告诉我们数字对不对](https://github.com/rootSunc/QuotaBar/issues)。

## 隐私

- **没有遥测，没有 QuotaBar 服务器，不用注册。**
- token 只发给它所属的服务，QuotaBar 不接触你的密码。
- 只保存百分比、重置时间、套餐名，以及账户 ID 和名称。添加第二个 Cursor 账户时，之前的 token 会存进 macOS 钥匙串或 Windows 凭据管理器。
- 会读取本机的 Claude Code、Codex、Grok Bot、Kimi Code 和 WorkBuddy 日志来统计 token。日志里有对话内容，但 QuotaBar 只保存每天的总数、每个日志读到的位置和最后一次请求的 ID。可以在菜单里关闭，关闭时会删除这些数字。
- Cursor 的 token 用量还会每小时向 `cursor.com` 查询一次，用的是查额度的同一份登录。
- 手动填写的 API 密钥只存进 macOS 钥匙串或 Windows 凭据管理器，只发给对应的官方服务。
- 每 6 小时向 GitHub 查询一次最新版本，可以在菜单里关闭。

如果 QuotaBar 帮你躲过了一次突然限流，点个 ⭐ 能让更多人看到它。

## 许可证

[MIT](LICENSE) © rootSunc
