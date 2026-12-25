<div align="center">

# <img src="docs/images/icon.png" width="60" align="absmiddle" alt=""> QuotaKite

**AI コーディングの利用枠を macOS のメニューバーや Windows のトレイで確認。**

[![リリース](https://img.shields.io/github/v/release/rootSunc/QuotaKite?style=flat-square&color=ff9429&label=)](https://github.com/rootSunc/QuotaKite/releases/latest)
[![macOS](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/macos.yml?branch=main&style=flat-square&label=macOS)](https://github.com/rootSunc/QuotaKite/actions/workflows/macos.yml)
[![Windows](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/windows.yml?branch=main&style=flat-square&label=Windows)](https://github.com/rootSunc/QuotaKite/actions/workflows/windows.yml)
[![MIT ライセンス](https://img.shields.io/badge/MIT-40d16b?style=flat-square)](LICENSE)

**[Mac 版を入手](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg)** · **[Windows 版を入手](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe)**

[English](README.md) | [简体中文](README.zh-CN.md) | **日本語** | [한국어](README.ko.md) | [Español](README.es.md)

両 OS にネイティブ対応 · [テレメトリなし・ブラウザの Cookie 取得なし・登録不要](#プライバシー) · [オープンソース](LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-ja-dark.png">
  <img src="docs/images/hero-ja-light.png" width="820" alt="Mac のメニューバーに Antigravity の使用率 96% を表示。パネルでは Codex の週間枠を 85% 使用し、5 時間枠のリセットまで残り 41 分とわかります。">
</picture>

</div>

## 主な機能

- **利用枠を比較。** 各ツールの使用率とリセットまでの時間を一覧で確認できます。
- **仕事用と個人用を一緒に管理。** [対応ツール](#対応ツール)を展開すると、アカウントごとの利用枠を比較できます。アイコンに反映するアカウントも選べます。
- **トークン使用量を集計。** Claude Code、Codex、Grok / Cursor、Kimi Code、WorkBuddy の推定使用量を、今日、過去 7 日間、過去 30 日間で比較できます。
- **軽い動作。** Mac 版のメモリ使用量は通常約 25 MB、CPU 使用率は平均 0.1% 未満です。

<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/accounts-en-dark.png">
  <img src="docs/images/accounts-en-light.png" width="400" alt="macOS で Claude を展開し、仕事用と個人用のアカウント別に 5 時間枠と週間枠を表示。">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/windows-en-dark.png">
  <img src="docs/images/windows-en-light.png" width="400" alt="Windows での過去 14 日間のトークン使用量と、更新の有無によるトレイアイコンの違い。">
</picture>
<br>
<sub>macOS のアカウント表示 · Windows のトークン使用量とトレイアイコン</sub>
</p>

## 対応ツール

| ツール | 利用枠の期間 | 複数アカウント |
|---|---|:---:|
| <img src="macos/Sources/QuotaKite/ProviderIcons/claude.png" width="20" align="absmiddle" alt="">&nbsp;**Claude** | 5 時間、週次 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openai.png" width="20" align="absmiddle" alt="">&nbsp;**Codex** | 5 時間、週次 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/cursor.png" width="20" align="absmiddle" alt="">&nbsp;**Grok / Cursor** | 週次、月次 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/antigravity.png" width="20" align="absmiddle" alt="">&nbsp;**Antigravity** | 5 時間、週次 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/copilot.png" width="20" align="absmiddle" alt="">&nbsp;**GitHub Copilot** | 月次 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/windsurf.png" width="20" align="absmiddle" alt="">&nbsp;**Windsurf**<sup>†</sup> | 日次、週次、月次 | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kiro.png" width="20" align="absmiddle" alt="">&nbsp;**Kiro**<sup>†</sup> | 月次 | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/amp.png" width="20" align="absmiddle" alt="">&nbsp;**Amp**<sup>†</sup> | 日次、月次 | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/grok.png" width="20" align="absmiddle" alt="">&nbsp;**Grok CLI**<sup>†</sup> | 週次、月次 | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kimi.png" width="20" align="absmiddle" alt="">&nbsp;**Kimi Code**<sup>†</sup> | 5 時間、週次、月次 | API キー |
| <img src="macos/Sources/QuotaKite/ProviderIcons/workBuddy.png" width="20" align="absmiddle" alt="">&nbsp;**WorkBuddy**<sup>†</sup> | トークン使用量のみ | 中国版 / 国際版 |
| <img src="macos/Sources/QuotaKite/ProviderIcons/glm.png" width="20" align="absmiddle" alt="">&nbsp;**GLM Coding Plan**<sup>†</sup> | 5 時間、週次、月次 | API キー |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openCodeGo.png" width="20" align="absmiddle" alt="">&nbsp;**OpenCode Go**<sup>†</sup> | 5 時間、週次、月次 | API キー |

利用枠はプランによって異なります。各ツールのデータの取得方法は [macOS 版](macos/Sources/QuotaKite/Providers)と [Windows 版](windows/src/QuotaKite.Core/Providers)のソースコードで確認できます。

† 印のツールはサンプルデータでのみテストしています。お使いの方は[実際の数値と一致するかお知らせください](https://github.com/rootSunc/QuotaKite/issues)。

新しいプランでは Grok と Cursor が週間枠を共有するため、まとめて表示します。Cursor アプリの現在の名称は Grok Build です。

WorkBuddy はサインイン情報が暗号化されているため、現在はトークン使用量のみ表示します。同系列の CodeBuddy CLI では利用枠も確認できます。

## インストール

**QuotaBar からの移行**　旧版で Claude Code のリアルタイム連携を有効にしている場合は解除し、ログイン時の起動をオフにして終了します。QuotaKite をインストールし、必要に応じて再度有効にしてください。認識された旧版の設定とアカウントは元の保存場所のまま引き継がれます。

### macOS

macOS 14 以降が必要です。Apple シリコンと Intel の両方に対応しています。

1. **[QuotaKite.dmg をダウンロード](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg)** し、QuotaKite を「アプリケーション」にドラッグします。
2. QuotaKite を開きます。まだ Apple の公証を受けていないため、初回は macOS にブロックされます。
3. **システム設定 → プライバシーとセキュリティ** を開き、**このまま開く** をクリックします。

### Windows

64 ビット版の Windows 10 または 11 が必要です。

1. **[QuotaKite-Setup.exe をダウンロード](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe)** して実行します。管理者権限も .NET のインストールも不要です。
2. SmartScreen が表示されたら、**詳細情報 → 実行** をクリックします。インストーラーにはまだコード署名がありません。
3. アイコンが見つからない場合は、タスクバーの **^** をクリックし、QuotaKite を時計の横にドラッグします。

Windows 版は公開されたばかりです。サインイン情報の読み取りはサンプルデータでのみテストしており、実際のアカウントでは確認していません。[おかしな点があればお知らせください](https://github.com/rootSunc/QuotaKite/issues)。

<details>
<summary>ソースからビルド</summary>

リポジトリのルートで、お使いの OS に対応するコマンドを実行します。

- **macOS** (Xcode 16 以降) `make -C macos build`
- **Windows** (.NET 10 SDK 以降) `dotnet build windows/src/QuotaKite`

</details>

## 使い方

**アイコンをクリック**するとパネルが開きます。バーは上限に近いツールを最大 4 つまで示します。ツール名をクリックするとアカウントの詳細が、更新ボタンの隣の**棒グラフ**をクリックすると過去 14 日間のトークン使用量が表示されます。

**アイコンを右クリック**すると、表示するアカウントの選択やツールとアカウントの追加（**Add Tool or Account**）ができます。**Language / 语言** で英語と簡体字中国語を切り替えられます。ログイン時の起動（**Launch at Login**）は初期設定でオンです。

使用率が 80% に達すると**オレンジ**、95% で**赤**になります。**紫**は枠が残ったままリセットが近いことを、**緑の 0%** は未使用またはリセット直後であることを示します。**青い点**は更新のお知らせです。*Not started* は、初回使用時に計測が始まることを意味します。

## プライバシー

- **テレメトリも、QuotaKite のサーバーも、アカウント登録もありません。**
- 公式ツールのサインイン情報、コマンド、ファイルを使って使用量を取得します。ブラウザの Cookie は読み取りません。
- トークンは、それが属するサービスにのみ送信されます。QuotaKite がパスワードを見ることはありません。
- 保存するのは、使用率、リセット時刻、プラン名、アカウントの ID と名前だけです。2 つ目の Cursor アカウントを追加した場合、以前のトークンは macOS のキーチェーンまたは Windows の資格情報マネージャーに保管されます。
- トークン数は、パソコン上の Claude Code、Codex、Grok Bot、Kimi Code、WorkBuddy のログから集計します。ログには会話が含まれますが、QuotaKite が保存するのは日ごとの合計、各ログの読み取り位置、最後のリクエストの ID だけです。この機能はメニューからオフにでき、その際に集計結果も削除されます。
- Cursor については、枠の確認に使っているサインイン情報で、1 時間ごとに `cursor.com` にもトークン使用量を問い合わせます。
- 手動で追加した API キーは macOS のキーチェーンまたは Windows の資格情報マネージャーに保管され、公式サービスにのみ送信されます。
- 6 時間ごとに GitHub で最新バージョンを確認します。メニューからオフにできます。

QuotaKite のおかげで突然の上限到達を避けられたら、⭐ を付けていただけると、ほかの人にも見つけてもらいやすくなります。

## ライセンス

[MIT](LICENSE) © rootSunc.
