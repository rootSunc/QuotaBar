<div align="center">

# <img src="docs/images/icon.png" width="60" align="absmiddle" alt=""> QuotaKite

**Claude Code, Codex, Cursor 등의 사용 한도를 한눈에 보여 주는 가벼운 앱**

[![릴리스](https://img.shields.io/github/v/release/rootSunc/QuotaKite?style=flat-square&color=ff9429&label=)](https://github.com/rootSunc/QuotaKite/releases/latest)
[![macOS](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/macos.yml?branch=main&style=flat-square&label=macOS)](https://github.com/rootSunc/QuotaKite/actions/workflows/macos.yml)
[![Windows](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/windows.yml?branch=main&style=flat-square&label=Windows)](https://github.com/rootSunc/QuotaKite/actions/workflows/windows.yml)
[![MIT 라이선스](https://img.shields.io/badge/MIT-40d16b?style=flat-square)](LICENSE)

**[Mac용 다운로드 (.dmg)](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg)** · **[Windows용 다운로드 (.exe)](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe)**

[English](README.md) | [简体中文](README.zh-CN.md) | [日本語](README.ja.md) | **한국어** | [Español](README.es.md)

<picture>
  <source media="(prefers-reduced-motion: reduce) and (prefers-color-scheme: dark)" srcset="docs/images/hero-ko-dark.png">
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/hero-ko-light.png">
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-ko-dark.gif">
  <img src="docs/images/hero-ko-light.gif" width="820" alt="QuotaKite에서 도구별 사용 한도와 초기화 시간을 확인하고 Claude 계정 두 개를 펼친 뒤 최근 14일간의 토큰 사용량 그래프를 엽니다.">
</picture>

</div>

## 주요 기능

- **낮은 리소스 사용량** — 두 플랫폼 모두 네이티브 앱으로 동작하며 사용하지 않는 계정은 갱신 주기를 늘립니다. Mac에서 측정한 대기 중 메모리 사용량은 **약 15 MB**였습니다.[^memory]
- **한도 표시** — 사용률이 80%에 도달하면 주황색, 95%에 도달하면 빨간색으로 표시됩니다. 보라색은 한도가 남아 있지만 곧 초기화된다는 뜻입니다.
- **여러 계정 비교** — 도구 이름을 클릭하면 업무용 계정과 개인 계정의 사용 한도와 초기화 시간을 비교할 수 있습니다.
- **토큰 사용 추이** — 막대그래프를 클릭하면 최근 14일간의 추이와 오늘, 최근 7일, 최근 30일의 예상 토큰 사용량을 볼 수 있습니다.

[^memory]: Apple M5 Pro가 탑재된 Mac(macOS 27.2.1)에서 QuotaKite v0.5.0을 테스트했습니다. 테스트 계정 2개와 모의 세션 로그 1,000개를 사용했습니다. 패널을 열지 않고 네트워크 연결을 차단한 상태에서 60초간 측정한 메모리 사용량의 중앙값은 14.7 MB였습니다.

<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/accounts-en-dark.png">
  <img src="docs/images/accounts-en-light.png" width="400" alt="macOS에서 Claude 업무용 계정과 개인 계정의 5시간 한도와 주간 한도를 비교하는 모습.">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/windows-en-dark.png">
  <img src="docs/images/windows-en-light.png" width="400" alt="Windows에서 최근 14일간의 토큰 사용량 그래프와 도구별 오늘, 최근 7일, 최근 30일 합계를 보여 주는 화면.">
</picture>
<br>
<sub>계정별 사용 한도 · 도구별 토큰 사용량</sub>
</p>

## 설치

- **macOS 14 이상**(Apple Silicon 또는 Intel)에서 [QuotaKite.dmg](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg) 파일을 열고 QuotaKite를 응용 프로그램 폴더로 드래그하세요.
- **Windows 10 또는 11**(64비트)에서 [QuotaKite-Setup.exe](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe) 파일을 실행하세요. 관리자 권한이나 별도의 .NET 설치는 필요 없습니다.

메뉴 막대나 시스템 트레이에서 QuotaKite를 여세요. 도구가 보이지 않으면 **••• → Add Tool or Account**에서 추가하세요.

<details>
<summary>처음 실행할 때 경고가 표시되는 경우</summary>

- **macOS** — 아직 Apple 공증을 받지 않은 앱입니다. 실행이 차단되면 **시스템 설정 → 개인정보 보호 및 보안 → 그래도 열기**를 선택하세요.
- **Windows** — 설치 프로그램에 코드 서명이 없습니다. SmartScreen이 표시되면 **추가 정보 → 실행**을 선택하세요.

</details>

<details>
<summary>소스에서 빌드하기</summary>

- **macOS** (Xcode 16 이상) `make -C macos build`
- **Windows** (.NET 10 SDK 이상) `dotnet build windows/src/QuotaKite`

</details>

## 지원 도구

| 도구 | 사용 한도 | 여러 계정 | 토큰 사용량 |
|---|---|:---:|:---:|
| <img src="macos/Sources/QuotaKite/ProviderIcons/claude.png" width="20" align="absmiddle" alt="">&nbsp;**Claude** | 5시간 · 주간 | ✓ | Claude Code |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openai.png" width="20" align="absmiddle" alt="">&nbsp;**Codex** | 5시간 · 주간 | ✓ | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/cursor.png" width="20" align="absmiddle" alt="">&nbsp;**Grok / Cursor** | 주간 · 월간 | ✓ | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/antigravity.png" width="20" align="absmiddle" alt="">&nbsp;**Antigravity** | 5시간 · 주간 | ✓ | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/copilot.png" width="20" align="absmiddle" alt="">&nbsp;**GitHub Copilot** | 월간 | ✓ | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/windsurf.png" width="20" align="absmiddle" alt="">&nbsp;**Windsurf**<sup>†</sup> | 일간 · 주간 · 월간 | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kiro.png" width="20" align="absmiddle" alt="">&nbsp;**Kiro**<sup>†</sup> | 월간 | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/amp.png" width="20" align="absmiddle" alt="">&nbsp;**Amp**<sup>†</sup> | 일간 · 월간 | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/grok.png" width="20" align="absmiddle" alt="">&nbsp;**Grok CLI**<sup>†</sup> | 주간 · 월간 | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kimi.png" width="20" align="absmiddle" alt="">&nbsp;**Kimi Code**<sup>†</sup> | 5시간 · 주간 · 월간 | API 키 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/workBuddy.png" width="20" align="absmiddle" alt="">&nbsp;**WorkBuddy**<sup>†</sup> | CodeBuddy CLI만 지원 | 중국 / 글로벌 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/glm.png" width="20" align="absmiddle" alt="">&nbsp;**GLM Coding Plan**<sup>†</sup> | 5시간 · 주간 · 월간 | API 키 | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openCodeGo.png" width="20" align="absmiddle" alt="">&nbsp;**OpenCode Go**<sup>†</sup> | 5시간 · 주간 · 월간 | API 키 | — |

사용 한도는 요금제에 따라 다릅니다. 새 요금제에서는 Grok과 Cursor가 주간 한도를 공유합니다.

† 표시가 있는 도구와 Windows 로그인 감지 기능은 샘플 데이터로만 테스트했습니다.

## 개인정보 보호

QuotaKite는 각 도구의 기존 로그인 정보를 사용합니다. 별도 가입이 필요 없으며 원격 측정 데이터를 수집하거나 비밀번호와 브라우저 쿠키를 읽지 않습니다.

API 키는 macOS 키체인 또는 Windows 자격 증명 관리자에 저장합니다. 인증 정보는 해당 서비스로만 전송합니다.

## 라이선스

[MIT](LICENSE) © rootSunc.
