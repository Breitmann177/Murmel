<#
Authenticode-signs Windows files for Murmel (SHA-256, RFC 3161 timestamp).

  sign.ps1 file1.exe [file2.dll ...]         sign the given files
  sign.ps1 -Folder dist\Murmel -OnlyUnsigned  sign every .exe/.dll/.pyd in the folder that has
                                              no valid signature yet (Python, Qt, Microsoft and
                                              NVIDIA files keep their original signatures)

Also used by Inno Setup as SignTool (setup, its temporary copy and the uninstaller).

Backend via environment variable MURMEL_SIGN_MODE:

  artifact   Azure Artifact Signing (formerly Trusted Signing). Needs
             MURMEL_SIGN_ENDPOINT   e.g. https://weu.codesigning.azure.net/
             MURMEL_SIGN_ACCOUNT    name of the Artifact Signing account
             MURMEL_SIGN_PROFILE    name of the certificate profile
             MURMEL_SIGN_DLIB       path to Azure.CodeSigning.Dlib.dll (installed by the workflow)
             Login: Azure CLI (azure/login in GitHub Actions) or AZURE_CLIENT_ID/_SECRET/_TENANT_ID.

  certstore  Certificate from the Windows certificate store – e.g. Certum on SimplySign
             (SimplySign Desktop must be connected) or a token/USB stick.
             MURMEL_SIGN_THUMBPRINT  SHA-1 thumbprint of the certificate
             MURMEL_SIGN_TIMESTAMP   optional, default http://time.certum.pl

Nothing is ever signed with a self-signed certificate: that would not help against
Smart App Control or SmartScreen.
#>
[CmdletBinding()]
param(
    [Parameter(ValueFromRemainingArguments = $true)] [string[]] $Files = @(),
    [string] $Folder,
    [switch] $OnlyUnsigned
)
$ErrorActionPreference = 'Stop'

function Find-SignTool {
    if ($env:MURMEL_SIGNTOOL -and (Test-Path $env:MURMEL_SIGNTOOL)) { return $env:MURMEL_SIGNTOOL }
    $kits = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\bin'
    $tool = Get-ChildItem $kits -Recurse -Filter signtool.exe -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -match '\\x64\\' } |
        Sort-Object { [version]($_.FullName -replace '.*\\bin\\([\d\.]+)\\.*', '$1') } -Descending |
        Select-Object -First 1
    if (-not $tool) { throw 'signtool.exe not found (Windows SDK).' }
    return $tool.FullName
}

if ($Folder) {
    $all = Get-ChildItem $Folder -Recurse -File -Include *.exe, *.dll, *.pyd
    if ($OnlyUnsigned) {
        $all = $all | Where-Object { (Get-AuthenticodeSignature $_.FullName).Status -ne 'Valid' }
    }
    $Files += $all | ForEach-Object FullName
}
if (-not $Files -or $Files.Count -eq 0) { Write-Host 'sign.ps1: nothing to sign.'; exit 0 }

$mode = $env:MURMEL_SIGN_MODE
$signtool = Find-SignTool
$common = @('sign', '/v', '/fd', 'SHA256', '/td', 'SHA256')

switch ($mode) {
    'artifact' {
        foreach ($v in 'MURMEL_SIGN_ENDPOINT', 'MURMEL_SIGN_ACCOUNT', 'MURMEL_SIGN_PROFILE', 'MURMEL_SIGN_DLIB') {
            if (-not (Get-Item "env:$v" -ErrorAction SilentlyContinue)) { throw "$v is not set." }
        }
        $meta = Join-Path ([IO.Path]::GetTempPath()) 'murmel-signing-metadata.json'
        @{
            Endpoint               = $env:MURMEL_SIGN_ENDPOINT
            CodeSigningAccountName = $env:MURMEL_SIGN_ACCOUNT
            CertificateProfileName = $env:MURMEL_SIGN_PROFILE
        } | ConvertTo-Json | Set-Content -Encoding UTF8 $meta
        $signArgs = $common + @('/tr', 'http://timestamp.acs.microsoft.com', '/dlib', $env:MURMEL_SIGN_DLIB, '/dmdf', $meta)
    }
    'certstore' {
        if (-not $env:MURMEL_SIGN_THUMBPRINT) { throw 'MURMEL_SIGN_THUMBPRINT is not set.' }
        $ts = if ($env:MURMEL_SIGN_TIMESTAMP) { $env:MURMEL_SIGN_TIMESTAMP } else { 'http://time.certum.pl' }
        $signArgs = $common + @('/tr', $ts, '/sha1', $env:MURMEL_SIGN_THUMBPRINT)
    }
    default { throw "MURMEL_SIGN_MODE must be 'artifact' or 'certstore' (is: '$mode')." }
}

# In batches: fewer signtool starts, but command lines stay short.
$batch = 40
for ($i = 0; $i -lt $Files.Count; $i += $batch) {
    $part = $Files[$i..([Math]::Min($i + $batch, $Files.Count) - 1)]
    $ok = $false
    for ($try = 1; $try -le 3 -and -not $ok; $try++) {     # timestamp servers fail now and then
        & $signtool @signArgs @part
        $ok = ($LASTEXITCODE -eq 0)
        if (-not $ok) { Start-Sleep -Seconds (5 * $try) }
    }
    if (-not $ok) { throw "signtool failed (exit $LASTEXITCODE)." }
}
Write-Host "sign.ps1: signed $($Files.Count) file(s)."
