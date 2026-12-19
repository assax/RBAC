<#
.SYNOPSIS
Pomocné funkce testů: identita autora v klonu a seznam autorů v manifestu (BACKLOG 60).

.DESCRIPTION
Identitu klonu `dev/.rbad.local.json`, pole `autori` v manifestu, stav ARCH a frontu autora zakládá
instalátor (`install.ps1 -Prefix`, `-Autor`). Tyhle funkce slouží jen scénářům, které instalátor
z principu udělat nedovolí:

- `Set-TestAutor` přepne v **jednom** adresáři identitu na jiného autora (instalátor prefix klonu
  nemění) a nastaví pole `autori`; tak se v jednom projektu simulují dva klony;
- `Get-TestVetev` vrátí pracovní větev z identity klonu: git repozitář testu se zakládá na ní,
  protože nástroje sprintu na jiné větvi odmítnou pracovat (R-005 N6).

Manifest zůstává úplný, i s polem `autori` (R-005 N9): sady zakládají čísla nástroji, nebo
s prefixem autora; staré číslo bez prefixu smí mít jen záznam, který zná commit.

.EXAMPLE
. "$PSScriptRoot/pomocne-autor.ps1"
Set-TestAutor -Projekt $p -Prefix KK -Vetev 'feature/kk' -Autori RL, KK
#>

function Set-TestAutor {
    param(
        [Parameter(Mandatory)] [string] $Projekt,
        [Parameter(Mandatory)] [string] $Prefix,
        # Pracovní větev autora; prázdná = vývojová větev z manifestu (VETEV_VYVOJ).
        [AllowEmptyString()] [string] $Vetev = 'dev',
        # Prefixy v poli autori manifestu; bez něj jen tenhle autor.
        [string[]] $Autori,
        # Vlastník projektu; bez něj první z -Autori.
        [string] $Vlastnik,
        # Nezakládat stav ARCH a frontu autora (scénář, který jejich chybění kontroluje).
        [switch] $BezSouboruArch
    )
    $utf8 = [Text.UTF8Encoding]::new($false)
    $dev = Join-Path $Projekt 'dev'
    $identita = [ordered]@{ prefix = $Prefix; vetev = $Vetev }
    [IO.File]::WriteAllText((Join-Path $dev '.rbad.local.json'), ((($identita | ConvertTo-Json) -replace "`r`n", "`n") + "`n"), $utf8)

    if (-not $Autori) { $Autori = @($Prefix) }
    if (-not $Vlastnik) { $Vlastnik = $Autori[0] }
    $manifestCesta = Join-Path $dev '.rbad.json'
    $manifest = [IO.File]::ReadAllText($manifestCesta, $utf8) | ConvertFrom-Json
    $pole = @($Autori | ForEach-Object { [pscustomobject][ordered]@{ prefix = $_; vlastnik = ($_ -eq $Vlastnik) } })
    if ($manifest.PSObject.Properties.Name -contains 'autori') { $manifest.autori = $pole }
    else { $manifest | Add-Member -NotePropertyName 'autori' -NotePropertyValue $pole }
    [IO.File]::WriteAllText($manifestCesta, ((($manifest | ConvertTo-Json -Depth 20) -replace "`r`n", "`n") + "`n"), $utf8)

    if (-not $BezSouboruArch) {
        foreach ($soubor in @("dev/agent-architekt-$Prefix.md", "dev/zadani/FRONTA-$Prefix.md")) {
            $cil = Join-Path $Projekt $soubor
            if (-not (Test-Path -LiteralPath $cil)) { [IO.File]::WriteAllText($cil, "# $soubor`n", $utf8) }
        }
    }
}

function Get-TestVetev {
    # Pracovní větev z identity klonu (dev/.rbad.local.json); bez identity 'dev'.
    param([Parameter(Mandatory)] [string] $Projekt)
    $cesta = Join-Path $Projekt 'dev/.rbad.local.json'
    if (-not (Test-Path -LiteralPath $cesta -PathType Leaf)) { return 'dev' }
    $identita = [IO.File]::ReadAllText($cesta) | ConvertFrom-Json
    if ([string]::IsNullOrWhiteSpace([string] $identita.vetev)) { return 'dev' }
    return [string] $identita.vetev
}
