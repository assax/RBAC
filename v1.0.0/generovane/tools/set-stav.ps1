# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Změní stav požadavku (P-NNN), nebo chyby (B-NNN) přesunem do jiné složky stavu.

.DESCRIPTION
Stav položky je **složka, ve které soubor leží**, ne pole uvnitř: kdo hledá otevřené, vylistuje
jednu složku a nic nečte. Změna stavu je přesun; soubor sledovaný gitem se přesouvá `git mv`,
aby historie zůstala čitelná jako přejmenování. Skript pak přegeneruje `INDEX.md`.

- `odlozeno` a `zamitnuto` vyžadují důvod; připíše se do hlavičky s datem.
- `realizovano` vyžaduje vazbu na zadání (Z-NNN); položka tam jde až s převzetím sprintu.

Používá ARCH. Nic necommituje.

.EXAMPLE
.\tools\set-stav.ps1 -Id P-083 -Stav odlozeno -Duvod 'Až po vydání 1.0; závisí na P-090.'

.EXAMPLE
.\tools\set-stav.ps1 -Id B-012 -Stav realizovano -Zadani Z-031
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^(?i)[PB]-?\d{3,}$')]
    [string] $Id,

    [Parameter(Mandatory)]
    [ValidateSet('rozpracovano', 'realizovano', 'odlozeno', 'zamitnuto')]
    [string] $Stav,

    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Duvod,

    # Zadání, které položku realizuje (Z-NNN). Zapíše se do pole Zadání.
    [ValidatePattern('^(Z-\d{3})?$')]
    [string] $Zadani
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"

$prefix = $Id.Substring(0, 1).ToUpperInvariant()
$cislo = [int] ($Id -replace '^(?i)[PB]-?', '')
$klic = if ($prefix -eq 'P') { 'pozadavky' } else { 'chyby' }
$d = Get-RbadDruh $klic
$idNorm = '{0}-{1}' -f $prefix, $cislo.ToString('000')

if ($Stav -in @('odlozeno', 'zamitnuto') -and [string]::IsNullOrWhiteSpace($Duvod)) {
    throw "Stav '$Stav' vyžaduje -Duvod. Položka se nemaže a bez důvodu by za půl roku nikdo nevěděl proč."
}

$hotovo = $false
Invoke-Serialized -Root $repoRoot -Telo {
    $polozky = @(Get-RbadPolozky -Root $repoRoot -Druh $klic | Where-Object Cislo -eq $cislo)
    if ($polozky.Count -eq 0) { throw "Položka $idNorm v $($d.Slozka)/ neexistuje." }
    if ($polozky.Count -gt 1) {
        throw "Položka $idNorm je ve víc složkách: $(($polozky | ForEach-Object { $_.Stav }) -join ', '). Nejdřív to srovnej."
    }
    $p = $polozky[0]
    $text = [IO.File]::ReadAllText($p.Soubor.FullName)
    $puvodni = $text

    if ($Zadani) { $text = Set-RbadPole $text 'Zadání' $Zadani }
    if ($Stav -eq 'realizovano') {
        $vazba = Get-RbadPole $text 'Zadání'
        if ([string]::IsNullOrWhiteSpace($vazba) -or $vazba -notmatch 'Z-\d{3}') {
            throw "Do 'realizovano' jde položka až s převzatým zadáním; doplň -Zadani Z-NNN."
        }
    }
    if (-not [string]::IsNullOrWhiteSpace($Duvod)) {
        $datum = (Get-Date).ToString('yyyy-MM-dd')
        $text = Set-RbadPole $text 'Důvod' "$datum — $($Duvod.Trim())"
    }

    $cil = Join-Path (Join-Path (Join-Path $repoRoot $d.Slozka) $Stav) $p.Soubor.Name
    if (-not $PSCmdlet.ShouldProcess($p.Soubor.FullName, "Stav $($p.Stav) → $Stav")) { return }

    if ($text -ne $puvodni) { Set-TextAtomic -Path $p.Soubor.FullName -Text $text }
    $presunuto = $false
    try {
        if ($p.Stav -ne $Stav) {
            if (Test-Path -LiteralPath $cil) { throw "Cílový soubor už existuje: $cil" }
            Move-RbadSoubor -Root $repoRoot -Z $p.Soubor.FullName -Do $cil
            $presunuto = $true
        }
        $null = Update-RbadIndex -Root $repoRoot -Druh $klic
    }
    catch {
        if ($presunuto) { Move-RbadSoubor -Root $repoRoot -Z $cil -Do $p.Soubor.FullName }
        if ($text -ne $puvodni) { Set-TextAtomic -Path $p.Soubor.FullName -Text $puvodni }
        throw
    }
    $script:hotovo = $true
    $script:zStavu = $p.Stav
}

if ($script:hotovo) {
    Write-Host "$idNorm`: $($script:zStavu) → $Stav"
    Write-Host "Přehled přegenerován: $($d.Slozka)/INDEX.md"
    Write-Host 'Nástroj nic necommitoval.'
}

exit 0
