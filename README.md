<div align="center">

# <img src="docs/images/icon.png" width="60" align="absmiddle" alt=""> QuotaKite

**Track your AI coding quotas from the macOS menu bar or Windows system tray.**

[![Release](https://img.shields.io/github/v/release/rootSunc/QuotaKite?style=flat-square&color=ff9429&label=)](https://github.com/rootSunc/QuotaKite/releases/latest)
[![macOS](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/macos.yml?branch=main&style=flat-square&label=macOS)](https://github.com/rootSunc/QuotaKite/actions/workflows/macos.yml)
[![Windows](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/windows.yml?branch=main&style=flat-square&label=Windows)](https://github.com/rootSunc/QuotaKite/actions/workflows/windows.yml)
[![MIT license](https://img.shields.io/badge/MIT-40d16b?style=flat-square)](LICENSE)

**[Download for Mac](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg)** · **[Download for Windows](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe)**

**English** | [简体中文](README.zh-CN.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | [Español](README.es.md)

Native apps · [No telemetry, browser cookies or sign-up](#privacy) · [Open source](LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-en-dark.png">
  <img src="docs/images/hero-en-light.png" width="820" alt="The Mac menu bar shows 96% used for Antigravity. The panel also shows Codex at 85% of its weekly quota with 41 minutes until its 5-hour quota resets.">
</picture>

</div>

## Features

- **Compare quotas.** See how much you’ve used and when each quota resets.
- **Multiple accounts.** Expand a [supported tool](#supported-tools) to compare work and personal quotas.
- **Track tokens.** Check today’s estimated usage and 7- and 30-day totals for Claude Code, Codex, Grok / Cursor, Kimi Code and WorkBuddy.
- **Low overhead.** On a Mac, QuotaKite typically uses about 25 MB of memory and averages under 0.1% CPU.

<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/accounts-en-dark.png">
  <img src="docs/images/accounts-en-light.png" width="400" alt="Two Claude accounts on macOS, with separate 5-hour and weekly limits for work and personal use.">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/windows-en-dark.png">
  <img src="docs/images/windows-en-light.png" width="400" alt="Windows shows 14 days of token usage and the tray icon with and without the blue update dot.">
</picture>
<br>
<sub>Accounts on macOS · Token usage and tray icons on Windows</sub>
</p>

## Supported tools

| Tool | Quotas | Multiple accounts |
|---|---|:---:|
| <img src="macos/Sources/QuotaKite/ProviderIcons/claude.png" width="20" align="absmiddle" alt="">&nbsp;**Claude** | 5-hour · Weekly | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openai.png" width="20" align="absmiddle" alt="">&nbsp;**Codex** | 5-hour · Weekly | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/cursor.png" width="20" align="absmiddle" alt="">&nbsp;**Grok / Cursor** | Weekly · Monthly | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/antigravity.png" width="20" align="absmiddle" alt="">&nbsp;**Antigravity** | 5-hour · Weekly | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/copilot.png" width="20" align="absmiddle" alt="">&nbsp;**GitHub Copilot** | Monthly | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/windsurf.png" width="20" align="absmiddle" alt="">&nbsp;**Windsurf**<sup>†</sup> | Daily · Weekly · Monthly | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kiro.png" width="20" align="absmiddle" alt="">&nbsp;**Kiro**<sup>†</sup> | Monthly | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/amp.png" width="20" align="absmiddle" alt="">&nbsp;**Amp**<sup>†</sup> | Daily · Monthly | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/grok.png" width="20" align="absmiddle" alt="">&nbsp;**Grok CLI**<sup>†</sup> | Weekly · Monthly | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kimi.png" width="20" align="absmiddle" alt="">&nbsp;**Kimi Code**<sup>†</sup> | 5-hour · Weekly · Monthly | API keys |
| <img src="macos/Sources/QuotaKite/ProviderIcons/workBuddy.png" width="20" align="absmiddle" alt="">&nbsp;**WorkBuddy**<sup>†</sup> | Token usage only | China / Global |
| <img src="macos/Sources/QuotaKite/ProviderIcons/glm.png" width="20" align="absmiddle" alt="">&nbsp;**GLM Coding Plan**<sup>†</sup> | 5-hour · Weekly · Monthly | API keys |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openCodeGo.png" width="20" align="absmiddle" alt="">&nbsp;**OpenCode Go**<sup>†</sup> | 5-hour · Weekly · Monthly | API keys |

Available quotas depend on your plan. See how the [macOS](macos/Sources/QuotaKite/Providers) and [Windows](windows/src/QuotaKite.Core/Providers) apps read usage data.

† Marked tools have only been tested with sample data. [Tell us how the numbers compare with your subscription.](https://github.com/rootSunc/QuotaKite/issues)

Grok and Cursor share a weekly quota on newer plans, so they appear together. The Cursor app is now called Grok Build.

WorkBuddy encrypts its sign-in, so QuotaKite can only count tokens for it. For CodeBuddy CLI, QuotaKite can also show the remaining quota.

## Install

**Upgrading from QuotaBar?** Disconnect Claude Code Live Data if enabled, turn off Launch at Login in the old app and quit it. Install QuotaKite, then re-enable those options if needed. QuotaKite reuses recognized settings and saved accounts in their original location.

### macOS

Requires macOS 14 or later, on Apple silicon or Intel.

1. **[Download QuotaKite.dmg](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg)** and drag QuotaKite to Applications.
2. Open QuotaKite. macOS will block it the first time, because the app isn't notarized by Apple yet.
3. Go to **System Settings → Privacy & Security** and click **Open Anyway**.

### Windows

Requires 64-bit Windows 10 or 11.

1. **[Download QuotaKite-Setup.exe](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe)** and run it. You don't need administrator rights or a .NET install.
2. If SmartScreen appears, click **More info → Run anyway**. The installer isn't code-signed yet.
3. If you can't see the icon, click **^** in the taskbar and drag QuotaKite next to the clock.

The Windows version is new. Reading sign-ins there was tested with sample data, not live accounts, so [please report anything that looks wrong](https://github.com/rootSunc/QuotaKite/issues).

<details>
<summary>Build from source</summary>

From the repository root, run the command for your platform.

- **macOS** (Xcode 16 or later) `make -C macos build`
- **Windows** (.NET 10 SDK or later) `dotnet build windows/src/QuotaKite`

</details>

## Usage

**Click the icon** to open the panel. The bars show up to four tools closest to their limits. Click a tool for account details or the **bar chart** next to Refresh to see token usage over the last 14 days.

**Right-click the icon** to choose which accounts it shows or select **Add Tool or Account**. Use **Language / 语言** to switch between English and Simplified Chinese. **Launch at Login** is on by default.

Usage turns **orange** at 80% and **red** at 95%. **Purple** means you still have quota left and it resets soon. **Green 0%** means unused or just reset. A **blue dot** means an update is available. *Not started* means the timer starts on first use.

## Privacy

- **No telemetry, no QuotaKite server, no sign-up.**
- QuotaKite uses the official tools’ sign-ins, commands and files. It never reads browser cookies.
- Your tokens go only to the service they belong to. QuotaKite never sees your passwords.
- It saves only percentages, reset times, plan names, and account IDs and names. If you add a second Cursor account, the earlier token is kept in your macOS keychain or Windows Credential Manager.
- It counts tokens from Claude Code, Codex, Grok Bot, Kimi Code and WorkBuddy logs on your computer. Those logs contain your conversations, but QuotaKite saves only daily totals, its position in each log, and the last request's ID. You can turn this off in the menu, which also deletes the totals.
- For Cursor, it also asks `cursor.com` for your token usage once an hour, with the sign-in it already uses for your quota.
- API keys you add by hand are kept in your macOS keychain or Windows Credential Manager and sent only to the official service.
- It asks GitHub for the latest version every 6 hours. You can turn this off in the menu.

If QuotaKite saves you from a surprise limit, a ⭐ helps others find it.

## License

[MIT](LICENSE) © rootSunc.
