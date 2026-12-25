<div align="center">

<img src="docs/images/icon.png" width="96" alt="">

# QuotaBar

**모든 AI 코딩 도구의 사용 한도를 macOS 메뉴 막대나 Windows 트레이에서 확인하세요.**<br>
곧 바닥날 한도와 쓰지 못한 채 초기화될 한도를 한눈에 볼 수 있습니다.<br>
있는지도 잊을 만큼 가볍습니다. Mac에서 메모리 약 30 MB, CPU 0.1% 정도만 사용합니다.

[![릴리스](https://img.shields.io/github/v/release/rootSunc/QuotaBar?style=flat-square&color=ff9429)](https://github.com/rootSunc/QuotaBar/releases/latest)
[![macOS](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaBar/macos.yml?branch=main&style=flat-square&label=macOS)](https://github.com/rootSunc/QuotaBar/actions/workflows/macos.yml)
[![Windows](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaBar/windows.yml?branch=main&style=flat-square&label=Windows)](https://github.com/rootSunc/QuotaBar/actions/workflows/windows.yml)
[![MIT 라이선스](https://img.shields.io/badge/license-MIT-40d16b?style=flat-square)](LICENSE)

**[Mac용 다운로드](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg)** · **[Windows용 다운로드](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar-Setup.exe)** · [지원 도구](#지원-도구) · [개인정보 보호](#개인정보-보호)

[English](README.md) | [简体中文](README.zh-CN.md) | [日本語](README.ja.md) | **한국어** | [Español](README.es.md)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-en-dark.png">
  <img src="docs/images/hero-en-light.png" width="820" alt="샘플 데이터를 표시한 QuotaBar 메뉴 막대 항목과 패널: Claude 65%, Codex 85%, Grok / Cursor 70%, Antigravity 96%, Kimi Code 58%, WorkBuddy 오늘 1.4M 토큰">
</picture>

</div>

작업 도중에 한도에 걸렸는데, 돈을 내고 있는 다른 요금제는 절반도 못 쓰고 초기화된 적이 있나요? QuotaBar는 모든 요금제의 사용량과 초기화 시각을 한곳에 보여 주므로 다음에 어떤 도구를 쓸지 바로 알 수 있습니다.

## 표시 내용

| | | |
|---|---|---|
| 🟠 | **부족** | 80% 이상 사용했습니다. 95%가 되면 빨간색으로 바뀝니다. |
| 🟣 | **곧 초기화** | 한도가 남아 있지만 사용할 시간이 얼마 남지 않았습니다. |
| 🟢 | **0%** | 사용하지 않았거나 방금 초기화되었습니다. *Not started*는 처음 사용할 때부터 시간이 계산된다는 뜻입니다. |
| 🔵 | **파란 점** | QuotaBar 새 버전을 다운로드할 수 있습니다. |

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/accounts-en-dark.png">
  <img align="right" src="docs/images/accounts-en-light.png" width="400" alt="Claude를 펼쳐 업무용 계정과 개인 계정을 표시한 패널">
</picture>

## QuotaBar를 쓰는 이유

- **컴퓨터에 거의 부담을 주지 않습니다.** Mac에서 평균 CPU 사용률은 0.1% 미만이고 메모리는 보통 약 30 MB를 사용합니다. 도구의 파일이 바뀔 때 동작하고, 그 외에는 5분마다 가볍게 확인합니다.
- **한눈에 읽힙니다.** 도구마다 막대 하나를 표시하고, 가장 빠듯한 한도를 이름과 함께 보여 줍니다.
- **토큰 사용량도 보여 줍니다.** Claude Code, Codex, Grok / Cursor, Kimi Code, WorkBuddy가 오늘, 최근 7일, 최근 30일 동안 사용한 대략적인 토큰 수를 확인할 수 있습니다.
- **업무용과 개인 계정을 함께 봅니다.** 도구를 클릭하면 모든 계정이 표시됩니다.
- **설정할 것이 없습니다.** 이미 로그인한 도구를 찾아 그것만 표시합니다. 찾지 못한 도구는 메뉴에서 추가할 수 있습니다.
- **브라우저 쿠키를 쓰지 않습니다.** 공식 도구의 로그인 정보, 명령, 파일만 사용합니다.
- **두 플랫폼 모두 네이티브 앱입니다.** macOS는 Swift와 AppKit, Windows는 C#과 WinForms로 만들었습니다. Electron은 사용하지 않습니다. Mac 앱의 다운로드 크기는 1 MB입니다.
- **앱은 영어와 중국어 간체를 지원합니다.** 메뉴에서 전환할 수 있습니다.

<br clear="right">

## 설치

### macOS

macOS 14 이상이 필요하며 Apple Silicon과 Intel을 모두 지원합니다.

1. **[QuotaBar.dmg를 다운로드](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg)** 하고 QuotaBar를 응용 프로그램 폴더로 드래그합니다.
2. QuotaBar를 엽니다. 아직 Apple의 공증을 받지 않아 처음에는 macOS가 실행을 차단합니다.
3. **시스템 설정 → 개인정보 보호 및 보안**에서 **그래도 열기**(Open Anyway)를 클릭합니다.

### Windows

64비트 Windows 10 또는 11이 필요합니다.

1. **[QuotaBar-Setup.exe를 다운로드](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar-Setup.exe)** 하여 실행합니다. 관리자 권한이나 .NET 설치는 필요하지 않습니다.
2. SmartScreen이 나타나면 **추가 정보 → 실행**을 클릭합니다. 설치 프로그램에는 아직 코드 서명이 없습니다.
3. 아이콘이 보이지 않으면 작업 표시줄의 **^** 를 클릭하고 QuotaBar를 시계 옆으로 드래그합니다.

Windows 버전은 나온 지 얼마 되지 않았습니다. 로그인 정보를 읽는 기능은 실제 계정이 아닌 샘플 데이터로만 테스트했으니, [이상한 점이 있으면 알려 주세요](https://github.com/rootSunc/QuotaBar/issues).

### 사용법

아이콘을 클릭하면 패널이 열리고, 마우스 오른쪽 버튼으로 클릭하면 계정과 설정 메뉴가 열립니다. QuotaBar는 기본적으로 로그인할 때 실행되며 메뉴에서 끌 수 있습니다.

직접 빌드하려면 [소스에서 빌드하기(영어)](docs/building.md)를 참고하세요.

## 지원 도구

| 도구 | 5시간 | 일간 | 주간 | 월간 | 여러 계정 |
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

표시되는 한도는 요금제에 따라 다릅니다. [각 수치의 출처(영어)](docs/providers.md)를 확인하세요.

Cursor 앱의 이름은 이제 Grok Build이며, 새 요금제에서는 Grok과 Cursor가 주간 한도 하나를 함께 씁니다. 그래서 하나의 도구로 표시합니다.

WorkBuddy의 로그인 정보는 암호화되어 있어 현재는 토큰 사용량만 표시되고 남은 한도는 볼 수 없습니다. 같은 계열인 CodeBuddy CLI는 한도도 표시합니다.

🧪 아직 실제 구독으로 확인하지 않았습니다. 구독 중이라면 [수치가 맞는지 알려 주세요](https://github.com/rootSunc/QuotaBar/issues).

## 개인정보 보호

- **원격 측정도, QuotaBar 서버도, 계정 가입도 없습니다.**
- 토큰은 해당 서비스에만 전송됩니다. QuotaBar는 비밀번호를 절대 보지 않습니다.
- 사용률, 초기화 시각, 요금제 이름, 계정 ID와 이름만 저장합니다. 두 번째 Cursor 계정을 추가하면 이전 토큰은 macOS 키체인이나 Windows 자격 증명 관리자에 보관됩니다.
- 토큰 수는 컴퓨터에 있는 Claude Code, Codex, Grok Bot, Kimi Code, WorkBuddy 로그에서 집계합니다. 로그에는 대화 내용이 들어 있지만 QuotaBar는 일별 합계, 각 로그에서 읽은 위치, 마지막 요청의 ID만 저장합니다. 메뉴에서 이 기능을 끌 수 있으며, 끄면 집계한 합계도 삭제됩니다.
- Cursor의 경우 한도 확인에 이미 쓰고 있는 로그인 정보로 한 시간마다 `cursor.com`에도 토큰 사용량을 조회합니다.
- 직접 추가한 API 키는 macOS 키체인이나 Windows 자격 증명 관리자에 보관되며 공식 서비스에만 전송됩니다.
- 6시간마다 GitHub에서 최신 버전을 확인합니다. 메뉴에서 끌 수 있습니다.

QuotaBar 덕분에 갑작스러운 한도 초과를 피했다면 ⭐를 눌러 주세요. 다른 사람들이 찾는 데 도움이 됩니다.

## 라이선스

[MIT](LICENSE) © rootSunc.
