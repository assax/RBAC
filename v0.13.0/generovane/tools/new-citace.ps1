# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Přidá citaci autora na konec číslovaného seznamu a přidělí jí další volné číslo.

.DESCRIPTION
Číslo je sdílený čítač mezi session a nedá se brát z paměti – tak vznikají kolize. Skript číslo
zjistí ze souboru, zapíše citaci a hned ověří, že se žádné číslo neopakuje; při kolizi zápis vrátí.
Vypíše přidělené číslo, na které se pak odkazuje jako „cit. N“.

.EXAMPLE
.\tools\new-citace.ps1 -Text 'ta animace strazcu je hrozna'

.EXAMPLE
.\tools\new-citace.ps1 -Text "prvni radek`ndruhy radek" -Note 'Navazuje na doporučení architekta.'
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    # Doslovný text autora. Víceřádkový text se zapíše jako víc řádků citace.
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string] $Text,

    # Nepovinná poznámka agenta pod citaci (kurzívou v závorce). Není součástí autorova textu.
    [string] $Note,

    # Soubor se seznamem citací.
    [string] $File = '{{KONCEPT}}/citace-autora.md'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$path = if ([IO.Path]::IsPathRooted($File)) { $File } else { Join-Path $repoRoot $File }
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Chybí soubor s citacemi: $path" }

. "$PSScriptRoot/rbad-lib.ps1"

function Get-Cisla {
    param([string] $Obsah)
    return @([regex]::Matches($Obsah, '(?m)^(\d+)\.') | ForEach-Object { [int] $_.Groups[1].Value })
}

# Celé přidělení čísla běží pod zámkem — včetně čtení. Jinak můžou dvě session přečíst
# stejný původní obsah, přidělit stejné číslo a jedna druhou přepsat celým svým obsahem.
# Kontrola duplicit po zápisu tohle sama nechytí: ve výsledku zbude jen jedna citace (nález A01).
$next = 0
Invoke-Serialized -Root $repoRoot -Telo {

$original = [IO.File]::ReadAllText($path)
$cisla = @(Get-Cisla $original)
$duplicity = @($cisla | Group-Object | Where-Object { $_.Count -gt 1 })
if ($duplicity.Count -gt 0) {
    throw "Seznam už teď obsahuje duplicitní čísla: $(($duplicity.Name) -join ', '). Nejdřív je přečísluj."
}

$script:next = if ($cisla.Count -eq 0) { 1 } else { ($cisla | Measure-Object -Maximum).Maximum + 1 }
$next = $script:next

# Autorův text se nezkracuje ani nepřeformátovává; jen se každý řádek uvede citačním znakem.
$radky = @($Text -split "`r?`n" | ForEach-Object { $_.TrimEnd() })
$odsazeni = ' ' * ("$next. ").Length
$zapis = [Collections.Generic.List[string]]::new()
for ($i = 0; $i -lt $radky.Count; $i++) {
    $prefix = if ($i -eq 0) { "$next. > " } else { "$odsazeni> " }
    $zapis.Add(($prefix + $radky[$i]).TrimEnd())
}
if (-not [string]::IsNullOrWhiteSpace($Note)) {
    $zapis.Add('')
    $zapis.Add("$odsazeni*($($Note.Trim()))*")
}

$novy = $original
if (-not $novy.EndsWith("`n")) { $novy += "`n" }
$novy += ($zapis -join "`n") + "`n"

if (-not $PSCmdlet.ShouldProcess($path, "Přidat citaci $next")) { return }

Set-TextAtomic -Path $path -Text $novy

# Kontrola po zápisu zůstává jako pojistka proti ručním úravám, ale už není jedinou obranou.
$poZapisu = @(Get-Cisla ([IO.File]::ReadAllText($path)))
$kolize = @($poZapisu | Group-Object | Where-Object { $_.Count -gt 1 })
if ($kolize.Count -gt 0) {
    Set-TextAtomic -Path $path -Text $original
    throw "Po zápisu vznikla kolize čísel ($(($kolize.Name) -join ', ')); zápis vrácen zpět. Zkus to znovu."
}

}   # konec Invoke-Serialized

if ($next -eq 0) { return }

Write-Host "Přidána citace $next do $File."
Write-Host "Odkazuj se na ni jako 'cit. $next'."
Write-Host 'Skript nic necommitoval.'

# Výslovná nula: bez ní zůstane $LASTEXITCODE z předchozího běhu a volající
# nepozná úspěch od cizího selhání.
exit 0
