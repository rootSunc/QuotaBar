; 安装包：只装给当前用户，不需要管理员权限。由 scripts/build.sh 调用
; /S 静默安装；升级时直接覆盖旧版
Unicode true
ManifestDPIAware true
SetCompressor /SOLID lzma
RequestExecutionLevel user

!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "x64.nsh"
!include "WinVer.nsh"

!define ID "Software\Microsoft\Windows\CurrentVersion\Uninstall\QuotaBar"
Name "QuotaBar"
OutFile "${OUTPUT}"
InstallDir "$LOCALAPPDATA\Programs\QuotaBar"
BrandingText "QuotaBar ${VERSION}"
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "QuotaBar"
VIAddVersionKey "FileDescription" "QuotaBar Setup"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "MIT License"

!define MUI_ICON "${ICON}"
!define MUI_UNICON "${ICON}"
!define MUI_FINISHPAGE_RUN "$INSTDIR\QuotaBar.exe"
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_LANGUAGE "SimpChinese"

LangString NeedsWindows ${LANG_ENGLISH} "QuotaBar needs 64-bit Windows 10 or later."
LangString NeedsWindows ${LANG_SIMPCHINESE} "QuotaBar 需要 64 位的 Windows 10 或更高版本。"
LangString StillRunning ${LANG_ENGLISH} "Couldn't replace the installed files. Quit QuotaBar and try again."
LangString StillRunning ${LANG_SIMPCHINESE} "无法替换已安装的文件。请先退出 QuotaBar 再试。"

; 只结束从安装目录运行的 QuotaBar，并等它退出
; 安装程序是 32 位的，必须经 Sysnative 调用 64 位 PowerShell，否则读不到 64 位进程的路径
; 路径用环境变量传，用户名里有引号也不会出错
!macro StopApp
  System::Call 'kernel32::SetEnvironmentVariableW(w "QUOTABAR_EXE", w "$INSTDIR\QuotaBar.exe")'
  nsExec::Exec `"$WINDIR\Sysnative\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -Command "Get-Process QuotaBar -ErrorAction SilentlyContinue | Where-Object { $$_.Path -eq $$env:QUOTABAR_EXE } | ForEach-Object { $$_.Kill(); [void]$$_.WaitForExit(5000) }"`
  Pop $0
!macroend

Function .onInit
  ${IfNot} ${RunningX64}
  ${OrIfNot} ${AtLeastWin10}
    MessageBox MB_ICONSTOP|MB_OK "$(NeedsWindows)" /SD IDOK
    Abort
  ${EndIf}
FunctionEnd

Section
  !insertmacro StopApp
  ; 旧文件先清掉，免得留下新版不再需要的库
  ${If} ${FileExists} "$INSTDIR\uninstall.exe"
    ; 先试主程序：还被占用就停下，不动其他文件
    Delete "$INSTDIR\QuotaBar.exe"
    ${If} ${FileExists} "$INSTDIR\QuotaBar.exe"
      MessageBox MB_ICONSTOP|MB_OK "$(StillRunning)" /SD IDOK
      SetErrorLevel 2
      Abort
    ${EndIf}
    RMDir /r "$INSTDIR"
  ${EndIf}
  SetOutPath "$INSTDIR"
  File /r "${SOURCE}\*"
  WriteUninstaller "$INSTDIR\uninstall.exe"
  CreateShortcut "$SMPROGRAMS\QuotaBar.lnk" "$INSTDIR\QuotaBar.exe"
  WriteRegStr HKCU "${ID}" "DisplayName" "QuotaBar"
  WriteRegStr HKCU "${ID}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${ID}" "DisplayIcon" "$INSTDIR\QuotaBar.exe"
  WriteRegStr HKCU "${ID}" "Publisher" "rootSunc"
  WriteRegStr HKCU "${ID}" "URLInfoAbout" "https://github.com/rootSunc/QuotaBar"
  WriteRegStr HKCU "${ID}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegStr HKCU "${ID}" "QuietUninstallString" '"$INSTDIR\uninstall.exe" /S'
  WriteRegStr HKCU "${ID}" "InstallLocation" "$INSTDIR"
  WriteRegDWORD HKCU "${ID}" "NoModify" 1
  WriteRegDWORD HKCU "${ID}" "NoRepair" 1
  WriteRegDWORD HKCU "${ID}" "EstimatedSize" ${SIZE}
SectionEnd

; 设置和添加的账户在 %LOCALAPPDATA%\QuotaBar，卸载时保留
Section "Uninstall"
  !insertmacro StopApp
  Delete "$SMPROGRAMS\QuotaBar.lnk"
  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "QuotaBar"
  DeleteRegKey HKCU "${ID}"
  ${If} ${FileExists} "$INSTDIR\QuotaBar.exe"
    RMDir /r "$INSTDIR"
  ${EndIf}
SectionEnd
