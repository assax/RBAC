# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Vypíše otevřené otázky na autora napříč evidencí: záznamy GAP ve stavu `otevřeno` a otázky Qn
(záznam, Qn, první řádek otázky a jestli má návrh).

.DESCRIPTION
Otázky stojí u textu, kterého se týkají (`**Q2:** …`, pod ní `**A:** …`), ne v jednom rostoucím
souboru. Otevřená je otázka bez odpovědi a otázka, na kterou je jen návrh ARCH se značkou
`(návrh, AI)`. Rozhodnutí, které záznam přesahuje, je záznam GAP; ve stavu `otevřeno` se vypíše
taky — i ten, který vznikl migrací ze souboru otázek a otázku Qn nemá.
ARCH tenhle výpis pouští po vyčištění kontextu místo čtení záznamů.

Ukončené (`realizovano/`), odložené a zamítnuté záznamy se vynechávají, pokud nedáš `-Vse`.
Nic nezapisuje.

.EXAMPLE
.\tools\get-otazky.ps1

.EXAMPLE
.\tools\get-otazky.ps1 -Id REQ-RL-00083
#>
[CmdletBinding()]
param(
    # Jen otázky jednoho záznamu (nové i původní číslo).
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Id,

    # I záznamy mimo rozpracovano/.
    [switch] $Vse
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"

$zaznamy = @(Get-RbadZaznamy -Root $repoRoot)
if ($Id) { $zaznamy = @(Find-RbadZaznam -Root $repoRoot -Id $Id -Zaznamy $zaznamy) }
elseif (-not $Vse) { $zaznamy = @($zaznamy | Where-Object Slozka -eq 'rozpracovano') }

$pocet = 0
$pocetGap = 0
foreach ($z in $zaznamy) {
    # Otevřené rozhodnutí je samo otázkou na autora; otázky převedené migrací ze souboru otázek
    # jsou GAP bez Qn, takže bez tohohle řádku by po vyčištění kontextu zmizely z výpisu.
    if ($z.Druh -eq 'gap' -and $z.Stav -eq 'otevřeno') {
        $nazev = $z.Nazev
        if ($nazev.Length -gt 100) { $nazev = $nazev.Substring(0, 100).TrimEnd() + '…' }
        Write-Output ('{0,-13} GAP  [otevřeno] {1}' -f $z.Id, $nazev)
        $pocetGap++
    }
    foreach ($q in @($z.Otazky | Where-Object Otevrena)) {
        $znacka = if ($q.Odpoved -eq 'navrh') { 'návrh AI' } else { 'bez návrhu' }
        $text = $q.Text
        if ($text.Length -gt 100) { $text = $text.Substring(0, 100).TrimEnd() + '…' }
        Write-Output ('{0,-13} Q{1,-3} [{2}] {3}' -f $z.Id, $q.Cislo, $znacka, $text)
        $pocet++
    }
}

# Soubor otázek, který migrace nepřevedla (klíč OTAZKY_NEPREVEDENO v manifestu), se ohlásí celý.
$manifest = Join-Path $repoRoot 'dev/.rbad.json'
if (Test-Path -LiteralPath $manifest -PathType Leaf) {
    $m = [IO.File]::ReadAllText($manifest, [Text.Encoding]::UTF8) | ConvertFrom-Json
    if ($m.PSObject.Properties.Name -contains 'hodnoty' -and $m.hodnoty.PSObject.Properties.Name -contains 'OTAZKY_NEPREVEDENO') {
        $cesta = [string] $m.hodnoty.OTAZKY_NEPREVEDENO
        if (-not [string]::IsNullOrWhiteSpace($cesta) -and (Test-Path -LiteralPath (Join-Path $repoRoot $cesta) -PathType Leaf)) {
            Write-Output "Nepřevedený soubor otázek: $cesta — otázky v něm převeď ručně na GAP (new-zaznam.ps1 -Druh gap)."
        }
    }
}

Write-Host ''
Write-Host "Otevřených otázek: $pocet. Otevřených rozhodnutí GAP: $pocetGap."
exit 0
