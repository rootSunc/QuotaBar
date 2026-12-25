<div align="center">

<img src="docs/icon.png" width="112" alt="QuotaBar 图标">

# QuotaBar

**哪个 AI 编程额度快用完了，哪个快要白白浪费了，看一眼就知道。**

Claude · Codex · Cursor · Antigravity · Copilot，所有账户，都在一个 macOS 菜单栏图标里。

[English](README.md) | **简体中文**

[**⬇ 下载 macOS 版**](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg) · macOS 14+ · Apple 芯片和 Intel · 1 MB

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/hero-zh-dark.png">
  <img src="docs/hero-zh-light.png" width="820" alt="QuotaBar 的菜单栏图标、折叠面板和展开面板（示例数据）">
</picture>

</div>

## 为什么做这个

你同时订阅了几个 AI 编程工具，它们有的按 5 小时、有的按周、有的按月计算额度，还各自藏在不同的页面里。结果是任务做到一半突然被限流，而另一个订阅的额度没怎么用就重置了。

QuotaBar 把它们放在一起，并告诉你该留意哪个：

| | 含义 | 该做什么 |
|---|---|---|
| 🟠 **快用完** | 已用 80% 以上（95% 起变红） | 趁没被限流，换个工具或账户 |
| 🟣 **快重置** | 马上重置，但额度还有剩 | 抓紧用掉 |
| 🟢 **0%** | 还没用过，或刚刚重置 | 从这里开始用。“未开始”表示用一次才开始计时 |
| ⚪ **待刷新** | 数据已旧 | 点 ↻ |

## 特点

- **看一眼就够**：每个产品一根竖条，旁边写着最紧张的产品和百分比。
- **多账户**：工作和个人账户并排显示，各自保存在独立目录。
- **不用配置**：自动找到你已经登录的官方 CLI。
- **Claude 实时数据**：可选安装 Claude Code 插件，发消息后约 1 秒更新。
- **小巧**：原生 Swift + AppKit，零依赖，不开面板时约占 15 MB 内存。
- **保护隐私**：没有遥测，没有服务器，也不用注册。
- **English 和简体中文**：随时在菜单里切换。

## 安装

1. [下载 QuotaBar.dmg](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg)，把 QuotaBar 拖到“应用程序”。
2. 打开它。App 还没有经过 Apple 公证，所以首次打开会被 macOS 拦下。请到 **系统设置 → 隐私与安全性**，点 **仍要打开**。

界面默认是英文。右键菜单栏图标，选 **Language / 语言 → 简体中文** 即可切换。

首次从“应用程序”运行时会自动开启**登录时启动**，可以在菜单里关闭。

<details>
<summary>从源码编译</summary>

需要 Xcode。

```sh
git clone https://github.com/rootSunc/QuotaBar.git
cd QuotaBar
./build.sh
cp -R dist/QuotaBar.app /Applications/
open /Applications/QuotaBar.app
```

`./build.sh dmg` 生成通用架构的安装包，`swift test` 运行测试。

</details>

## 使用

- **左键**点菜单栏图标打开面板，再点产品查看它的所有账户。
- **右键**点图标，或点面板上的 **•••**，可以管理账户、切换语言和更改其他设置。
- 绿点表示 CLI 当前使用的账户。默认只有它参与菜单栏显示。

## 支持的工具

| 工具 | 显示的额度 | 使用的登录 |
|---|---|---|
| Claude | 5 小时、每周 | `claude` |
| Codex | 你的套餐包含的窗口 | `codex` |
| Cursor | 每周、每月 | `cursor-agent` |
| Antigravity | Gemini 和 Claude/GPT 各自的 5 小时、每周 | `agy` |
| GitHub Copilot | 每月 | `gh` |

只需要装你用的那几个。

## 隐私

QuotaBar 直接使用官方 CLI 已有的登录，不接触你的密码。

- token 只发给它所属的服务。
- 磁盘上只保存百分比、重置时间、套餐名，以及账户 ID 和名称。
- 添加第二个 Cursor 账户时，之前的 Cursor access token 会存进 macOS 钥匙串，因为 Cursor 同时只能登录一个账户。

其中一些服务没有公开的额度接口，对方改动后可能暂时失效，但不影响其他服务。如果遇到，请[提交 issue](https://github.com/rootSunc/QuotaBar/issues)。

## 参与贡献

欢迎提交 issue 和 PR。每个服务只是 [`Sources/QuotaBar/Providers`](Sources/QuotaBar/Providers) 里的一个小文件，很适合从添加一个新工具开始。刷新和多账户的原理见 [DESIGN.md](DESIGN.md)。

如果 QuotaBar 帮你躲过了一次突然限流，点个 ⭐ 能让更多人看到它。

## 许可证

[MIT](LICENSE)。QuotaBar 是独立项目，与 Anthropic、OpenAI、Cursor、Google、GitHub 没有关联，也未获其认可。产品名称和图标归各自所有者所有。
