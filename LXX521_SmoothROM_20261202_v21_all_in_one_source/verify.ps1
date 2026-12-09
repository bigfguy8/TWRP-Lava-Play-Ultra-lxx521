# =====================================================================
# LXX521 SmoothROM v2.1.1 — verify.ps1 (Windows PowerShell 5.1+, native)
# Reads expected hashes from CHECKSUMS.txt (authoritative, kept OUTSIDE
# the zips — a zip cannot contain its own hash).
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File verify.ps1 -Path <zips-dir> [-List <CHECKSUMS.txt>]
# =====================================================================
[CmdletBinding()]
param(
    [string]$Path = $PSScriptRoot,
    [string]$List = ""
)

# Locate CHECKSUMS.txt
if ($List -eq "") {
    $candidates = @(
        (Join-Path $Path 'CHECKSUMS.txt'),
        (Join-Path $PSScriptRoot 'CHECKSUMS.txt'),
        (Join-Path $PSScriptRoot 'docs\CHECKSUMS.txt')
    )
    foreach ($c in $candidates) { if (Test-Path $c) { $List = $c; break } }
}
if ($List -eq "" -or -not (Test-Path $List)) {
    Write-Host "ERROR: CHECKSUMS.txt not found (pass -List <path>)" -ForegroundColor Red
    exit 2
}

Write-Host "=== LXX521 SmoothROM v2.1.1 checksum verification (PowerShell) ==="
Write-Host "zips: $Path"
Write-Host "list: $List"
Write-Host ""

$fail = $false
$checked = 0

foreach ($line in Get-Content $List) {
    if ($line -match '^\s*(#|$)') { continue }
    $parts = $line.Trim() -split '\s+', 2
    if ($parts.Count -lt 2) { continue }
    $want = $parts[0].ToLower()
    $file = $parts[1].Trim()
    $fpath = Join-Path $Path $file
    if (-not (Test-Path $fpath)) {
        Write-Host "[MISSING] $file" -ForegroundColor Yellow
        $fail = $true
        continue
    }
    $got = (Get-FileHash -Path $fpath -Algorithm SHA256).Hash.ToLower()
    $checked++
    if ($got -eq $want) {
        Write-Host "[OK]    $file" -ForegroundColor Green
    } else {
        Write-Host "[FAIL]  $file" -ForegroundColor Red
        Write-Host "        expected: $want"
        Write-Host "        got:      $got"
        $fail = $true
    }
}

Write-Host ""
Write-Host "=== checked $checked file(s); $(if (-not $fail) { 'ALL_PASS' } else { 'FAILURES' }) ==="
exit $fail
