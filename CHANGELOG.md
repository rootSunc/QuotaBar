# Changelog

## 0.6.0 (2026-12-26)

- Expand a tool to see local reset times alongside countdowns. Hover over a reset time to see the full date and time down to the second.
- Hover over any day in the 14-day token chart to see its total and a breakdown of new and cached tokens by tool. Move away to return to the 7-day and 30-day totals.
- Fixed countdowns that showed a reset up to a minute early. The final minute now shows as less than a minute, followed by a refresh indicator when the reset is due.

## 0.5.0 (2026-12-26)

- Renamed QuotaBar to QuotaKite. Existing settings and saved accounts stay in their original directories.
- Added a 14-day token chart and estimated totals for today, 7 days and 30 days. Open the chart next to Refresh. You can turn counting off in the menu.
- Added WorkBuddy token counts and CodeBuddy CLI quotas. Grok and Cursor now appear together when tracking their shared usage.
- Added manual setup for undetected tools and support for API keys from Kimi Code, GLM and OpenCode Go.
- Added provider icons on both platforms. The macOS menu bar shows up to four bars and the percentage closest to its limit.
- Added weekly update checks. You can install updates from the app menu after QuotaKite verifies the download against the GitHub release checksum.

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
