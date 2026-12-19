# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Zapíše citaci autora jako samostatný soubor C-RL-001.md a přidělí jí další volné číslo autora.

.DESCRIPTION
Citace jsou složka malých souborů: kdo potřebuje citaci C-RL-042, otevře jen ji. Číslo nese prefix
autora z identity klonu (`dev/.rbad.local.json`) a každý autor čísluje svou řadu od 1, takže dva
klony nevyrobí stejné číslo. Číslo se nedá brát z paměti; skript ho zjistí ze složky a soubor
vytvoří výhradně, takže dva souběžné zápisy nedostanou stejné číslo. Pak přegeneruje INDEX.md.
Na citaci se odkazuje jejím číslem („cit. C-RL-042“). Bez identity klonu skript selže s návodem.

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
$prefix = Get-RbadPrefix -Root $repoRoot

$pridano = $null
Invoke-Serialized -Root $repoRoot -Telo {
    $jmena = @(Get-RbadCitace $dir | ForEach-Object { $_.Soubor.Name })
    $dalsi = Format-RbadCislo C $prefix (Get-RbadDalsiCisloAutora -Druh C -Autor $prefix -Jmena $jmena)
    $soubor = Join-Path $dir "$dalsi.md"

    $radky = [Collections.Generic.List[string]]::new()
    $radky.Add("# Citace $dalsi")
    $radky.Add('')
    $radky.Add('| | |')
    $radky.Add('|---|---|')
    $radky.Add("| **Zapsáno** | $(Format-RbadCas) |")
    $radky.Add('')
    foreach ($r in @($Text -split "`r?`n")) { $radky.Add(("> " + $r.TrimEnd()).TrimEnd()) }
    if (-not [string]::IsNullOrWhiteSpace($Note)) {
        $radky.Add('')
        $radky.Add("*($($Note.Trim()))*")
    }

    if (-not $PSCmdlet.ShouldProcess($soubor, "Přidat citaci $dalsi")) { return }
    New-TextFileExclusive -Path $soubor -Text (($radky -join "`n") + "`n")
    try {
        Set-TextAtomic -Path (Join-Path $dir 'INDEX.md') -Text (New-RbadCitaceIndexText $dir)
    }
    catch {
        Remove-Item -LiteralPath $soubor -Force -ErrorAction SilentlyContinue
        throw
    }
    $script:pridano = $dalsi
}

if (-not $script:pridano) { exit 0 }

Write-Host "Přidána citace $($script:pridano) do $Slozka."
Write-Host "Odkazuj se na ni jako 'cit. $($script:pridano)'."
Write-Host 'Skript nic necommitoval.'

exit 0
