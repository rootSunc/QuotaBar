<div align="center">

<img src="docs/icon.png" width="112" alt="QuotaBar icon">

# QuotaBar

**Know which AI coding quota is about to run out, and which one you're about to waste.**

Claude · Codex · Cursor · Antigravity · Copilot, across all your accounts, in one macOS menu bar item.

**English** | [简体中文](README.zh-CN.md)

[**⬇ Download for macOS**](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg) · macOS 14+ · Apple silicon & Intel · 1 MB

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/hero-en-dark.png">
  <img src="docs/hero-en-light.png" width="820" alt="QuotaBar's menu bar item, its folded panel and its expanded panel, with sample data">
</picture>

</div>

## Why

You pay for several AI coding tools. Each one has a 5-hour window, a weekly window or a monthly cycle, and each hides it on a different page. So you hit a limit in the middle of a task, while another plan resets with most of its quota unused.

QuotaBar puts them all in one place and tells you what needs attention:

| | Meaning | What to do |
|---|---|---|
| 🟠 **Low** | 80% or more is used (red from 95%) | Switch tools or accounts before you get cut off |
| 🟣 **Resets soon** | The window is about to reset and still has quota left | Use it before it's gone |
| 🟢 **0%** | Untouched, or just reset | Start here. *Not started* means the clock only starts on first use |
| ⚪ **Needs refresh** | The reading is old | Click ↻ |

## Features

- **A glance is enough.** One bar per product, plus the name and percentage of your tightest quota.
- **Multiple accounts.** Keep work and personal accounts side by side, each in its own folder.
- **Nothing to configure.** It finds the official CLIs you're already signed in to.
- **Live Claude data.** An optional Claude Code plugin updates the numbers about a second after each message.
- **Tiny.** Native Swift and AppKit with zero dependencies. About 15 MB of memory with the panel closed.
- **Private.** No telemetry, no server, no QuotaBar account.
- **English and 简体中文.** Switch from the menu at any time.

## Install

1. [Download QuotaBar.dmg](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg) and drag QuotaBar to Applications.
2. Open it. The app isn't notarized by Apple yet, so macOS blocks the first launch. Go to **System Settings → Privacy & Security** and click **Open Anyway**.

QuotaBar turns on **Launch at Login** the first time it runs from Applications. You can turn it off in the menu.

<details>
<summary>Build from source instead</summary>

Requires Xcode.

```sh
git clone https://github.com/rootSunc/QuotaBar.git
cd QuotaBar
./build.sh
cp -R dist/QuotaBar.app /Applications/
open /Applications/QuotaBar.app
```

`./build.sh dmg` builds the universal installer, and `swift test` runs the tests.

</details>

## Use

- **Click** the menu bar item to open the panel, then click a product to see all its accounts.
- **Right-click** it, or click **•••**, for accounts, language and other settings.
- A green dot marks the account your CLI is using now. By default, only that account counts toward the menu bar.

## Supported tools

| Tool | Quotas shown | Sign-in it uses |
|---|---|---|
| Claude | 5-hour, weekly | `claude` |
| Codex | Whichever windows your plan has | `codex` |
| Cursor | Weekly, monthly | `cursor-agent` |
| Antigravity | 5-hour and weekly, for Gemini and Claude/GPT | `agy` |
| GitHub Copilot | Monthly | `gh` |

You only need the ones you use.

## Privacy

QuotaBar reuses the sign-ins your official CLIs already have. It never sees your passwords.

- Tokens are sent only to the service they belong to.
- To disk, it saves only percentages, reset times, plan names, and account IDs and names.
- If you add a second Cursor account, the earlier Cursor access token is kept in your macOS keychain, because Cursor allows only one sign-in at a time.

Some of these services have no public quota API, so a provider can break when its service changes. The others keep working. If you spot one, please [open an issue](https://github.com/rootSunc/QuotaBar/issues).

## Contributing

Issues and pull requests are welcome. Each provider is one small file in [`Sources/QuotaBar/Providers`](Sources/QuotaBar/Providers), so adding a tool is a good first contribution. [DESIGN.md](DESIGN.md) (in Chinese) explains how refreshing and multiple accounts work.

If QuotaBar saves you from one surprise rate limit, a ⭐ helps other people find it.

## License

[MIT](LICENSE). QuotaBar is an independent project, not affiliated with or endorsed by Anthropic, OpenAI, Cursor, Google or GitHub. Product names and icons belong to their owners.
