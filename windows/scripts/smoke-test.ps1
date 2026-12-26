# Run only on a clean Windows CI runner. This replaces and removes the current user's installation.
param([Parameter(Mandatory)][string]$Setup, [Parameter(Mandatory)][string]$Output)
$ErrorActionPreference = 'Stop'
$setup = (Resolve-Path $Setup).Path
New-Item -ItemType Directory -Force $Output | Out-Null
$output = (Resolve-Path $Output).Path
$folder = "$env:LOCALAPPDATA\Programs\QuotaKite"
$exe = "$folder\QuotaKite.exe"
$run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$version = (Get-Content "$PSScriptRoot\..\..\VERSION").Trim()

function Check([bool]$ok, [string]$what) { if (!$ok) { throw "FAILED: $what" }; Write-Host "ok  $what" }
function Install { $p = Start-Process $setup '/S' -Wait -PassThru; Check ($p.ExitCode -eq 0) "installer exits cleanly ($($p.ExitCode))" }
function Running { @(Get-Process QuotaKite -ErrorAction SilentlyContinue) }

Install
Check (Test-Path $exe) 'app is installed for the current user'
Check ((Get-Item $exe).VersionInfo.ProductVersion.StartsWith($version)) "app version is $version"
Check (Test-Path "$folder\claude-plugin\.claude-plugin\plugin.json") 'Claude Code plugin is included'
Check ((Get-Content "$folder\claude-plugin\.claude-plugin\plugin.json" -Raw | ConvertFrom-Json).name -eq 'quotakite') 'plugin name matches the app'
foreach ($icon in Get-ChildItem "$PSScriptRoot\..\src\QuotaKite\ProviderIcons\*.png") {
    Check (Test-Path "$folder\ProviderIcons\$($icon.Name)") "bundled icon for $($icon.BaseName)"
}

$once = Start-Process $exe '--once' -Wait -PassThru -RedirectStandardOutput "$output\once.txt"
Get-Content "$output\once.txt" | Write-Host
Check ($once.ExitCode -eq 0 -and (Get-Content "$output\once.txt").Count -ge 14) 'every tool is checked without a crash'

foreach ($language in @('en'), @('zh', '--zh')) {
    $p = Start-Process $exe (@('--png', "`"$output\$($language[0])`"") + $language[1..9]) -Wait -PassThru
    $folderPath = Join-Path $output $language[0]
    Check ($p.ExitCode -eq 0 -and (Get-ChildItem "$folderPath\*.png").Count -eq 14) "UI renders ($($language[0]))"
    foreach ($theme in 'light', 'dark') {
        $summary = Get-FileHash "$folderPath\tokens-$theme.png"
        $day = Get-FileHash "$folderPath\tokens-hover-$theme.png"
        Check ($summary.Hash -ne $day.Hash) "hover changes the token chart ($($language[0]), $theme)"
    }
}

Start-Process $exe '--open-panel'
Start-Sleep 12
Check ((Running).Count -eq 1) 'app keeps running'
Write-Host ("    memory: {0:N0} MB private" -f ((Running)[0].PrivateMemorySize64 / 1MB))
Check ((Get-ItemProperty $run).QuotaKite -eq "`"$exe`"") 'launch at login is on'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$screen = [System.Windows.Forms.SystemInformation]::VirtualScreen
$bitmap = [System.Drawing.Bitmap]::new($screen.Width, $screen.Height)
[System.Drawing.Graphics]::FromImage($bitmap).CopyFromScreen($screen.Location, [System.Drawing.Point]::Empty, $screen.Size)
$bitmap.Save("$output\desktop.png")

Start-Process $exe
Start-Sleep 3
Check ((Running).Count -eq 1) 'a second copy does not start'

Install
Check ((Running).Count -eq 0 -and (Test-Path $exe)) 'reinstalling replaces a running copy'

Start-Process $exe
Start-Sleep 5
Start-Process "$folder\uninstall.exe" '/S' -Wait
for ($i = 0; $i -lt 30 -and (Test-Path $folder); $i++) { Start-Sleep 1 }
Check (!(Test-Path $folder) -and (Running).Count -eq 0) 'uninstalling removes the app'
Check ($null -eq (Get-ItemProperty $run).QuotaKite) 'uninstalling removes launch at login'
