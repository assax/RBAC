# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Přegeneruje seznam zadání v dev/zadani/README.md z hlaviček souborů Z-RL-001 (i starších Z-062).

.DESCRIPTION
Stav jedné práce se dřív objevoval na dvou místech ručně: v hlavičce zadání a v řádku
registru. Dvě ručně udržované kopie se rozejdou a odběratel pak čte jiný stav, než jaký
je pravdou (nález A04). Od 1.0.0 ho po změně stavu spouští i new-sprint.ps1 a close-sprint.ps1.

Kanonický je **stav v hlavičce zadání**. Tenhle nástroj z hlaviček odvodí seznam a zapíše
ho do registru za značku projektové části. Nic jiného v registru nemění.

Deterministický úkon patří skriptu, ne modelu — proto tohle existuje.

.EXAMPLE
.\tools\sync-zadani.ps1

.EXAMPLE
.\tools\sync-zadani.ps1 -WhatIf
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    # Jen zkontrolovat, že registr sedí; nic nezapisovat. Nesedí-li, skončí kódem 1.
    [switch] $Check
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"

$zadaniDir = Join-Path $repoRoot 'dev/zadani'
$registrPath = Join-Path $zadaniDir 'README.md'
if (-not (Test-Path -LiteralPath $registrPath -PathType Leaf)) {
    throw "Chybí registr zadání: $registrPath"
}

$nadpis = '## Seznam'

function Get-Pole {
    param([string] $Text, [string] $Nazev)
    $m = [regex]::Match($Text, "(?m)^\|\s*\*\*$([regex]::Escape($Nazev))\*\*\s*\|\s*(.*?)\s*\|\s*$")
    if (-not $m.Success) { return '' }
    return $m.Groups[1].Value.Trim()
}

function Get-Nazev {
    param([string] $Text, [string] $Id)
    $m = [regex]::Match($Text, "(?m)^#\s*$([regex]::Escape($Id))\s*[—–-]\s*(.+?)\s*$")
    if ($m.Success) { return $m.Groups[1].Value }
    return '(bez názvu)'
}

function New-Seznam {
    # Řadí se podle autora a hodnoty čísla, ne podle textu: jinak by Z-RL-1000 stálo před Z-RL-999.
    # Starý tvar bez prefixu (Z-062) jde první. Ordinálně: v cs-CZ by prefix CH stál za HA (R-005 N13).
    $tasky = @(Get-RbadSerazene @(Get-ChildItem -LiteralPath $zadaniDir -Filter 'Z-*.md' -File) {
            param($f) (Get-RbadRazeni Z $f.Name) + '|' + $f.Name })
    $radky = [Collections.Generic.List[string]]::new()
    $radky.Add('| # | Task | Cíl | Stav | Výsledek |')
    $radky.Add('|---|---|---|---|---|')

    foreach ($task in $tasky) {
        $c = ConvertFrom-RbadCislo Z $task.Name -Volne
        if ($null -eq $c -or $task.Name.Substring($c.Text.Length) -notmatch '^-') { continue }
        $id = $c.Text
        $cislo = $id.Substring(2)
        $obsah = [IO.File]::ReadAllText($task.FullName)

        $stav = Get-Pole $obsah 'Stav'
        if (-not $stav) { $stav = '?' }
        $vysledek = Get-Pole $obsah 'Výsledek'
        if (-not $vysledek) { $vysledek = '–' }
        $nazev = Get-Nazev $obsah $id

        # Svislítko by rozbilo tabulku; v přehledu se nahradí, kanonický text tím netrpí.
        foreach ($x in @('nazev', 'stav', 'vysledek')) {
            Set-Variable -Name $x -Value ((Get-Variable -Name $x -ValueOnly) -replace '\|', '\|')
        }
        $radky.Add("| $cislo | [$id]($($task.Name)) | $nazev | $stav | $vysledek |")
    }
    return ($radky -join "`n")
}

Invoke-Serialized -Root $repoRoot -Telo {

    $registr = [IO.File]::ReadAllText($registrPath)
    $index = $registr.IndexOf($nadpis)
    if ($index -lt 0) { throw "V $registrPath chybí nadpis '$nadpis'." }

    # Přepisuje se jen to, co je POD značkou projektové části. Značka stojí pod nadpisem
    # a do 0.14.1 se přepisovalo od nadpisu, takže sync ji smazal a příští -Update pak
    # celý registr odmítl jako ručně změněný (BACKLOG 29). Chybí-li značka – třeba po
    # takovém syncu – vloží se zpátky, takže nástroj poškozený soubor sám opraví.
    $znacka = '<!-- RBAD:PROJEKTOVA-CAST — obsah pod tímto řádkem patří projektu a RBAD ho při aktualizaci nepřepisuje. -->'
    $zaNadpisem = $index + $nadpis.Length
    $iZnacky = $registr.IndexOf('<!-- RBAD:PROJEKTOVA-CAST', $zaNadpisem)
    if ($iZnacky -ge 0) {
        $konecZnacky = $registr.IndexOf("`n", $iZnacky)
        if ($konecZnacky -lt 0) { $konecZnacky = $registr.Length }
        $hlava = $registr.Substring(0, $konecZnacky).TrimEnd("`r")
    }
    else {
        $hlava = $registr.Substring(0, $zaNadpisem) + "`n`n" + $znacka
    }
    $novy = $hlava + "`n`n" + (New-Seznam) + "`n"

    if ($novy -eq $registr) {
        Write-Host 'Seznam zadání odpovídá hlavičkám, nic se nemění.'
        return
    }

    if ($Check) {
        Write-Host ''
        Write-Host 'Seznam v dev/zadani/README.md neodpovídá hlavičkám zadání.' -ForegroundColor Red
        Write-Host 'Spusť tools/sync-zadani.ps1 bez -Check.'
        exit 1
    }

    if ($PSCmdlet.ShouldProcess($registrPath, 'Přegenerovat seznam zadání')) {
        Set-TextAtomic -Path $registrPath -Text $novy
        Write-Host 'Seznam zadání přegenerován z hlaviček.'
        Write-Host 'Skript nic necommitoval.'
    }
}

# Výslovná nula: bez ní zůstane $LASTEXITCODE z předchozího běhu a volající
# nepozná úspěch od cizího selhání.
exit 0
