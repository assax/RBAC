# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Založí sprint nad zadáním Z-NNN: záznam, řádek v SPRINTY.md a přepne zadání na „v práci“.

.DESCRIPTION
Sprint zakládá ARCH těsně před GO, tedy před spuštěním subagenta `rbad-dev`. Platí:

- **Rozsah jsou jen zadání Z-NNN.** Bez zadání sprint nevznikne (BACKLOG 36.6).
- **Sprint má jeden cíl** napsaný jednou větou (-Cil). Když cíl jednou větou napsat nejde,
  jsou to dva sprinty (36.24).
- Nejvýš jeden otevřený sprint. Zadání v rozsahu se přepnou na `v práci` a registr zadání
  se hned srovná (`sync-zadani.ps1`), aby se nerozešel se zadáními (BACKLOG 33).

.EXAMPLE
.\tools\new-sprint.ps1 -Title 'Export do PDF' -Cil 'Dokument jde uložit jako PDF se stejným vzhledem jako náhled.' `
  -Scope 'Z-031' -Model 'sonnet / medium'
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Title,

    # Cíl sprintu jednou větou. Sprint jde převzít nebo vrátit jen jako celek.
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Cil,

    # Jedno nebo víc zadání: 'Z-031' nebo 'Z-031, Z-032'.
    [Parameter(Mandatory)]
    [ValidatePattern('^\s*Z-\d{3}(\s*,\s*Z-\d{3})*\s*$')]
    [string] $Scope,

    # Model subagenta, který sprint provede, případně i úsilí.
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Model
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"
$devDir = Join-Path $repoRoot 'dev'
$archiveDir = Join-Path $devDir 'sprinty'
$indexPath = Join-Path $devDir 'SPRINTY.md'
$zadaniDir = Join-Path $devDir 'zadani'

if (-not (Test-Path -LiteralPath $indexPath -PathType Leaf)) { throw "Chybí přehled sprintů: $indexPath" }
if (-not (Test-Path -LiteralPath $archiveDir -PathType Container)) { throw "Chybí archiv sprintů: $archiveDir" }

$gitRoot = (& git -C $repoRoot rev-parse --show-toplevel 2>$null)
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($gitRoot)) {
    throw "Složka není git repozitář: $repoRoot"
}
if ([IO.Path]::GetFullPath($gitRoot.Trim()) -ne $repoRoot.TrimEnd('\', '/')) {
    throw "Nástroj musí běžet v kořeni vlastního repozitáře: $repoRoot"
}

# --- zadání v rozsahu -----------------------------------------------------
$ids = @([regex]::Matches($Scope, 'Z-\d{3}') | ForEach-Object Value | Select-Object -Unique)
$zadani = [Collections.Generic.List[object]]::new()
foreach ($id in $ids) {
    $f = @(Get-ChildItem -LiteralPath $zadaniDir -Filter "$id-*.md" -File -ErrorAction SilentlyContinue)
    if ($f.Count -ne 1) { throw "Zadání $id musí mít právě jeden soubor v dev/zadani/; nalezeno: $($f.Count)." }
    $stav = Get-RbadPole ([IO.File]::ReadAllText($f[0].FullName)) 'Stav'
    if ($stav -notin @('čeká', 'v práci', 'blokováno')) {
        throw "Zadání $id je ve stavu '$stav'; sprint jde založit jen nad zadáním čeká, v práci, nebo blokováno."
    }
    $zadani.Add([pscustomobject]@{ Id = $id; Soubor = $f[0] })
}

Write-Host 'Posledních pět commitů:'
$hasCommits = $null -ne (& git -C $repoRoot rev-parse --verify -q HEAD 2>$null)
if ($hasCommits) {
    & git -C $repoRoot log --oneline -5
    if ($LASTEXITCODE -ne 0) { throw 'Nelze přečíst git log.' }
}
else { Write-Host '(zatím žádné commity)' }
Write-Host ''

$index = [IO.File]::ReadAllText($indexPath)
$openRows = @($index -split "`r?`n" | Where-Object { $_ -match '^\|\s*\d{3}\s*\|.*\|\s*běží\s*\|' })
if ($openRows.Count -gt 0) {
    throw "Nelze založit další sprint: v dev/SPRINTY.md už je stav 'běží':`n$($openRows -join "`n")"
}
$activeRecords = @(Get-ChildItem -LiteralPath $devDir -Filter 'sprint-*.md' -File)
if ($activeRecords.Count -gt 0) {
    throw "Nelze založit další sprint: v kořeni dev/ už existuje aktivní záznam:`n$($activeRecords.Name -join "`n")"
}
$archivedRecords = @(Get-ChildItem -LiteralPath $archiveDir -Filter 'sprint-*.md' -File)

$numbers = [Collections.Generic.List[int]]::new()
$index -split "`r?`n" | ForEach-Object { if ($_ -match '^\|\s*(\d{3})\s*\|') { $numbers.Add([int] $Matches[1]) } }
foreach ($record in $archivedRecords) { if ($record.Name -match '^sprint-(\d{3})-') { $numbers.Add([int] $Matches[1]) } }
$next = if ($numbers.Count -eq 0) { 1 } else { ($numbers | Measure-Object -Maximum).Maximum + 1 }
if ($next -gt 999) { throw 'Číslo sprintu překročilo podporovaný rozsah 001–999.' }

$number = $next.ToString('000')
$now = Get-Date
$started = $now.ToString('yyyy-MM-dd HH:mm')
$fileName = "sprint-$number-$($now.ToString('yyyy-MM-dd'))-$(ConvertTo-RbadSlug $Title).md"
$recordPath = Join-Path $devDir $fileName

$modelValue = if ([string]::IsNullOrWhiteSpace($Model)) { 'neuvedeno' } else { $Model.Trim() }
$odkazy = @($zadani | ForEach-Object { "- [$($_.Id)](zadani/$($_.Soubor.Name))" })
$rozsah = ($ids -join ', ')

$record = @"
# Sprint $number – $Title

| | |
|---|---|
| **Cíl** | $($Cil.Trim()) |
| **Začátek** | $started |
| **Konec** | – |
| **Délka** | – |
| **Stav** | běží |
| **Subagent** | $modelValue |
| **Verze / commit** | nevydáno |
| **Tokeny** | – |
| **Volání nástrojů** | – |
| **Doba subagenta** | – |
| **Eskalace** | 0 |
| **Průběh** | – |

## Zadání

$($odkazy -join "`n")

## Výsledek

- Doplní close-sprint.ps1.

## Eskalace

- žádné

## Rozhodnutí

- žádné
"@

$row = "| $number | $Title | $started | – | – | běží | – | $rozsah | [sprint-$number]($fileName) |"

if ($PSCmdlet.ShouldProcess("záznam $fileName, řádek v dev/SPRINTY.md a stav $rozsah", 'Založit sprint')) {
    $utf8 = [Text.UTF8Encoding]::new($false)
    Invoke-Serialized -Root $repoRoot -Telo {
        # Rollback smí sáhnout jen na to, co vytvořil tenhle proces.
        $recordCreated = $false
        $indexWritten = $false
        $puvodniZadani = @{}
        try {
            New-TextFileExclusive -Path $recordPath -Text ($record.TrimEnd() + "`n")
            $recordCreated = $true

            $aktualniIndex = [IO.File]::ReadAllText($indexPath)
            if ($aktualniIndex -ne $index) {
                throw 'dev/SPRINTY.md se od načtení změnil (souběžný zápis). Spusť nástroj znovu.'
            }
            $novyIndex = if ($index.EndsWith("`n")) { $index } else { $index + "`n" }
            [IO.File]::WriteAllText($indexPath, $novyIndex + $row + "`n", $utf8)
            $indexWritten = $true

            foreach ($z in $zadani) {
                $text = [IO.File]::ReadAllText($z.Soubor.FullName)
                $puvodniZadani[$z.Soubor.FullName] = $text
                $novy = Set-RbadPole $text 'Stav' 'v práci'
                if ($novy -ne $text) { Set-TextAtomic -Path $z.Soubor.FullName -Text $novy }
            }
        }
        catch {
            foreach ($cesta in $puvodniZadani.Keys) { Set-TextAtomic -Path $cesta -Text $puvodniZadani[$cesta] }
            if ($indexWritten) { [IO.File]::WriteAllText($indexPath, $index, $utf8) }
            if ($recordCreated -and (Test-Path -LiteralPath $recordPath)) { Remove-Item -LiteralPath $recordPath -Force }
            throw
        }
    }

    # Registr se srovná až za zámkem: sync-zadani si ho bere sám a zámek není reentrantní.
    & "$PSScriptRoot/sync-zadani.ps1" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Srovnání registru zadání selhalo; spusť tools/sync-zadani.ps1 ručně.' }

    Write-Host "Vytvořeno: $recordPath"
    Write-Host "Zadání $rozsah přepnuto na 'v práci', registr srovnán."
    Write-Host 'Nástroj nic necommitoval. Další krok: kontrola zadání před GO a spuštění subagenta rbad-dev.'
}

exit 0
