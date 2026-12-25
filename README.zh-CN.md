<div align="center">

<img src="docs/images/icon.png" width="96" alt="">

# QuotaBar

**所有 AI 编程额度，都在 macOS 菜单栏里。**<br>
哪个快用完了，哪个快浪费了，一眼看清。

[![版本](https://img.shields.io/github/v/release/rootSunc/QuotaBar?style=flat-square&color=ff9429&label=%E7%89%88%E6%9C%AC)](https://github.com/rootSunc/QuotaBar/releases/latest)
[![CI](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaBar/ci.yml?branch=main&style=flat-square&label=CI)](https://github.com/rootSunc/QuotaBar/actions/workflows/ci.yml)
![macOS 14+](https://img.shields.io/badge/macOS-14%2B-1f2430?style=flat-square)
[![MIT 许可证](https://img.shields.io/badge/%E8%AE%B8%E5%8F%AF%E8%AF%81-MIT-40d16b?style=flat-square)](LICENSE)

**[下载](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg)** · [支持的工具](#支持的工具) · [隐私](#隐私) · [参与贡献](CONTRIBUTING.md)

[English](README.md) | **简体中文**

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-zh-dark.png">
  <img src="docs/images/hero-zh-light.png" width="820" alt="QuotaBar 的菜单栏图标和面板（示例数据）：Claude 65%，Codex 85%，Cursor 70%，Antigravity 96%，Copilot 不限量">
</picture>

</div>

任务做到一半突然被限流，另一个付了钱的订阅却没用多少就重置了？QuotaBar 把每个订阅的用量和重置时间放在一起，让你知道接下来该用哪个。

## 你会看到

| | | |
|---|---|---|
| 🟠 | **快用完** | 已用 80% 以上，到 95% 变红。 |
| 🟣 | **快重置** | 额度还有剩，但时间不多了，抓紧用。 |
| 🟢 | **0%** | 没用过，或刚重置。“未开始”表示用一次才开始计时。 |
| 🔵 | **蓝点** | QuotaBar 有新版本可以下载。 |

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/accounts-zh-dark.png">
  <img align="right" src="docs/images/accounts-zh-light.png" width="400" alt="展开 Claude 后，同时显示工作和个人账户">
</picture>

## 为什么用 QuotaBar

- **看一眼就够**：每个工具一根竖条，旁边写着最紧张的那个。
- **工作和个人账户放在一起**：点一下工具，就能看到它的所有账户。
- **不用设置**：自动找到你已经登录的工具。
- **不读浏览器 cookie**：只用官方工具自己的登录、命令和文件。
- **小巧原生**：下载约 1 MB，内存约 15 MB，没有第三方依赖。
- **English 和简体中文**：在菜单里切换。

<br clear="right">

## 安装

1. **[下载 QuotaBar.dmg](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg)**，把 QuotaBar 拖到“应用程序”。支持 macOS 14 及以上，Apple 芯片和 Intel 都可以。
2. 打开 QuotaBar。它还没有经过 Apple 公证，所以首次打开会被 macOS 拦下。
3. 到 **系统设置 → 隐私与安全性**，点 **仍要打开**。

界面默认是英文：右键菜单栏图标，选 **Language / 语言 → 简体中文**。

左键点图标打开面板，右键管理账户和设置。QuotaBar 默认登录时启动，可以在菜单里关闭。

<details>
<summary><b>从源码编译</b></summary>

<br>

需要 Xcode 16 或以上版本。

```sh
git clone https://github.com/rootSunc/QuotaBar.git
cd QuotaBar
make install
open /Applications/QuotaBar.app
```

</details>

## 支持的工具

| 工具 | 5 小时 | 每天 | 每周 | 每月 | 多账户 |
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

具体显示哪些额度，取决于你的套餐。[查看每个数字从哪里来](docs/providers.zh-CN.md)。

🧪 还没有用真实订阅核对。如果你在用，欢迎[告诉我们数字对不对](https://github.com/rootSunc/QuotaBar/issues)。

## 隐私

- **没有遥测，没有 QuotaBar 服务器，不用注册。**
- token 只发给它所属的服务，QuotaBar 不接触你的密码。
- 只保存百分比、重置时间、套餐名，以及账户 ID 和名称。添加第二个 Cursor 账户时，之前的 token 会存进 macOS 钥匙串。
- 每 6 小时向 GitHub 查询一次最新版本，可以在菜单里关闭。

## 参与贡献

每个工具只是一个小文件，很适合作为第一次贡献。先看 [CONTRIBUTING.md](CONTRIBUTING.md)，或者[请求支持新工具](https://github.com/rootSunc/QuotaBar/issues/new?template=tool_request.yml)。中文、英文都可以。

如果 QuotaBar 帮你躲过了一次突然限流，点个 ⭐ 能让更多人看到它。

## 致谢与许可证

感谢 [CodexBar](https://github.com/steipete/CodexBar)，它的文档帮我们弄清了新增工具的额度获取方式。

[MIT](LICENSE) © rootSunc。QuotaBar 与所支持工具背后的公司没有关联。产品名称和图标归各自所有者所有。
