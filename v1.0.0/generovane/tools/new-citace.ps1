# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Zapíše citaci autora jako samostatný soubor C-NNN.md a přidělí jí další volné číslo.

.DESCRIPTION
Citace jsou složka malých souborů: kdo potřebuje citaci 42, otevře jen ji. Číslo je sdílený
čítač a nedá se brát z paměti; skript ho zjistí ze složky a soubor vytvoří výhradně, takže
dva souběžné zápisy nedostanou stejné číslo. Pak přegeneruje INDEX.md. Na citaci se odkazuje
jako „cit. N“.

.EXAMPLE
.\tools\new-citace.ps1 -Text 'ta animace strazcu je hrozna'

.EXAMPLE
.\tools\new-citace.ps1 -Text "prvni radek`ndruhy radek" -Note 'Navazuje na doporučení architekta.'
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    # Doslovný text autora. Nezkracuje se ani nepřeformátovává.
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string] $Text,

    # Nepovinná poznámka agenta pod citaci. Není součástí autorova textu.
    [string] $Note,

    # Složka s citacemi.
    [string] $Slozka = '{{CITACE}}'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$dir = if ([IO.Path]::IsPathRooted($Slozka)) { $Slozka } else { Join-Path $repoRoot $Slozka }
if (-not (Test-Path -LiteralPath $dir -PathType Container)) { throw "Chybí složka s citacemi: $dir" }

. "$PSScriptRoot/rbad-lib.ps1"

function Get-Citace {
    param([string] $Slozka)
    return @(Get-ChildItem -LiteralPath $Slozka -Filter 'C-*.md' -File |
            Where-Object Name -match '^C-(\d{3,})\.md$' |
            ForEach-Object { [pscustomobject]@{ Cislo = [int] ($_.Name -replace '^C-(\d+)\.md$', '$1'); Soubor = $_ } } |
            Sort-Object Cislo)
}

function New-IndexCitaci {
    param([string] $Slozka)
    $r = [Collections.Generic.List[string]]::new()
    $r.Add('<!-- Generuje tools/new-citace.ps1. Ručně se needituje. -->')
    $r.Add('')
    $r.Add('# Citace autora — přehled')
    $r.Add('')
    $r.Add('Doslovné výroky autora, jeden soubor na citaci. Odkazuje se na ně jako `cit. N`.')
    $r.Add('Nepřepisují se, nepřečíslovávají ani nemažou.')
    $r.Add('')
    $r.Add('| # | Zapsáno | Začátek |')
    $r.Add('|---|---|---|')
    foreach ($c in Get-Citace $Slozka) {
        $obsah = [IO.File]::ReadAllText($c.Soubor.FullName)
        $zapsano = [string] (Get-RbadPole $obsah 'Zapsáno')
        $prvni = [regex]::Match($obsah, '(?m)^>\s?(.*)$')
        $zacatek = if ($prvni.Success) { $prvni.Groups[1].Value.Trim() } else { '' }
        if ($zacatek.Length -gt 70) { $zacatek = $zacatek.Substring(0, 70).TrimEnd() + '…' }
        $zacatek = $zacatek -replace '\|', '\|'
        $r.Add("| $($c.Cislo) | $zapsano | [$zacatek]($($c.Soubor.Name)) |")
    }
    return ($r -join "`n") + "`n"
}

$pridano = 0
Invoke-Serialized -Root $repoRoot -Telo {
    $citace = @(Get-Citace $dir)
    $dalsi = if ($citace.Count -eq 0) { 1 } else { ($citace | Measure-Object -Property Cislo -Maximum).Maximum + 1 }
    $soubor = Join-Path $dir ('C-{0}.md' -f $dalsi.ToString('000'))

    $radky = [Collections.Generic.List[string]]::new()
    $radky.Add("# Citace $dalsi")
    $radky.Add('')
    $radky.Add('| | |')
    $radky.Add('|---|---|')
    $radky.Add("| **Zapsáno** | $((Get-Date).ToString('yyyy-MM-dd HH:mm')) |")
    $radky.Add('')
    foreach ($r in @($Text -split "`r?`n")) { $radky.Add(("> " + $r.TrimEnd()).TrimEnd()) }
    if (-not [string]::IsNullOrWhiteSpace($Note)) {
        $radky.Add('')
        $radky.Add("*($($Note.Trim()))*")
    }

    if (-not $PSCmdlet.ShouldProcess($soubor, "Přidat citaci $dalsi")) { return }
    New-TextFileExclusive -Path $soubor -Text (($radky -join "`n") + "`n")
    try {
        Set-TextAtomic -Path (Join-Path $dir 'INDEX.md') -Text (New-IndexCitaci $dir)
    }
    catch {
        Remove-Item -LiteralPath $soubor -Force -ErrorAction SilentlyContinue
        throw
    }
    $script:pridano = $dalsi
}

if ($script:pridano -eq 0) { exit 0 }

Write-Host "Přidána citace $($script:pridano) do $Slozka."
Write-Host "Odkazuj se na ni jako 'cit. $($script:pridano)'."
Write-Host 'Skript nic necommitoval.'

exit 0
