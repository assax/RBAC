<#
.SYNOPSIS
Ověří, že každý skript RBAD projde parserem ve Windows PowerShell 5.1 i v pwsh 7.

.DESCRIPTION
Skript bez BOM čte Windows PowerShell 5.1 v systémové kódové stránce, takže mu česká
diakritika rozbije parsování. Tahle kontrola to chytí dřív než uživatel.

.EXAMPLE
pwsh -NoProfile -File .\tests\test-parser.ps1
#>
[CmdletBinding()]
param(
    # Složka verze, která se kontroluje. Výchozí je nejvyšší vX.Y.Z v repu.
    [string] $Verze
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent $PSScriptRoot
if (-not $Verze) {
    $Verze = (Get-ChildItem -LiteralPath $repo -Directory |
        Where-Object Name -match '^v\d+\.\d+\.\d+$' |
        Sort-Object { [version] $_.Name.Substring(1) } |
        Select-Object -Last 1).Name
}
$korenVerze = Join-Path $repo $Verze
if (-not (Test-Path -LiteralPath $korenVerze -PathType Container)) {
    throw "Složka verze neexistuje: $korenVerze"
}

$skripty = @(Get-ChildItem -LiteralPath $korenVerze -Recurse -File -Filter '*.ps1')
if ($skripty.Count -eq 0) { throw "V $korenVerze nejsou žádné .ps1 soubory." }

$chyby = [Collections.Generic.List[string]]::new()

Write-Host "Kontrola $Verze — $($skripty.Count) skriptů"
Write-Host ''

# --- BOM ------------------------------------------------------------------
foreach ($s in $skripty) {
    $prvni = [byte[]] (Get-Content -LiteralPath $s.FullName -AsByteStream -TotalCount 3)
    $maBom = $prvni.Count -eq 3 -and $prvni[0] -eq 0xEF -and $prvni[1] -eq 0xBB -and $prvni[2] -eq 0xBF
    if (-not $maBom) {
        $chyby.Add("$($s.Name) — chybí UTF-8 BOM; Windows PowerShell 5.1 ho přečte špatně.")
    }
}

# --- parser v obou runtimes -----------------------------------------------
$runtimes = @(
    @{ Nazev = 'pwsh 7';       Exe = 'pwsh' },
    @{ Nazev = 'Windows PS 5'; Exe = 'powershell' }
)

foreach ($rt in $runtimes) {
    $exe = Get-Command $rt.Exe -ErrorAction SilentlyContinue
    if (-not $exe) {
        Write-Warning "$($rt.Nazev) není k dispozici, přeskakuji."
        continue
    }
    foreach ($s in $skripty) {
        $vystup = & $exe.Source -NoProfile -NonInteractive -Command @"
`$e = `$null; `$t = `$null
`$null = [System.Management.Automation.Language.Parser]::ParseFile('$($s.FullName)', [ref] `$t, [ref] `$e)
if (`$e -and `$e.Count) { `$e.Count } else { 0 }
"@
        $pocet = [int] ($vystup | Select-Object -Last 1)
        $znak = if ($pocet -eq 0) { 'ok' } else { "$pocet chyb" }
        Write-Host ('  {0,-15} {1,-18} {2}' -f $rt.Nazev, $s.Name, $znak)
        if ($pocet -ne 0) {
            $chyby.Add("$($s.Name) — $pocet chyb parseru v $($rt.Nazev).")
        }
    }
}

Write-Host ''
if ($chyby.Count -eq 0) {
    Write-Host 'Parser: všechny skripty projdou v obou runtimes.' -ForegroundColor Green
    exit 0
}
foreach ($ch in $chyby) { Write-Host "CHYBA: $ch" -ForegroundColor Red }
Write-Host ''
Write-Host "Nalezeno chyb: $($chyby.Count)"
exit 1
