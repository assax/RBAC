# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Složí úlomky změn a sekci [Nevydáno] do nové verze v CHANGELOG.md.

.DESCRIPTION
Při práci se CHANGELOG.md nečte ani needituje: každý sprint zapíše malý úlomek
`dev/changelog/nevydano/sprint-RL-001.md` (BACKLOG 38.4). Až při vydání tenhle skript:

1. sebere úlomky a případné položky, které už pod `## [Nevydáno]` jsou (projekty z doby před 1.0.0),
2. seřadí je podle kategorií Přidáno, Změněno, Opraveno, Vývojářské,
3. zapíše novou sekci `## [X.Y.Z] – datum` pod prázdné `## [Nevydáno]`,
4. úlomky odstraní (sledované gitem přes `git rm`).

Pokyn k vydání dává autor, ARCH připraví obsah a číslo, subagent provede (36.21). Skript
necommituje ani netaguje; příkazy vypíše.

.EXAMPLE
.\tools\vydani.ps1 -Verze 0.44.0

.EXAMPLE
.\tools\vydani.ps1 -Verze 0.44.0 -WhatIf
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^\d+\.\d+\.\d+$')]
    [string] $Verze,

    [ValidatePattern('^\d{4}-\d{2}-\d{2}$')]
    [string] $Datum = (Get-Date).ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"
$changelogPath = Join-Path $repoRoot 'CHANGELOG.md'
$ulomkyDir = Join-Path $repoRoot 'dev/changelog/nevydano'
$kategorie = @('Přidáno', 'Změněno', 'Opraveno', 'Vývojářské')

if (-not (Test-Path -LiteralPath $changelogPath -PathType Leaf)) { throw "Chybí $changelogPath" }

function Split-Kategorie {
    # Rozdělí markdown na položky podle nadpisů '### Kategorie'. Text mimo kategorie jde do 'Změněno'.
    param([string] $Text, [hashtable] $Cil)
    $aktualni = 'Změněno'
    $blok = [Collections.Generic.List[string]]::new()
    $flush = {
        $t = ($blok -join "`n").Trim()
        if ($t) { $Cil[$aktualni].Add($t) }
        $blok.Clear()
    }
    foreach ($r in ($Text -split "`r?`n")) {
        if ($r -match '^<!--.*-->\s*$') { continue }
        if ($r -match '^###\s+(.+?)\s*$') {
            & $flush
            $k = $Matches[1]
            if ($kategorie -notcontains $k) { throw "Neznámá kategorie '### $k'; povolené: $($kategorie -join ', ')." }
            $aktualni = $k
            continue
        }
        $blok.Add($r)
    }
    & $flush
}

$vysledek = $null
Invoke-Serialized -Root $repoRoot -Telo {
    $text = [IO.File]::ReadAllText($changelogPath).Replace("`r`n", "`n")
    if ($text -match "(?m)^## \[$([regex]::Escape($Verze))\]") { throw "CHANGELOG.md už sekci [$Verze] má." }

    $m = [regex]::Match($text, '(?ms)^## \[Nevydáno\][^\n]*\n(.*?)(?=^## \[|\z)')
    if (-not $m.Success) { throw 'CHANGELOG.md nemá sekci ## [Nevydáno].' }

    $podle = @{}
    foreach ($k in $kategorie) { $podle[$k] = [Collections.Generic.List[string]]::new() }
    Split-Kategorie $m.Groups[1].Value $podle

    # Úlomek sprint-RL-001.md, starší sprint-010.md: podle autora a hodnoty čísla, ne podle textu,
    # a ordinálně, nezávisle na kultuře (R-005 N13).
    $ulomky = @(if (Test-Path -LiteralPath $ulomkyDir -PathType Container) {
            Get-RbadSerazene @(Get-ChildItem -LiteralPath $ulomkyDir -Filter '*.md' -File) {
                param($f) (Get-RbadRazeni Sprint ($f.Name -replace '^sprint-', '')) + '|' + $f.Name }
        })
    foreach ($u in $ulomky) { Split-Kategorie ([IO.File]::ReadAllText($u.FullName)) $podle }

    $celkem = ($kategorie | ForEach-Object { $podle[$_].Count } | Measure-Object -Sum).Sum
    if ($celkem -eq 0) { throw 'Není co vydat: žádný úlomek ani položka pod [Nevydáno].' }

    $sekce = [Collections.Generic.List[string]]::new()
    $sekce.Add("## [Nevydáno]")
    $sekce.Add('')
    $sekce.Add("## [$Verze] – $Datum")
    foreach ($k in $kategorie) {
        if ($podle[$k].Count -eq 0) { continue }
        $sekce.Add('')
        $sekce.Add("### $k")
        $sekce.Add('')
        foreach ($p in $podle[$k]) { $sekce.Add($p) }
    }
    $novy = $text.Substring(0, $m.Index) + ($sekce -join "`n") + "`n`n" + $text.Substring($m.Index + $m.Length)

    if (-not $PSCmdlet.ShouldProcess($changelogPath, "Vydat $Verze ($celkem bloků, $($ulomky.Count) úlomků)")) { return }
    Set-TextAtomic -Path $changelogPath -Text $novy
    foreach ($u in $ulomky) {
        $null = & git -C $repoRoot ls-files --error-unmatch -- $u.FullName 2>$null
        if ($LASTEXITCODE -eq 0) {
            & git -C $repoRoot rm -q -- $u.FullName
            if ($LASTEXITCODE -ne 0) { throw "git rm selhal: $($u.FullName)" }
        }
        else { Remove-Item -LiteralPath $u.FullName -Force }
    }
    $script:vysledek = "$celkem bloků, $($ulomky.Count) úlomků"
}

if ($script:vysledek) {
    Write-Host "CHANGELOG.md: vydána sekce [$Verze] ($($script:vysledek))."
    Write-Host 'Nástroj nic necommitoval ani netagoval. Dál podle AGENTS.md § Vydání, například:'
    Write-Host "  git commit -m 'Vydání $Verze' -- CHANGELOG.md dev/changelog"
    Write-Host "  git tag v$Verze   (na větvi vydání)"
}
exit 0
