<div align="center">

<img src="docs/images/icon.png" width="96" alt="">

# QuotaBar

**Todas tus cuotas de programación con IA, en la barra de menús de macOS o en la bandeja de Windows.**<br>
Descubre cuáles se están agotando y cuáles están a punto de desperdiciarse.<br>
Tan ligera que te olvidas de ella: en un Mac, unos 30 MB de memoria y un 0,1 % de CPU.

[![Versión](https://img.shields.io/github/v/release/rootSunc/QuotaBar?style=flat-square&color=ff9429)](https://github.com/rootSunc/QuotaBar/releases/latest)
[![macOS](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaBar/macos.yml?branch=main&style=flat-square&label=macOS)](https://github.com/rootSunc/QuotaBar/actions/workflows/macos.yml)
[![Windows](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaBar/windows.yml?branch=main&style=flat-square&label=Windows)](https://github.com/rootSunc/QuotaBar/actions/workflows/windows.yml)
[![Licencia MIT](https://img.shields.io/badge/license-MIT-40d16b?style=flat-square)](LICENSE)

**[Descargar para Mac](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg)** · **[Descargar para Windows](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar-Setup.exe)** · [Herramientas compatibles](#herramientas-compatibles) · [Privacidad](#privacidad)

[English](README.md) | [简体中文](README.zh-CN.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | **Español**

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-en-dark.png">
  <img src="docs/images/hero-en-light.png" width="820" alt="El icono de la barra de menús y el panel de QuotaBar con datos de ejemplo: Claude 65 %, Codex 85 %, Grok / Cursor 70 %, Antigravity 96 %, Kimi Code 58 %, WorkBuddy 1,4 M de tokens hoy">
</picture>

</div>

¿Has llegado a un límite en mitad de una tarea mientras otro plan que pagas se reiniciaba a medio usar? QuotaBar muestra juntos el uso y la hora de reinicio de todos tus planes, para que sepas qué herramienta usar a continuación.

## Qué verás

| | | |
|---|---|---|
| 🟠 | **Queda poco** | Has usado el 80 % o más. Se vuelve rojo al 95 %. |
| 🟣 | **Se reinicia pronto** | Aún te queda cuota, pero poco tiempo para usarla. |
| 🟢 | **0 %** | Sin usar o recién reiniciada. *Not started* significa que el tiempo empieza a contar con el primer uso. |
| 🔵 | **Punto azul** | Hay una nueva versión de QuotaBar lista para descargar. |

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/accounts-en-dark.png">
  <img align="right" src="docs/images/accounts-en-light.png" width="400" alt="El panel con Claude desplegado, que muestra una cuenta de trabajo y otra personal">
</picture>

## Por qué QuotaBar

- **Apenas consume recursos.** En un Mac usa de media menos del 0,1 % de CPU y normalmente unos 30 MB de memoria. Se activa cuando cambian los archivos de una herramienta y hace una comprobación ligera cada 5 minutos.
- **Se lee de un vistazo.** Una barra por herramienta y el nombre de la cuota más ajustada.
- **También muestra el uso de tokens.** Cuántos tokens, aproximadamente, han usado Claude Code, Codex, Grok / Cursor, Kimi Code y WorkBuddy hoy y en los últimos 7 y 30 días.
- **Trabajo y personal, juntos.** Haz clic en una herramienta para ver todas sus cuentas.
- **Nada que configurar.** Encuentra las herramientas en las que ya has iniciado sesión y muestra solo esas. Si falta alguna, añádela desde el menú.
- **Sin cookies del navegador.** Usa solo los inicios de sesión, comandos y archivos de las herramientas oficiales.
- **Nativa en ambos sistemas.** Swift y AppKit en macOS, C# y WinForms en Windows. Sin Electron. La app para Mac es una descarga de 1 MB.
- **Interfaz en inglés y chino simplificado.** Cambia de idioma desde el menú.

<br clear="right">

## Instalación

### macOS

Requiere macOS 14 o posterior, con Apple silicon o Intel.

1. **[Descarga QuotaBar.dmg](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar.dmg)** y arrastra QuotaBar a Aplicaciones.
2. Abre QuotaBar. macOS la bloqueará la primera vez, porque Apple aún no ha certificado la app.
3. Ve a **Ajustes del Sistema → Privacidad y seguridad** y haz clic en **Abrir igualmente**.

### Windows

Requiere Windows 10 u 11 de 64 bits.

1. **[Descarga QuotaBar-Setup.exe](https://github.com/rootSunc/QuotaBar/releases/latest/download/QuotaBar-Setup.exe)** y ejecútalo. No necesitas permisos de administrador ni instalar .NET.
2. Si aparece SmartScreen, haz clic en **Más información → Ejecutar de todas formas**. El instalador aún no tiene firma de código.
3. Si no ves el icono, haz clic en **^** en la barra de tareas y arrastra QuotaBar junto al reloj.

La versión para Windows es nueva. La lectura de los inicios de sesión se probó con datos de ejemplo, no con cuentas reales, así que [avísanos si algo no cuadra](https://github.com/rootSunc/QuotaBar/issues).

### Uso

Haz clic en el icono para abrir el panel, o clic derecho para ver las cuentas y los ajustes. QuotaBar se abre al iniciar sesión de forma predeterminada; puedes desactivarlo en el menú.

Para compilarla tú mismo, consulta [Compilar desde el código fuente (en inglés)](docs/building.md).

## Herramientas compatibles

| Herramienta | 5 horas | Diaria | Semanal | Mensual | Varias cuentas |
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

Las cuotas que aparecen dependen de tu plan. [Consulta de dónde sale cada número (en inglés).](docs/providers.md)

La app Cursor ahora se llama Grok Build y, en los planes más recientes, Grok y Cursor comparten una cuota semanal, por lo que aparecen como una sola herramienta.

El inicio de sesión de WorkBuddy está cifrado, así que por ahora verás su uso de tokens, pero no la cuota restante. CodeBuddy CLI, de la misma familia, sí muestra una cuota.

🧪 Aún sin comprobar con una suscripción real. Si tienes una, [cuéntanos si los números coinciden](https://github.com/rootSunc/QuotaBar/issues).

## Privacidad

- **Sin telemetría, sin servidor de QuotaBar y sin cuenta.**
- Tus tokens se envían solo al servicio al que pertenecen. QuotaBar nunca ve tus contraseñas.
- Solo guarda porcentajes, horas de reinicio, nombres de planes, e identificadores y nombres de cuentas. Si añades una segunda cuenta de Cursor, el token anterior se guarda en el llavero de macOS o en el Administrador de credenciales de Windows.
- Cuenta los tokens a partir de los registros de Claude Code, Codex, Grok Bot, Kimi Code y WorkBuddy en tu ordenador. Esos registros contienen tus conversaciones, pero QuotaBar solo guarda los totales diarios, su posición en cada registro y el identificador de la última solicitud. Puedes desactivarlo en el menú, lo que también borra los totales.
- En el caso de Cursor, también consulta tu uso de tokens en `cursor.com` una vez por hora, con el mismo inicio de sesión que ya usa para tu cuota.
- Las claves de API que añades a mano se guardan en el llavero de macOS o en el Administrador de credenciales de Windows y se envían solo al servicio oficial.
- Consulta en GitHub la última versión cada 6 horas. Puedes desactivarlo en el menú.

Si QuotaBar te evita un límite inesperado, una ⭐ ayuda a que otros la encuentren.

## Licencia

[MIT](LICENSE) © rootSunc.
