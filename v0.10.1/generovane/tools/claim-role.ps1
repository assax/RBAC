# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Zapíše, kdo právě drží roli, a odmítne ji sebrat živému držiteli.

.DESCRIPTION
Nad jedním pracovním stromem pracuje víc session a poslední zápis vyhrává. Dva agenti v téže
roli si tedy přepisují práci, aniž se to dozvědí. Držení se proto zapisuje do hlavičky status
souboru té role — tam, kam se každý agent stejně dívá na začátku úkolu.

**Roli si agent nebere sám.** Skript se spouští jen na přímý pokyn autora („jsi DEV“).

Není to zámek: dvě session mohou skript spustit ve stejnou chvíli a pracovní strom nemá transakce.
Je to signalizace mezi spolupracujícími agenty, která chytá roztržitost, ne souběh.

.EXAMPLE
.\tools\claim-role.ps1 -Role dev -Session 'Symbolon DEV' -Model 'Claude Opus 5'

.EXAMPLE
.\tools\claim-role.ps1 -Show

.EXAMPLE
.\tools\claim-role.ps1 -Role dev -Release
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    [ValidateSet('arch', 'dev')]
    [string] $Role,

    # Jméno session tak, jak ji vidíš v nástroji (např. „Symbolon DEV“).
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Session,

    # Model a úsilí, ať je poznat, kdo roli zrovna obsluhuje.
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Model,

    # Jen vypsat, kdo které role drží.
    [switch] $Show,

    # Uvolnit roli (končím).
    [switch] $Release,

    # Převzít roli živému držiteli. Zapíše se, po kom.
    [switch] $Force,

    # Po kolika hodinách bez oživení je držení považované za zapomenuté.
    [int] $StaleHours = 12
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$soubory = @{ arch = 'dev/agent-architekt.md'; dev = 'dev/agent-vyvojar.md' }
$znaky = @{ arch = 'ARCH'; dev = 'DEV' }
$utf8 = [Text.UTF8Encoding]::new($false)
$format = 'yyyy-MM-dd HH:mm'
$culture = [Globalization.CultureInfo]::InvariantCulture

function Get-Pole {
    param([string] $Text, [string] $Nazev)
    $m = [regex]::Matches($Text, "(?m)^\|\s*\*\*$([regex]::Escape($Nazev))\*\*\s*\|\s*(.*?)\s*\|\s*$")
    if ($m.Count -ne 1) { return $null }
    return $m[0].Groups[1].Value
}

function Set-Pole {
    param([string] $Text, [string] $Nazev, [string] $Hodnota)
    $vzor = "(?m)^\|\s*\*\*$([regex]::Escape($Nazev))\*\*\s*\|.*$"
    $radek = "| **$Nazev** | $Hodnota |"
    if ([regex]::Matches($Text, $vzor).Count -eq 1) {
        return [regex]::Replace($Text, $vzor, { $radek })
    }
    # Pole ještě není – vloží se za poslední řádek úvodní tabulky.
    $tabulka = [regex]::Matches($Text, '(?m)^\|.*\|\s*$')
    if ($tabulka.Count -eq 0) { throw "Status $Nazev nemá úvodní tabulku, do které by se držení zapsalo." }
    $posledni = $tabulka[$tabulka.Count - 1]
    $konec = $posledni.Index + $posledni.Length
    return $Text.Substring(0, $konec) + "`n" + $radek + $Text.Substring($konec)
}

function Read-Drzeni {
    param([string] $Klic)
    $cesta = Join-Path $repoRoot $soubory[$Klic]
    if (-not (Test-Path -LiteralPath $cesta -PathType Leaf)) {
        return [pscustomobject]@{ Klic = $Klic; Cesta = $cesta; Existuje = $false }
    }
    $text = [IO.File]::ReadAllText($cesta)
    $drzi = Get-Pole $text 'Drží roli'
    $ozila = Get-Pole $text 'Naposledy ožila'
    # [ref] pro out DateTime potřebuje předem otypovanou proměnnou, jinak se přetížení nenajde.
    [datetime] $cas = [datetime]::MinValue
    $mameCas = $false
    if ($ozila) {
        $mameCas = [datetime]::TryParseExact($ozila, $format, $culture, [Globalization.DateTimeStyles]::None, [ref] $cas)
    }
    # Volné je prázdno, pomlčka, slovo „volné" i obvyklé „— volné".
    $ocistene = ($drzi -replace '[—–-]', '').Trim()
    $volne = [string]::IsNullOrWhiteSpace($ocistene) -or $ocistene -in @('volné', 'volne')
    $stare = (-not $mameCas) -or ((Get-Date) - $cas).TotalHours -gt $StaleHours
    return [pscustomobject]@{
        Klic     = $Klic
        Cesta    = $cesta
        Existuje = $true
        Text     = $text
        Drzi     = $drzi
        Ozila    = $ozila
        Volne    = $volne
        Zapomenute = (-not $volne) -and $stare
    }
}

function Write-Prehled {
    foreach ($klic in @('arch', 'dev')) {
        $s = Read-Drzeni $klic
        $znak = $znaky[$klic]
        if (-not $s.Existuje) { Write-Host "$znak — status chybí ($($soubory[$klic]))"; continue }
        if ($s.Volne) { Write-Host "$znak — volné" }
        elseif ($s.Zapomenute) { Write-Warning "$znak — $($s.Drzi), naposledy ožila $($s.Ozila) (zapomenuté, starší než $StaleHours h)" }
        else { Write-Host "$znak — $($s.Drzi), naposledy ožila $($s.Ozila)" }
    }
}

if ($Show -or -not $Role) {
    Write-Prehled
    if (-not $Role) { return }
}

$stav = Read-Drzeni $Role
if (-not $stav.Existuje) { throw "Chybí status role: $($stav.Cesta)" }
$znak = $znaky[$Role]
$ted = (Get-Date).ToString($format)

if ($Release) {
    $text = Set-Pole $stav.Text 'Drží roli' '— volné'
    $text = Set-Pole $text 'Naposledy ožila' $ted
    if ($PSCmdlet.ShouldProcess($stav.Cesta, "Uvolnit roli $znak")) {
        [IO.File]::WriteAllText($stav.Cesta, $text, $utf8)
        Write-Host "Role $znak uvolněna."
    }
    return
}

if (-not $Session) { throw "Chybí -Session: napiš, jak se tahle session jmenuje (např. 'Symbolon $znak')." }
$kdo = if ($Model) { "$($Session.Trim()) · $($Model.Trim())" } else { $Session.Trim() }

$prevzato = $null
if (-not $stav.Volne -and $stav.Drzi -ne $kdo) {
    if ($stav.Zapomenute) {
        $prevzato = "zapomenuté držení $($stav.Drzi)"
    }
    elseif ($Force) {
        $prevzato = "živé držení $($stav.Drzi)"
    }
    else {
        Write-Host ''
        Write-Host "Roli $znak už drží někdo jiný:" -ForegroundColor Red
        Write-Host "  $($stav.Drzi), naposledy ožila $($stav.Ozila)"
        Write-Host ''
        Write-Host 'Nic se nezapsalo. Ozvi se autorovi; převzít jde jen s -Force.'
        exit 1
    }
}

$text = Set-Pole $stav.Text 'Drží roli' $kdo
if ($stav.Volne -or $stav.Drzi -ne $kdo) { $text = Set-Pole $text 'Obsazeno od' $ted }
$text = Set-Pole $text 'Naposledy ožila' $ted

if ($PSCmdlet.ShouldProcess($stav.Cesta, "Zapsat držení role $znak")) {
    [IO.File]::WriteAllText($stav.Cesta, $text, $utf8)
    if ($prevzato) { Write-Warning "Role $znak převzata: $prevzato." }
    Write-Host "Roli $znak drží: $kdo (od $ted)."
    Write-Host 'Skript nic necommitoval.'
}
