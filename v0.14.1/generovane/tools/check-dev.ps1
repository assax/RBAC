# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Zkontroluje mezisouborové invarianty složky dev/.

.DESCRIPTION
Ověří to, co jinak nikdo nehlídá a co by model musel zjišťovat čtením souborů: počet otevřených
sprintů, shodu indexu se záznamy, duplicitní čísla, platné stavy tasků a delta limit statusů.
Nic neopravuje ani nezapisuje. Končí kódem 1, když najde **chybu**. Upozornění (delta limit
statusu, zapomenuté držení role) návratový kód nemění — jsou to podněty, ne rozpory. Chceš-li,
aby i ona znamenala selhání, spusť s `-Strict`.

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
    [int] $StaleHours = 12,

    # Upozornění se počítají jako chyby. Pro CI, kde má být zelená přísná.
    [switch] $Strict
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


# --- uzavřené sprinty versus jejich položky --------------------------------
# Poslední bod z původního zadání check-dev: uzavřený sprint hlásí hotovou práci, ale
# položka v registru zůstala 'čeká'. Odběratel pak čte, že se nic nestalo. Párování
# vede přes sloupec Rozsah v indexu sprintů (položka 17 backlogu).
$sloupecRozsahu = -1
if ($hlavicka.Count -eq 1) {
    $nazvy = @($hlavicka[0] -split '\|')
    for ($i = 0; $i -lt $nazvy.Count; $i++) {
        if ($nazvy[$i].Trim() -eq 'Rozsah') { $sloupecRozsahu = $i; break }
    }
}

function Get-StavZTabulky {
    param([string] $Cesta, [string] $Cislo)
    if (-not (Test-Path -LiteralPath $Cesta -PathType Leaf)) { return $null }
    $text = [IO.File]::ReadAllText($Cesta)
    $radkyT = @($text -split "`r?`n" | Where-Object { $_ -match '^\|' })
    if ($radkyT.Count -eq 0) { return $null }
    $sloupec = -1
    foreach ($r in $radkyT) {
        $bunky = @($r -split '\|')
        for ($i = 0; $i -lt $bunky.Count; $i++) {
            if ($bunky[$i].Trim() -eq 'Stav') { $sloupec = $i; break }
        }
        if ($sloupec -ge 0) { break }
    }
    if ($sloupec -lt 0) { return $null }
    foreach ($r in $radkyT) {
        $bunky = @($r -split '\|')
        if ($bunky.Count -le $sloupec) { continue }
        if ($bunky[1].Trim() -ne $Cislo) { continue }
        return $bunky[$sloupec].Trim()
    }
    return $null
}

function Get-StavPolozky {
    # Registr může být tabulka ze seedu, nebo – jak se v živých projektech vyvinul –
    # oddíly '## 83) Název' se řádkem '… · Stav: **hotovo (…)**'. Kontrola nesmí hlásit
    # neexistující položku jen proto, že nerozumí formátu.
    param([string] $Cesta, [string] $Cislo)
    $zTabulky = Get-StavZTabulky $Cesta $Cislo
    if ($null -ne $zTabulky) { return $zTabulky }
    if (-not (Test-Path -LiteralPath $Cesta -PathType Leaf)) { return $null }
    $text = [IO.File]::ReadAllText($Cesta)
    $nadpis = [regex]::Match($text, "(?m)^#{2,3}\s*$([regex]::Escape($Cislo))\s*[).:—–-]")
    if (-not $nadpis.Success) { return $null }
    $dalsi = [regex]::Match($text.Substring($nadpis.Index + $nadpis.Length), '(?m)^#{1,2}\s')
    $konec = if ($dalsi.Success) { $nadpis.Index + $nadpis.Length + $dalsi.Index } else { $text.Length }
    $oddil = $text.Substring($nadpis.Index, $konec - $nadpis.Index)
    $m = [regex]::Match($oddil, 'Stav\s*:\s*(.+)')
    if (-not $m.Success) { return '' }
    return ($m.Groups[1].Value -replace '[*`]', '').Trim()
}

if ($sloupecStavu -ge 0 -and $sloupecRozsahu -ge 0) {
    $backlogPath = Join-Path $repoRoot 'BACKLOG.md'
    foreach ($radek in $radky) {
        $bunky = @($radek -split '\|')
        if ($bunky.Count -le [Math]::Max($sloupecStavu, $sloupecRozsahu)) { continue }
        if ($bunky[$sloupecStavu].Trim() -ne 'hotovo') { continue }
        $cisloSprintu = $bunky[1].Trim()
        $rozsah = $bunky[$sloupecRozsahu].Trim()

        # BACKLOG 3 nebo BACKLOG 3, 5–7
        $mB = [regex]::Match($rozsah, '\b(?:BACKLOG|CHANGES)\s+([0-9,– -]+)')
        if ($mB.Success) {
            foreach ($cislo in [regex]::Matches($mB.Groups[1].Value, '\d+')) {
                $stavPolozky = Get-StavPolozky $backlogPath $cislo.Value
                if ($null -eq $stavPolozky) {
                    $varovani.Add("Sprint $cisloSprintu je hotový a hlásí BACKLOG $($cislo.Value), ale taková položka v BACKLOG.md není.")
                }
                elseif ($stavPolozky -match '^čeká') {
                    $chyby.Add("Sprint $cisloSprintu je hotový, ale položka $($cislo.Value) v BACKLOG.md pořád hlásí 'čeká'.")
                }
            }
        }

        # Z-007
        $mZ = [regex]::Match($rozsah, '\bZ-(\d{3})\b')
        if ($mZ.Success -and (Test-Path -LiteralPath $zadaniDir -PathType Container)) {
            $id = 'Z-' + $mZ.Groups[1].Value
            $soubor = @(Get-ChildItem -LiteralPath $zadaniDir -Filter "$id-*.md" -File)
            if ($soubor.Count -eq 1) {
                $m = [regex]::Match([IO.File]::ReadAllText($soubor[0].FullName), '(?m)^\|\s*\*\*Stav\*\*\s*\|\s*(.+?)\s*\|\s*$')
                if ($m.Success -and $m.Groups[1].Value -eq 'čeká') {
                    $chyby.Add("Sprint $cisloSprintu je hotový, ale zadání $id pořád hlásí 'čeká'.")
                }
            }
        }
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
