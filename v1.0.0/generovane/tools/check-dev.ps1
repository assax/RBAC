# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Zkontroluje mezisouborové invarianty složky dev/.

.DESCRIPTION
Ověří to, co jinak nikdo nehlídá a co by model musel zjišťovat čtením souborů: otevřené sprinty
a jejich shodu s indexem, duplicitní čísla, stavy zadání a registr, evidenci požadavků, chyb
a citací (složky stavu, jedinečná čísla, aktuální přehledy) a délku statusu ARCH.
Nic neopravuje ani nezapisuje. Končí kódem 1, když najde **chybu**. Upozornění návratový kód
nemění; s `-Strict` ano.

.EXAMPLE
.	ools\check-dev.ps1

.EXAMPLE
.	ools\check-dev.ps1 -Strict
#>
[CmdletBinding()]
param(
    # Kolik řádků smí mít status, než se ohlásí jako archiv místo delty.
    [int] $StatusLimit = 120,

    # Upozornění se počítají jako chyby. Pro CI, kde má být zelená přísná.
    [switch] $Strict
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"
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

# Stav každého řádku indexu musí být známý. Dřív se ověřoval jen počet řádků 'běží',
# takže archivovaný sprint mohl mít v indexu libovolný nesmysl a kontrola prošla (nález F05).
$stavySprintu = @('běží', 'hotovo', 'blokováno', 'přerušeno', 'zrušeno')
# Sloupec se hledá podle hlavičky, ne podle pevné pozice: kdo tabulku rozšíří,
# nerozbije tím kontrolu.
$hlavicka = @($index -split "`r?`n" | Where-Object { $_ -match '^\|\s*#\s*\|' } | Select-Object -First 1)
$sloupecStavu = -1
if ($hlavicka.Count -eq 1) {
    $nazvy = @($hlavicka[0] -split '\|')
    for ($i = 0; $i -lt $nazvy.Count; $i++) {
        if ($nazvy[$i].Trim() -eq 'Stav') { $sloupecStavu = $i; break }
    }
}
if ($sloupecStavu -lt 0) {
    $chyby.Add('V dev/SPRINTY.md se nepodařilo najít sloupec Stav podle hlavičky tabulky.')
}
else {
    foreach ($radek in $radky) {
        $bunky = @($radek -split '\|')
        if ($bunky.Count -le $sloupecStavu) { continue }
        $cislo = $bunky[1].Trim()
        $stav = $bunky[$sloupecStavu].Trim()
        if ($stavySprintu -notcontains $stav) {
            $chyby.Add("Sprint $cislo má v SPRINTY.md neznámý stav '$stav'; povolené: $($stavySprintu -join ', ').")
        }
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


# --- uzavřené sprinty versus jejich zadání -------------------------------
# Uzavřený sprint hlásí hotovou práci, ale zadání zůstalo 'čeká'. Odběratel pak čte, že se nic
# nestalo. Párování vede přes sloupec Rozsah v indexu sprintů.
$sloupecRozsahu = -1
if ($hlavicka.Count -eq 1) {
    $nazvy = @($hlavicka[0] -split '\|')
    for ($i = 0; $i -lt $nazvy.Count; $i++) {
        if ($nazvy[$i].Trim() -eq 'Rozsah') { $sloupecRozsahu = $i; break }
    }
}
if ($sloupecStavu -ge 0 -and $sloupecRozsahu -ge 0 -and (Test-Path -LiteralPath $zadaniDir -PathType Container)) {
    foreach ($radek in $radky) {
        $bunky = @($radek -split '\|')
        if ($bunky.Count -le [Math]::Max($sloupecStavu, $sloupecRozsahu)) { continue }
        if ($bunky[$sloupecStavu].Trim() -ne 'hotovo') { continue }
        $cisloSprintu = $bunky[1].Trim()
        foreach ($mZ in [regex]::Matches($bunky[$sloupecRozsahu], '\bZ-(\d{3})\b')) {
            $id = $mZ.Value
            $soubor = @(Get-ChildItem -LiteralPath $zadaniDir -Filter "$id-*.md" -File)
            if ($soubor.Count -ne 1) { continue }
            $stavZ = Get-RbadPole ([IO.File]::ReadAllText($soubor[0].FullName)) 'Stav'
            if ($stavZ -eq 'čeká') {
                $chyby.Add("Sprint $cisloSprintu je hotový, ale zadání $id pořád hlásí 'čeká'.")
            }
        }
    }
}

# Otevřený sprint musí mít cíl jednou větou (BACKLOG 36.24). Archiv se nekontroluje:
# sprinty z doby před 1.0.0 pole nemají a zpětně se neopravují.
foreach ($a in $aktivni) {
    $cilSprintu = Get-RbadPole ([IO.File]::ReadAllText($a.FullName)) 'Cíl'
    if ([string]::IsNullOrWhiteSpace($cilSprintu)) {
        $chyby.Add("Otevřený sprint $($a.Name) nemá pole Cíl; sprint má jeden cíl napsaný jednou větou.")
    }
}

# --- zadání ---------------------------------------------------------------
# Kontrola je obousměrná: ID ↔ právě jeden soubor ↔ právě jeden řádek registru, a stav
# v souboru se musí shodovat se stavem v registru. Dřív se ověřoval jen výskyt ID v textu
# registru, takže prošly dva soubory se stejným ID i registr hlásící 'čeká' u hotového
# tasku — odběratel pak četl jiný stav, než jaký byl pravdou (nález F05).
if (Test-Path -LiteralPath $zadaniDir -PathType Container) {
    $stavy = @('čeká', 'v práci', 'blokováno', 'hotovo', 'převzato', 'zrušeno')
    $tasky = @(Get-ChildItem -LiteralPath $zadaniDir -Filter 'Z-*.md' -File)
    $registrPath = Join-Path $zadaniDir 'README.md'
    $registr = if (Test-Path -LiteralPath $registrPath -PathType Leaf) { [IO.File]::ReadAllText($registrPath) } else { '' }
    $seznam = if ($registr -match '(?ms)^## Seznam\s*(.*)$') { $Matches[1] } else { '' }

    # Řádky registru: | # | Task | Cíl | Stav | Výsledek |
    $radkyRegistru = @{}
    foreach ($radek in ($seznam -split "`r?`n")) {
        if ($radek -notmatch '^\|') { continue }
        if ($radek -match '^\|\s*-+\s*\|') { continue }
        $bunky = @($radek -split '\|')
        if ($bunky.Count -lt 5) { continue }
        $idMatch = [regex]::Match($radek, '\bZ-(\d{3})\b')
        if (-not $idMatch.Success) { continue }
        $id = 'Z-' + $idMatch.Groups[1].Value
        $stavRegistru = $bunky[4].Trim()
        if (-not $radkyRegistru.ContainsKey($id)) {
            $radkyRegistru[$id] = [Collections.Generic.List[object]]::new()
        }
        $radkyRegistru[$id].Add([pscustomobject]@{ Stav = $stavRegistru; Radek = $radek })
    }

    # ID → soubory (duplicitu chytneme dřív, než na ni někdo narazí)
    $podleId = @{}
    foreach ($task in $tasky) {
        if ($task.Name -notmatch '^(Z-\d{3})-') {
            $chyby.Add("Task nemá ve jménu číslo Z-NNN: $($task.Name)")
            continue
        }
        $id = $Matches[1]
        if (-not $podleId.ContainsKey($id)) { $podleId[$id] = [Collections.Generic.List[object]]::new() }
        $podleId[$id].Add($task)
    }

    foreach ($id in @($podleId.Keys | Sort-Object)) {
        $soubory = @($podleId[$id])
        if ($soubory.Count -gt 1) {
            $chyby.Add("$id má víc souborů: $(($soubory | Select-Object -ExpandProperty Name) -join ', '). Zadání musí být jednoznačně adresovatelné.")
            continue
        }
        $task = $soubory[0]
        $obsah = [IO.File]::ReadAllText($task.FullName)

        $poleStav = [regex]::Matches($obsah, '(?m)^\|\s*\*\*Stav\*\*\s*\|\s*(.+?)\s*\|\s*$')
        if ($poleStav.Count -ne 1) {
            $chyby.Add("$id nemá právě jedno pole Stav.")
            continue
        }
        $stavSouboru = $poleStav[0].Groups[1].Value
        if ($stavy -notcontains $stavSouboru) {
            $chyby.Add("$id má neznámý stav '$stavSouboru'; povolené: $($stavy -join ', ').")
        }

        # Hotový a převzatý task musí nést důkaz, jinak je 'hotovo' jen tvrzení.
        if ($stavSouboru -in @('hotovo', 'převzato')) {
            $poleVysledek = [regex]::Matches($obsah, '(?m)^\|\s*\*\*Výsledek\*\*\s*\|\s*(.*?)\s*\|\s*$')
            $vysledek = if ($poleVysledek.Count -eq 1) { $poleVysledek[0].Groups[1].Value } else { '' }
            if ([string]::IsNullOrWhiteSpace($vysledek) -or ($vysledek -replace '[—–-]', '').Trim().Length -eq 0) {
                $chyby.Add("$id je '$stavSouboru', ale pole Výsledek je prázdné; chybí commit/verze a věta, co z toho je.")
            }
        }

        # ID ↔ právě jeden řádek registru
        if (-not $radkyRegistru.ContainsKey($id)) {
            $chyby.Add("$id není uvedený v seznamu v dev/zadani/README.md.")
            continue
        }
        $radky = @($radkyRegistru[$id])
        if ($radky.Count -gt 1) {
            $chyby.Add("$id má v registru $($radky.Count) řádky; musí mít právě jeden.")
            continue
        }

        # stav v souboru == stav v registru
        $stavRegistru = $radky[0].Stav
        if ($stavRegistru -ne $stavSouboru) {
            $chyby.Add("$id má v souboru stav '$stavSouboru', ale v registru '$stavRegistru'. Registr je kanonický přehled, ne druhá pravda.")
        }

        # odkaz z registru musí mířit na ten soubor
        $odkazy = [regex]::Matches($radky[0].Radek, '\]\(([^)]+)\)')
        if ($odkazy.Count -eq 0) {
            $chyby.Add("$id nemá v registru odkaz na soubor zadání.")
        }
        else {
            $cil = $odkazy[0].Groups[1].Value
            $cilPlny = Join-Path $zadaniDir (Split-Path -Leaf $cil)
            if (-not (Test-Path -LiteralPath $cilPlny -PathType Leaf)) {
                $chyby.Add("$id odkazuje v registru na neexistující soubor: $cil")
            }
            elseif ((Split-Path -Leaf $cil) -ne $task.Name) {
                $chyby.Add("$id odkazuje v registru na '$(Split-Path -Leaf $cil)', ale soubor se jmenuje '$($task.Name)'.")
            }
        }
    }

    # registr zmiňuje task, který neexistuje
    foreach ($id in @($radkyRegistru.Keys | Sort-Object)) {
        if (-not $podleId.ContainsKey($id)) {
            $chyby.Add("Seznam v dev/zadani/README.md zmiňuje $id, ale soubor neexistuje.")
        }
    }

    # fronta smí odkazovat jen na existující tasky
    $frontaPath = Join-Path $zadaniDir 'FRONTA.md'
    if (Test-Path -LiteralPath $frontaPath -PathType Leaf) {
        $fronta = [IO.File]::ReadAllText($frontaPath)
        foreach ($m in [regex]::Matches($fronta, '\bZ-\d{3}\b')) {
            if (-not $podleId.ContainsKey($m.Value)) {
                $chyby.Add("Fronta zmiňuje $($m.Value), ale zadání neexistuje.")
            }
        }
    }
}

# --- evidence požadavků a chyb -------------------------------------------
# Stav je složka. Soubor mimo složku stavu, stejné číslo ve dvou složkách nebo zastaralý
# přehled jsou chyby: odběratel by četl jiný stav, než jaký je pravdou.
foreach ($druh in @('pozadavky', 'chyby')) {
    $d = Get-RbadDruh $druh
    $koren = Join-Path $repoRoot $d.Slozka
    if (-not (Test-Path -LiteralPath $koren -PathType Container)) {
        $varovani.Add("Chybí evidence $($d.Slozka)/ (projekt z doby před RBAD 1.0.0?).")
        continue
    }
    foreach ($f in Get-ChildItem -LiteralPath $koren -File) {
        if ($f.Name -notin @('README.md', 'INDEX.md', 'obecne.md', '.gitkeep')) {
            $chyby.Add("$($d.Slozka)/$($f.Name) leží mimo složku stavu; položka patří do jedné z: $($script:RbadStavyPolozek -join ', ').")
        }
    }
    foreach ($sl in Get-ChildItem -LiteralPath $koren -Directory) {
        if ($script:RbadStavyPolozek -notcontains $sl.Name) {
            $chyby.Add("$($d.Slozka)/$($sl.Name)/ není známý stav; povolené: $($script:RbadStavyPolozek -join ', ').")
            continue
        }
        foreach ($f in Get-ChildItem -LiteralPath $sl.FullName -File) {
            if ($f.Name -eq '.gitkeep') { continue }
            if ($f.Name -notmatch "^$($d.Prefix)-\d{3,}-.+\.md$") {
                $chyby.Add("$($d.Slozka)/$($sl.Name)/$($f.Name) nemá tvar $($d.Prefix)-NNN-nazev.md.")
            }
        }
    }
    $polozky = @(Get-RbadPolozky -Root $repoRoot -Druh $druh)
    foreach ($g in @($polozky | Group-Object Cislo | Where-Object Count -gt 1)) {
        $chyby.Add("$($g.Group[0].Id) je víckrát: $(($g.Group | ForEach-Object { "$($_.Stav)/$($_.Soubor.Name)" }) -join ', ').")
    }
    foreach ($p in $polozky) {
        if ($p.Stav -in @('odlozeno', 'zamitnuto') -and [string]::IsNullOrWhiteSpace($p.Duvod)) {
            $chyby.Add("$($p.Id) je '$($p.Stav)', ale nemá pole Důvod.")
        }
        if ($p.Stav -eq 'realizovano' -and $p.Zadani -notmatch 'Z-\d{3}') {
            $varovani.Add("$($p.Id) je 'realizovano' bez vazby na zadání Z-NNN (převzato z doby před 1.0.0?).")
        }
    }
    if (Update-RbadIndex -Root $repoRoot -Druh $druh -Check) {
        $chyby.Add("$($d.Slozka)/INDEX.md neodpovídá souborům; přegeneruje ho kterýkoli zápis nástrojem new-polozka.ps1 nebo set-stav.ps1.")
    }
}

# --- citace ----------------------------------------------------------------
$citaceDir = Join-Path $repoRoot '{{CITACE}}'
if ('{{CITACE}}' -ne 'vypnuto' -and (Test-Path -LiteralPath $citaceDir -PathType Container)) {
    foreach ($f in Get-ChildItem -LiteralPath $citaceDir -File) {
        if ($f.Name -in @('INDEX.md', 'README.md', '.gitkeep')) { continue }
        if ($f.Name -notmatch '^C-\d{3,}\.md$') {
            $chyby.Add("{{CITACE}}/$($f.Name) nemá tvar C-NNN.md; citace zapisuje tools/new-citace.ps1.")
        }
    }
    $cislaCitaci = @(Get-ChildItem -LiteralPath $citaceDir -Filter 'C-*.md' -File |
            Where-Object Name -match '^C-(\d+)\.md$' | ForEach-Object { [int] ($_.Name -replace '^C-(\d+)\.md$', '$1') })
    foreach ($g in @($cislaCitaci | Group-Object | Where-Object Count -gt 1)) {
        $chyby.Add("Citace $($g.Name) je víckrát (různý počet nul ve jménu).")
    }
}

# --- status ARCH ------------------------------------------------------------
foreach ($status in @(Get-ChildItem -LiteralPath $devDir -Filter 'agent-*.md' -File)) {
    $pocet = @([IO.File]::ReadAllLines($status.FullName)).Count
    if ($pocet -gt $StatusLimit) {
        $varovani.Add("$($status.Name) má $pocet řádků (limit $StatusLimit) – status je delta, ne archiv.")
    }
}

# --- výsledek -------------------------------------------------------------
foreach ($varovani_ in $varovani) { Write-Warning $varovani_ }
foreach ($chyba in $chyby) { Write-Host "CHYBA: $chyba" -ForegroundColor Red }

if ($Strict -and $varovani.Count -gt 0) {
    Write-Host ''
    Write-Host "Upozornění: $($varovani.Count) (-Strict je počítá jako chyby)."
    exit 1
}
if ($chyby.Count -eq 0) {
    Write-Host "dev/ je v pořádku — v indexu: $($radky.Count), otevřených: $($aktivni.Count), v archivu: $($archiv.Count)."
    exit 0
}
Write-Host ''
Write-Host "Nalezeno chyb: $($chyby.Count)"
exit 1
