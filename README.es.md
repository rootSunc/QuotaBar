<div align="center">

# <img src="docs/images/icon.png" width="60" align="absmiddle" alt=""> QuotaKite

**Una aplicación ligera para consultar las cuotas de Claude Code, Codex, Cursor y más.**

[![Versión](https://img.shields.io/github/v/release/rootSunc/QuotaKite?style=flat-square&color=ff9429&label=)](https://github.com/rootSunc/QuotaKite/releases/latest)
[![macOS](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/macos.yml?branch=main&style=flat-square&label=macOS)](https://github.com/rootSunc/QuotaKite/actions/workflows/macos.yml)
[![Windows](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/windows.yml?branch=main&style=flat-square&label=Windows)](https://github.com/rootSunc/QuotaKite/actions/workflows/windows.yml)
[![Licencia MIT](https://img.shields.io/badge/MIT-40d16b?style=flat-square)](LICENSE)

**[Descargar para Mac (.dmg)](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg)** · **[Descargar para Windows (.exe)](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe)**

[English](README.md) | [简体中文](README.zh-CN.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | **Español**

<picture>
  <source media="(prefers-reduced-motion: reduce) and (prefers-color-scheme: dark)" srcset="docs/images/hero-es-dark.png">
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/hero-es-light.png">
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-es-dark.gif">
  <img src="docs/images/hero-es-light.gif" width="820" alt="QuotaKite muestra las cuotas y los tiempos de reinicio, despliega dos cuentas de Claude y abre el gráfico de consumo de tokens de los últimos 14 días.">
</picture>

</div>

## Funciones principales

- **Bajo consumo de recursos** — Ambas aplicaciones son nativas y consultan las cuentas inactivas con menos frecuencia. En nuestra prueba, la versión para Mac usó **unos 15 MB** en reposo.[^memory]
- **Avisos de uso** — El consumo se marca en naranja al llegar al 80 % y en rojo al 95 %. El morado indica que aún queda cuota y se reiniciará pronto.
- **Varias cuentas** — Haz clic en una herramienta para comparar las cuotas y las horas de reinicio de tus cuentas personales y de trabajo.
- **Consumo de tokens** — Haz clic en el gráfico de barras para ver la tendencia de los últimos 14 días y el consumo estimado de hoy y de los últimos 7 y 30 días.

[^memory]: Probamos QuotaKite v0.5.0 en un Mac con Apple M5 Pro y macOS 27.2.1, con dos cuentas de prueba y 1.000 registros de sesión simulados. Con el panel cerrado y el acceso a la red desactivado, la mediana del uso de memoria durante 60 segundos fue de 14,7 MB.

<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/accounts-en-dark.png">
  <img src="docs/images/accounts-en-light.png" width="400" alt="Cuentas de trabajo y personal de Claude en macOS, con cuotas de 5 horas y semanales por separado.">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/windows-en-dark.png">
  <img src="docs/images/windows-en-light.png" width="400" alt="Consumo de tokens en Windows con un gráfico de 14 días y totales por herramienta de hoy y de los últimos 7 y 30 días.">
</picture>
<br>
<sub>Cuotas por cuenta · Consumo de tokens por herramienta</sub>
</p>

## Instalación

- **macOS 14 o posterior** (Apple silicon o Intel) — Abre [QuotaKite.dmg](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg) y arrastra QuotaKite a Aplicaciones.
- **Windows 10 u 11** (64 bits) — Ejecuta [QuotaKite-Setup.exe](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe). No necesitas permisos de administrador ni instalar .NET por separado.

Abre QuotaKite desde la barra de menús o la bandeja del sistema. Si falta alguna herramienta, añádela desde **••• → Add Tool or Account**.

<details>
<summary>Avisos al abrir la aplicación por primera vez</summary>

- **macOS** — La aplicación aún no está certificada por Apple. Si se bloquea, ve a **Ajustes del Sistema → Privacidad y seguridad → Abrir igualmente**.
- **Windows** — El instalador no está firmado. Si aparece SmartScreen, selecciona **Más información → Ejecutar de todas formas**.

</details>

<details>
<summary>Compilar desde el código fuente</summary>

- **macOS** (Xcode 16 o posterior) `make -C macos build`
- **Windows** (SDK de .NET 10 o posterior) `dotnet build windows/src/QuotaKite`

</details>

## Herramientas compatibles

| Herramienta | Cuotas | Varias cuentas | Tokens |
|---|---|:---:|:---:|
| <img src="macos/Sources/QuotaKite/ProviderIcons/claude.png" width="20" align="absmiddle" alt="">&nbsp;**Claude** | 5 horas · Semanal | ✓ | Claude Code |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openai.png" width="20" align="absmiddle" alt="">&nbsp;**Codex** | 5 horas · Semanal | ✓ | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/cursor.png" width="20" align="absmiddle" alt="">&nbsp;**Grok / Cursor** | Semanal · Mensual | ✓ | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/antigravity.png" width="20" align="absmiddle" alt="">&nbsp;**Antigravity** | 5 horas · Semanal | ✓ | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/copilot.png" width="20" align="absmiddle" alt="">&nbsp;**GitHub Copilot** | Mensual | ✓ | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/windsurf.png" width="20" align="absmiddle" alt="">&nbsp;**Windsurf**<sup>†</sup> | Diaria · Semanal · Mensual | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kiro.png" width="20" align="absmiddle" alt="">&nbsp;**Kiro**<sup>†</sup> | Mensual | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/amp.png" width="20" align="absmiddle" alt="">&nbsp;**Amp**<sup>†</sup> | Diaria · Mensual | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/grok.png" width="20" align="absmiddle" alt="">&nbsp;**Grok CLI**<sup>†</sup> | Semanal · Mensual | — | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kimi.png" width="20" align="absmiddle" alt="">&nbsp;**Kimi Code**<sup>†</sup> | 5 horas · Semanal · Mensual | Claves de API | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/workBuddy.png" width="20" align="absmiddle" alt="">&nbsp;**WorkBuddy**<sup>†</sup> | Solo CodeBuddy CLI | China / Global | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/glm.png" width="20" align="absmiddle" alt="">&nbsp;**GLM Coding Plan**<sup>†</sup> | 5 horas · Semanal · Mensual | Claves de API | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openCodeGo.png" width="20" align="absmiddle" alt="">&nbsp;**OpenCode Go**<sup>†</sup> | 5 horas · Semanal · Mensual | Claves de API | — |

Las cuotas dependen del plan. En los planes más recientes, Grok y Cursor comparten la cuota semanal.

† Las herramientas marcadas y la detección de sesiones en Windows solo se han probado con datos de ejemplo.

## Privacidad

QuotaKite usa las sesiones abiertas en tus herramientas. No requiere registro, no recopila telemetría ni lee contraseñas o cookies del navegador.

Las claves de API se guardan en el llavero de macOS o en el Administrador de credenciales de Windows. Las credenciales solo se envían al proveedor correspondiente.

## Licencia

[MIT](LICENSE) © rootSunc.
