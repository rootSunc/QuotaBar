# Supported tools

**English** | [简体中文](providers.zh-CN.md)

QuotaBar uses the sign-ins your official tools already saved. It never reads browser cookies, and it never sends a prompt or uses up your quota.

🧪 means the tool was built from public documentation and tested with sample data, but hasn't been checked against a live subscription. [Tell us whether the numbers match.](https://github.com/rootSunc/QuotaBar/issues)

| Tool | Quotas | Sign-in | Where the numbers come from | More than one account |
|---|---|---|---|---|
| Claude | 5-hour, weekly | `claude` | QuotaBar's optional Claude Code plugin, or `claude -p /usage` | Yes |
| Codex | Whichever windows your plan has | `codex` | Local session logs, or `codex app-server` | Yes |
| Cursor | Weekly, monthly | `cursor-agent` | `cursor.com` | Yes |
| Antigravity | 5-hour and weekly, for Gemini and for Claude/GPT | `agy` | `agy usage` | Yes |
| GitHub Copilot | Monthly | `gh` | `api.github.com` | Yes |
| Windsurf 🧪 | Daily and weekly, or monthly | Windsurf app | Local cache, no network | No |
| Kiro 🧪 | Monthly credits | `kiro-cli` | AWS (`GetUsageLimits`) | No |
| Amp 🧪 | Amp Free daily, or monthly plan | `amp` | `amp usage` | No |
| Grok 🧪 | Your plan's billing period | `grok` | `cli-chat-proxy.grok.com`, or `grok usage` | No |
| Kimi Code 🧪 | 5-hour, weekly, monthly | `kimi`, or a key in OpenCode | `api.kimi.com` | No |
| GLM Coding Plan 🧪 | 5-hour, weekly, MCP | A key in OpenCode or Claude Code | `api.z.ai` or `open.bigmodel.cn` | Every key it finds |
| OpenCode Go 🧪 | 5-hour, weekly, monthly | `opencode` | `opencode.ai` | No |

## How often it updates

- **Claude** with the plugin, and **Codex**, update within seconds of activity.
- **Cursor** and **Antigravity** update 1–2 minutes after activity.
- Other tools update every 15–30 minutes.
- Accounts your tools aren't using right now update every 6 hours.
- Click ↻ to update everything now.

## Good to know

- **Claude:** choose **Connect Claude Code Live Data…** in the menu to install the plugin. It writes only your usage percentages and reset times to your computer. Without it, Claude updates only occasionally.
- **Cursor** allows one sign-in at a time. When you add another account, QuotaBar keeps the earlier access token in your macOS keychain or Windows Credential Manager.
- **Cursor on Windows** also uses the Cursor app's own sign-in, so you don't need the CLI.
- **Windsurf** (now called Devin) updates its cache only while it's running, so open it to get new numbers.
- **Kimi Code** sign-ins expire after about 15 minutes. QuotaBar doesn't renew them, because that could sign out your CLI. Open Kimi Code to update.
- **GLM** keys are read from Claude Code settings only if `ANTHROPIC_BASE_URL` points to an official GLM address.

## On Windows

QuotaBar uses native Windows sign-ins, not those inside WSL. Most tools use the same folders under `%USERPROFILE%` as on macOS. These differ:

| Tool | Location |
|---|---|
| Cursor | `%APPDATA%\Cursor` |
| GitHub Copilot | `%APPDATA%\GitHub CLI` |
| Windsurf | `%APPDATA%\Devin` or `%APPDATA%\Windsurf` |
| Kiro | `%LOCALAPPDATA%\kiro-cli`, not confirmed by official documentation |

## Not supported

- **Gemini CLI:** Google ended it for personal accounts. Use Antigravity.
- **Devin:** the quota is only available through a browser or desktop app session.
- **Droid and Warp:** they need a separate API key.
- **Augment:** possible through `auggie account status`, but not built yet.
