# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string] $Result,

    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $CommitOrVersion,

    [ValidateSet('hotovo', 'přerušeno', 'blokováno')]
    [string] $Status = 'hotovo'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Replace-SingleMatch {
    param([string] $Text, [string] $Pattern, [string] $Replacement, [string] $Label)
    $matches = [regex]::Matches($Text, $Pattern, [Text.RegularExpressions.RegexOptions]::Multiline)
    if ($matches.Count -ne 1) { throw "Záznam nemá právě jedno pole '$Label'." }
    $match = $matches[0]
    return $Text.Substring(0, $match.Index) + $Replacement + $Text.Substring($match.Index + $match.Length)
}

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"
$devDir = Join-Path $repoRoot 'dev'
$archiveDir = Join-Path $devDir 'sprinty'
$indexPath = Join-Path $devDir 'SPRINTY.md'

if (-not (Test-Path -LiteralPath $indexPath -PathType Leaf)) { throw "Chybí přehled sprintů: $indexPath" }
if (-not (Test-Path -LiteralPath $archiveDir -PathType Container)) { throw "Chybí archiv sprintů: $archiveDir" }

$activeRecords = @(Get-ChildItem -LiteralPath $devDir -Filter 'sprint-*.md' -File)
if ($activeRecords.Count -ne 1) {
    throw "Uzavření vyžaduje právě jeden aktivní sprint; nalezeno: $($activeRecords.Count)."
}
$active = $activeRecords[0]
if ($active.Name -notmatch '^sprint-(\d{3})-') { throw "Neplatný název aktivního sprintu: $($active.Name)" }
$number = $Matches[1]
$destination = Join-Path $archiveDir $active.Name
if (Test-Path -LiteralPath $destination) { throw "Cílový archivní záznam už existuje: $destination" }

$record = [IO.File]::ReadAllText($active.FullName)
$index = [IO.File]::ReadAllText($indexPath)
$rowPattern = "(?m)^\|\s*$number\s*\|.*$"
$rowMatches = [regex]::Matches($index, $rowPattern)
if ($rowMatches.Count -ne 1) { throw "V dev/SPRINTY.md není právě jeden řádek sprintu $number." }
$oldRow = $rowMatches[0].Value
$columns = @($oldRow.Split('|') | ForEach-Object { $_.Trim() })
if ($columns.Count -lt 11 -or $columns[6] -ne 'běží') {
    throw "Řádek sprintu $number nemá očekávaný stav 'běží'."
}

$startMatch = [regex]::Matches($record, '(?m)^\|\s*\*\*Začátek\*\*\s*\|\s*(.+?)\s*\|\s*$')
if ($startMatch.Count -ne 1) { throw "Záznam nemá právě jeden čas začátku." }
$culture = [Globalization.CultureInfo]::InvariantCulture
$start = [datetime]::ParseExact($startMatch[0].Groups[1].Value, 'yyyy-MM-dd HH:mm', $culture)
$endText = (Get-Date).ToString('yyyy-MM-dd HH:mm')
$end = [datetime]::ParseExact($endText, 'yyyy-MM-dd HH:mm', $culture)
if ($end -lt $start) { throw 'Čas konce je před časem začátku.' }
$minutes = [int][math]::Floor(($end - $start).TotalMinutes)
$duration = if ($minutes -ge 60) { "{0} h {1} min" -f [math]::Floor($minutes / 60), ($minutes % 60) } else { "$minutes min" }

$closed = Replace-SingleMatch $record '(?m)^\|\s*\*\*Konec\*\*\s*\|.*$' "| **Konec** | $endText |" 'Konec'
$closed = Replace-SingleMatch $closed '(?m)^\|\s*\*\*Délka\*\*\s*\|.*$' "| **Délka** | $duration |" 'Délka'
$closed = Replace-SingleMatch $closed '(?m)^\|\s*\*\*Stav\*\*\s*\|.*$' "| **Stav** | $Status |" 'Stav'
$closed = Replace-SingleMatch $closed '(?m)^\|\s*\*\*(?:Verze / commit|Verze)\*\*\s*\|.*$' "| **Verze / commit** | $CommitOrVersion |" 'Verze / commit'
$closed = $closed.Replace('](zadani/', '](../zadani/')
$closed = $closed.Replace('](../BACKLOG.md', '](../../BACKLOG.md')
$closed = $closed.Replace('](../BUGS.md', '](../../BUGS.md')
$resultMatches = [regex]::Matches($closed, '(?ms)^## Výsledek\s*\r?\n.*?(?=^## |\z)')
if ($resultMatches.Count -ne 1) { throw "Záznam nemá právě jednu sekci 'Výsledek'." }
$resultBlock = "## Výsledek`n`n$($Result.Trim())`n`n"
$resultBlock = $resultBlock.Replace('](zadani/', '](../zadani/')
$resultBlock = $resultBlock.Replace('](../BACKLOG.md', '](../../BACKLOG.md')
$resultBlock = $resultBlock.Replace('](../BUGS.md', '](../../BUGS.md')
$resultMatch = $resultMatches[0]
$closed = $closed.Substring(0, $resultMatch.Index) + $resultBlock + $closed.Substring($resultMatch.Index + $resultMatch.Length)

$columns[4] = $endText
$columns[5] = $duration
$columns[6] = $Status
$columns[7] = $CommitOrVersion
$columns[9] = "[sprint-$number](sprinty/$($active.Name))"
$newRow = '| ' + (($columns[1..9]) -join ' | ') + ' |'
$newIndex = $index.Substring(0, $rowMatches[0].Index) + $newRow + $index.Substring($rowMatches[0].Index + $rowMatches[0].Length)

$target = "sprint $number do dev/sprinty/ a jeho řádek v dev/SPRINTY.md"
if ($PSCmdlet.ShouldProcess($target, 'Uzavřít sprint')) {
    $utf8 = [Text.UTF8Encoding]::new($false)

    # Kontrola nezměněného indexu, přesun záznamu a zápis indexu patří pod jeden zámek;
    # jinak mezi kontrolou a zápisem zůstává okno pro druhou session (nález A01).
    Invoke-Serialized -Root $repoRoot -Telo {

    $destinationWritten = $false
    $indexWritten = $false
    try {
        $stream = [IO.File]::Open($destination, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
        try {
            $writer = [IO.StreamWriter]::new($stream, $utf8)
            try { $writer.Write($closed.TrimEnd() + "`n") } finally { $writer.Dispose() }
        }
        finally { $stream.Dispose() }
        $destinationWritten = $true
        # Index se mezitím mohl změnit (druhá session). Zapisuje se jen na nezměněný obsah.
        if ([IO.File]::ReadAllText($indexPath) -ne $index) {
            throw 'dev/SPRINTY.md se od načtení změnil (nejspíš druhá session). Spusť nástroj znovu.'
        }
        [IO.File]::WriteAllText($indexPath, $newIndex, $utf8)
        $indexWritten = $true
        Remove-Item -LiteralPath $active.FullName -Force
    }
    catch {
        if ($indexWritten) { [IO.File]::WriteAllText($indexPath, $index, $utf8) }
        if ($destinationWritten -and (Test-Path -LiteralPath $destination)) {
            Remove-Item -LiteralPath $destination -Force
        }
        throw
    }
    }   # konec Invoke-Serialized
    Write-Host "Uzavřen sprint ${number}: $destination"
    Write-Host 'Nástroj nic necommitoval ani neodeslal.'
}

# Výslovná nula: bez ní zůstane $LASTEXITCODE z předchozího běhu a volající
# nepozná úspěch od cizího selhání.
exit 0
