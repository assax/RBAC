<#
.SYNOPSIS
Spustí všechny testovací sady RBAD a vrátí nenulový kód, pokud některá selže.

.EXAMPLE
pwsh -NoProfile -File .\tests\run.ps1
#>
[CmdletBinding()]
param([string] $Verze)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$sady = @('test-parser.ps1', 'test-texty.ps1', 'test-instalace.ps1', 'test-role-soubeh.ps1', 'test-konzistence.ps1', 'test-revize.ps1', 'test-autori.ps1')
$selhalo = [Collections.Generic.List[string]]::new()

foreach ($sada in $sady) {
    $cesta = Join-Path $PSScriptRoot $sada
    Write-Host ''
    Write-Host ('═' * 70)
    Write-Host $sada
    Write-Host ('═' * 70)

    $argumenty = @('-NoProfile', '-File', $cesta)
    if ($Verze) { $argumenty += @('-Verze', $Verze) }
    & pwsh @argumenty
    if ($LASTEXITCODE -ne 0) { $selhalo.Add($sada) }
}

Write-Host ''
Write-Host ('═' * 70)
if ($selhalo.Count -eq 0) {
    Write-Host "Všechny sady prošly ($($sady.Count))." -ForegroundColor Green
    exit 0
}
Write-Host "Selhaly sady: $($selhalo -join ', ')" -ForegroundColor Red
exit 1
