# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Založí nový požadavek (P-NNN), nebo chybu (B-NNN) jako samostatný soubor ve složce `rozpracovano/`.

.DESCRIPTION
Požadavky a chyby jsou složky malých souborů, ne jeden rostoucí soubor: ARCH čte jen položku,
na které pracuje. Číslo je sdílený čítač a nesmí se brát z paměti; skript ho zjistí ze všech
složek stavu, soubor vytvoří výhradně (druhý zápis se stejným číslem selže) a přegeneruje
`INDEX.md`. Zakládá a vlastní ARCH.

.EXAMPLE
.\tools\new-polozka.ps1 -Druh pozadavek -Nazev 'Export do PDF' -Zdroj 'cit. 42'

.EXAMPLE
.\tools\new-polozka.ps1 -Druh chyba -Nazev 'Náhled se po zavření záložky nevyčistí' -Zdroj 'chat'
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    [Parameter(Mandatory)]
    [ValidateSet('pozadavek', 'chyba')]
    [string] $Druh,

    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Nazev,

    # Odkud položka přišla: cit. N, chat, revize R-NNN, eskalace ze sprintu NNN.
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Zdroj = 'chat',

    # Nepovinný první popis; zapíše se jako citace do sekce Popis.
    [string] $Text
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"

$klic = if ($Druh -eq 'pozadavek') { 'pozadavky' } else { 'chyby' }
$d = Get-RbadDruh $klic
$koren = Join-Path $repoRoot $d.Slozka
if (-not (Test-Path -LiteralPath $koren -PathType Container)) {
    throw "Chybí evidence $($d.Slozka)/ — projekt ještě neprošel migrací na RBAD 1.0.0?"
}

$datum = (Get-Date).ToString('yyyy-MM-dd')
$popis = if ([string]::IsNullOrWhiteSpace($Text)) {
    '> Doplní ARCH doslovně podle autora, nebo odkazem na citaci.'
}
else {
    (@($Text.Trim() -split "`r?`n") | ForEach-Object { "> $($_.TrimEnd())".TrimEnd() }) -join "`n"
}

$vysledneId = $null
Invoke-Serialized -Root $repoRoot -Telo {
    $existujici = @(Get-RbadPolozky -Root $repoRoot -Druh $klic)
    $dalsi = if ($existujici.Count -eq 0) { 1 } else { ($existujici | Measure-Object -Property Cislo -Maximum).Maximum + 1 }
    $id = '{0}-{1}' -f $d.Prefix, $dalsi.ToString('000')
    $soubor = Join-Path (Join-Path $koren 'rozpracovano') ("$id-" + (ConvertTo-RbadSlug $Nazev) + '.md')

    if ($Druh -eq 'pozadavek') {
        $obsah = @"
# $id — $Nazev

| | |
|---|---|
| **Zapsáno** | $datum |
| **Zdroj** | $Zdroj |
| **Zadání** | – |
| **Rozhodl** | – |

## Popis

$popis

## Rozbor

- dopady, varianty, cena, riziko

## Otázky

Otázky na autora mají stálé číslo $($dalsi).M a nepřečíslovávají se; odpověď se připíše za šipku.

## Rozhodnutí

- zatím žádné
"@
    }
    else {
        $obsah = @"
# $id — $Nazev

| | |
|---|---|
| **Zapsáno** | $datum |
| **Zdroj** | $Zdroj |
| **Závažnost** | neuvedena |
| **Verze** | – |
| **Zadání** | – |

## Popis

$popis

## Kroky

1. …

## Očekávané

## Skutečné

## Rozbor

## Rozhodnutí

- zatím žádné; chyba se neopravuje, dokud o tom nerozhodne autor
"@
    }

    if (-not $PSCmdlet.ShouldProcess($soubor, "Založit $id")) { return }
    New-TextFileExclusive -Path $soubor -Text ($obsah.TrimEnd() + "`n")
    try {
        $null = Update-RbadIndex -Root $repoRoot -Druh $klic
    }
    catch {
        Remove-Item -LiteralPath $soubor -Force -ErrorAction SilentlyContinue
        throw
    }
    $script:vysledneId = $id
    $script:vyslednySoubor = $soubor
}

if ($script:vysledneId) {
    Write-Host "Založeno $($script:vysledneId): $($script:vyslednySoubor)"
    Write-Host "Přehled přegenerován: $($d.Slozka)/INDEX.md"
    Write-Host 'Nástroj nic necommitoval.'
}

# Výslovná nula: bez ní zůstane $LASTEXITCODE z předchozího běhu a volající
# nepozná úspěch od cizího selhání.
exit 0
