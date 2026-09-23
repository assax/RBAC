# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Uzavře otevřený sprint: záznam do archivu, stav zadání, úlomek změn pro CHANGELOG.

.DESCRIPTION
Poslední krok subagenta `rbad-dev` před závěrečnou zprávou. Deterministické kroky dělá
skript, ne model:

- záznam sprintu dostane konec, délku, stav a commit a přesune se do `dev/sprinty/`,
- zadání z rozsahu dostanou stav (`hotovo`, nebo `blokováno`) a `Výsledek`,
- změny viditelné uživateli se zapíšou jako **úlomek** `dev/changelog/nevydano/sprint-NNN.md`.
  `CHANGELOG.md` se při práci nečte ani needituje; úlomky složí `vydani.ps1` (BACKLOG 38.4),
- registr zadání se srovná (`sync-zadani.ps1`).

Nic necommituje ani neodesílá.

.EXAMPLE
.\tools\close-sprint.ps1 -Vysledek 'Export do PDF funguje z nabídky i klávesou.' -CommitOrVersion 'abc1234' `
  -Zmena 'Přidáno: **Export do PDF.** Dokument jde uložit jako PDF se stejným vzhledem jako náhled.'
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    # Jedna věta, co z práce je. Zapíše se do Výsledku zadání i záznamu sprintu.
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Vysledek,

    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $CommitOrVersion,

    [ValidateSet('hotovo', 'přerušeno', 'blokováno')]
    [string] $Status = 'hotovo',

    # Změny viditelné uživateli: 'Kategorie: text'. Kategorie Přidáno, Změněno, Opraveno, Vývojářské.
    [string[]] $Zmena = @()
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$kategorie = @('Přidáno', 'Změněno', 'Opraveno', 'Vývojářské')
function Replace-SingleMatch {
    param([string] $Text, [string] $Pattern, [string] $Replacement, [string] $Label)
    $shody = [regex]::Matches($Text, $Pattern, [Text.RegularExpressions.RegexOptions]::Multiline)
    if ($shody.Count -ne 1) { throw "Záznam nemá právě jedno pole '$Label'." }
    $m = $shody[0]
    return $Text.Substring(0, $m.Index) + $Replacement + $Text.Substring($m.Index + $m.Length)
}

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"
$devDir = Join-Path $repoRoot 'dev'
$archiveDir = Join-Path $devDir 'sprinty'
$indexPath = Join-Path $devDir 'SPRINTY.md'
$zadaniDir = Join-Path $devDir 'zadani'
$ulomkyDir = Join-Path $devDir 'changelog/nevydano'

if (-not (Test-Path -LiteralPath $indexPath -PathType Leaf)) { throw "Chybí přehled sprintů: $indexPath" }
if (-not (Test-Path -LiteralPath $archiveDir -PathType Container)) { throw "Chybí archiv sprintů: $archiveDir" }

# --- úlomek změn ----------------------------------------------------------
$podleKategorie = [ordered]@{}
foreach ($k in $kategorie) { $podleKategorie[$k] = [Collections.Generic.List[string]]::new() }
foreach ($z in $Zmena) {
    if ($z -notmatch '^\s*([^:]+?)\s*:\s*(.+)$') { throw "Změna '$z' nemá tvar 'Kategorie: text'." }
    $k = $Matches[1]
    if ($kategorie -notcontains $k) { throw "Neznámá kategorie '$k'; povolené: $($kategorie -join ', ')." }
    $podleKategorie[$k].Add($Matches[2].Trim())
}

$activeRecords = @(Get-ChildItem -LiteralPath $devDir -Filter 'sprint-*.md' -File)
if ($activeRecords.Count -ne 1) { throw "Uzavření vyžaduje právě jeden aktivní sprint; nalezeno: $($activeRecords.Count)." }
$active = $activeRecords[0]
if ($active.Name -notmatch '^sprint-(\d{3})-') { throw "Neplatný název aktivního sprintu: $($active.Name)" }
$number = $Matches[1]
$destination = Join-Path $archiveDir $active.Name
if (Test-Path -LiteralPath $destination) { throw "Cílový archivní záznam už existuje: $destination" }

$record = [IO.File]::ReadAllText($active.FullName)
$index = [IO.File]::ReadAllText($indexPath)
$rowMatches = [regex]::Matches($index, "(?m)^\|\s*$number\s*\|.*$")
if ($rowMatches.Count -ne 1) { throw "V dev/SPRINTY.md není právě jeden řádek sprintu $number." }
$columns = @($rowMatches[0].Value.Split('|') | ForEach-Object { $_.Trim() })
if ($columns.Count -lt 11 -or $columns[6] -ne 'běží') { throw "Řádek sprintu $number nemá očekávaný stav 'běží'." }
$ids = @([regex]::Matches($columns[8], 'Z-\d{3}') | ForEach-Object Value | Select-Object -Unique)

$culture = [Globalization.CultureInfo]::InvariantCulture
$startText = Get-RbadPole $record 'Začátek'
if (-not $startText) { throw 'Záznam nemá čas začátku.' }
$start = [datetime]::ParseExact($startText, 'yyyy-MM-dd HH:mm', $culture)
$endText = (Get-Date).ToString('yyyy-MM-dd HH:mm')
$end = [datetime]::ParseExact($endText, 'yyyy-MM-dd HH:mm', $culture)
if ($end -lt $start) { throw 'Čas konce je před časem začátku.' }
$minutes = [int][math]::Floor(($end - $start).TotalMinutes)
$duration = if ($minutes -ge 60) { '{0} h {1} min' -f [math]::Floor($minutes / 60), ($minutes % 60) } else { "$minutes min" }

$closed = Set-RbadPole $record 'Konec' $endText
$closed = Set-RbadPole $closed 'Délka' $duration
$closed = Set-RbadPole $closed 'Stav' $Status
$closed = Set-RbadPole $closed 'Verze / commit' $CommitOrVersion
$closed = $closed.Replace('](zadani/', '](../zadani/')

$vysledekRadky = [Collections.Generic.List[string]]::new()
foreach ($id in $ids) {
    $f = @(Get-ChildItem -LiteralPath $zadaniDir -Filter "$id-*.md" -File)
    if ($f.Count -ne 1) { throw "Zadání $id z rozsahu sprintu nemá právě jeden soubor." }
    $vysledekRadky.Add("- Kanonický výsledek: [$id](../zadani/$($f[0].Name)).")
}
$vysledekRadky.Add("- $($Vysledek.Trim())")
$resultMatches = [regex]::Matches($closed, '(?ms)^## Výsledek\s*\r?\n.*?(?=^## |\z)')
if ($resultMatches.Count -ne 1) { throw "Záznam nemá právě jednu sekci 'Výsledek'." }
$rm = $resultMatches[0]
$closed = $closed.Substring(0, $rm.Index) + "## Výsledek`n`n$($vysledekRadky -join "`n")`n`n" + $closed.Substring($rm.Index + $rm.Length)

$columns[4] = $endText
$columns[5] = $duration
$columns[6] = $Status
$columns[7] = $CommitOrVersion
$columns[9] = "[sprint-$number](sprinty/$($active.Name))"
$newRow = '| ' + (($columns[1..9]) -join ' | ') + ' |'
$newIndex = $index.Substring(0, $rowMatches[0].Index) + $newRow + $index.Substring($rowMatches[0].Index + $rowMatches[0].Length)

$stavZadani = switch ($Status) { 'hotovo' { 'hotovo' } 'blokováno' { 'blokováno' } default { $null } }

$ulomek = $null
$maZmeny = @($podleKategorie.Values | Where-Object { $_.Count -gt 0 }).Count -gt 0
if ($maZmeny) {
    $u = [Collections.Generic.List[string]]::new()
    $u.Add("<!-- Úlomek změn ze sprintu $number. Složí ho tools/vydani.ps1 do CHANGELOG.md. -->")
    foreach ($k in $kategorie) {
        if ($podleKategorie[$k].Count -eq 0) { continue }
        $u.Add('')
        $u.Add("### $k")
        $u.Add('')
        foreach ($t in $podleKategorie[$k]) { $u.Add("- $t") }
    }
    $ulomek = ($u -join "`n") + "`n"
}
$ulomekPath = Join-Path $ulomkyDir "sprint-$number.md"

if ($PSCmdlet.ShouldProcess("sprint $number, zadání $($ids -join ', ')", 'Uzavřít sprint')) {
    $utf8 = [Text.UTF8Encoding]::new($false)
    Invoke-Serialized -Root $repoRoot -Telo {
        $destinationWritten = $false
        $indexWritten = $false
        $ulomekWritten = $false
        $puvodniZadani = @{}
        try {
            New-TextFileExclusive -Path $destination -Text ($closed.TrimEnd() + "`n")
            $destinationWritten = $true
            if ([IO.File]::ReadAllText($indexPath) -ne $index) {
                throw 'dev/SPRINTY.md se od načtení změnil (souběžný zápis). Spusť nástroj znovu.'
            }
            [IO.File]::WriteAllText($indexPath, $newIndex, $utf8)
            $indexWritten = $true

            if ($stavZadani) {
                foreach ($id in $ids) {
                    $f = @(Get-ChildItem -LiteralPath $zadaniDir -Filter "$id-*.md" -File)[0]
                    $text = [IO.File]::ReadAllText($f.FullName)
                    $puvodniZadani[$f.FullName] = $text
                    $novy = Set-RbadPole $text 'Stav' $stavZadani
                    $novy = Set-RbadPole $novy 'Výsledek' "$CommitOrVersion — $($Vysledek.Trim())"
                    Set-TextAtomic -Path $f.FullName -Text $novy
                }
            }
            if ($ulomek) {
                New-TextFileExclusive -Path $ulomekPath -Text $ulomek
                $ulomekWritten = $true
            }
            Remove-Item -LiteralPath $active.FullName -Force
        }
        catch {
            if ($ulomekWritten) { Remove-Item -LiteralPath $ulomekPath -Force -ErrorAction SilentlyContinue }
            foreach ($cesta in $puvodniZadani.Keys) { Set-TextAtomic -Path $cesta -Text $puvodniZadani[$cesta] }
            if ($indexWritten) { [IO.File]::WriteAllText($indexPath, $index, $utf8) }
            if ($destinationWritten -and (Test-Path -LiteralPath $destination)) { Remove-Item -LiteralPath $destination -Force }
            throw
        }
    }

    & "$PSScriptRoot/sync-zadani.ps1" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Srovnání registru zadání selhalo; spusť tools/sync-zadani.ps1 ručně.' }

    Write-Host "Uzavřen sprint ${number}: $destination"
    if ($stavZadani) { Write-Host "Zadání $($ids -join ', ') → $stavZadani." }
    if ($ulomek) { Write-Host "Úlomek změn: dev/changelog/nevydano/sprint-$number.md" }
    Write-Host 'Nástroj nic necommitoval ani neodeslal.'
}

exit 0
