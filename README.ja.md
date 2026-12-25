<div align="center">

<img src="docs/images/icon.png" width="96" alt="">

# QuotaBar

**AI コーディングツールの利用枠を、macOS のメニューバーや Windows のトレイでまとめて確認。**<br>
もうすぐ使い切る枠も、使わずにリセットされそうな枠も、ひと目でわかります。<br>
存在を忘れるほど軽量：Mac 版のメモリ使用量は約 25 MB、CPU 使用率は 0.1% 程度です。

[![リリース](https://img.shields.io/github/v/release/rootSunc/QuotaBar?style=flat-square&color=ff9429)](https://github.com/rootSunc/QuotaBar/releases/latest)
[![macOS](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaBar/macos.yml?branch=main&style=flat-square&label=macOS)](https://github.com/rootSunc/QuotaBar/actions/workflows/macos.yml)
[![Windows](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaBar/windows.yml?branch=main&style=flat-square&label=Windows)](https://github.com/rootSunc/QuotaBar/actions/workflows/windows.yml)
[![MIT ライセンス](https://img.shields.io/badge/license-MIT-40d16b?style=flat-square)](LICENSE)

**[Mac 版をダウンロード](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg)** · **[Windows 版をダウンロード](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar-Setup.exe)** · [対応ツール](#対応ツール) · [プライバシー](#プライバシー)

[English](README.md) | [简体中文](README.zh-CN.md) | **日本語** | [한국어](README.ko.md) | [Español](README.es.md)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-en-dark.png">
  <img src="docs/images/hero-en-light.png" width="820" alt="QuotaBar のメニューバー項目とパネル（サンプルデータ）：Claude 65%、Codex 85%、Grok / Cursor 70%、Antigravity 96%、Kimi Code 58%、WorkBuddy は今日 1.4M トークン">
</picture>

</div>

作業の途中で上限に達したのに、料金を払っている別のプランは半分も使わないままリセットされた。そんな経験はありませんか？QuotaBar はすべてのプランの使用量とリセット時刻をまとめて表示するので、次にどのツールを使えばよいかがわかります。

## 表示の見方

| | | |
|---|---|---|
| 🟠 | **残りわずか** | 80% 以上を使用しています。95% で赤になります。 |
| 🟣 | **まもなくリセット** | 枠は残っていますが、使える時間はあとわずかです。 |
| 🟢 | **0%** | 未使用、またはリセット直後です。*Not started* は、最初に使った時点から計測が始まることを示します。 |
| 🔵 | **青い点** | QuotaBar の新しいバージョンをダウンロードできます。 |

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/accounts-en-dark.png">
  <img align="right" src="docs/images/accounts-en-light.png" width="400" alt="Claude を展開し、仕事用と個人用のアカウントを表示したパネル">
</picture>

## QuotaBar の特長

- **パソコンにほとんど負荷をかけません。** Mac 版の CPU 使用率は平均 0.1% 未満、メモリ使用量は通常約 25 MB です。ツールのファイルが変化したときに動作し、ほかには 5 分ごとに軽い確認をするだけです。
- **ひと目で読めます。** ツールごとに 1 本のバーを表示し、最も余裕のない枠を名前付きで示します。
- **トークン使用量も確認できます。** Claude Code、Codex、Grok / Cursor、Kimi Code、WorkBuddy の今日、過去 7 日間、過去 30 日間のおおよそのトークン数を表示します。
- **仕事用も個人用もまとめて。** ツールをクリックすると、そのすべてのアカウントが表示されます。
- **設定は不要です。** サインイン済みのツールを自動で見つけ、それだけを表示します。見つからないものはメニューから追加できます。
- **ブラウザの Cookie は使いません。** 公式ツール自身のサインイン情報、コマンド、ファイルだけを使います。
- **どちらもネイティブアプリです。** macOS は Swift と AppKit、Windows は C# と WinForms で作られています。Electron は使っていません。Mac 版のダウンロードサイズは 1 MB です。
- **表示言語は英語と簡体字中国語です。** メニューから切り替えられます。

<br clear="right">

## インストール

### macOS

macOS 14 以降が必要です。Apple シリコンと Intel の両方に対応しています。

1. **[QuotaBar.dmg をダウンロード](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg)** し、QuotaBar を「アプリケーション」にドラッグします。
2. QuotaBar を開きます。まだ Apple の公証を受けていないため、初回は macOS にブロックされます。
3. **システム設定 → プライバシーとセキュリティ** を開き、**このまま開く** をクリックします。

### Windows

64 ビット版の Windows 10 または 11 が必要です。

1. **[QuotaBar-Setup.exe をダウンロード](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar-Setup.exe)** して実行します。管理者権限も .NET のインストールも不要です。
2. SmartScreen が表示されたら、**詳細情報 → 実行** をクリックします。インストーラーにはまだコード署名がありません。
3. アイコンが見つからない場合は、タスクバーの **^** をクリックし、QuotaBar を時計の横にドラッグします。

Windows 版は公開されたばかりです。サインイン情報の読み取りはサンプルデータでのみテストしており、実際のアカウントでは確認していません。[おかしな点があればお知らせください](https://github.com/rootSunc/QuotaBar/issues)。

### 使い方

アイコンをクリックするとパネルが開き、右クリックするとアカウントと設定のメニューが開きます。QuotaBar は初期設定でログイン時に起動します。メニューからオフにできます。

自分でビルドする場合は、[ソースからのビルド（英語）](docs/building.md)をご覧ください。

## 対応ツール

| ツール | 5 時間 | 日 | 週 | 月 | 複数アカウント |
|---|:-:|:-:|:-:|:-:|:-:|
| **Claude** | ● | | ● | | ✓ |
| **Codex** | ● | | ● | | ✓ |
| **Grok / Cursor** | | | ● | ● | ✓ |
| **Antigravity** | ● | | ● | | ✓ |
| **GitHub Copilot** | | | | ● | ✓ |
| **Windsurf** 🧪 | | ● | ● | ● | |
| **Kiro** 🧪 | | | | ● | |
| **Amp** 🧪 | | ● | | ● | |
| **Grok CLI** 🧪 | | | ● | ● | |
| **Kimi Code** 🧪 | ● | | ● | ● | |
| **WorkBuddy** 🧪 | | | | | |
| **GLM Coding Plan** 🧪 | ● | | ● | ● | ✓ |
| **OpenCode Go** 🧪 | ● | | ● | ● | |

表示される枠はプランによって異なります。[各数値の取得元（英語）](docs/providers.md)をご覧ください。

Cursor アプリは Grok Build に名称が変わり、新しいプランでは Grok と Cursor が週ごとの枠を共有します。そのため、1 つのツールとして表示します。

WorkBuddy のサインイン情報は暗号化されているため、現在はトークン使用量のみを表示し、残りの枠は表示できません。同系列の CodeBuddy CLI では枠も表示されます。

🧪 実際のサブスクリプションではまだ確認していません。お使いの方は、[数値が合っているかお知らせください](https://github.com/rootSunc/QuotaBar/issues)。

## プライバシー

- **テレメトリも、QuotaBar のサーバーも、アカウント登録もありません。**
- トークンは、それが属するサービスにのみ送信されます。QuotaBar がパスワードを見ることはありません。
- 保存するのは、使用率、リセット時刻、プラン名、アカウントの ID と名前だけです。2 つ目の Cursor アカウントを追加した場合、以前のトークンは macOS のキーチェーンまたは Windows の資格情報マネージャーに保管されます。
- トークン数は、パソコン上の Claude Code、Codex、Grok Bot、Kimi Code、WorkBuddy のログから集計します。ログには会話が含まれますが、QuotaBar が保存するのは日ごとの合計、各ログの読み取り位置、最後のリクエストの ID だけです。この機能はメニューからオフにでき、その際に集計結果も削除されます。
- Cursor については、枠の確認に使っているサインイン情報で、1 時間ごとに `cursor.com` にもトークン使用量を問い合わせます。
- 手動で追加した API キーは macOS のキーチェーンまたは Windows の資格情報マネージャーに保管され、公式サービスにのみ送信されます。
- 6 時間ごとに GitHub で最新バージョンを確認します。メニューからオフにできます。

QuotaBar のおかげで突然の上限到達を避けられたら、⭐ を付けていただけると、ほかの人にも見つけてもらいやすくなります。

## ライセンス

[MIT](LICENSE) © rootSunc.
