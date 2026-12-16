<#
Runs Murmel-Setup.exe visibly (German) and takes screenshots of each step:
folder page -> Install -> progress -> finish page. Used in CI to check the setup window.

  ui-screenshots.ps1 -Setup dist\Murmel-Setup.exe -Out dist\screenshots
#>
param([Parameter(Mandatory = $true)] [string] $Setup, [Parameter(Mandatory = $true)] [string] $Out)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
New-Item -ItemType Directory -Force $Out | Out-Null
$shell = New-Object -ComObject WScript.Shell

function Shot($name) {
    $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
    $bmp.Save((Join-Path $Out "$name.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Host "screenshot $name"
}
function Focus { for ($i = 0; $i -lt 10; $i++) { if ($shell.AppActivate('Murmel')) { return }; Start-Sleep -Milliseconds 500 } }

$dir = Join-Path $env:LOCALAPPDATA 'Programs\Murmel-UI-Test'

# Language follows Windows: no /LANG -> must open in the display language without asking
Write-Host "Windows display language: $((Get-UICulture).Name)"
$p = Start-Process $Setup -PassThru -ArgumentList "/DIR=`"$dir`""
Start-Sleep -Seconds 6; Focus; Shot '0-sprache-automatisch'
$p.Kill(); $p.WaitForExit(10000) | Out-Null
Get-Process -Name 'Murmel-Setup*', '*.tmp' -ErrorAction SilentlyContinue | Where-Object { $_.Path -like '*\is-*' } | Stop-Process -Force
Start-Sleep -Seconds 2

$p = Start-Process $Setup -PassThru -ArgumentList '/LANG=de', "/DIR=`"$dir`""
Start-Sleep -Seconds 6; Focus; Shot '1-ordner'
$shell.SendKeys('{ENTER}')                       # "Installieren"
Start-Sleep -Milliseconds 1500; Shot '2-fortschritt'
for ($i = 0; $i -lt 180 -and -not (Test-Path "$dir\unins000.dat"); $i++) { Start-Sleep -Seconds 1 }
Start-Sleep -Seconds 25; Focus; Shot '3-fertig'  # unins000.dat is written near the end; give it time
$shell.SendKeys('{ENTER}')                       # "Fertigstellen" (starts Murmel)
$p.WaitForExit(30000) | Out-Null
Start-Sleep -Seconds 8; Shot '3b-murmel-gestartet'
Get-Process -Name Murmel -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2

# Uninstall interactively to see the question about user data
New-Item -ItemType Directory -Force (Join-Path $env:APPDATA 'Murmel') | Out-Null
$u = Start-Process "$dir\unins000.exe" -PassThru
Start-Sleep -Seconds 4; Focus; Shot '4-deinstallieren'
$shell.SendKeys('{ENTER}')                       # "Ja" – really uninstall
Start-Sleep -Seconds 12; Shot '5-daten-frage'
$shell.SendKeys('{ENTER}')                       # default button: "Nein" (keep data)
Start-Sleep -Seconds 4; Shot '6-ende'
$shell.SendKeys('{ENTER}')
Start-Sleep -Seconds 3
Write-Host "data kept: $(Test-Path (Join-Path $env:APPDATA 'Murmel'))"
Get-Process unins*, Murmel -ErrorAction SilentlyContinue | Stop-Process -Force
