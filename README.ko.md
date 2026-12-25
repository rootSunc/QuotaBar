<div align="center">

# <img src="docs/images/icon.png" width="60" align="absmiddle" alt=""> QuotaKite

**macOS 메뉴 막대나 Windows 시스템 트레이에서 AI 코딩 도구의 사용 한도를 확인하세요.**

[![릴리스](https://img.shields.io/github/v/release/rootSunc/QuotaKite?style=flat-square&color=ff9429&label=)](https://github.com/rootSunc/QuotaKite/releases/latest)
[![macOS](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/macos.yml?branch=main&style=flat-square&label=macOS)](https://github.com/rootSunc/QuotaKite/actions/workflows/macos.yml)
[![Windows](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/windows.yml?branch=main&style=flat-square&label=Windows)](https://github.com/rootSunc/QuotaKite/actions/workflows/windows.yml)
[![MIT 라이선스](https://img.shields.io/badge/MIT-40d16b?style=flat-square)](LICENSE)

**[Mac용 다운로드](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg)** · **[Windows용 다운로드](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe)**

[English](README.md) | [简体中文](README.zh-CN.md) | [日本語](README.ja.md) | **한국어** | [Español](README.es.md)

두 플랫폼 모두 네이티브 앱 지원 · [원격 측정 및 브라우저 쿠키 접근 없음 · 가입 불필요](#개인정보-보호) · [오픈 소스](LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-ko-dark.png">
  <img src="docs/images/hero-ko-light.png" width="820" alt="Mac 메뉴 막대에 Antigravity 사용률 96%가 표시됩니다. 패널에서는 Codex 주간 한도의 85%를 사용했고 5시간 한도 초기화까지 41분 남았음을 확인할 수 있습니다.">
</picture>

</div>

## 주요 기능

- **사용 한도 비교.** 도구별 사용률과 초기화까지 남은 시간을 확인하세요.
- **업무용 계정과 개인 계정을 한곳에서 관리.** [지원 도구](#지원-도구)를 펼쳐 계정별 사용량을 비교하고 아이콘에 반영할 계정을 선택할 수 있습니다.
- **토큰 사용량 집계.** Claude Code, Codex, Grok / Cursor, Kimi Code, WorkBuddy의 오늘, 최근 7일, 최근 30일간 토큰 사용량 추정치를 비교하세요.
- **낮은 리소스 사용량.** Mac에서 메모리는 보통 약 25 MB를 사용하며 평균 CPU 사용률은 0.1% 미만입니다.

<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/accounts-en-dark.png">
  <img src="docs/images/accounts-en-light.png" width="400" alt="macOS에서 Claude 업무용 계정과 개인 계정의 5시간 한도와 주간 한도를 비교하는 모습.">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/windows-en-dark.png">
  <img src="docs/images/windows-en-light.png" width="400" alt="Windows의 최근 14일간 토큰 사용량 그래프와 업데이트 유무에 따른 트레이 아이콘.">
</picture>
<br>
<sub>macOS 계정별 한도 · Windows 토큰 사용량 및 트레이 아이콘</sub>
</p>

## 지원 도구

| 도구 | 한도 주기 | 여러 계정 |
|---|---|:---:|
| <img src="macos/Sources/QuotaKite/ProviderIcons/claude.png" width="20" align="absmiddle" alt="">&nbsp;**Claude** | 5시간 · 주간 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openai.png" width="20" align="absmiddle" alt="">&nbsp;**Codex** | 5시간 · 주간 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/cursor.png" width="20" align="absmiddle" alt="">&nbsp;**Grok / Cursor** | 주간 · 월간 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/antigravity.png" width="20" align="absmiddle" alt="">&nbsp;**Antigravity** | 5시간 · 주간 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/copilot.png" width="20" align="absmiddle" alt="">&nbsp;**GitHub Copilot** | 월간 | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/windsurf.png" width="20" align="absmiddle" alt="">&nbsp;**Windsurf**<sup>†</sup> | 일간 · 주간 · 월간 | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kiro.png" width="20" align="absmiddle" alt="">&nbsp;**Kiro**<sup>†</sup> | 월간 | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/amp.png" width="20" align="absmiddle" alt="">&nbsp;**Amp**<sup>†</sup> | 일간 · 월간 | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/grok.png" width="20" align="absmiddle" alt="">&nbsp;**Grok CLI**<sup>†</sup> | 주간 · 월간 | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kimi.png" width="20" align="absmiddle" alt="">&nbsp;**Kimi Code**<sup>†</sup> | 5시간 · 주간 · 월간 | API 키 |
| <img src="macos/Sources/QuotaKite/ProviderIcons/workBuddy.png" width="20" align="absmiddle" alt="">&nbsp;**WorkBuddy**<sup>†</sup> | 토큰 사용량만 표시 | 중국 / 글로벌 |
| <img src="macos/Sources/QuotaKite/ProviderIcons/glm.png" width="20" align="absmiddle" alt="">&nbsp;**GLM Coding Plan**<sup>†</sup> | 5시간 · 주간 · 월간 | API 키 |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openCodeGo.png" width="20" align="absmiddle" alt="">&nbsp;**OpenCode Go**<sup>†</sup> | 5시간 · 주간 · 월간 | API 키 |

표시되는 한도는 요금제에 따라 다릅니다. 도구별 데이터 출처는 [macOS](macos/Sources/QuotaKite/Providers)와 [Windows](windows/src/QuotaKite.Core/Providers) 소스 코드에서 확인할 수 있습니다.

† 표시가 있는 도구는 샘플 데이터로만 테스트했습니다. 사용 중이라면 [실제 구독의 수치와 일치하는지 알려 주세요](https://github.com/rootSunc/QuotaKite/issues).

새 요금제에서는 Grok과 Cursor가 주간 한도를 공유하므로 한 항목으로 표시합니다. Cursor 앱의 현재 이름은 Grok Build입니다.

WorkBuddy는 로그인 정보가 암호화되어 있어 현재 토큰 사용량만 표시합니다. 같은 계열의 CodeBuddy CLI에서는 한도도 확인할 수 있습니다.

## 설치

**QuotaBar에서 업그레이드하려면** 기존 앱에서 Claude Code 실시간 데이터 연결을 사용 중이라면 해제하고, 로그인 시 실행을 끈 뒤 앱을 종료하세요. QuotaKite를 설치한 후 필요에 따라 두 기능을 다시 켜세요. QuotaKite는 기존 설정과 계정을 인식하면 원래 위치에서 그대로 사용합니다.

### macOS

macOS 14 이상이 필요하며 Apple Silicon과 Intel을 모두 지원합니다.

1. **[QuotaKite.dmg를 다운로드](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg)** 하고 QuotaKite를 응용 프로그램 폴더로 드래그합니다.
2. QuotaKite를 엽니다. 아직 Apple의 공증을 받지 않아 처음에는 macOS가 실행을 차단합니다.
3. **시스템 설정 → 개인정보 보호 및 보안**에서 **그래도 열기**(Open Anyway)를 클릭합니다.

### Windows

64비트 Windows 10 또는 11이 필요합니다.

1. **[QuotaKite-Setup.exe를 다운로드](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe)** 하여 실행합니다. 관리자 권한이나 .NET 설치는 필요하지 않습니다.
2. SmartScreen이 나타나면 **추가 정보 → 실행**을 클릭합니다. 설치 프로그램에는 아직 코드 서명이 없습니다.
3. 아이콘이 보이지 않으면 작업 표시줄의 **^** 를 클릭하고 QuotaKite를 시계 옆으로 드래그합니다.

Windows 버전은 나온 지 얼마 되지 않았습니다. 로그인 정보를 읽는 기능은 실제 계정이 아닌 샘플 데이터로만 테스트했으니, [이상한 점이 있으면 알려 주세요](https://github.com/rootSunc/QuotaKite/issues).

<details>
<summary>소스에서 빌드하기</summary>

저장소 루트에서 운영 체제에 맞는 명령을 실행하세요.

- **macOS** (Xcode 16 이상) `make -C macos build`
- **Windows** (.NET 10 SDK 이상) `dotnet build windows/src/QuotaKite`

</details>

## 사용법

**아이콘을 클릭**하면 패널이 열립니다. 막대는 한도에 가장 가까운 도구를 최대 4개까지 보여 줍니다. 도구 이름을 클릭하면 계정별 내역이, 새로고침 버튼 옆의 **막대그래프**를 클릭하면 최근 14일간의 토큰 사용량이 표시됩니다.

**아이콘을 마우스 오른쪽 버튼으로 클릭**하면 표시할 계정을 선택하거나 **Add Tool or Account**로 도구와 계정을 추가할 수 있습니다. **Language / 语言** 메뉴에서 영어와 중국어 간체를 전환할 수 있습니다. 로그인 시 실행(**Launch at Login**)은 기본으로 켜져 있습니다.

사용률이 80%에 도달하면 **주황색**, 95%가 되면 **빨간색**으로 바뀝니다. **보라색**은 한도가 남은 상태에서 곧 초기화됨을, **초록색 0%** 는 아직 사용하지 않았거나 방금 초기화되었음을 뜻합니다. **파란 점**은 새 버전이 있다는 표시입니다. *Not started*는 처음 사용할 때부터 시간이 계산된다는 뜻입니다.

## 개인정보 보호

- **원격 측정도, QuotaKite 서버도, 계정 가입도 없습니다.**
- 공식 도구의 로그인 정보, 명령, 파일로 사용량을 확인합니다. 브라우저 쿠키는 읽지 않습니다.
- 토큰은 해당 서비스에만 전송됩니다. QuotaKite는 비밀번호를 절대 보지 않습니다.
- 사용률, 초기화 시각, 요금제 이름, 계정 ID와 이름만 저장합니다. 두 번째 Cursor 계정을 추가하면 이전 토큰은 macOS 키체인이나 Windows 자격 증명 관리자에 보관됩니다.
- 토큰 수는 컴퓨터에 있는 Claude Code, Codex, Grok Bot, Kimi Code, WorkBuddy 로그에서 집계합니다. 로그에는 대화 내용이 들어 있지만 QuotaKite는 일별 합계, 각 로그에서 읽은 위치, 마지막 요청의 ID만 저장합니다. 메뉴에서 이 기능을 끌 수 있으며, 끄면 집계한 합계도 삭제됩니다.
- Cursor의 경우 한도 확인에 이미 쓰고 있는 로그인 정보로 한 시간마다 `cursor.com`에도 토큰 사용량을 조회합니다.
- 직접 추가한 API 키는 macOS 키체인이나 Windows 자격 증명 관리자에 보관되며 공식 서비스에만 전송됩니다.
- 6시간마다 GitHub에서 최신 버전을 확인합니다. 메뉴에서 끌 수 있습니다.

QuotaKite 덕분에 갑작스러운 한도 초과를 피했다면 ⭐를 눌러 주세요. 다른 사람들이 찾는 데 도움이 됩니다.

## 라이선스

[MIT](LICENSE) © rootSunc.
