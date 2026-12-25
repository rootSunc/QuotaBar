<div align="center">

<img src="docs/images/icon.png" width="96" alt="">

# QuotaBar

**Every AI coding quota, in your macOS menu bar or Windows tray.**<br>
See what's running out, and what's about to go to waste.<br>
Light enough to forget: on a Mac, about 30 MB of memory and 0.1% CPU.

[![Release](https://img.shields.io/github/v/release/rootSunc/QuotaBar?style=flat-square&color=ff9429)](https://github.com/rootSunc/QuotaBar/releases/latest)
[![macOS](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaBar/macos.yml?branch=main&style=flat-square&label=macOS)](https://github.com/rootSunc/QuotaBar/actions/workflows/macos.yml)
[![Windows](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaBar/windows.yml?branch=main&style=flat-square&label=Windows)](https://github.com/rootSunc/QuotaBar/actions/workflows/windows.yml)
[![MIT license](https://img.shields.io/badge/license-MIT-40d16b?style=flat-square)](LICENSE)

**[Download for Mac](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg)** · **[Download for Windows](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar-Setup.exe)** · [Supported tools](#supported-tools) · [Privacy](#privacy)

**English** | [简体中文](README.zh-CN.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | [Español](README.es.md)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-en-dark.png">
  <img src="docs/images/hero-en-light.png" width="820" alt="QuotaBar's menu bar item and panel with sample data: Claude 65%, Codex 85%, Grok / Cursor 70%, Antigravity 96%, Kimi Code 58%, WorkBuddy 1.4M tokens today">
</picture>

</div>

Hit a limit halfway through a task, while another plan you pay for reset half unused? QuotaBar shows every plan's usage and reset time together, so you know which tool to use next.

## What you see

| | | |
|---|---|---|
| 🟠 | **Low** | 80% or more is used. It turns red at 95%. |
| 🟣 | **Resets soon** | There's still quota left, and time is running out to use it. |
| 🟢 | **0%** | Unused or just reset. *Not started* means the clock starts on first use. |
| 🔵 | **Blue dot** | A new version of QuotaBar is ready to download. |

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/accounts-en-dark.png">
  <img align="right" src="docs/images/accounts-en-light.png" width="400" alt="The panel with Claude expanded to show a work and a personal account">
</picture>

## Why QuotaBar

- **Barely uses your computer.** On a Mac, it averages under 0.1% CPU and typically uses about 30 MB of memory. It wakes when a tool's files change, plus a light check every 5 minutes.
- **Readable at a glance.** One bar per tool, plus your tightest quota by name.
- **Token usage, too.** Roughly how many tokens Claude Code, Codex, Grok / Cursor, Kimi Code and WorkBuddy used today and over 7 and 30 days.
- **Work and personal, together.** Click a tool to see all its accounts.
- **Nothing to set up.** It finds the tools you're already signed in to and shows only those. Add anything it misses from the menu.
- **No browser cookies.** It uses only official tools' own sign-ins, commands and files.
- **Native on both.** Swift and AppKit on macOS, C# and WinForms on Windows. No Electron. The Mac app is a 1 MB download.
- **English and 简体中文.** Switch from the menu.

<br clear="right">

## Install

### macOS

Requires macOS 14 or later, on Apple silicon or Intel.

1. **[Download QuotaBar.dmg](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg)** and drag QuotaBar to Applications.
2. Open QuotaBar. macOS will block it the first time, because the app isn't notarized by Apple yet.
3. Go to **System Settings → Privacy & Security** and click **Open Anyway**.

### Windows

Requires 64-bit Windows 10 or 11.

1. **[Download QuotaBar-Setup.exe](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar-Setup.exe)** and run it. You don't need administrator rights or a .NET install.
2. If SmartScreen appears, click **More info → Run anyway**. The installer isn't code-signed yet.
3. If you can't see the icon, click **^** in the taskbar and drag QuotaBar next to the clock.

The Windows version is new. Reading sign-ins there was tested with sample data, not live accounts, so [please report anything that looks wrong](https://github.com/rootSunc/QuotaBar/issues).

### Using it

Click the icon for the panel, or right-click it for accounts and settings. QuotaBar launches at login by default; you can turn that off in the menu.

To build it yourself, see [Building from source](docs/building.md).

## Supported tools

| Tool | 5-hour | Daily | Weekly | Monthly | Several accounts |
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

Which quotas appear depends on your plan. [See where each number comes from.](docs/providers.md)

The Cursor app is now called Grok Build, and newer plans share one weekly quota between Grok and Cursor, so they appear as one tool.

WorkBuddy's sign-in is encrypted, so for now you see its token usage but not the quota left. Its sibling, CodeBuddy CLI, does show a quota.

🧪 Not yet checked against a live subscription. If you have one, [tell us whether the numbers match](https://github.com/rootSunc/QuotaBar/issues).

## Privacy

- **No telemetry, no QuotaBar server, no account.**
- Your tokens go only to the service they belong to. QuotaBar never sees your passwords.
- It saves only percentages, reset times, plan names, and account IDs and names. If you add a second Cursor account, the earlier token is kept in your macOS keychain or Windows Credential Manager.
- It counts tokens from Claude Code, Codex, Grok Bot, Kimi Code and WorkBuddy logs on your computer. Those logs contain your conversations, but QuotaBar saves only daily totals, its position in each log, and the last request's ID. You can turn this off in the menu, which also deletes the totals.
- For Cursor, it also asks `cursor.com` for your token usage once an hour, with the sign-in it already uses for your quota.
- API keys you add by hand are kept in your macOS keychain or Windows Credential Manager and sent only to the official service.
- It asks GitHub for the latest version every 6 hours. You can turn this off in the menu.

If QuotaBar saves you from a surprise limit, a ⭐ helps others find it.

## License

[MIT](LICENSE) © rootSunc.
