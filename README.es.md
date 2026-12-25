<div align="center">

# <img src="docs/images/icon.png" width="60" align="absmiddle" alt=""> QuotaKite

**Tus cuotas de programación con IA en la barra de menús de macOS o la bandeja de Windows.**

[![Versión](https://img.shields.io/github/v/release/rootSunc/QuotaKite?style=flat-square&color=ff9429&label=)](https://github.com/rootSunc/QuotaKite/releases/latest)
[![macOS](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/macos.yml?branch=main&style=flat-square&label=macOS)](https://github.com/rootSunc/QuotaKite/actions/workflows/macos.yml)
[![Windows](https://img.shields.io/github/actions/workflow/status/rootSunc/QuotaKite/windows.yml?branch=main&style=flat-square&label=Windows)](https://github.com/rootSunc/QuotaKite/actions/workflows/windows.yml)
[![Licencia MIT](https://img.shields.io/badge/MIT-40d16b?style=flat-square)](LICENSE)

Descargar · **[Mac (.dmg)](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg)** · **[Windows (.exe)](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe)**

[English](README.md) | [简体中文](README.zh-CN.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | **Español**

Apps nativas · [Sin telemetría, acceso a las cookies del navegador ni registro](#privacidad) · [Código abierto](LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-es-dark.png">
  <img src="docs/images/hero-es-light.png" width="820" alt="La barra de menús del Mac indica un 96 % de uso de Antigravity. En el panel, Codex lleva un 85 % de la cuota semanal y faltan 41 minutos para que se reinicie la de 5 horas.">
</picture>

</div>

## Funciones principales

- **Compara tus cuotas.** Consulta el porcentaje usado y el tiempo que falta para cada reinicio.
- **Reúne tus cuentas personales y de trabajo.** Despliega una [herramienta compatible](#herramientas-compatibles) para comparar cuentas y elegir cuáles se reflejan en el icono.
- **Consulta el consumo de tokens.** Compara los totales estimados de hoy y de los últimos 7 y 30 días para Claude Code, Codex, Grok / Cursor, Kimi Code y WorkBuddy.
- **Consume pocos recursos.** En un Mac suele ocupar unos 25 MB de memoria y usa de media menos del 0,1 % de CPU.

<p align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/accounts-en-dark.png">
  <img src="docs/images/accounts-en-light.png" width="400" alt="Cuentas de trabajo y personal de Claude en macOS, con cuotas de 5 horas y semanales por separado.">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/windows-en-dark.png">
  <img src="docs/images/windows-en-light.png" width="400" alt="Consumo de tokens de los últimos 14 días en Windows e icono de la bandeja con y sin el punto azul de actualización.">
</picture>
<br>
<sub>Cuentas en macOS · Consumo de tokens e iconos de la bandeja en Windows</sub>
</p>

## Herramientas compatibles

| Herramienta | Cuotas | Varias cuentas |
|---|---|:---:|
| <img src="macos/Sources/QuotaKite/ProviderIcons/claude.png" width="20" align="absmiddle" alt="">&nbsp;**Claude** | 5 horas · Semanal | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openai.png" width="20" align="absmiddle" alt="">&nbsp;**Codex** | 5 horas · Semanal | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/cursor.png" width="20" align="absmiddle" alt="">&nbsp;**Grok / Cursor** | Semanal · Mensual | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/antigravity.png" width="20" align="absmiddle" alt="">&nbsp;**Antigravity** | 5 horas · Semanal | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/copilot.png" width="20" align="absmiddle" alt="">&nbsp;**GitHub Copilot** | Mensual | ✓ |
| <img src="macos/Sources/QuotaKite/ProviderIcons/windsurf.png" width="20" align="absmiddle" alt="">&nbsp;**Windsurf**<sup>†</sup> | Diaria · Semanal · Mensual | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kiro.png" width="20" align="absmiddle" alt="">&nbsp;**Kiro**<sup>†</sup> | Mensual | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/amp.png" width="20" align="absmiddle" alt="">&nbsp;**Amp**<sup>†</sup> | Diaria · Mensual | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/grok.png" width="20" align="absmiddle" alt="">&nbsp;**Grok CLI**<sup>†</sup> | Semanal · Mensual | — |
| <img src="macos/Sources/QuotaKite/ProviderIcons/kimi.png" width="20" align="absmiddle" alt="">&nbsp;**Kimi Code**<sup>†</sup> | 5 horas · Semanal · Mensual | Claves de API |
| <img src="macos/Sources/QuotaKite/ProviderIcons/workBuddy.png" width="20" align="absmiddle" alt="">&nbsp;**WorkBuddy**<sup>†</sup> | Solo tokens | China / Global |
| <img src="macos/Sources/QuotaKite/ProviderIcons/glm.png" width="20" align="absmiddle" alt="">&nbsp;**GLM Coding Plan**<sup>†</sup> | 5 horas · Semanal · Mensual | Claves de API |
| <img src="macos/Sources/QuotaKite/ProviderIcons/openCodeGo.png" width="20" align="absmiddle" alt="">&nbsp;**OpenCode Go**<sup>†</sup> | 5 horas · Semanal · Mensual | Claves de API |

Las cuotas dependen de tu plan. Consulta cómo se obtienen los datos de uso en el código de [macOS](macos/Sources/QuotaKite/Providers) y [Windows](windows/src/QuotaKite.Core/Providers).

† Las herramientas marcadas solo se han probado con datos de ejemplo. [Cuéntanos si los números coinciden con los de tu suscripción.](https://github.com/rootSunc/QuotaKite/issues)

Grok y Cursor comparten una cuota semanal en los planes más recientes, por lo que aparecen juntos. La aplicación Cursor ahora se llama Grok Build.

WorkBuddy cifra los datos de inicio de sesión, así que por ahora solo se muestra el consumo de tokens. Para CodeBuddy CLI, de la misma familia, también se muestra la cuota.

## Instalación

**¿Vienes de QuotaBar?** Desconecta los datos en directo de Claude Code si los usas, desactiva el inicio automático y cierra la aplicación anterior. Instala QuotaKite y vuelve a activar esas opciones si las necesitas. QuotaKite conserva los ajustes y las cuentas que reconoce en su ubicación original.

### macOS

Requiere macOS 14 o posterior, con Apple silicon o Intel.

1. **[Descarga QuotaKite.dmg](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite.dmg)** y arrastra QuotaKite a Aplicaciones.
2. Abre QuotaKite. macOS la bloqueará la primera vez, porque Apple aún no ha certificado la app.
3. Ve a **Ajustes del Sistema → Privacidad y seguridad** y haz clic en **Abrir igualmente**.

### Windows

Requiere Windows 10 u 11 de 64 bits.

1. **[Descarga QuotaKite-Setup.exe](https://github.com/rootSunc/QuotaKite/releases/latest/download/QuotaKite-Setup.exe)** y ejecútalo. No necesitas permisos de administrador ni instalar .NET.
2. Si aparece SmartScreen, haz clic en **Más información → Ejecutar de todas formas**. El instalador aún no tiene firma de código.
3. Si no ves el icono, haz clic en **^** en la barra de tareas y arrastra QuotaKite junto al reloj.

La versión para Windows es nueva. La lectura de los inicios de sesión se probó con datos de ejemplo, no con cuentas reales, así que [avísanos si algo no cuadra](https://github.com/rootSunc/QuotaKite/issues).

<details>
<summary>Compilar desde el código fuente</summary>

Ejecuta el comando de tu plataforma desde la raíz del repositorio.

- **macOS** (Xcode 16 o posterior) `make -C macos build`
- **Windows** (SDK de .NET 10 o posterior) `dotnet build windows/src/QuotaKite`

</details>

## Uso

**Haz clic en el icono** para abrir el panel. Las barras representan hasta cuatro herramientas, las más cercanas a su límite. Haz clic en una herramienta para ver las cuentas o en el **gráfico de barras** junto al botón de actualizar para ver el uso de tokens de los últimos 14 días.

**Haz clic derecho en el icono** para elegir qué cuentas mostrar, añadir una herramienta o cuenta (**Add Tool or Account**) o cambiar entre inglés y chino simplificado (**Language / 语言**). El arranque al iniciar sesión (**Launch at Login**) está activado de forma predeterminada.

El uso se marca en **naranja** al llegar al 80 % y en **rojo** al 95 %. El **morado** indica que la cuota se reiniciará pronto con saldo disponible. El **0 % en verde** indica que la cuota está sin usar o acaba de reiniciarse. Un **punto azul** anuncia una actualización. *Not started* indica que el tiempo empieza a contar con el primer uso.

## Privacidad

- **Sin telemetría, sin servidor de QuotaKite y sin cuenta.**
- QuotaKite consulta los datos de inicio de sesión, comandos y archivos de las herramientas oficiales. No lee las cookies del navegador.
- Tus tokens se envían solo al servicio al que pertenecen. QuotaKite nunca ve tus contraseñas.
- Solo guarda porcentajes, horas de reinicio, nombres de planes, e identificadores y nombres de cuentas. Si añades una segunda cuenta de Cursor, el token anterior se guarda en el llavero de macOS o en el Administrador de credenciales de Windows.
- Cuenta los tokens a partir de los registros de Claude Code, Codex, Grok Bot, Kimi Code y WorkBuddy en tu ordenador. Esos registros contienen tus conversaciones, pero QuotaKite solo guarda los totales diarios, su posición en cada registro y el identificador de la última solicitud. Puedes desactivarlo en el menú, lo que también borra los totales.
- En el caso de Cursor, también consulta tu uso de tokens en `cursor.com` una vez por hora, con el mismo inicio de sesión que ya usa para tu cuota.
- Las claves de API que añades a mano se guardan en el llavero de macOS o en el Administrador de credenciales de Windows y se envían solo al servicio oficial.
- Consulta en GitHub la última versión cada 6 horas. Puedes desactivarlo en el menú.

Si QuotaKite te evita un límite inesperado, una ⭐ ayuda a que otros la encuentren.

## Licencia

[MIT](LICENSE) © rootSunc.
