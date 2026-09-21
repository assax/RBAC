# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Zkontroluje mezisouborové invarianty složky dev/.

.DESCRIPTION
Ověří to, co jinak nikdo nehlídá a co by model musel zjišťovat čtením souborů: počet otevřených
sprintů, shodu indexu se záznamy, duplicitní čísla, platné stavy tasků a delta limit statusů.
Nic neopravuje ani nezapisuje. Končí kódem 1, když najde chybu.

.EXAMPLE
.\tools\check-dev.ps1

.EXAMPLE
.\tools\check-dev.ps1 -StatusLimit 80
#>
[CmdletBinding()]
param(
    # Kolik řádků smí mít status, než se ohlásí jako archiv místo delty.
    [int] $StatusLimit = 120,

    # Po kolika hodinách bez oživení je držení role považované za zapomenuté.
    [int] $StaleHours = 12
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$devDir = Join-Path $repoRoot 'dev'
$archiveDir = Join-Path $devDir 'sprinty'
$indexPath = Join-Path $devDir 'SPRINTY.md'
$zadaniDir = Join-Path $devDir 'zadani'

$chyby = [Collections.Generic.List[string]]::new()
$varovani = [Collections.Generic.List[string]]::new()

if (-not (Test-Path -LiteralPath $devDir -PathType Container)) { throw "Chybí složka dev/: $devDir" }
if (-not (Test-Path -LiteralPath $indexPath -PathType Leaf)) { throw "Chybí přehled sprintů: $indexPath" }

# --- sprinty --------------------------------------------------------------
$index = [IO.File]::ReadAllText($indexPath)
$radky = @($index -split "`r?`n" | Where-Object { $_ -match '^\|\s*\d{3}\s*\|' })

$aktivni = @(Get-ChildItem -LiteralPath $devDir -Filter 'sprint-*.md' -File)
$archiv = @(
    if (Test-Path -LiteralPath $archiveDir -PathType Container) {
        Get-ChildItem -LiteralPath $archiveDir -Filter 'sprint-*.md' -File
    }
    else {
        $varovani.Add('Chybí archiv dev/sprinty/.')
    }
)

if ($aktivni.Count -gt 1) {
    $chyby.Add("V kořeni dev/ je $($aktivni.Count) otevřených sprintů, smí být nejvýš jeden: $($aktivni.Name -join ', ')")
}

$bezi = @($radky | Where-Object { ($_ -split '\|')[6].Trim() -eq 'běží' })
if ($bezi.Count -gt 1) {
    $chyby.Add("V SPRINTY.md je $($bezi.Count) řádků ve stavu 'běží', smí být nejvýš jeden.")
}
if ($aktivni.Count -eq 1 -and $bezi.Count -eq 0) {
    $chyby.Add("Otevřený záznam $($aktivni[0].Name) nemá v SPRINTY.md řádek ve stavu 'běží'.")
}
if ($aktivni.Count -eq 0 -and $bezi.Count -eq 1) {
    $chyby.Add("SPRINTY.md hlásí běžící sprint, ale v kořeni dev/ žádný otevřený záznam není.")
}
if ($aktivni.Count -eq 1 -and $bezi.Count -eq 1) {
    $cisloZaznamu = if ($aktivni[0].Name -match '^sprint-(\d{3})-') { $Matches[1] } else { $null }
    $cisloRadku = ($bezi[0] -split '\|')[1].Trim()
    if ($cisloZaznamu -ne $cisloRadku) {
        $chyby.Add("Běžící řádek má číslo $cisloRadku, ale otevřený záznam je sprint $cisloZaznamu.")
    }
}

# Duplicitní čísla napříč indexem, kořenem i archivem.
$cisla = @{}
function Add-Cislo {
    param([string] $Cislo, [string] $Zdroj)
    if (-not $cisla.ContainsKey($Cislo)) { $cisla[$Cislo] = [Collections.Generic.List[string]]::new() }
    $cisla[$Cislo].Add($Zdroj)
}
foreach ($radek in $radky) { Add-Cislo (($radek -split '\|')[1].Trim()) 'SPRINTY.md' }
foreach ($soubor in @($aktivni) + @($archiv)) {
    if ($soubor.Name -match '^sprint-(\d{3})-') { Add-Cislo $Matches[1] $soubor.Name }
    else { $chyby.Add("Záznam nemá ve jménu trojmístné číslo: $($soubor.Name)") }
}
foreach ($cislo in ($cisla.Keys | Sort-Object)) {
    $zdroje = $cisla[$cislo]
    $zaznamy = @($zdroje | Where-Object { $_ -ne 'SPRINTY.md' })
    if ($zaznamy.Count -gt 1) {
        $chyby.Add("Číslo sprintu $cislo je použité víckrát: $($zaznamy -join ', ')")
    }
    if (@($zdroje | Where-Object { $_ -eq 'SPRINTY.md' }).Count -gt 1) {
        $chyby.Add("V SPRINTY.md je číslo $cislo na víc než jednom řádku.")
    }
    if ($zaznamy.Count -eq 0) {
        $chyby.Add("Řádek sprintu $cislo v SPRINTY.md nemá žádný záznam.")
    }
}

# Každý řádek indexu odkazuje na existující soubor; každý archivní soubor má řádek.
foreach ($radek in $radky) {
    $cislo = ($radek -split '\|')[1].Trim()
    $odkazy = [regex]::Matches($radek, '\]\(([^)]+)\)')
    if ($odkazy.Count -eq 0) {
        $chyby.Add("Řádek sprintu $cislo nemá odkaz na záznam.")
        continue
    }
    $cil = $odkazy[$odkazy.Count - 1].Groups[1].Value
    if (-not (Test-Path -LiteralPath (Join-Path $devDir $cil) -PathType Leaf)) {
        $chyby.Add("Řádek sprintu $cislo odkazuje na neexistující záznam: $cil")
    }
}
$vIndexu = @($radky | ForEach-Object { ($_ -split '\|')[1].Trim() })
foreach ($soubor in $archiv) {
    if ($soubor.Name -match '^sprint-(\d{3})-' -and $vIndexu -notcontains $Matches[1]) {
        $chyby.Add("Archivní záznam $($soubor.Name) nemá řádek v SPRINTY.md.")
    }
}

# --- zadání ---------------------------------------------------------------
if (Test-Path -LiteralPath $zadaniDir -PathType Container) {
    $stavy = @('čeká', 'v práci', 'hotovo', 'zrušeno')
    $tasky = @(Get-ChildItem -LiteralPath $zadaniDir -Filter 'Z-*.md' -File)
    $registrPath = Join-Path $zadaniDir 'README.md'
    $registr = if (Test-Path -LiteralPath $registrPath -PathType Leaf) { [IO.File]::ReadAllText($registrPath) } else { '' }
    $seznam = if ($registr -match '(?ms)^## Seznam\s*(.*)$') { $Matches[1] } else { '' }

    foreach ($task in $tasky) {
        if ($task.Name -notmatch '^(Z-\d{3})-') {
            $chyby.Add("Task nemá ve jménu číslo Z-NNN: $($task.Name)")
            continue
        }
        $id = $Matches[1]
        $obsah = [IO.File]::ReadAllText($task.FullName)
        $poleStav = [regex]::Matches($obsah, '(?m)^\|\s*\*\*Stav\*\*\s*\|\s*(.+?)\s*\|\s*$')
        if ($poleStav.Count -ne 1) {
            $chyby.Add("$id nemá právě jedno pole Stav.")
        }
        elseif ($stavy -notcontains $poleStav[0].Groups[1].Value) {
            $chyby.Add("$id má neznámý stav '$($poleStav[0].Groups[1].Value)'; povolené: $($stavy -join ', ').")
        }
        if ($seznam -notmatch [regex]::Escape($id)) {
            $chyby.Add("$id není uvedený v seznamu v dev/zadani/README.md.")
        }
    }

    foreach ($zminka in [regex]::Matches($seznam, 'Z-\d{3}')) {
        if (-not ($tasky.Name -match "^$($zminka.Value)-")) {
            $chyby.Add("Seznam v dev/zadani/README.md zmiňuje $($zminka.Value), ale soubor neexistuje.")
        }
    }
}

# --- statusy --------------------------------------------------------------
foreach ($status in @(Get-ChildItem -LiteralPath $devDir -Filter 'agent-*.md' -File)) {
    $pocet = @([IO.File]::ReadAllLines($status.FullName)).Count
    if ($pocet -gt $StatusLimit) {
        $varovani.Add("$($status.Name) má $pocet řádků (limit $StatusLimit) – status je delta, ne archiv.")
    }
}

# --- držení rolí ----------------------------------------------------------
# Jedna role = jedna session. Konflikt nejde z jednoho souboru poznat, ale zapomenuté
# držení ano – a to je ta chyba, která blokuje práci druhého nástroje.
foreach ($status in @(Get-ChildItem -LiteralPath $devDir -Filter 'agent-*.md' -File)) {
    $obsah = [IO.File]::ReadAllText($status.FullName)
    $drzi = [regex]::Matches($obsah, '(?m)^\|\s*\*\*Drží roli\*\*\s*\|\s*(.*?)\s*\|\s*$')
    if ($drzi.Count -ne 1) { continue }
    $kdo = $drzi[0].Groups[1].Value
    $ocistene = ($kdo -replace '[—–-]', '').Trim()
    if ([string]::IsNullOrWhiteSpace($ocistene) -or $ocistene -in @('volné', 'volne')) { continue }
    $ozila = [regex]::Matches($obsah, '(?m)^\|\s*\*\*Naposledy ožila\*\*\s*\|\s*(.*?)\s*\|\s*$')
    $cas = [datetime]::MinValue
    $ok = $ozila.Count -eq 1 -and [datetime]::TryParseExact(
        $ozila[0].Groups[1].Value, 'yyyy-MM-dd HH:mm',
        [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::None, [ref] $cas)
    if (-not $ok) {
        $varovani.Add("$($status.Name) — roli drží '$kdo', ale chybí čas posledního oživení.")
    }
    elseif (((Get-Date) - $cas).TotalHours -gt $StaleHours) {
        $varovani.Add("$($status.Name) — roli drží '$kdo' od $($ozila[0].Groups[1].Value); zapomenuté držení (přes $StaleHours h).")
    }
}

# --- výsledek -------------------------------------------------------------
foreach ($varovani_ in $varovani) { Write-Warning $varovani_ }
foreach ($chyba in $chyby) { Write-Host "CHYBA: $chyba" -ForegroundColor Red }

if ($chyby.Count -eq 0) {
    Write-Host "dev/ je v pořádku — v indexu: $($radky.Count), otevřených: $($aktivni.Count), v archivu: $($archiv.Count)."
    exit 0
}
Write-Host ''
Write-Host "Nalezeno chyb: $($chyby.Count)"
exit 1
