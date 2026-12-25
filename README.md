<div align="center">

<img src="docs/images/icon.png" width="96" alt="">

# QuotaBar

**Every AI coding quota, in your macOS menu bar.**<br>
See what's running out, and what's about to go to waste.

[![Release](https://img.shields.io/github/v/release/rootSunc/QuotaBar?style=flat-square&color=ff9429)](https://github.com/rootSunc/QuotaBar/releases/latest)
[![CI](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaBar/ci.yml?branch=main&style=flat-square&label=CI)](https://github.com/rootSunc/QuotaBar/actions/workflows/ci.yml)
![macOS 14+](https://img.shields.io/badge/macOS-14%2B-1f2430?style=flat-square)
[![MIT license](https://img.shields.io/badge/license-MIT-40d16b?style=flat-square)](LICENSE)

**[Download](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg)** · [Supported tools](#supported-tools) · [Privacy](#privacy) · [Contributing](CONTRIBUTING.md)

**English** | [简体中文](README.zh-CN.md)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-en-dark.png">
  <img src="docs/images/hero-en-light.png" width="820" alt="QuotaBar's menu bar item and panel with sample data: Claude 65%, Codex 85%, Cursor 70%, Antigravity 96%, Copilot unlimited">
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

- **Readable at a glance.** One bar per tool, plus your tightest quota by name.
- **Work and personal, together.** Click a tool to see all its accounts.
- **Nothing to set up.** It finds the tools you're already signed in to.
- **No browser cookies.** It uses only official tools' own sign-ins, commands and files.
- **Tiny and native.** A 1 MB download, about 15 MB of memory, and no dependencies.
- **English and 简体中文.** Switch from the menu.

<br clear="right">

## Install

1. **[Download QuotaBar.dmg](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg)** and drag QuotaBar to Applications. It runs on Apple silicon and Intel Macs with macOS 14 or later.
2. Open QuotaBar. macOS will block it the first time, because the app isn't notarized by Apple yet.
3. Go to **System Settings → Privacy & Security** and click **Open Anyway**.

Click the menu bar item for the panel, or right-click it for accounts and settings. QuotaBar launches at login by default; you can turn that off in the menu.

<details>
<summary><b>Build from source</b></summary>

<br>

Requires Xcode 16 or later.

```sh
git clone https://github.com/rootSunc/QuotaBar.git
cd QuotaBar
make install
open /Applications/QuotaBar.app
```

</details>

## Supported tools

| Tool | 5-hour | Daily | Weekly | Monthly | Several accounts |
|---|:-:|:-:|:-:|:-:|:-:|
| **Claude** | ● | | ● | | ✓ |
| **Codex** | ● | | ● | | ✓ |
| **Cursor** | | | ● | ● | ✓ |
| **Antigravity** | ● | | ● | | ✓ |
| **GitHub Copilot** | | | | ● | ✓ |
| **Windsurf** 🧪 | | ● | ● | ● | |
| **Kiro** 🧪 | | | | ● | |
| **Amp** 🧪 | | ● | | ● | |
| **Grok** 🧪 | | | ● | ● | |
| **Kimi Code** 🧪 | ● | | ● | ● | |
| **GLM Coding Plan** 🧪 | ● | | ● | ● | ✓ |
| **OpenCode Go** 🧪 | ● | | ● | ● | |

Which quotas appear depends on your plan. [See where each number comes from.](docs/providers.md)

🧪 Not yet checked against a live subscription. If you have one, [tell us whether the numbers match](https://github.com/rootSunc/QuotaBar/issues).

## Privacy

- **No telemetry, no QuotaBar server, no account.**
- Your tokens go only to the service they belong to. QuotaBar never sees your passwords.
- It saves only percentages, reset times, plan names, and account IDs and names. If you add a second Cursor account, the earlier token is kept in your macOS keychain.
- It asks GitHub for the latest version every 6 hours. You can turn this off in the menu.

## Contributing

Each tool is one small file, so adding one is a good first contribution. Start with [CONTRIBUTING.md](CONTRIBUTING.md), or [request a tool](https://github.com/rootSunc/QuotaBar/issues/new?template=tool_request.yml).

If QuotaBar saves you from a surprise limit, a ⭐ helps others find it.

## Credits and license

Thanks to [CodexBar](https://github.com/steipete/CodexBar), whose documentation helped us work out how the newer tools report quotas.

[MIT](LICENSE) © rootSunc. QuotaBar isn't affiliated with the companies whose tools it supports. Product names and icons belong to their owners.
