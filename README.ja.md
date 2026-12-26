<div align="center">

# <img src="docs/images/icon.png" width="60" align="absmiddle" alt=""> QuotaKite

**Claude Code、Codex、Cursor などの利用枠をまとめて確認できる軽量アプリ**

[![リリース](https://img.shields.io/github/v/release/rootSunc/QuotaKite?style=flat-square&color=ff9429&label=)](https://github.com/rootSunc/QuotaKite/releases/latest)
[![macOS](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/macos.yml?branch=main&style=flat-square&label=macOS)](https://github.com/rootSunc/QuotaKite/actions/workflows/macos.yml)
[![Windows](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/windows.yml?branch=main&style=flat-square&label=Windows)](https://github.com/rootSunc/QuotaKite/actions/workflows/windows.yml)
[![MIT ライセンス](https://img.shields.io/badge/MIT-40d16b?style=flat-square)](LICENSE)

**[Mac 版をダウンロード (.dmg)](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg)** · **[Windows 版をダウンロード (.exe)](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe)**

[English](README.md) | [简体中文](README.zh-CN.md) | **日本語** | [한국어](README.ko.md) | [Español](README.es.md)

<picture>
  <source media="(prefers-reduced-motion: reduce) and (prefers-color-scheme: dark)" srcset="docs/images/hero-ja-dark.png">
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/hero-ja-light.png">
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-ja-dark.gif">
  <img src="docs/images/hero-ja-light.gif" width="820" alt="各ツールの利用枠とリセット時間を確認し、Claude の 2 つのアカウントを展開してから、過去 14 日間のトークン使用量をグラフで表示します。">
</picture>

</div>

## 主な機能

- **軽量設計** — どちらもネイティブアプリで、使っていないアカウントの更新頻度を抑えます。Mac 版のテストでは、待機時のメモリ使用量は **約 15 MB** でした。[^memory]
- **利用枠の色分け** — 使用率が 80% に達するとオレンジ、95% で赤になります。紫は利用枠が残ったままリセットが近づいていることを示します。
- **複数アカウントの比較** — ツール名をクリックすると、仕事用と個人用のアカウントの利用枠やリセット時刻を比較できます。
- **トークン使用量の推移** — 棒グラフをクリックすると、過去 14 日間の推移と、今日、過去 7 日間、過去 30 日間の推定使用量を確認できます。

[^memory]: Apple M5 Pro 搭載の Mac（macOS 27.2.1）で QuotaKite v0.5.0 をテストしました。テスト用アカウント 2 件と模擬セッションログ 1,000 件を使用し、パネルを開かず、ネットワーク接続を無効にした状態で 60 秒間測定したメモリ使用量の中央値は 14.7 MB でした。

<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/accounts-en-dark.png">
  <img src="docs/images/accounts-en-light.png" width="400" alt="macOS で Claude を展開し、仕事用と個人用のアカウント別に 5 時間枠と週間枠を表示。">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/windows-en-dark.png">
  <img src="docs/images/windows-en-light.png" width="400" alt="Windows で過去 14 日間のトークン使用量と、ツール別の今日、過去 7 日間、過去 30 日間の合計を表示。">
</picture>
<br>
<sub>アカウント別の利用枠 · ツール別のトークン使用量</sub>
</p>

## インストール

- **macOS 14 以降**（Apple シリコンまたは Intel）では、[QuotaKite.dmg](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg) を開いて QuotaKite を「アプリケーション」にドラッグします。
- **Windows 10 / 11**（64 ビット）では、[QuotaKite-Setup.exe](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe) を実行します。管理者権限や .NET の別途インストールは不要です。

メニューバーまたはシステムトレイから QuotaKite を開きます。ツールが見つからない場合は **••• → Add Tool or Account** で追加します。

<details>
<summary>初回起動時に警告が表示された場合</summary>

- **macOS** — アプリは Apple の公証を受けていません。起動がブロックされた場合は「システム設定 → プライバシーとセキュリティ → このまま開く」を選びます。
- **Windows** — インストーラーは未署名です。SmartScreen が表示された場合は「詳細情報 → 実行」を選びます。

</details>

<details>
<summary>ソースからビルド</summary>

- **macOS** (Xcode 16 以降) `make -C macos build`
- **Windows** (.NET 10 SDK 以降) `dotnet build windows/src/QuotaKite`

</details>

## 対応ツール

| ツール | 利用枠 | 複数アカウント | トークン使用量 |
|---|---|:---:|:---:|
| <img src="macos/Sources/QuotaKite/ProviderIcons/claude.png" width="20" align="absmiddle" alt="">&nbsp;**Claude** | 5 時間、週次 | ✓ | Claude Code |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openai.png" width="20" align="absmiddle" alt="">&nbsp;**Codex** | 5 時間、週次 | ✓ | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/cursor.png" width="20" align="absmiddle" alt="">&nbsp;**Grok / Cursor** | 週次、月次 | ✓ | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/antigravity.png" width="20" align="absmiddle" alt="">&nbsp;**Antigravity** | 5 時間、週次 | ✓ | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/copilot.png" width="20" align="absmiddle" alt="">&nbsp;**GitHub Copilot** | 月次 | ✓ | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/windsurf.png" width="20" align="absmiddle" alt="">&nbsp;**Windsurf**<sup>†</sup> | 日次、週次、月次 | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kiro.png" width="20" align="absmiddle" alt="">&nbsp;**Kiro**<sup>†</sup> | 月次 | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/amp.png" width="20" align="absmiddle" alt="">&nbsp;**Amp**<sup>†</sup> | 日次、月次 | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/grok.png" width="20" align="absmiddle" alt="">&nbsp;**Grok CLI**<sup>†</sup> | 週次、月次 | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kimi.png" width="20" align="absmiddle" alt="">&nbsp;**Kimi Code**<sup>†</sup> | 5 時間、週次、月次 | API キー | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/workBuddy.png" width="20" align="absmiddle" alt="">&nbsp;**WorkBuddy**<sup>†</sup> | CodeBuddy CLI のみ | 中国版 / 国際版 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/glm.png" width="20" align="absmiddle" alt="">&nbsp;**GLM Coding Plan**<sup>†</sup> | 5 時間、週次、月次 | API キー | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openCodeGo.png" width="20" align="absmiddle" alt="">&nbsp;**OpenCode Go**<sup>†</sup> | 5 時間、週次、月次 | API キー | — |

利用枠はプランによって異なります。新しいプランでは Grok と Cursor が週間枠を共有します。

† 印のツールと Windows のサインイン検出機能は、サンプルデータでのみテストしています。

## プライバシー

QuotaKite は各ツールのログイン状態を利用します。登録は不要です。テレメトリを収集せず、パスワードやブラウザの Cookie も読み取りません。

API キーは macOS のキーチェーンまたは Windows の資格情報マネージャーに保存します。認証情報の送信先は該当のサービスに限られます。

## ライセンス

[MIT](LICENSE) © rootSunc.
