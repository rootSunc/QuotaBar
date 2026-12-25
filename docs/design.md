# QuotaBar design

A small macOS menu bar and Windows tray app that shows how much of every AI subscription is used, across all accounts. Single process, no third-party runtime dependencies.
This document describes the macOS version (Swift + AppKit). The Windows version (C# + WinForms) follows the same rules; section 7 lists the differences.
QuotaBar stands alone: it uses only each vendor's official CLI and endpoints, and never reads data from or runs commands of other quota tools.

Goals: memory footprint under 20MB, idle CPU near 0, cached data shown immediately at launch.

## 1. Core model

```swift
struct Account {            // One sign-in = one account
  let provider: Provider    // claude / codex / cursor …, see Core/Model.swift
  let id: String            // Server-side account ID (account + organization for Claude), used to remove duplicates
  var label: String         // Email or login name by default; can be renamed
  let source: Source        // Where the sign-in lives: folder / gh user name / Keychain item
  var isCurrent: Bool       // Whether the CLI is using this account now
  var inMenuBar: Bool       // Whether it counts toward the "tightest" quota; defaults to isCurrent
}
struct Window {             // One quota window
  let kind: Kind            // 5-hour / weekly / monthly, plus an optional model group name
  let usedPercent: Double?  // nil = unlimited, or no percentage
  let resetsAt: Date?
}
struct Reading { let account: String; let windows: [Window]; let fetchedAt: Date; let error: Failure? }
```

## 2. Multiple accounts

Principle: **never copy a renewable sign-in, and never refresh tokens ourselves**. Each account has its own folder, and the official CLI renews it there.
Cursor is the only exception, described below.

| Service | Account isolation | Query | When the token expires |
|---|---|---|---|
| Claude | `CLAUDE_CONFIG_DIR` | Live values written by the bundled Claude Code plugin, with `claude -p /usage` as the fallback (see section 4) | Run `claude -p /usage` in that folder |
| Codex | `CODEX_HOME` | Mainly `rate_limits` in the session logs, with `codex app-server` as the fallback | Handled by app-server |
| Copilot | `gh` supports several users | `gh auth token --user X`, then `/copilot_internal/user` | Ask the user to run `gh auth login` again |
| Antigravity | Separate `HOME` + `AGY_CLI_FORCE_FILE_TOKEN_STORAGE` | `agy usage --output-format json` | Handled by `agy` |
| Cursor | The CLI has a single global sign-in | HTTPS `cursor.com/api/dashboard/get-current-period-usage` | Ask the user to sign in again |

Cursor: importing an account saves its current access token in QuotaBar's own Keychain item. Switch sign-ins, then import the next one. The refresh token is never copied.

### Grok and Cursor
SpaceX acquired Cursor in August 2026 and renamed the Cursor app to Grok Build on November 30. New plans share one weekly quota between the two, so they are merged as "Grok / Cursor"; the code still calls it `cursor`. Older Grok CLI sign-ins are listed separately.

### Where accounts come from
The panel shows only detected accounts. If there are none, it offers "Add manually".
1. **Automatic discovery:** each CLI's default sign-in, and every `gh` user.
2. **Added by hand:** menu "Add account" → choose a service → create `~/Library/Application Support/QuotaBar/accounts/<service>/<id>/`,
   then open that service's official sign-in command in a terminal. QuotaBar never handles passwords.
3. **API keys entered by hand:** Kimi Code, GLM and OpenCode Go. The key is checked with one query and not saved if rejected. It is kept only in QuotaBar's own keychain item (Credential Manager on Windows). For other tools, the user is sent to the official site, and the tool is detected after sign-in.

If the same account appears in several folders, it is merged by `id`, preferring the copy whose token hasn't expired.

## 3. What the menu bar shows

The menu bar shows the highest `usedPercent` across all windows of all `inMenuBar` accounts. The product name is in the tooltip.
To its left is one vertical bar per product, as tall as the highest value among that product's `inMenuBar` accounts. Unlimited products have no bar. At most 4 bars are shown, for the most used products.

- By default only accounts in current use count; otherwise one idle, used-up account would keep the menu bar at 100%. This can be switched per account.
- Unlimited windows don't count.
- Old readings whose `resetsAt` has passed don't count toward the tightest quota. They show as 0% and are marked as waiting for a refresh.
- Orange at 80%, red at 95%. In the menu bar only the tightest bar is colored; the number and the other bars stay monochrome.

### Panel
The panel is folded by product every time it opens. A folded row shows the tightest window of the current account, and its tags summarize all of the product's accounts:
- 0% (green): usage rounds to 0, or the reset time has passed. If the reset time is still a whole window away, it is marked "Not started": the clock starts on first use.
- Resets soon (purple): some quota is left, and there is less than 1 hour to go in a 5-hour window, 4 hours in a daily one, 1 day in a weekly one, or 3 days in a monthly one.
- Low (orange): 80% or more.

### Token usage panel
Opened from the bar chart button in the quota panel's title bar or from the right-click menu, with a back button at the top left. It shows today's total, a bar chart of the last 14 days, and each product's count for today, 7 days and 30 days. Section 5 defines what is counted. The menu bar icon is unaffected.

### Launch at login
The first run from `/Applications` registers once with `SMAppService`; after that the user's choice applies. Copies in `dist/` are not registered.

## 4. Refresh: event-driven, not frequent polling

| Source | Trigger | Notes |
|---|---|---|
| Claude | The plugin's `session.measure` event writes `claude/<account>_<organization>.json` | Official quota data, arriving about 1 second after a message; doesn't occupy `statusLine` |
| Claude (fallback) | Data older than 30 minutes | `claude -p /usage`, at no cost; no new data is treated as rate limiting, and it retries after 1 hour |
| Codex | A write in `~/.codex/sessions` | Reads only the last 64KB of the log that changed, then 512KB if nothing is found; after 15 minutes, queries `app-server` |
| Cursor | A write in `~/.cursor`, at least 1 minute apart | HTTPS |
| Antigravity | A conversation write, at least 2 minutes apart | Child process, about 3 seconds |
| Copilot | 30 minutes | |
| Idle accounts | 6 hours, or a manual refresh | Claude uses `claude -p /usage` to renew and read |

- File changes are watched with FSEvents, backed by a 5-minute timer with tolerance.
- An event held back by the minimum interval is replayed once, so the last change isn't lost.
- One refresh runs after waking from sleep. Failures back off from 2 minutes, doubling up to 1 hour. At most 1 child process runs at a time, with a timeout.
- `agy usage` itself writes to the watched folder, so changes during the query and for 3 seconds after it are ignored.
- `cachedUsageUtilization` in `.claude.json` is only a last resort: in one test a 58-minute-old cache said 10% while the live value was 48%.
- When the current account's data is more than 20 minutes old, it is grayed out and marked as possibly changed.
- The plugin saves only percentages and reset times. File names include the account and organization IDs, so switching accounts can't mix up data.
- Claude's `api/oauth/usage` endpoint returned 429 for two requests two hours apart on the same day, and the official CLI couldn't get a new value either, so it isn't used directly.

## 5. Endpoint details (tested 2026-12-24)

- **Claude:** read `limits[]` (`kind` / `percent` / `resets_at`) and don't rely on the named fields, which change often.
- **Codex:** identify windows by `windowDurationMins`, not by primary / secondary. At present primary is the weekly window and secondary is empty.
- **Cursor:** `get-current-period-usage` is the weekly quota and `usage-summary` the monthly one; show both.
- **Copilot:** business seats return `unlimited: true` with no percentage, so only the credits used are shown.
- **Antigravity:** returns the fraction remaining, which must be converted to used. The Gemini and Claude/GPT groups each have a 5-hour and a weekly window.

### Services added later (not checked against live subscriptions)

QuotaBar only reads these sign-ins and never renews them; when one expires, it asks the user to open the tool. No folders are watched; they are queried every 15–30 minutes.

| Service | Sign-in | Query |
|---|---|---|
| Windsurf | — | Reads only `cachedPlanInfo` in the local `state.vscdb`, with no network access; uses the database's modification time as the data time, which may be too recent |
| Kiro | `kiro-cli/data.sqlite3` | `GetUsageLimits`. Usage includes overage and bonus quota: subtract the overage and add the bonus to the limit |
| Amp | Handled by the CLI | Text output of `amp usage` |
| Grok CLI | `~/.grok/auth.json` | `cli-chat-proxy.grok.com/v1/billing`, or `grok usage --json` once expired |
| Kimi Code | `~/.kimi-code`, or the key in OpenCode | `api.kimi.com/coding/v1/usages`. The refresh token works only once, so QuotaBar can't renew on the tool's behalf |
| WorkBuddy | `workbuddy-desktop.info`, or `workbuddy-desktop-ai.info` for the international version | Sign-ins are encrypted since 5.6 and are not decrypted, so only token usage is available. The running app has an undocumented local endpoint, which is not used |
| CodeBuddy CLI | `Tencent-Cloud.coding-copilot.info` | `/billing/meter/get-user-resource-summary`, sent only to `www.codebuddy.cn` and `www.codebuddy.ai`. No reset time; the enterprise version isn't supported |
| GLM | The key in OpenCode or `~/.claude/settings.json` | `/api/monitor/usage/quota/limit`, sent only to `api.z.ai` and `open.bigmodel.cn` |
| OpenCode Go | `opencode.db`, or `auth.json` in older versions | `opencode.ai/zen/go/v1/usage` |

Not supported: Gemini CLI (discontinued for personal accounts in favor of Antigravity); Devin, which would require reading a browser or desktop session; Droid and Warp, which need a separately created API key. Augment can be queried with `auggie account status` but isn't connected yet.

### Token usage

The aim is to be roughly right. Usage isn't converted to money or split by account (Claude's logs don't record the account). Except for Grok / Cursor, it reads only local logs and uses no network.

| Product | Logs | Record for each request |
|---|---|---|
| Claude Code | `projects/**/*.jsonl` | `message.usage` |
| Codex | `sessions/**/*.jsonl` | `last_token_usage` in `token_count` events; input already includes cache |
| Kimi Code | `~/.kimi-code/sessions`, or `~/.kimi/sessions` in older versions | `usage.record`, or `StatusUpdate` in older versions. Input excludes cache |
| WorkBuddy / CodeBuddy CLI | `projects` under `~/.workbuddy`, `~/.workbuddy-ai` and `~/.codebuddy` | `providerData.rawUsage`; input already includes cache |
| Grok Bot | `~/.grok/agent-host-daemon/daemon.log`, rotated to `.1` | The `Setting token details` line; input already includes cache |

- **Main number = input + output + cache writes + cache reads**, matching the vendors' own sites, with the cached part shown separately. Cache is usually over 90% of the total; leaving it out, as earlier versions did, gave results an order of magnitude below the official ones.
- **Grok / Cursor also reads the official records:** `cursor.com/api/dashboard/get-filtered-usage-events`, once an hour, rereading only the last day of what it already has. Each day uses the larger of the official and local totals. Checked with a live account (2026-12-26): the official records stop at December 21, when the account moved to the unified plan, and there are none after that; the site shows 4.1B for December 1–25. The new page, `grok.com/dashboard/billing`, needs a browser sign-in and isn't used.
- **Duplicates are removed only between adjacent records in the same file:** Claude writes several lines per reply, and simply adding them gives 2.2 times the real figure. Forked sessions copy old records into a new file; this isn't handled and overcounts the last 30 days by about 0.5%.
- The position reached in each log is stored by inode in the same file as the daily totals, so quitting midway never counts anything twice.
- Opening the quota panel triggers no extra reads. New content is read every 5 minutes, or every 30 seconds while the usage panel is open.
- Codex compresses logs older than about 8 days to `.zst`, which the system has no API to decompress, so the first count reaches back only about a week. The panel shows the earliest date.
- Measured (2026-12-25, about 6GB of logs over 30 days): 18 seconds for the first count, within 1% of the exact result from a separate script.
- Memory (2026-12-26, release build, over one scheduled refresh, no quota accounts, panel not opened): 22MB, 25MB right after the first read of a month of Cursor records, against 16MB without those records. Before positions moved out of JSON, the installed version used 33MB with accounts and the panel opened; the same setup measured 21–22MB after the move, without Cursor records.
- On macOS, positions and totals are stored as text in `tokens.tsv`, read and written line by line instead of as JSON. Coding more than three thousand positions creates many small objects whose memory the allocator doesn't return, about 7MB. An older `tokens.json` is read once and deleted.
- The Grok CLI log location is unconfirmed. Grok's log is internal debug output, so its format may change.

## 6. Security

- The CLIs' Keychain items are read through `/usr/bin/security`. Tokens stay in memory and are sent only to the matching official domain.
- The disk cache holds only account labels, percentages and reset times, with 0600 permissions. Token counting has to read logs that contain conversations, but saves only daily totals, each log's inode and position, and the last request's ID. Tokens and emails are never written to logs.
- No telemetry. QuotaBar asks GitHub for the latest version every 6 hours and shows a blue dot in the menu bar when there is one; it only notifies and never downloads by itself. This can be turned off in the menu.

## 7. Structure

Each platform is written in its native language and shares no code: the interface and system APIs make up most of it, and the remaining parsing logic is short enough that sharing it across languages would add complexity. Change rules on both sides together; both test suites use the same samples.

Differences on Windows:
- `QuotaBar.Core` has no interface code and can be tested on any system.
- The tray icon is only 16 pixels, so it draws at most 4 bars, for the most used products. All the numbers are in the tooltip.
- The system can watch only folders that already exist, so each timed refresh picks up new ones.
- SQLite uses the system's `winsqlite3.dll`, which may lack JSON functions; don't use them in queries.
- Positions in token logs are stored by a digest of the path (there is no convenient inode), so the rotated `.1` file is read only on the first count. Run against the same local logs, both versions give the same result.
- The installer is per-user and includes the .NET runtime (without WPF).

See [building.md](building.md#layout) for the folder layout and [providers.md](providers.md) for each tool's data sources.

## 8. Not yet verified

- The real sign-in flow behind "Add account" for each vendor (the command arguments were checked, but no second account has been signed in).
- Whether Claude Code sessions in the Claude desktop app load the plugin. The claude.ai site and chats don't trigger it and rely on the fallback.
- Whether a saved Cursor token still works after switching sign-ins.
- Most of these endpoints are undocumented and may change. One vendor failing doesn't affect the others.

## 9. Measurements (2026-12-24)

| Item | Result |
|---|---|
| Memory, panel not opened | 15MB |
| Memory, panel open / peak | 22MB / 24MB |
| Local data change to interface update | 0–2.1 seconds |

- Using `draw(_:)` for the panel makes the system enable GPU drawing, which jumped to 104MB at once; drawing our own bitmap fixed it.
- One day of Codex logs can be over a thousand files. Checking each took 0.14 seconds; reading only the changed ones takes 0.01.
