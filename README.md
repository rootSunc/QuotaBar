<div align="center">

# <img src="docs/images/icon.png" width="60" align="absmiddle" alt=""> QuotaKite

**A lightweight AI quota monitor for Claude Code, Codex, Cursor and more.**

[![Release](https://img.shields.io/github/v/release/rootSunc/QuotaKite?style=flat-square&color=ff9429&label=)](https://github.com/rootSunc/QuotaKite/releases/latest)
[![macOS](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/macos.yml?branch=main&style=flat-square&label=macOS)](https://github.com/rootSunc/QuotaKite/actions/workflows/macos.yml)
[![Windows](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/windows.yml?branch=main&style=flat-square&label=Windows)](https://github.com/rootSunc/QuotaKite/actions/workflows/windows.yml)
[![MIT license](https://img.shields.io/badge/MIT-40d16b?style=flat-square)](LICENSE)

**[Download for Mac (.dmg)](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg)** · **[Download for Windows (.exe)](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe)**

**English** | [简体中文](README.zh-CN.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | [Español](README.es.md)

<picture>
  <source media="(prefers-reduced-motion: reduce) and (prefers-color-scheme: dark)" srcset="docs/images/hero-en-dark.png">
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/hero-en-light.png">
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-en-dark.gif">
  <img src="docs/images/hero-en-light.gif" width="820" alt="QuotaKite shows each tool’s quota and reset time, expands two Claude accounts and opens a 14-day token usage chart.">
</picture>

</div>

## Features

- **Low overhead** — Both native apps refresh inactive accounts less often. The Mac app used **about 15 MB** at idle in our test.[^memory]
- **Quota warnings** — Usage turns orange at 80% and red at 95%. Purple highlights unused quota that resets soon.
- **Multiple accounts** — Click a tool to compare limits and reset times across work and personal accounts.
- **Token trends** — Click the bar chart for a 14-day view and estimated totals for today, the last 7 days and the last 30 days.

[^memory]: QuotaKite v0.5.0 on an Apple M5 Pro with macOS 27.2.1. With two sample accounts and 1,000 simulated session logs, the median memory footprint over 60 seconds was 14.7 MB. The panel was closed and network access was disabled.

<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/accounts-en-dark.png">
  <img src="docs/images/accounts-en-light.png" width="400" alt="Two Claude accounts on macOS, with separate 5-hour and weekly limits for work and personal use.">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/windows-en-dark.png">
  <img src="docs/images/windows-en-light.png" width="400" alt="Token usage on Windows, with a 14-day chart and totals by tool for today, 7 days and 30 days.">
</picture>
<br>
<sub>Quotas by account · Token usage by tool</sub>
</p>

## Install

- **macOS 14+** (Apple silicon or Intel) — Open [QuotaKite.dmg](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg) and drag QuotaKite to Applications.
- **Windows 10 or 11** (64-bit) — Run [QuotaKite-Setup.exe](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe). No admin rights or separate .NET installation required.

Open QuotaKite from the menu bar or system tray. If a tool is missing, choose **••• → Add Tool or Account**.

<details>
<summary>First launch warnings</summary>

- **macOS** — The app isn’t notarized. If blocked, go to **System Settings → Privacy & Security → Open Anyway**.
- **Windows** — The installer is unsigned. If SmartScreen appears, select **More info → Run anyway**.

</details>

<details>
<summary>Build from source</summary>

- **macOS** (Xcode 16 or later) `make -C macos build`
- **Windows** (.NET 10 SDK or later) `dotnet build windows/src/QuotaKite`

</details>

## Supported tools

| Tool | Quotas | Multiple accounts | Token usage |
|---|---|:---:|:---:|
| <img src="macos/Sources/QuotaKite/ProviderIcons/claude.png" width="20" align="absmiddle" alt="">&nbsp;**Claude** | 5-hour · Weekly | ✓ | Claude Code |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openai.png" width="20" align="absmiddle" alt="">&nbsp;**Codex** | 5-hour · Weekly | ✓ | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/cursor.png" width="20" align="absmiddle" alt="">&nbsp;**Grok / Cursor** | Weekly · Monthly | ✓ | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/antigravity.png" width="20" align="absmiddle" alt="">&nbsp;**Antigravity** | 5-hour · Weekly | ✓ | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/copilot.png" width="20" align="absmiddle" alt="">&nbsp;**GitHub Copilot** | Monthly | ✓ | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/windsurf.png" width="20" align="absmiddle" alt="">&nbsp;**Windsurf**<sup>†</sup> | Daily · Weekly · Monthly | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kiro.png" width="20" align="absmiddle" alt="">&nbsp;**Kiro**<sup>†</sup> | Monthly | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/amp.png" width="20" align="absmiddle" alt="">&nbsp;**Amp**<sup>†</sup> | Daily · Monthly | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/grok.png" width="20" align="absmiddle" alt="">&nbsp;**Grok CLI**<sup>†</sup> | Weekly · Monthly | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kimi.png" width="20" align="absmiddle" alt="">&nbsp;**Kimi Code**<sup>†</sup> | 5-hour · Weekly · Monthly | API keys | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/workBuddy.png" width="20" align="absmiddle" alt="">&nbsp;**WorkBuddy**<sup>†</sup> | CodeBuddy CLI only | China / Global | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/glm.png" width="20" align="absmiddle" alt="">&nbsp;**GLM Coding Plan**<sup>†</sup> | 5-hour · Weekly · Monthly | API keys | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openCodeGo.png" width="20" align="absmiddle" alt="">&nbsp;**OpenCode Go**<sup>†</sup> | 5-hour · Weekly · Monthly | API keys | — |

Quotas vary by plan. Grok and Cursor share a weekly quota on newer plans.

† We’ve tested the marked tools and Windows sign-in detection with sample data only.

## Privacy

QuotaKite uses your existing sign-ins. It requires no separate account, collects no telemetry and never reads passwords or browser cookies.

API keys are stored in macOS Keychain or Windows Credential Manager. Credentials go only to the corresponding provider.

## License

[MIT](LICENSE) © rootSunc.
