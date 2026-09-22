# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Title,

    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Scope,

    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string] $Assignment,

    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Model,

    [ValidatePattern('^[^|\r\n]*$')]
    [string] $TokenEstimate
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"
$devDir = Join-Path $repoRoot 'dev'
$archiveDir = Join-Path $devDir 'sprinty'
$indexPath = Join-Path $devDir 'SPRINTY.md'

if (-not (Test-Path -LiteralPath $indexPath -PathType Leaf)) {
    throw "Chybí přehled sprintů: $indexPath"
}
if (-not (Test-Path -LiteralPath $archiveDir -PathType Container)) {
    throw "Chybí archiv sprintů: $archiveDir"
}

$gitRoot = (& git -C $repoRoot rev-parse --show-toplevel 2>$null)
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($gitRoot)) {
    throw "Složka není git repozitář: $repoRoot"
}
if ([IO.Path]::GetFullPath($gitRoot.Trim()) -ne $repoRoot.TrimEnd('\', '/')) {
    throw "Nástroj musí běžet v kořeni vlastního repozitáře: $repoRoot"
}

Write-Host 'Posledních pět commitů:'
$hasCommits = $null -ne (& git -C $repoRoot rev-parse --verify -q HEAD 2>$null)
if ($hasCommits) {
    & git -C $repoRoot log --oneline -5
    if ($LASTEXITCODE -ne 0) { throw 'Nelze přečíst git log.' }
}
else {
    Write-Host '(zatím žádné commity)'
}
Write-Host ''
Write-Host 'Pracovní strom:'
& git -C $repoRoot status --short
if ($LASTEXITCODE -ne 0) { throw 'Nelze přečíst git status.' }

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
$index -split "`r?`n" | ForEach-Object {
    if ($_ -match '^\|\s*(\d{3})\s*\|') { $numbers.Add([int] $Matches[1]) }
}
foreach ($record in @($activeRecords) + @($archivedRecords)) {
    if ($record.Name -match '^sprint-(\d{3})-') { $numbers.Add([int] $Matches[1]) }
}
$next = if ($numbers.Count -eq 0) { 1 } else { ($numbers | Measure-Object -Maximum).Maximum + 1 }
if ($next -gt 999) { throw 'Číslo sprintu překročilo podporovaný rozsah 001–999.' }

$number = $next.ToString('000')
$now = Get-Date
$started = $now.ToString('yyyy-MM-dd HH:mm')
$date = $now.ToString('yyyy-MM-dd')

$normalized = $Title.Normalize([Text.NormalizationForm]::FormD)
$slugChars = foreach ($char in $normalized.ToCharArray()) {
    if ([Globalization.CharUnicodeInfo]::GetUnicodeCategory($char) -ne [Globalization.UnicodeCategory]::NonSpacingMark) {
        $char
    }
}
$slug = (-join $slugChars).ToLowerInvariant() -replace '[^a-z0-9]+', '-'
$slug = $slug.Trim('-')
if ($slug.Length -gt 60) { $slug = $slug.Substring(0, 60).TrimEnd('-') }
if ([string]::IsNullOrWhiteSpace($slug)) { throw 'Z názvu nelze vytvořit bezpečný název souboru.' }

$fileName = "sprint-$number-$date-$slug.md"
$recordPath = Join-Path $devDir $fileName
$numberCollisions = @(
    Get-ChildItem -LiteralPath $devDir -Filter "sprint-$number-*.md" -File
    Get-ChildItem -LiteralPath $archiveDir -Filter "sprint-$number-*.md" -File
)
if ($numberCollisions.Count -gt 0 -or (Test-Path -LiteralPath $recordPath)) {
    throw "Číslo nebo cílový záznam sprintu už existuje: $number"
}

$modelValue = if ([string]::IsNullOrWhiteSpace($Model)) { 'neuvedeno' } else { $Model.Trim() }
$header = [Collections.Generic.List[string]]::new()
$header.Add("# Sprint $number – $Title")
$header.Add('')
$header.Add('| | |')
$header.Add('|---|---|')
$header.Add("| **Začátek** | $started |")
$header.Add('| **Konec** | – |')
$header.Add('| **Délka** | – |')
$header.Add('| **Stav** | běží |')
$header.Add("| **Model** | $modelValue |")
$header.Add('| **Verze / commit** | nevydáno |')
if (-not [string]::IsNullOrWhiteSpace($TokenEstimate)) {
    $header.Add("| **Tokeny (odhad)** | $($TokenEstimate.Trim()) |")
}

$canonical = '- Doplní se při uzavření čistého sprintu.'
if ($Scope -match '\bZ-(\d{3})\b') {
    $taskFiles = @(Get-ChildItem -LiteralPath (Join-Path $devDir 'zadani') -Filter "Z-$($Matches[1])-*.md" -File)
    if ($taskFiles.Count -eq 1) {
        $canonical = "- Kanonický výsledek: [Z-$($Matches[1])](zadani/$($taskFiles[0].Name))."
    }
}
elseif ($Scope -match '\b(BACKLOG|CHANGES)\s+([0-9,– -]+)') {
    # Starý název se pořád přijímá, ať fungují rozsahy opsané z archivních sprintů,
    # ale do záznamu se zapíše nový.
    $popis = $Scope -replace '\bCHANGES\b', 'BACKLOG'
    $canonical = "- Kanonický výsledek: [BACKLOG](../BACKLOG.md) $popis."
}
elseif ($Scope -match '\bB\d{3}\b') {
    $canonical = "- Kanonický výsledek: [BUGS](../BUGS.md) $Scope."
}

$record = ($header + @(
    '',
    '## Zadání',
    '',
    "> $Assignment",
    '',
    '## Výsledek',
    '',
    $canonical,
    '',
    '## Rozhodnutí',
    '',
    '- žádné'
)) -join "`n"

$row = "| $number | $Title | $started | – | – | běží | – | $Scope | [sprint-$number]($fileName) |"
$target = "záznam $fileName a řádek v dev/SPRINTY.md"
if ($PSCmdlet.ShouldProcess($target, 'Vytvořit nový sprint')) {
    $utf8 = [Text.UTF8Encoding]::new($false)
    $originalIndex = $index

    # Kontrola nezměněného indexu a zápis musí být pod jedním zámkem. Bez něj mezi nimi
    # zůstává okno, ve kterém druhá session zapíše svůj řádek, a CreateNew hlídá jen
    # jméno souboru, ne dvojici číslo + index (nález A01). Zámek se bere až tady,
    # aby se nedržel přes volání gitu výš.
    Invoke-Serialized -Root $repoRoot -Telo {
    # Rollback smí sáhnout jen na to, co vytvořil tenhle proces. Nad sdíleným
    # pracovním stromem jinak hrozí, že po prohrané kolizi smažeme cizí sprint.
    $recordCreated = $false
    $indexWritten = $false
    try {
        $stream = [IO.File]::Open($recordPath, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
        $recordCreated = $true
        try {
            $writer = [IO.StreamWriter]::new($stream, $utf8)
            try { $writer.Write($record.TrimEnd() + "`n") } finally { $writer.Dispose() }
        }
        finally { $stream.Dispose() }

        # Index se mezitím mohl změnit (druhá session). Zapisuje se jen na nezměněný obsah.
        $aktualniIndex = [IO.File]::ReadAllText($indexPath)
        if ($aktualniIndex -ne $originalIndex) {
            throw 'dev/SPRINTY.md se od načtení změnil (nejspíš druhá session). Spusť nástroj znovu.'
        }
        if (-not $index.EndsWith("`n")) { $index += "`n" }
        [IO.File]::WriteAllText($indexPath, $index + $row + "`n", $utf8)
        $indexWritten = $true
    }
    catch {
        if ($indexWritten) { [IO.File]::WriteAllText($indexPath, $originalIndex, $utf8) }
        if ($recordCreated -and (Test-Path -LiteralPath $recordPath)) { Remove-Item -LiteralPath $recordPath -Force }
        throw
    }
    }   # konec Invoke-Serialized
    Write-Host "Vytvořeno: $recordPath"
    Write-Host 'Přidán řádek do dev/SPRINTY.md.'
    Write-Host 'Nástroj nic necommitoval.'
}

# Výslovná nula: bez ní zůstane $LASTEXITCODE z předchozího běhu a volající
# nepozná úspěch od cizího selhání.
exit 0
