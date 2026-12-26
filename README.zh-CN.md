<div align="center">

# <img src="docs/images/icon.png" width="60" align="absmiddle" alt=""> QuotaKite

**轻量级 AI 额度监控工具，支持 Claude Code、Codex、Cursor 等**

[![版本](https://img.shields.io/github/v/release/rootSunc/QuotaKite?style=flat-square&color=ff9429&label=)](https://github.com/rootSunc/QuotaKite/releases/latest)
[![macOS](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/macos.yml?branch=main&style=flat-square&label=macOS)](https://github.com/rootSunc/QuotaKite/actions/workflows/macos.yml)
[![Windows](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/windows.yml?branch=main&style=flat-square&label=Windows)](https://github.com/rootSunc/QuotaKite/actions/workflows/windows.yml)
[![MIT 许可证](https://img.shields.io/badge/MIT-40d16b?style=flat-square)](LICENSE)

**[下载 Mac 版 (.dmg)](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg)** · **[下载 Windows 版 (.exe)](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe)**

[English](README.md) | **简体中文** | [日本語](README.ja.md) | [한국어](README.ko.md) | [Español](README.es.md)

<picture>
  <source media="(prefers-reduced-motion: reduce) and (prefers-color-scheme: dark)" srcset="docs/images/hero-zh-dark.png">
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/hero-zh-light.png">
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-zh-dark.gif">
  <img src="docs/images/hero-zh-light.gif" width="820" alt="QuotaKite 展示各工具的额度和重置时间，展开 Claude 的两个账户，再打开近 14 天的 Token 用量图。">
</picture>

</div>

## 功能特色

- **轻量低占用** — 两端均为原生应用，会降低非活跃账户的刷新频率。Mac 版实测空闲内存占用**约 15 MB**。[^memory]
- **额度提醒** — 已用额度达到 80% 时显示橙色，达到 95% 时显示红色。紫色表示还有余量，但即将重置。
- **多账户对比** — 点击工具名称，对比工作和个人账户的额度与重置时间。
- **Token 趋势** — 点击柱状图，查看近 14 天的趋势，以及今天、近 7 天和近 30 天的用量估算。

[^memory]: 在搭载 Apple M5 Pro 的 Mac 上运行 QuotaKite v0.5.0（macOS 27.2.1），使用两个模拟账户和 1,000 份模拟会话日志。未打开面板，禁用网络访问，连续 60 秒测得的内存占用中位数为 14.7 MB。

<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/accounts-zh-dark.png">
  <img src="docs/images/accounts-zh-light.png" width="400" alt="macOS 上展开 Claude，分别查看工作和个人账户的 5 小时及每周额度。">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/windows-zh-dark.png">
  <img src="docs/images/windows-zh-light.png" width="400" alt="Windows 上的近 14 天 Token 用量趋势，以及各工具今天、近 7 天和近 30 天的用量。">
</picture>
<br>
<sub>各账户的额度 · 各工具的 Token 用量</sub>
</p>

## 安装

- **macOS 14 及以上**（Apple 芯片或 Intel）— 打开 [QuotaKite.dmg](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg)，将 QuotaKite 拖入「应用程序」。
- **Windows 10 或 11**（64 位）— 运行 [QuotaKite-Setup.exe](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe)，无需管理员权限或另装 .NET。

从菜单栏或系统托盘打开 QuotaKite。找不到工具时，点击 **••• → 添加工具或账户**。

<details>
<summary>首次打开时遇到系统拦截</summary>

- **macOS** 应用尚未通过 Apple 公证。若被拦截，前往「系统设置 → 隐私与安全性 → 仍要打开」。
- **Windows** 安装包尚未签名。若出现 SmartScreen 提示，选择「更多信息 → 仍要运行」。

</details>

<details>
<summary>从源码构建</summary>

- **macOS** (Xcode 16 或更高版本) `make -C macos build`
- **Windows** (.NET 10 SDK 或更高版本) `dotnet build windows/src/QuotaKite`

</details>

## 支持的工具

| 工具 | 额度 | 多账户 | Token 用量 |
|---|---|:---:|:---:|
| <img src="macos/Sources/QuotaKite/ProviderIcons/claude.png" width="20" align="absmiddle" alt="">&nbsp;**Claude** | 5 小时、每周 | ✓ | Claude Code |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openai.png" width="20" align="absmiddle" alt="">&nbsp;**Codex** | 5 小时、每周 | ✓ | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/cursor.png" width="20" align="absmiddle" alt="">&nbsp;**Grok / Cursor** | 每周、每月 | ✓ | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/antigravity.png" width="20" align="absmiddle" alt="">&nbsp;**Antigravity** | 5 小时、每周 | ✓ | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/copilot.png" width="20" align="absmiddle" alt="">&nbsp;**GitHub Copilot** | 每月 | ✓ | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/windsurf.png" width="20" align="absmiddle" alt="">&nbsp;**Windsurf**<sup>†</sup> | 每天、每周、每月 | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kiro.png" width="20" align="absmiddle" alt="">&nbsp;**Kiro**<sup>†</sup> | 每月 | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/amp.png" width="20" align="absmiddle" alt="">&nbsp;**Amp**<sup>†</sup> | 每天、每月 | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/grok.png" width="20" align="absmiddle" alt="">&nbsp;**Grok CLI**<sup>†</sup> | 每周、每月 | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kimi.png" width="20" align="absmiddle" alt="">&nbsp;**Kimi Code**<sup>†</sup> | 5 小时、每周、每月 | API 密钥 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/workBuddy.png" width="20" align="absmiddle" alt="">&nbsp;**WorkBuddy**<sup>†</sup> | 仅 CodeBuddy CLI | 国内 / 国际 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/glm.png" width="20" align="absmiddle" alt="">&nbsp;**GLM Coding Plan**<sup>†</sup> | 5 小时、每周、每月 | API 密钥 | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openCodeGo.png" width="20" align="absmiddle" alt="">&nbsp;**OpenCode Go**<sup>†</sup> | 5 小时、每周、每月 | API 密钥 | — |

额度取决于套餐。部分新套餐中，Grok 和 Cursor 共用每周额度。

† 标记的工具及 Windows 登录识别功能仅用示例数据测试过。

## 隐私

QuotaKite 沿用各工具的登录状态，无需注册，不收集遥测数据，也不读取密码或浏览器 Cookie。

API 密钥保存在 macOS 钥匙串或 Windows 凭据管理器中。登录凭据只发送给对应的服务商。

## 许可证

[MIT](LICENSE) © rootSunc
