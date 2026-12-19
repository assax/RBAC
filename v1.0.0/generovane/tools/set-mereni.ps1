# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Zapíše do záznamu sprintu měření subagenta: tokeny, volání nástrojů, dobu, eskalace a průběh.

.DESCRIPTION
Subagent svá čísla nezná; hlásí je prostředí ve výsledku jeho běhu, který dostane ARCH.
ARCH je proto zapíše tímhle skriptem hned po převzetí výsledku (BACKLOG 34, 36.23).
Po obnovení subagenta (eskalace) se běhy sčítají: -Pricist přičte k tomu, co už v záznamu je.

Počet eskalací je ukazatel kvality zadání: čím víc, tím děravější zadání (36.25).

.EXAMPLE
.\tools\set-mereni.ps1 -Sprint RL-031 -Tokeny 84210 -Volani 57 -DobaMs 612000 -Eskalace 1 `
  -Prubeh 'agent a4d9…, transcript v session ARCH'

.EXAMPLE
.\tools\set-mereni.ps1 -Sprint RL-031 -Tokeny 12000 -Volani 9 -DobaMs 90000 -Pricist
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    # Číslo sprintu: RL-031, starší sprint bez prefixu 031.
    [Parameter(Mandatory)]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Sprint,

    [Parameter(Mandatory)] [ValidateRange(0, [long]::MaxValue)] [long] $Tokeny,
    [Parameter(Mandatory)] [ValidateRange(0, [int]::MaxValue)] [int] $Volani,
    [Parameter(Mandatory)] [ValidateRange(0, [long]::MaxValue)] [long] $DobaMs,
    [ValidateRange(0, 1000)] [int] $Eskalace = -1,

    # Kde je uložený průběh subagenta (ID běhu, cesta k přepisu).
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Prubeh,

    # Přičíst k hodnotám, které už záznam má (další běh po obnovení subagenta).
    [switch] $Pricist
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"
$devDir = Join-Path $repoRoot 'dev'
$rozbor = ConvertFrom-RbadCislo Sprint $Sprint
if ($null -eq $rozbor) { throw "Neplatné číslo sprintu '$Sprint'; tvar je RL-031 (starší sprint bez prefixu 031)." }
$cislo = $rozbor.Id

function Get-Cislo {
    param([string] $Hodnota)
    if ([string]::IsNullOrWhiteSpace($Hodnota)) { return 0 }
    $cista = $Hodnota -replace '[^\d]', ''
    if ($cista.Length -eq 0) { return 0 }
    return [long] $cista
}

function Format-Doba {
    param([long] $Ms)
    $s = [math]::Round($Ms / 1000)
    if ($s -ge 3600) { return '{0} h {1} min' -f [math]::Floor($s / 3600), [math]::Floor(($s % 3600) / 60) }
    if ($s -ge 60) { return '{0} min {1} s' -f [math]::Floor($s / 60), ($s % 60) }
    return "$s s"
}

$zapsano = $false
Invoke-Serialized -Root $repoRoot -Telo {
    $kandidati = @(
        Get-ChildItem -LiteralPath $devDir -Filter "sprint-$cislo-*.md" -File
        Get-ChildItem -LiteralPath (Join-Path $devDir 'sprinty') -Filter "sprint-$cislo-*.md" -File -ErrorAction SilentlyContinue
    )
    if ($kandidati.Count -ne 1) { throw "Sprint $cislo musí mít právě jeden záznam; nalezeno: $($kandidati.Count)." }
    $soubor = $kandidati[0]
    $text = [IO.File]::ReadAllText($soubor.FullName)

    $tok = $Tokeny
    $vol = [long] $Volani
    $ms = $DobaMs
    if ($Pricist) {
        $tok += Get-Cislo (Get-RbadPole $text 'Tokeny')
        $vol += Get-Cislo (Get-RbadPole $text 'Volání nástrojů')
        $puvodniMs = Get-RbadPole $text 'Doba subagenta (ms)'
        $ms += Get-Cislo $puvodniMs
    }

    $novy = Set-RbadPole $text 'Tokeny' ('{0:N0}' -f $tok).Replace(',', ' ').Replace([char]0xA0, ' ')
    $novy = Set-RbadPole $novy 'Volání nástrojů' "$vol"
    $novy = Set-RbadPole $novy 'Doba subagenta' (Format-Doba $ms)
    $novy = Set-RbadPole $novy 'Doba subagenta (ms)' "$ms"
    if ($Eskalace -ge 0) { $novy = Set-RbadPole $novy 'Eskalace' "$Eskalace" }
    if (-not [string]::IsNullOrWhiteSpace($Prubeh)) { $novy = Set-RbadPole $novy 'Průběh' $Prubeh.Trim() }

    if (-not $PSCmdlet.ShouldProcess($soubor.FullName, 'Zapsat měření')) { return }
    Set-TextAtomic -Path $soubor.FullName -Text $novy
    $script:zapsano = $true
    $script:cesta = $soubor.FullName
}

if ($script:zapsano) {
    Write-Host "Měření zapsáno do $($script:cesta)."
    Write-Host 'Nástroj nic necommitoval.'
}
exit 0
