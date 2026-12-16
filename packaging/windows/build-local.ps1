<#
Build Murmel-Setup.exe on your own Windows PC – e.g. to sign it with a certificate that
cannot be used in GitHub Actions (Certum Open Source on SimplySign, USB token).

Needs: Python 3.12.10 (64-bit, python.org), Inno Setup 6, Windows SDK (signtool) for signing.

  # unsigned
  powershell -ExecutionPolicy Bypass -File packaging\windows\build-local.ps1
  # signed with a certificate from the Windows certificate store (SimplySign Desktop connected)
  $env:MURMEL_SIGN_MODE = 'certstore'; $env:MURMEL_SIGN_THUMBPRINT = '<SHA-1 thumbprint>'
  powershell -ExecutionPolicy Bypass -File packaging\windows\build-local.ps1 -Test

-Test additionally runs install-test.ps1 (installs into a test folder, starts Murmel,
updates and uninstalls). Close a running Murmel first.
#>
param([switch] $Test)
$ErrorActionPreference = 'Stop'
$root = Resolve-Path (Join-Path $PSScriptRoot '..\..')
Set-Location $root

if (Get-Command py -ErrorAction SilentlyContinue) { $py = 'py'; $pyArgs = @('-3.12') }
else { $py = 'python'; $pyArgs = @() }
& $py @pyArgs packaging\windows\build.py
if ($LASTEXITCODE) { throw 'build.py failed' }

$sign = [bool]$env:MURMEL_SIGN_MODE
if ($sign) {
    & "$PSScriptRoot\sign.ps1" -Folder dist\Murmel -OnlyUnsigned
    & "$PSScriptRoot\verify-signatures.ps1" -Path dist\Murmel -RequireAll
    if ($LASTEXITCODE) { throw 'signature check failed' }
} else {
    Write-Warning 'MURMEL_SIGN_MODE not set: building UNSIGNED (Smart App Control will block it).'
}

$iscc = "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
if (-not (Test-Path $iscc)) { $iscc = "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe" }
if (-not (Test-Path $iscc)) { throw 'Inno Setup 6 not found (https://jrsoftware.org/isdl.php).' }
$v = (Get-Content VERSION -Raw).Trim()
$isccArgs = @("/DVersion=$v")
if ($sign) {
    $isccArgs += @('/DSign', "/Smurmelsign=powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$PSScriptRoot\sign.ps1`" `$f")
}
& $iscc @isccArgs packaging\windows\murmel.iss
if ($LASTEXITCODE) { throw 'ISCC failed' }

& "$PSScriptRoot\verify-signatures.ps1" -Path dist\Murmel-Setup.exe -RequireAll:$sign
if ($Test) { & "$PSScriptRoot\install-test.ps1" -Setup dist\Murmel-Setup.exe }
Write-Host "Done: $root\dist\Murmel-Setup.exe"
