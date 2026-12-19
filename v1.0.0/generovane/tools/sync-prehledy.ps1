# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Přegeneruje odvozené přehledy ze záznamů: INDEX.md evidence, INDEX.md citací, registr zadání
a dev/SPRINTY.md.

.DESCRIPTION
Projekt může mít víc autorů, každý se svou pracovní větví (BACKLOG 60). Vlastník slučuje jejich
MR běžným merge a přehledy, do kterých psali oba, git spojí strategií `merge=union` (`.gitattributes`):
řádky obou stran zůstanou, ale počty, pořadí a zdvojené řádky nesedí. Konflikt v přehledu se proto
neřeší ručně: po sloučení se pustí tenhle nástroj a přehledy se odvodí znovu z toho, co je pravda —
ze záznamů a jejich hlaviček.

- `dev/evidence/INDEX.md` ze záznamů evidence (jako new-zaznam.ps1 a set-stav.ps1),
- `INDEX.md` složky citací z citací (jako new-citace.ps1),
- seznam v `dev/zadani/README.md` z hlaviček zadání (sync-zadani.ps1),
- `dev/SPRINTY.md` ze záznamů sprintů: otevřených v kořeni `dev/` i archivu `dev/sprinty/`. Řádek
  sprintu, jehož záznam nemá pole z 1.0.0, nebo který záznam nemá, zůstane, jak je; zdvojený
  řádek zůstane jeden.

S `-Check` nic nezapíše a skončí kódem 1, když se některý přehled od záznamů rozešel.
Nic necommituje.

.EXAMPLE
.\tools\sync-prehledy.ps1

.EXAMPLE
.\tools\sync-prehledy.ps1 -Check
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    # Jen zkontrolovat, že přehledy sedí; nic nezapisovat. Nesedí-li, skončí kódem 1.
    [switch] $Check
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"
$citace = '{{CITACE}}'
$citaceDir = if ($citace -ne 'vypnuto') { Join-Path $repoRoot $citace } else { $null }

$rozesle = [Collections.Generic.List[string]]::new()
Invoke-Serialized -Root $repoRoot -Telo {
    $zapis = -not $Check -and $PSCmdlet.ShouldProcess('odvozené přehledy', 'Přegenerovat ze záznamů')
    if ([IO.Directory]::Exists((Join-Path $repoRoot 'dev/evidence'))) {
        if (Update-RbadIndex -Root $repoRoot -Check:(-not $zapis)) { $rozesle.Add('dev/evidence/INDEX.md') }
    }
    if ($null -ne $citaceDir -and [IO.Directory]::Exists($citaceDir)) {
        if (Update-RbadCitaceIndex -Slozka $citaceDir -Check:(-not $zapis)) { $rozesle.Add("$citace/INDEX.md") }
    }
    if ([IO.File]::Exists((Join-Path $repoRoot 'dev/SPRINTY.md'))) {
        if (Update-RbadSprinty -Root $repoRoot -Check:(-not $zapis)) { $rozesle.Add('dev/SPRINTY.md') }
    }
}

# Registr zadání má vlastní generátor; bere si zámek sám, proto až za blokem (zámek není reentrantní).
$registr = Join-Path $repoRoot 'dev/zadani/README.md'
if ([IO.File]::Exists($registr)) {
    $argumenty = @{}
    if ($Check) { $argumenty['Check'] = $true }
    elseif ($WhatIfPreference) { $argumenty['WhatIf'] = $true }
    $null = & "$PSScriptRoot/sync-zadani.ps1" @argumenty *>&1
    if ($LASTEXITCODE -ne 0) {
        if ($Check) { $rozesle.Add('dev/zadani/README.md') }
        else { throw 'Přegenerování registru zadání selhalo; spusť tools/sync-zadani.ps1 ručně.' }
    }
}

if ($Check) {
    if ($rozesle.Count -eq 0) {
        Write-Host 'Odvozené přehledy odpovídají záznamům.'
        exit 0
    }
    Write-Host 'Odvozené přehledy se rozešly se záznamy:' -ForegroundColor Red
    foreach ($r in $rozesle) { Write-Host "  ~ $r" }
    Write-Host 'Spusť tools/sync-prehledy.ps1 bez -Check (po sloučení větví patří do commitu sloučení).'
    exit 1
}

if ($rozesle.Count) { Write-Host "Přegenerováno ze záznamů: $($rozesle -join ', ')." }
else { Write-Host 'Přehledy evidence, citací a sprintů odpovídají záznamům, nic se nemění.' }
Write-Host 'Registr zadání srovnán z hlaviček (sync-zadani.ps1).'
Write-Host 'Nástroj nic necommitoval.'
exit 0
