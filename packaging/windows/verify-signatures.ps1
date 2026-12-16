<#
Lists the Authenticode signature of every .exe/.dll/.pyd (folder) or of single files.

  verify-signatures.ps1 -Path dist\Murmel [-RequireAll] [-Report sig.csv]
  verify-signatures.ps1 -Path dist\Murmel-Setup.exe -RequireAll

-RequireAll: fail unless every file has a valid signature (release builds with a certificate).
Without it the script only reports, but still fails if Murmel.exe / python312.dll are not
validly signed by the Python Software Foundation (that would mean a tampered download).
#>
param(
    [Parameter(Mandatory = $true)] [string] $Path,
    [switch] $RequireAll,
    [string] $Report
)
$ErrorActionPreference = 'Stop'

if (Test-Path $Path -PathType Container) {
    $files = Get-ChildItem $Path -Recurse -File -Include *.exe, *.dll, *.pyd
} else {
    $files = @(Get-Item $Path)
}

$rows = foreach ($f in $files) {
    $s = Get-AuthenticodeSignature $f.FullName
    [pscustomobject]@{
        Status    = [string]$s.Status
        Signer    = if ($s.SignerCertificate) { ($s.SignerCertificate.Subject -replace '^CN=("?)([^",]+)\1.*', '$2') } else { '' }
        Timestamp = [bool]$s.TimeStamperCertificate
        File      = $f.FullName.Substring([Math]::Min($f.FullName.Length, (Resolve-Path $Path).Path.Length)).TrimStart('\')
    }
}
if (-not $rows) { throw "No files found under $Path" }

$rows | Group-Object Status, Signer | Sort-Object Count -Descending |
    ForEach-Object { '{0,5}  {1}' -f $_.Count, $_.Name } | Write-Host
if ($Report) { $rows | Export-Csv -NoTypeInformation -Encoding UTF8 $Report }

$bad = @($rows | Where-Object Status -ne 'Valid')
$failed = $false
foreach ($core in 'Murmel.exe', 'python.exe', 'python3*.dll') {
    $hit = $rows | Where-Object { $_.File -like $core -and $_.File -notlike '*\*' }
    foreach ($h in $hit) {
        if ($h.Status -ne 'Valid' -or $h.Signer -notlike 'Python Software Foundation*') {
            # Murmel.exe may also carry our own signature on top in the future; PSF is expected today.
            Write-Host "::error::$($h.File): expected a valid PSF signature, got $($h.Status) / $($h.Signer)"
            $failed = $true
        }
    }
}
if ($bad.Count) {
    Write-Host "$($bad.Count) file(s) without valid signature:"
    $bad | Select-Object -First 80 | ForEach-Object { "   [$($_.Status)] $($_.File)" } | Write-Host
    if ($RequireAll) { Write-Host '::error::Unsigned files in a signed build.'; $failed = $true }
}
if ($failed) { exit 1 }
Write-Host 'verify-signatures: OK'
