# 支持的工具

[English](providers.md) | **简体中文**

QuotaBar 使用官方工具已经保存的登录。它不读取浏览器 cookie，也不会发送提示词或消耗你的额度。

🧪 表示根据公开资料编写，用示例数据测试过，还没有用真实订阅核对。欢迎[告诉我们数字对不对](https://github.com/rootSunc/QuotaBar/issues)。

| 工具 | 额度 | 登录 | 数据来源 | 多账户 |
|---|---|---|---|---|
| Claude | 5 小时、每周 | `claude` | 可选的 Claude Code 插件，或 `claude -p /usage` | 支持 |
| Codex | 你的套餐包含的窗口 | `codex` | 本机会话日志，或 `codex app-server` | 支持 |
| Grok / Cursor | 每周、每月 | `cursor-agent` | `cursor.com` | 支持 |
| Antigravity | Gemini 和 Claude/GPT 各自的 5 小时、每周 | `agy` | `agy usage` | 支持 |
| GitHub Copilot | 每月 | `gh` | `api.github.com` | 支持 |
| Windsurf 🧪 | 每天和每周，或每月 | Windsurf 应用 | 本机缓存，不联网 | 不支持 |
| Kiro 🧪 | 每月 credits | `kiro-cli` | AWS（`GetUsageLimits`） | 不支持 |
| Amp 🧪 | Amp Free 每天，或每月套餐 | `amp` | `amp usage` | 不支持 |
| Grok CLI 🧪 | 套餐的计费周期 | `grok` | `cli-chat-proxy.grok.com`，或 `grok usage` | 不支持 |
| Kimi Code 🧪 | 5 小时、每周、每月 | `kimi`，或 OpenCode 里的密钥 | `api.kimi.com` | 可填多个密钥 |
| WorkBuddy 🧪 | 暂无，只有 Token 用量 | WorkBuddy 应用 | 本机日志 | 国内版和国际版 |
| CodeBuddy CLI 🧪 | credits | `codebuddy` | `codebuddy.cn` 或 `codebuddy.ai` | 不支持 |
| GLM Coding Plan 🧪 | 5 小时、每周、MCP | OpenCode 或 Claude Code 里的密钥 | `api.z.ai` 或 `open.bigmodel.cn` | 显示找到的每个密钥 |
| OpenCode Go 🧪 | 5 小时、每周、每月 | `opencode` | `opencode.ai` | 不支持 |

## 多久更新一次

- 装了插件的 **Claude**，以及 **Codex**：使用后几秒内更新。
- **Cursor** 和 **Antigravity**：使用后 1–2 分钟更新。
- 其他工具：每 15–30 分钟更新。
- 当前没在使用的账户：每 6 小时更新。
- 点 ↻ 可以立即全部更新。

## Token 用量

从本机日志统计的大致数字。只有 Grok / Cursor 会另外查询官方服务。

| 工具 | 数据来源 |
|---|---|
| Claude Code | `~/.claude/projects` |
| Codex | `~/.codex/sessions` |
| Kimi Code 🧪 | `~/.kimi-code/sessions`、`~/.kimi/sessions` |
| WorkBuddy、CodeBuddy CLI 🧪 | `~/.workbuddy`、`~/.workbuddy-ai`、`~/.codebuddy` |
| Grok / Cursor | `cursor.com` 的每日用量，以及 Grok Bot 的 `~/.grok/agent-host-daemon/daemon.log` |

- 合计包括输入、输出、缓存写入，以及从缓存重读的上下文。缓存部分通常占九成以上。
- 首次统计近 30 天，日志不够久就从最早的日志算起。Codex 约一周后会压缩日志，Grok 只保留最近的日志，所以它们的记录开始得更晚，之后逐日累积。
- 不包括 claude.ai 等网页上的聊天。

## 需要知道的

- **Claude**：在菜单里选“连接 Claude Code 实时数据…”可安装插件，它只把已用百分比和重置时间写到本机。不装的话，Claude 只能不定时更新。
- **Grok 和 Cursor** 在新套餐里共用一份每周额度，所以合并显示。Token 每天取 `cursor.com` 和本机 Grok Bot 日志中较大的一个。实测账户换到新套餐后，`cursor.com` 不再列出新的用量，所以最近几天可能比官网少。
- **WorkBuddy** 5.6 起把登录加密。QuotaBar 不解密，所以看不到剩余额度。
- **没有检测到？** 用菜单里的“添加工具或账户”。Kimi Code、GLM 和 OpenCode Go 可以填 API 密钥，其他工具请用官方工具登录。
- **Cursor** 同时只能登录一个账户。添加新账户时，QuotaBar 会把之前的 access token 存进 macOS 钥匙串或 Windows 凭据管理器。
- Windows 上的 **Cursor** 也会使用 Cursor 应用自己的登录，不必安装 CLI。
- **Windsurf**（现已改名 Devin）只在运行时更新缓存，打开它才有新数据。
- **Kimi Code** 的登录约 15 分钟过期。QuotaBar 不会代为续期，以免让你的 CLI 掉线；打开 Kimi Code 就会更新。
- **GLM**：只有当 `ANTHROPIC_BASE_URL` 指向 GLM 官方地址时，才会读取 Claude Code 设置里的密钥。

## Windows 上的位置

QuotaBar 使用 Windows 本机的登录，不读取 WSL 里的。多数工具和 macOS 一样放在用户目录 `%USERPROFILE%` 下，以下几个不同：

| 工具 | 位置 |
|---|---|
| Cursor | `%APPDATA%\Cursor` |
| GitHub Copilot | `%APPDATA%\GitHub CLI` |
| Windsurf | `%APPDATA%\Devin` 或 `%APPDATA%\Windsurf` |
| Kiro | `%LOCALAPPDATA%\kiro-cli`，没有官方文档确认 |
| WorkBuddy、CodeBuddy CLI 的登录 | `%LOCALAPPDATA%\CodeBuddyExtension` |

Grok Bot 日志在 Windows 上的位置还没有确认。

## 不支持的

- **Gemini CLI**：Google 已对个人账户停用，请改用 Antigravity。
- **Devin**：只能通过浏览器或桌面版的会话查询额度。
- **Droid、Warp**：需要另外创建 API key。
- **Augment**：可以通过 `auggie account status` 实现，还没有做。
