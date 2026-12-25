; Per-user installer built by scripts/build.sh. No administrator rights required.
; Use /S for a silent install or upgrade.
Unicode true
ManifestDPIAware true
SetCompressor /SOLID lzma
RequestExecutionLevel user

!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "x64.nsh"
!include "WinVer.nsh"

!define ID "Software\Microsoft\Windows\CurrentVersion\Uninstall\QuotaKite"
Name "QuotaKite"
OutFile "${OUTPUT}"
InstallDir "$LOCALAPPDATA\Programs\QuotaKite"
BrandingText "QuotaKite ${VERSION}"
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "QuotaKite"
VIAddVersionKey "FileDescription" "QuotaKite Setup"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "MIT License"

!define MUI_ICON "${ICON}"
!define MUI_UNICON "${ICON}"
!define MUI_FINISHPAGE_RUN "$INSTDIR\QuotaKite.exe"
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_LANGUAGE "SimpChinese"

LangString NeedsWindows ${LANG_ENGLISH} "QuotaKite needs 64-bit Windows 10 or later."
LangString NeedsWindows ${LANG_SIMPCHINESE} "QuotaKite 需要 64 位的 Windows 10 或更高版本。"
LangString StillRunning ${LANG_ENGLISH} "Couldn't replace the installed files. Quit QuotaKite and try again."
LangString StillRunning ${LANG_SIMPCHINESE} "无法替换已安装的文件。请先退出 QuotaKite 再试。"

; Stop only the instance in the installation directory and wait for it to exit.
; Use Sysnative to query 64-bit process paths from the 32-bit installer.
; Pass the path through the environment to preserve special characters.
!macro StopApp
  System::Call 'kernel32::SetEnvironmentVariableW(w "QUOTAKITE_EXE", w "$INSTDIR\QuotaKite.exe")'
  nsExec::Exec `"$WINDIR\Sysnative\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -Command "Get-Process QuotaKite -ErrorAction SilentlyContinue | Where-Object { $$_.Path -eq $$env:QUOTAKITE_EXE } | ForEach-Object { $$_.Kill(); [void]$$_.WaitForExit(5000) }"`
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
  ; Remove libraries that are no longer part of the application.
  ${If} ${FileExists} "$INSTDIR\uninstall.exe"
    ; If the executable is locked, leave the rest of the install intact.
    Delete "$INSTDIR\QuotaKite.exe"
    ${If} ${FileExists} "$INSTDIR\QuotaKite.exe"
      MessageBox MB_ICONSTOP|MB_OK "$(StillRunning)" /SD IDOK
      SetErrorLevel 2
      Abort
    ${EndIf}
    RMDir /r "$INSTDIR"
  ${EndIf}
  SetOutPath "$INSTDIR"
  File /r "${SOURCE}\*"
  WriteUninstaller "$INSTDIR\uninstall.exe"
  CreateShortcut "$SMPROGRAMS\QuotaKite.lnk" "$INSTDIR\QuotaKite.exe"
  WriteRegStr HKCU "${ID}" "DisplayName" "QuotaKite"
  WriteRegStr HKCU "${ID}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${ID}" "DisplayIcon" "$INSTDIR\QuotaKite.exe"
  WriteRegStr HKCU "${ID}" "Publisher" "rootSunc"
  WriteRegStr HKCU "${ID}" "URLInfoAbout" "https://github.com/rootSunc/QuotaKite"
  WriteRegStr HKCU "${ID}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegStr HKCU "${ID}" "QuietUninstallString" '"$INSTDIR\uninstall.exe" /S'
  WriteRegStr HKCU "${ID}" "InstallLocation" "$INSTDIR"
  WriteRegDWORD HKCU "${ID}" "NoModify" 1
  WriteRegDWORD HKCU "${ID}" "NoRepair" 1
  WriteRegDWORD HKCU "${ID}" "EstimatedSize" ${SIZE}
SectionEnd

; Keep settings and sign-ins under %LOCALAPPDATA% on uninstall.
Section "Uninstall"
  !insertmacro StopApp
  Delete "$SMPROGRAMS\QuotaKite.lnk"
  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "QuotaKite"
  DeleteRegKey HKCU "${ID}"
  ${If} ${FileExists} "$INSTDIR\QuotaKite.exe"
    RMDir /r "$INSTDIR"
  ${EndIf}
SectionEnd
