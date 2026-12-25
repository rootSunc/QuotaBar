# QuotaBar 设计

macOS 菜单栏和 Windows 托盘小工具，显示所有 AI 订阅、所有账户的已用额度。单进程，运行时零第三方依赖。
以下以 macOS 版（Swift + AppKit）为准；Windows 版（C# + WinForms）规则相同，差别见第 7 节。
独立应用：只使用各家官方 CLI 和接口，不读取、也不调用其他额度工具的数据或命令。

目标：内存占用（footprint）< 20MB，空闲 CPU 约 0，启动后立即显示缓存数据。

## 1. 核心模型

```swift
struct Account {            // 一个登录 = 一个账户
  let provider: Provider    // claude / codex / cursor …，见 Core/Model.swift
  let id: String            // 服务端账户 ID（Claude 为账户 + 组织），用于去重
  var label: String         // 默认为邮箱或登录名，可改名
  let source: Source        // 登录所在位置：目录 / gh 用户名 / Keychain 条目
  var isCurrent: Bool       // 是否为 CLI 当前使用的账户
  var inMenuBar: Bool       // 是否参与“最紧张”计算，默认等于 isCurrent
}
struct Window {             // 一个额度窗口
  let kind: Kind            // 5 小时 / 每周 / 每月；另有可选的模型组名
  let usedPercent: Double?  // nil = 不限量或无百分比
  let resetsAt: Date?
}
struct Reading { let account: String; let windows: [Window]; let fetchedAt: Date; let error: Failure? }
```

## 2. 多账户

原则：**不复制可续期的登录，不自己刷新 token**。每个账户用独立目录，续期交给官方 CLI 在原目录完成。
Cursor 是唯一例外，见下。

| 服务 | 账户隔离 | 查询 | token 过期时 |
|---|---|---|---|
| Claude | `CLAUDE_CONFIG_DIR` | 自带的 Claude Code 插件写入实时值，`claude -p /usage` 兜底（见第 4 节） | 在该目录运行 `claude -p /usage` |
| Codex | `CODEX_HOME` | 会话日志里的 `rate_limits` 为主，`codex app-server` 兜底 | 由 app-server 处理 |
| Copilot | `gh` 自带多用户 | `gh auth token --user X`，再查 `/copilot_internal/user` | 提示重新 `gh auth login` |
| Antigravity | 独立 `HOME` + `AGY_CLI_FORCE_FILE_TOKEN_STORAGE` | `agy usage --output-format json` | 由 `agy` 处理 |
| Cursor | CLI 只有一个全局登录位 | HTTPS `cursor.com/api/dashboard/get-current-period-usage` | 提示重新登录 |

Cursor：导入时把当前 access token 存一份到 QuotaBar 自己的 Keychain 条目；切换登录后再导入下一个。不复制 refresh token。

### Grok 与 Cursor
SpaceX 于 2026 年 8 月收购 Cursor，11 月 30 日把 Cursor 应用改名为 Grok Build。新套餐里两者共用一份每周额度，所以合并为“Grok / Cursor”，代码里仍叫 `cursor`。旧的 Grok CLI 登录另列。

### 账户来源
面板只显示检测到的账户；一个都没有时给出“手动添加”。
1. **自动发现**：各 CLI 的默认登录、`gh` 的全部用户。
2. **手动添加**：菜单“添加账户”→ 选服务 → 新建 `~/Library/Application Support/QuotaBar/accounts/<服务>/<id>/`，
   在终端里打开该服务的官方登录命令。QuotaBar 不接触密码。
3. **手动填密钥**：Kimi Code、GLM、OpenCode Go。先查询一次，被拒绝就不保存；密钥只在 QuotaBar 自己的钥匙串条目（Windows 为凭据管理器）里。其余工具引导到官网，登录后自动识别。

同一账户出现在多个目录时按 `id` 合并，优先使用 token 未过期的那份。

## 3. 菜单栏显示哪一项

取所有 `inMenuBar` 账户、所有窗口里 `usedPercent` 最高的一项，在菜单栏显示它的百分比；产品名在悬停提示里。
左侧每个产品一根竖条，高度为该产品 `inMenuBar` 账户里最高的一项；不限量的产品没有竖条。最多 4 根，取用得最多的。

- 默认只有当前使用的账户参与，否则一个用满的闲置账户会让菜单栏一直停在 100%。可按账户开关。
- 不限量的窗口不参与。
- `resetsAt` 已过的旧读数不参与“最紧张”，按 0% 显示并标“待刷新”。
- 80% 橙色，95% 红色。菜单栏里只给最紧张的那根竖条上色，数字和其他竖条保持单色。

### 面板
每次打开都按产品折叠。折叠行显示当前账户最紧张的窗口，标签汇总该产品所有账户的情况：
- 0%（绿）：已用四舍五入为 0，或已过重置时间。重置时间仍在整个窗口之后的标“未开始”，用一次才开始计时。
- 快重置（紫）：还有剩余，且 5 小时窗口剩不到 1 小时、每天剩不到 4 小时、每周剩不到 1 天、每月剩不到 3 天。
- 快用完（橙）：≥ 80%。

### Token 用量面板
从额度面板标题栏的柱状图按钮或右键菜单进入，左上角返回。显示今天的合计、近 14 天柱状图，以及各产品今天、7 天、30 天的数量。口径见第 5 节。菜单栏图标不受影响。

### 登录时启动
首次从 `/Applications` 运行时用 `SMAppService` 登记一次，之后以用户的选择为准。`dist/` 里的副本不登记。

## 4. 刷新：事件驱动，不靠高频轮询

| 数据源 | 触发 | 说明 |
|---|---|---|
| Claude | 插件的 `session.measure` 事件写 `claude/<账户>_<组织>.json` | 官方提供的额度数据，发消息后约 1 秒到达；不占用 `statusLine` |
| Claude（兜底） | 数据超过 30 分钟 | `claude -p /usage`，费用 0；没有新数据即视为限流，1 小时后再试 |
| Codex | `~/.codex/sessions` 有写入 | 只读有变化的那个日志的末尾 64KB，找不到再读 512KB；超过 15 分钟用 `app-server` 查询 |
| Cursor | `~/.cursor` 有写入，最短间隔 1 分钟 | HTTPS |
| Antigravity | 有对话写入，最短间隔 2 分钟 | 子进程，约 3 秒 |
| Copilot | 30 分钟 | |
| 闲置账户 | 6 小时，或手动刷新 | Claude 用 `claude -p /usage` 续期并取数 |

- 文件变化用 FSEvents 监听；另有一个 5 分钟、带容差的定时器兜底。
- 被最短间隔挡住的事件会补一次，不丢最后的变化。
- 睡眠唤醒后补一次；失败按 2 分钟起翻倍退避，最长 1 小时。子进程最多同时 1 个，有超时。
- `agy usage` 自己也会写入被监听的目录，查询期间及之后 3 秒的变化忽略。
- `.claude.json` 里的 `cachedUsageUtilization` 只作最后备选：实测 58 分钟前的缓存显示 10%，实时值为 48%。
- 当前账户的数据超过 20 分钟时，变灰并标“可能已变”。
- 插件只保存百分比和重置时间。文件名含账户和组织 ID，切换账户不会串数据。
- Claude 的 `api/oauth/usage` 接口当天相隔两小时两次请求都是 429，官方 CLI 也取不到新值，因此不直接使用。

## 5. 接口细节（2026-12-24 实测）

- **Claude**：读 `limits[]`（`kind` / `percent` / `resets_at`），不依赖那些经常变的具名字段。
- **Codex**：窗口名按 `windowDurationMins` 判断，不能按 primary / secondary。当前 primary 就是周窗口，secondary 为空。
- **Cursor**：`get-current-period-usage` 是周额度，`usage-summary` 是月额度，两个都要显示。
- **Copilot**：商业席位返回 `unlimited: true`，没有百分比，只显示已用 credits。
- **Antigravity**：返回的是剩余比例，要换算成已用。Gemini 与 Claude/GPT 两组各有 5h 和周窗口。

### 后加的服务（未用真实订阅核对）

只读取登录，从不续期；登录过期时提示打开对应工具。都不监听目录，按 15–30 分钟查询。

| 服务 | 登录 | 查询 |
|---|---|---|
| Windsurf | — | 只读本机 `state.vscdb` 里的 `cachedPlanInfo`，不联网；以数据库修改时间作为数据时间，可能偏新 |
| Kiro | `kiro-cli/data.sqlite3` | `GetUsageLimits`。用量含超额和赠送额度：减去超额，把赠送计入上限 |
| Amp | 由 CLI 处理 | `amp usage` 的文字输出 |
| Grok CLI | `~/.grok/auth.json` | `cli-chat-proxy.grok.com/v1/billing`，过期时改用 `grok usage --json` |
| Kimi Code | `~/.kimi-code`，或 OpenCode 里的密钥 | `api.kimi.com/coding/v1/usages`。refresh token 只能用一次，不能代为续期 |
| WorkBuddy | `workbuddy-desktop.info`，国际版为 `workbuddy-desktop-ai.info` | 5.6 起登录加密，不解密，只有 Token 用量。运行中的应用有一个未公开的本机接口，未使用 |
| CodeBuddy CLI | `Tencent-Cloud.coding-copilot.info` | `/billing/meter/get-user-resource-summary`，只发往 `www.codebuddy.cn` 和 `www.codebuddy.ai`。没有重置时间；企业版未接 |
| GLM | OpenCode 或 `~/.claude/settings.json` 里的密钥 | `/api/monitor/usage/quota/limit`，只发往 `api.z.ai` 和 `open.bigmodel.cn` |
| OpenCode Go | `opencode.db`，旧版为 `auth.json` | `opencode.ai/zen/go/v1/usage` |

不支持的：Gemini CLI（个人账户已停用，改用 Antigravity）；Devin 要读浏览器或桌面版的会话；Droid、Warp 要另外创建 API key。Augment 可通过 `auggie account status` 查询，尚未接入。

### Token 用量

只求大致准确，不折算金额，不按账户拆分（Claude 的日志不记录账户）。只读本机日志，不联网。

| 产品 | 日志 | 每次请求的记录 |
|---|---|---|
| Claude Code | `projects/**/*.jsonl` | `message.usage` |
| Codex | `sessions/**/*.jsonl` | `token_count` 事件的 `last_token_usage`，输入已含缓存 |
| Kimi Code | `~/.kimi-code/sessions`，旧版 `~/.kimi/sessions` | `usage.record`；旧版为 `StatusUpdate`。输入不含缓存 |
| WorkBuddy / CodeBuddy CLI | `~/.workbuddy`、`~/.workbuddy-ai`、`~/.codebuddy` 下的 `projects` | `providerData.rawUsage`，输入已含缓存 |
| Grok Bot | `~/.grok/agent-host-daemon/daemon.log`，轮转为 `.1` | `Setting token details` 一行，输入已含缓存 |

- **主数字 = 新输入 + 缓存写入 + 输出**，缓存读取单独显示。它每次请求都重算一遍，2026-12-25 当天是主数字的十几到七十倍，加进去会得出相反的比较结果。
- **去重只看同一文件里相邻的记录**：Claude 一条回复写多行，直接累加是实际的 2.2 倍。分叉会话会把旧记录复制到新文件，这部分不处理，近 30 天多算约 0.5%。
- 每个日志以 inode 记下读到的位置，和每日总数存在同一个文件 `tokens.json`，中途退出不会重复计算。
- 额度面板打开时不额外读取；每 5 分钟读一次新增内容，用量面板打开时每 30 秒一次。
- Codex 约 8 天前的日志会压缩成 `.zst`，系统没有解压接口，所以首次只能补到最近一周左右。面板会标出最早的日期。
- 实测（2026-12-25，近 30 天约 6GB 日志）：首次 18 秒，与独立脚本的精确结果相差 1% 以内。
- 内存（2026-12-26，安装版运行 9 分钟、开过面板）：33MB，超出目标。实际使用约 9MB，其余主要是分配器没有归还的碎片，待优化；关闭统计时不受影响的数字见第 9 节。
- Grok CLI 的日志位置未核实；Grok 日志是内部调试输出，格式可能变动。

## 6. 安全

- 读 CLI 的 Keychain 条目走 `/usr/bin/security`，token 只在内存中，只发给对应官方域名。
- 磁盘缓存只有账户标签、百分比、重置时间，权限 0600。Token 统计要读含有对话的日志，只保存每日总数、日志的 inode 和位置、最后一次请求的 ID。日志不写 token 和邮箱。
- 无遥测。每 6 小时向 GitHub 查询最新版本，有新版时在菜单栏显示蓝点；只提示，不自动下载。可在菜单里关闭。

## 7. 结构

两个平台各用原生语言重写，不共用代码：界面和系统接口占了大半，剩下的解析逻辑很短，跨语言共用反而更复杂。规则改动要两边一起改，两边的测试使用相同的样本。

Windows 版的不同：
- `QuotaBar.Core` 不含界面，可以在任何系统上测试。
- 托盘图标只有 16 像素，最多画 4 根竖条，取用得最多的；全部数字在悬停提示里。
- 系统只能监听已存在的目录，所以每次定时刷新时补上新出现的目录。
- SQLite 用系统自带的 `winsqlite3.dll`；它可能没有 JSON 函数，查询里不要用。
- Token 日志按路径的摘要记位置（没有方便的 inode），所以轮转出来的 `.1` 只在首次统计时读。用本机同一批日志对比，两版结果一致。
- 安装包只装给当前用户，附带 .NET 运行库（去掉了 WPF）。

目录说明见 [building.md](building.md#layout)，各工具的数据来源见 [providers.zh-CN.md](providers.zh-CN.md)。

## 8. 尚未验证

- 各家“添加账户”的真实登录流程（命令参数已核对，没有用第二个账户登录过）。
- Claude 桌面版里的 Claude Code 会话是否会加载插件；claude.ai 网页和聊天不会触发，只能靠兜底。
- Cursor 切换登录后，先前保存的 token 是否仍有效。
- 以上接口大多非公开，可能变动；单家失败不影响其他家。

## 9. 实测（2026-12-24）

| 项目 | 结果 |
|---|---|
| 内存，不开面板 | 15MB |
| 内存，打开面板 / 峰值 | 22MB / 24MB |
| 本地数据变化到界面更新 | 0–2.1 秒 |

- 面板用 `draw(_:)` 时系统会启用 GPU 绘制，瞬间到 104MB；改为自绘位图后消失。
- 一天的 Codex 日志可能有上千个，逐个检查要 0.14 秒；改为只读变化的文件后为 0.01 秒。
