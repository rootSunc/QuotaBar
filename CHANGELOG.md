# Changelog

## Unreleased

- Added a token usage panel on macOS: approximate totals for Claude Code, Codex, Grok Bot, Kimi Code, WorkBuddy and CodeBuddy CLI over today, 7 days and 30 days. Open it from the chart button. On by default; turn it off in the menu.
- Added WorkBuddy on macOS (token usage only, because its sign-in is encrypted) and CodeBuddy CLI (quota and tokens).
- On macOS, Cursor is now shown as Grok / Cursor, since the two share one plan.
- On macOS, tools that aren't detected can be added from the menu, with an API key for Kimi Code, GLM and OpenCode Go.
- Simplified the macOS menu bar item: up to four bars and one percentage. Only the bar closest to its limit is colored, and the tool's name is in the tooltip.

## 0.4.0 (2026-12-25)

- Added a Windows version, with an installer that needs no administrator rights.
- Split the project into `macos`, `windows` and `shared`.

## 0.3.0 (2026-12-25)

- Added Windsurf, Kiro, Amp, Grok, Kimi Code, GLM Coding Plan and OpenCode Go. These haven't been checked against live subscriptions yet.
- The menu bar now shows a blue dot when a new version of QuotaBar is available. You can turn this off in the menu.
- Reorganized the project and rewrote the documentation.

## 0.2.0 (2026-12-25)

- First public release, with Claude, Codex, Cursor, Antigravity and GitHub Copilot.
- One bar per tool in the menu bar, and a panel that groups accounts by tool.
- English and Simplified Chinese.
