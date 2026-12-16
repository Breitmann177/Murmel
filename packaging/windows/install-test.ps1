<#
End-to-end test of Murmel-Setup.exe on a Windows machine (CI: fresh GitHub runner).

  install-test.ps1 -Setup dist\Murmel-Setup.exe

1. Fresh installation (silent, no admin rights needed) into a test folder
2. Checks: files, Start menu entry, uninstall entry in HKCU, no admin elevation in manifest
3. Self-test of the installed program (all libraries, Qt offscreen, speech worker process)
4. Real start of Murmel.exe: must keep running (tray app) and must not show a crash
5. Update: user data in %APPDATA%\Murmel + autostart entry, install again over it
   -> data unchanged, program still works
6. Uninstall (silent): program folder, shortcuts, uninstall entry and autostart entry gone,
   user data kept (silent uninstall never deletes it)
#>
param([Parameter(Mandatory = $true)] [string] $Setup)
$ErrorActionPreference = 'Stop'
$Setup = (Resolve-Path $Setup).Path
$dir = Join-Path $env:LOCALAPPDATA 'Programs\Murmel-CI-Test'
$data = Join-Path $env:APPDATA 'Murmel'
$tmpRoot = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { $env:TEMP }
$logs = Join-Path $tmpRoot 'murmel-install-logs'
New-Item -ItemType Directory -Force $logs | Out-Null
$uninstKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{6F0E2C1A-6B49-4B7E-9C1D-4D7A2B8E5F31}_is1'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$startMenu = Join-Path ([Environment]::GetFolderPath('Programs')) 'Murmel.lnk'
$failures = New-Object System.Collections.Generic.List[string]

function Check($cond, $what) {
    if ($cond) { Write-Host "  ok   $what" } else { Write-Host "::error::FAIL $what"; $failures.Add($what) }
}
function Install($name) {
    $p = Start-Process $Setup -PassThru -Wait -ArgumentList @(
        '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/LANG=de', "/DIR=`"$dir`"", "/LOG=`"$logs\$name.log`"")
    Check ($p.ExitCode -eq 0) "$name exit code 0 (was $($p.ExitCode))"
}
function SelfTest($name) {
    $out = Join-Path $logs "$name-selftest.json"
    $p = Start-Process (Join-Path $dir 'Murmel.exe') -PassThru -Wait -WorkingDirectory (Join-Path $dir 'app') `
        -ArgumentList @("`"$dir\app\main.pyw`"", '--selftest', "`"$out`"")
    $ok = ($p.ExitCode -eq 0) -and (Test-Path $out)
    if (Test-Path $out) { Get-Content $out | Write-Host }
    Check $ok "$name self-test (exit $($p.ExitCode))"
}

Write-Host '== Setup file'
$fs = [IO.File]::OpenRead($Setup); $buf = New-Object byte[] (4MB); $n = $fs.Read($buf, 0, $buf.Length); $fs.Close()
$m = [Text.Encoding]::ASCII.GetString($buf, 0, $n)       # the loader with its manifest comes first
Check ($m -match 'asInvoker') 'setup manifest: asInvoker (no administrator prompt)'
Check ($m -notmatch 'requireAdministrator') 'setup does not demand administrator rights'
Check ((Get-Item $Setup).Length -gt 50MB) "setup size $([int]((Get-Item $Setup).Length / 1MB)) MB"

Write-Host '== 1. Fresh installation'
if (Test-Path $dir) { Remove-Item -Recurse -Force $dir }
Install 'install'
Check (Test-Path "$dir\Murmel.exe") 'Murmel.exe installed'
Check (Test-Path "$dir\app\main.pyw") 'app\main.pyw installed'
Check (Test-Path "$dir\Lib\site-packages\ctranslate2") 'dependencies installed'
Check (Test-Path "$dir\unins000.exe") 'uninstaller present'
Check (Test-Path $startMenu) 'Start menu entry'
Check (Test-Path $uninstKey) 'entry in Settings > Apps (HKCU, per user)'
if (Test-Path $uninstKey) {
    $u = Get-ItemProperty $uninstKey
    Check ($u.DisplayName -eq 'Murmel') "uninstall DisplayName '$($u.DisplayName)'"
    Check ([bool]$u.DisplayVersion) "uninstall DisplayVersion '$($u.DisplayVersion)'"
}
$lnk = (New-Object -ComObject WScript.Shell).CreateShortcut($startMenu)
Check ($lnk.TargetPath -like "*\Murmel-CI-Test\Murmel.exe") "shortcut target $($lnk.TargetPath)"

Write-Host '== 2. Self-test'
SelfTest 'install'

Write-Host '== 3. Real start'
$before = if (Test-Path "$data\murmel.log") { (Get-Item "$data\murmel.log").Length } else { 0 }
$proc = Start-Process (Join-Path $dir 'Murmel.exe') -PassThru -WorkingDirectory (Join-Path $dir 'app') -ArgumentList "`"$dir\app\main.pyw`""
Start-Sleep -Seconds 25
Check (-not $proc.HasExited) "Murmel keeps running after 25 s (exit: $(if ($proc.HasExited) { $proc.ExitCode } else { '-' }))"
if (Test-Path "$data\murmel.log") {
    $log = Get-Content "$data\murmel.log" -Raw
    $new = $log.Substring([Math]::Min($before, $log.Length))
    Write-Host $new
    Check ($new -notmatch 'Absturz|Traceback') 'no crash in murmel.log'
}
Get-Process -Name Murmel -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2

Write-Host '== 4. Update keeps user data'
New-Item -ItemType Directory -Force $data | Out-Null
$settings = Join-Path $data 'settings.json'
$marker = @{ name = 'CI-Test'; onboarded = $true; ui_language = 'en'; ci_marker = [guid]::NewGuid().ToString() } | ConvertTo-Json
Set-Content -Encoding UTF8 $settings $marker
Set-Content -Encoding UTF8 (Join-Path $data 'murmel.db') 'not a real database - only checks it survives'
$hashBefore = (Get-FileHash $settings).Hash, (Get-FileHash (Join-Path $data 'murmel.db')).Hash -join ','
if (-not (Test-Path $runKey)) { New-Item $runKey -Force | Out-Null }   # fresh profiles lack it
New-ItemProperty $runKey -Name Murmel -Value "`"$dir\Murmel.exe`" `"$dir\app\main.pyw`"" -Force | Out-Null
Set-Content "$dir\app\stale_module_from_old_version.py" 'raise SystemExit'
Install 'update'
$hashAfter = (Get-FileHash $settings).Hash, (Get-FileHash (Join-Path $data 'murmel.db')).Hash -join ','
Check ($hashBefore -eq $hashAfter) 'settings.json and murmel.db unchanged by the update'
Check (-not (Test-Path "$dir\app\stale_module_from_old_version.py")) 'old program files removed on update'
Check ((Get-ItemProperty $runKey -ErrorAction SilentlyContinue).Murmel) 'autostart entry kept on update'
SelfTest 'update'

Write-Host '== 5. Uninstall'
$p = Start-Process "$dir\unins000.exe" -PassThru -Wait -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', "/LOG=`"$logs\uninstall.log`""
Check ($p.ExitCode -eq 0) "uninstaller exit code 0 (was $($p.ExitCode))"
Start-Sleep -Seconds 3        # the uninstaller finishes in a temporary copy
Check (-not (Test-Path "$dir\Murmel.exe")) 'program files removed'
Check (-not (Test-Path $dir)) 'program folder removed'
Check (-not (Test-Path $startMenu)) 'Start menu entry removed'
Check (-not (Test-Path $uninstKey)) 'Settings > Apps entry removed'
Check (-not (Get-ItemProperty $runKey -ErrorAction SilentlyContinue).Murmel) 'autostart entry removed'
Check ((Test-Path $settings) -and ((Get-FileHash $settings).Hash -eq ($hashBefore -split ',')[0])) 'user data kept by silent uninstall'
Check (-not (Get-Process -Name Murmel -ErrorAction SilentlyContinue)) 'no Murmel process left'

Get-ChildItem $logs | ForEach-Object { Write-Host "--- $($_.Name)"; Get-Content $_.FullName -Tail 40 | Write-Host }
if ($failures.Count) { Write-Host "::error::$($failures.Count) check(s) failed"; exit 1 }
Write-Host 'install-test: all checks passed'
