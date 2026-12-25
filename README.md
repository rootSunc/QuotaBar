# QuotaBar

macOS 菜单栏小工具，显示 Claude、Codex、Cursor、Antigravity、Copilot 所有账户的已用额度。菜单栏用竖条显示每个产品，旁边写用得最多的一项。

## 安装

    ./build.sh
    cp -R dist/QuotaBar.app /Applications/
    open /Applications/QuotaBar.app

需要 Xcode。各服务使用官方 CLI 已有的登录：`claude`、`codex`、`cursor-agent`、`agy`、`gh`。

## 使用

- 左键打开面板，右键或面板右上角“•••”打开菜单。
- 面板按产品折叠，点产品行展开，查看它的所有账户。右上角 ↻ 立即刷新。
- 绿色 0%：还没用过，或已重置；紫色：快到重置时间但还有剩余；橙色、红色：快用完；灰色“待刷新”：数据已旧。
- 首次从“应用程序”打开时自动设为登录时启动，可在菜单里关闭。
- **连接 Claude Code 实时数据**：安装自带插件，发消息后约 1 秒更新。不连接时 Claude 只能不定时更新。
- **添加账户**：在终端里打开官方登录，新账户保存在 `~/Library/Application Support/QuotaBar/accounts/`。
- 绿点表示 CLI 当前使用的账户，默认只有它参与菜单栏显示。

## 数据

本机只保存百分比、重置时间、账户 ID 和名称。token 只发给对应的官方服务；额外保存的 Cursor 登录放在钥匙串里。没有遥测。

设计说明见 [DESIGN.md](DESIGN.md)。
