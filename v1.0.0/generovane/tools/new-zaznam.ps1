# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Založí nový záznam evidence (REQ, BUG, GAP, SPEC) ze šablony ve složce `rozpracovano/`.

.DESCRIPTION
Evidence je složka malých souborů: ARCH čte jen záznam, na kterém pracuje. Číslo nese prefix autora
z identity klonu (`REQ-RL-00083`), má pět číslic a vlastní řadu pro každý druh a autora; bez identity
skript selže s návodem. Číslo se nesmí brát z paměti. Skript ho zjistí ze jmen souborů pod
krátkým zámkem, soubor vytvoří výhradně (druhý zápis se stejným číslem selže) a přegeneruje
`dev/evidence/INDEX.md`. Zakládá a vlastní ARCH. Pravidla jsou v `dev/evidence/README.md`.

Nahrazuje `new-polozka.ps1` z rozpracované 1.0.0.

.EXAMPLE
.\tools\new-zaznam.ps1 -Druh req -Nazev 'Export do PDF' -Zdroj 'cit. C-RL-042'

.EXAMPLE
.\tools\new-zaznam.ps1 -Druh bug -Nazev 'Náhled se po zavření záložky nevyčistí' -Zdroj 'revize R-RL-012 N2' -Zavaznost P1

.EXAMPLE
.\tools\new-zaznam.ps1 -Druh spec -Nazev 'Export a tisk' -Zdroj 'chat' -VychaziZ 'REQ-RL-00083, GAP-00004'
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    [Parameter(Mandatory)]
    [ValidateSet('req', 'bug', 'gap', 'spec')]
    [string] $Druh,

    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Nazev,

    # Odkud záznam přišel: cit. C-042, chat, revize R-012 N2, eskalace sprintu 031.
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Zdroj = 'chat',

    # Nepovinný první text; zapíše se jako citace do oddílu Koncept (REQ), Popis (BUG, GAP), nebo Shrnutí (SPEC).
    [string] $Text,

    # REQ a GAP.
    [ValidateSet('vysoká', 'běžná', 'nízká')]
    [string] $Priorita = 'běžná',

    # BUG: stejná stupnice jako nálezy revize.
    [ValidateSet('P1', 'P2', 'P3', 'neuvedeno')]
    [string] $Zavaznost = 'neuvedeno',

    # BUG: verze, ve které se chyba projevila.
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Verze = 'neuvedeno',

    # SPEC: čísla REQ a GAP, ze kterých návrh vychází.
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $VychaziZ = 'neuvedeno',

    # Čísla souvisejících záznamů.
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Souvislosti = 'žádné'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"

$prefix = Get-RbadPrefix -Root $repoRoot
$d = Get-RbadDruh $Druh
$koren = Join-Path $repoRoot $d.Slozka
if (-not (Test-Path -LiteralPath $koren -PathType Container)) {
    throw "Chybí evidence $($d.Slozka)/ — projekt ještě neprošel migrací na RBAD 1.0.0 (install.ps1 -Update)?"
}
$sablonaCesta = Join-Path $repoRoot "dev/evidence/sablony/$($d.Druh).md"
if (-not (Test-Path -LiteralPath $sablonaCesta -PathType Leaf)) {
    throw "Chybí šablona $sablonaCesta — přegeneruj procesní soubory (install.ps1 -Update)."
}

# --- všechno, co nepotřebuje číslo, se připraví před zámkem ------------------------------
# Pod zámkem se jen přidělí číslo, založí soubor a přegeneruje přehled. Na zatíženém stroji je
# první volání cmdletů a regulárních výrazů v čerstvém procesu pomalé (sekundy); kdyby běželo
# pod zámkem, osm souběžných zápisů by na sebe čekalo déle než timeout zámku (nález A01).
$sablona = [IO.File]::ReadAllText($sablonaCesta).Replace("`r`n", "`n")
$sablona = [regex]::Replace($sablona, '\A(<!--.*?-->\s*\n)+', '', [Text.RegularExpressions.RegexOptions]::Singleline)

$datum = Format-RbadCas 'yyyy-MM-dd'
$uvod = if ([string]::IsNullOrWhiteSpace($Text)) {
    '> Doplní ARCH doslovně podle autora, nebo odkazem na citaci.'
}
else {
    (@($Text.Trim() -split "`r?`n") | ForEach-Object { "> $($_.TrimEnd())".TrimEnd() }) -join "`n"
}
$hodnoty = [ordered]@{
    NAZEV       = $Nazev.Trim()
    DATUM       = $datum
    ZDROJ       = if ([string]::IsNullOrWhiteSpace($Zdroj)) { 'neuvedeno' } else { $Zdroj.Trim() }
    TEXT        = $uvod
    PRIORITA    = $Priorita
    ZAVAZNOST   = $Zavaznost
    VERZE       = if ([string]::IsNullOrWhiteSpace($Verze)) { 'neuvedeno' } else { $Verze.Trim() }
    VYCHAZI_Z   = if ([string]::IsNullOrWhiteSpace($VychaziZ)) { 'neuvedeno' } else { $VychaziZ.Trim() }
    SOUVISLOSTI = if ([string]::IsNullOrWhiteSpace($Souvislosti)) { 'žádné' } else { $Souvislosti.Trim() }
}
foreach ($k in $hodnoty.Keys) { $sablona = $sablona.Replace("[[$k]]", $hodnoty[$k]) }
$slug = ConvertTo-RbadSlug $Nazev
$cilSlozka = Join-Path $koren 'rozpracovano'
# Zahřátí: přehled se sestaví jednou naprázdno, ať se moduly a výrazy načtou mimo zámek.
# Mimo zámek může jiný proces právě zakládat záznam a držet ho otevřený; zahřátí je jen
# optimalizace, takže jeho selhání nevadí. Skutečný přehled se sestaví pod zámkem.
try { $null = New-RbadIndexText -Root $repoRoot } catch { $null = $_ }

$vysledneId = $null
Invoke-Serialized -Root $repoRoot -Telo {
    $cislo = Get-RbadDalsiCislo -Root $repoRoot -D $d -Autor $prefix
    $id = Format-RbadId $d.Prefix $cislo -Autor $prefix
    $soubor = Join-Path $cilSlozka "$id-$slug.md"
    $obsah = $sablona.Replace('[[ID]]', $id)

    if (-not $PSCmdlet.ShouldProcess($soubor, "Založit $id")) { return }
    New-TextFileExclusive -Path $soubor -Text ($obsah.TrimEnd() + "`n")
    try {
        $null = Update-RbadIndex -Root $repoRoot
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
    Write-Host 'Přehled přegenerován: dev/evidence/INDEX.md'
    Write-Host 'Nástroj nic necommitoval.'
}

# Výslovná nula: bez ní zůstane $LASTEXITCODE z předchozího běhu a volající
# nepozná úspěch od cizího selhání.
exit 0
