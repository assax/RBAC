# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Zkontroluje mezisouborové invarianty složky dev/.

.DESCRIPTION
Ověří to, co jinak nikdo nehlídá a co by model musel zjišťovat čtením souborů: otevřené sprinty
a jejich shodu s indexem, duplicitní čísla, stavy zadání a registr, evidenci REQ, BUG, GAP, SPEC
(složka a pole Stav, jedinečná čísla, schválení a otázky Qn, zdroj čekajících zadání, aktuální
přehled), citace a délku statusu ARCH. Bez otevřeného sprintu upozorní na commity vývojové větve,
které nejsou na `origin` (po uzavření sprintu patří push); nic nestahuje.
Nic neopravuje ani nezapisuje. Končí kódem 1, když najde **chybu**. Upozornění návratový kód
nemění; s `-Strict` ano.

.EXAMPLE
.\tools\check-dev.ps1

.EXAMPLE
.\tools\check-dev.ps1 -Strict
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
$radky = @($index -split "`r?`n" | Where-Object { $_ -match '^\|\s*\d{3,}\s*\|' })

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

# Otevřený je sprint, který běží, i odevzdaný sprint, který čeká na revizi a uzavření ARCH.
$bezi = @($radky | Where-Object { ($_ -split '\|')[6].Trim() -in @('běží', 'odevzdáno') })
if ($bezi.Count -gt 1) {
    $chyby.Add("V SPRINTY.md je $($bezi.Count) řádků ve stavu 'běží' nebo 'odevzdáno', otevřený smí být nejvýš jeden.")
}
if ($aktivni.Count -eq 1 -and $bezi.Count -eq 0) {
    $chyby.Add("Otevřený záznam $($aktivni[0].Name) nemá v SPRINTY.md řádek ve stavu 'běží' ani 'odevzdáno'.")
}
if ($aktivni.Count -eq 1 -and $bezi.Count -eq 1) {
    $stavZaznamu = Get-RbadPole ([IO.File]::ReadAllText($aktivni[0].FullName)) 'Stav'
    $stavRadku = ($bezi[0] -split '\|')[6].Trim()
    if ($stavZaznamu -ne $stavRadku) {
        $chyby.Add("Otevřený sprint $($aktivni[0].Name) má Stav '$stavZaznamu', ale SPRINTY.md hlásí '$stavRadku'. Stav mění jen nástroje sprintu.")
    }
}
if ($aktivni.Count -eq 0 -and $bezi.Count -eq 1) {
    $chyby.Add("SPRINTY.md hlásí běžící sprint, ale v kořeni dev/ žádný otevřený záznam není.")
}

# --- push vývojové větve (AGENTS.md § Větve) --------------------------------
# Bez otevřeného sprintu má být uzavřený sprint pushnutý. Nic nestahuje: porovná jen to, co o origin
# git ví. Bez origin nebo bez sledované větve se kontrola tiše přeskočí.
if ($aktivni.Count -eq 0) {
    try {
        # Z manifestu: název větve smí obsahovat apostrof i $ (R-004 N6). Bez manifestu se nekontroluje.
        $vetevVyvoj = Get-RbadVetevVyvoj -Root $repoRoot
        if ($null -eq $vetevVyvoj) { throw 'bez vývojové větve' }
        $lokalni = Invoke-RbadGit -Root $repoRoot -Argumenty @('rev-parse', '--verify', '-q', "refs/heads/$vetevVyvoj") -Tichy
        $vzdalena = Invoke-RbadGit -Root $repoRoot -Argumenty @('rev-parse', '--verify', '-q', "refs/remotes/origin/$vetevVyvoj") -Tichy
        if ($lokalni.Kod -eq 0 -and $vzdalena.Kod -eq 0) {
            $pocet = Invoke-RbadGit -Root $repoRoot -Argumenty @('rev-list', '--count', "refs/remotes/origin/$vetevVyvoj..refs/heads/$vetevVyvoj") -Tichy
            if ($pocet.Kod -eq 0 -and $pocet.Vystup.Trim() -match '^\d+$' -and [int] $pocet.Vystup.Trim() -gt 0) {
                $varovani.Add(("Větev $vetevVyvoj má commity, které nejsou na origin/${vetevVyvoj} ($($pocet.Vystup.Trim())), a žádný sprint není otevřený. " +
                        "Po uzavření sprintu patří push: git push origin $(ConvertTo-RbadPsLiteral $vetevVyvoj) (AGENTS.md § Větve)."))
            }
        }
    }
    catch { }
}
if ($aktivni.Count -eq 1 -and $bezi.Count -eq 1) {
    $cisloZaznamu = if ($aktivni[0].Name -match '^sprint-(\d{3,})-') { $Matches[1] } else { $null }
    $cisloRadku = ($bezi[0] -split '\|')[1].Trim()
    if ($cisloZaznamu -ne $cisloRadku) {
        $chyby.Add("Běžící řádek má číslo $cisloRadku, ale otevřený záznam je sprint $cisloZaznamu.")
    }
}

# Stav každého řádku indexu musí být známý. Dřív se ověřoval jen počet řádků 'běží',
# takže archivovaný sprint mohl mít v indexu libovolný nesmysl a kontrola prošla (nález F05).
$stavySprintu = @('běží', 'odevzdáno', 'hotovo', 'blokováno', 'přerušeno', 'zrušeno')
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
    if ($soubor.Name -match '^sprint-(\d{3,})-') { Add-Cislo $Matches[1] $soubor.Name }
    else { $chyby.Add("Záznam nemá ve jménu aspoň trojmístné číslo: $($soubor.Name)") }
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
    if ($soubor.Name -match '^sprint-(\d{3,})-' -and $vIndexu -notcontains $Matches[1]) {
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
        foreach ($mZ in [regex]::Matches($bunky[$sloupecRozsahu], '\bZ-(\d{3,})\b')) {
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

# Otevřený sprint musí mít vyplněné pole Cíl — téma dávky, nebo seznam zadání, který doplní
# new-sprint.ps1 (BACKLOG 36.24, 41). Archiv se nekontroluje: sprinty z doby před 1.0.0 pole
# nemají a zpětně se neopravují.
foreach ($a in $aktivni) {
    $cilSprintu = Get-RbadPole ([IO.File]::ReadAllText($a.FullName)) 'Cíl'
    if ([string]::IsNullOrWhiteSpace($cilSprintu)) {
        $chyby.Add("Otevřený sprint $($a.Name) nemá pole Cíl (téma dávky, nebo seznam zadání).")
    }
}

# --- otevřený sprint versus jeho dávka zadání (BACKLOG 41) -----------------
# Sprint je dávka zadání a každé se uzavírá zvlášť (set-zadani.ps1). Kanonický je stav v hlavičce
# zadání; tabulka Průběh zadání v záznamu sprintu je jeho otisk, podle kterého naváže nový subagent.
# Když se rozejdou, navázal by na špatném místě.
$zadaniOtevreneho = @()
if ($aktivni.Count -eq 1 -and $bezi.Count -eq 1 -and $sloupecRozsahu -ge 0 -and
    (Test-Path -LiteralPath $zadaniDir -PathType Container)) {
    $bunkyBezi = @($bezi[0] -split '\|')
    if ($bunkyBezi.Count -gt $sloupecRozsahu) {
        $zadaniOtevreneho = @([regex]::Matches($bunkyBezi[$sloupecRozsahu], '\bZ-\d{3,}\b') | ForEach-Object Value | Select-Object -Unique)
    }
    $zaznamOtevreneho = [IO.File]::ReadAllText($aktivni[0].FullName)
    foreach ($id in $zadaniOtevreneho) {
        $soubor = @(Get-ChildItem -LiteralPath $zadaniDir -Filter "$id-*.md" -File)
        if ($soubor.Count -ne 1) {
            $chyby.Add("Otevřený sprint má v rozsahu $id, ale zadání nemá právě jeden soubor.")
            continue
        }
        $stavZ = Get-RbadPole ([IO.File]::ReadAllText($soubor[0].FullName)) 'Stav'
        if ($stavZ -eq 'čeká') {
            $chyby.Add("Zadání $id je v rozsahu otevřeného sprintu, ale hlásí 'čeká'.")
        }
        # Vrácené zadání (new-sprint.ps1 -Vratit) má v tabulce víc řádků; platí poslední.
        $radkyPrubehu = [regex]::Matches($zaznamOtevreneho, "(?m)^\|\s*$id\s*\|\s*(.*?)\s*\|")
        $radekPrubehu = if ($radkyPrubehu.Count -gt 0) { $radkyPrubehu[$radkyPrubehu.Count - 1] } else { [regex]::Match('', 'x') }
        if ($radekPrubehu.Success -and $stavZ -in @('v práci', 'hotovo', 'blokováno') -and
            $radekPrubehu.Groups[1].Value -ne $stavZ) {
            # Jen varování: ARCH smí zadání po eskalaci vrátit z 'blokováno' do 'v práci' přímo v hlavičce.
            $varovani.Add("Zadání $id je '$stavZ', ale Průběh zadání v otevřeném sprintu hlásí '$($radekPrubehu.Groups[1].Value)'. Subagent stav mění nástrojem set-zadani.ps1.")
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
        $idMatch = [regex]::Match($radek, '\bZ-(\d{3,})\b')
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
        if ($task.Name -notmatch '^(Z-\d{3,})-') {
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
        foreach ($m in [regex]::Matches($fronta, '\bZ-\d{3,}\b')) {
            if (-not $podleId.ContainsKey($m.Value)) {
                $chyby.Add("Fronta zmiňuje $($m.Value), ale zadání neexistuje.")
            }
        }
    }
}

# --- evidence (REQ, BUG, GAP, SPEC) ----------------------------------------
# Složka a pole Stav si nesmí odporovat, číslo je jedinečné, schválený záznam má doklad
# autora a žádnou otevřenou otázku, Qn se v souboru neopakuje a přehled sedí se soubory.
# Odběratel by jinak četl jiný stav, než jaký je pravdou.
$evidenceDir = Join-Path $repoRoot 'dev/evidence'
foreach ($stara in @('dev/pozadavky', 'dev/chyby')) {
    $cesta = Join-Path $repoRoot $stara
    if (Test-Path -LiteralPath $cesta -PathType Container) {
        $varovani.Add("$stara/ je evidence ze starší podoby; v 1.0.0 ji nahrazuje dev/evidence/ a převede ji migrace (install.ps1 -Update).")
    }
}
$zaznamy = @()
if (-not (Test-Path -LiteralPath $evidenceDir -PathType Container)) {
    $varovani.Add('Chybí evidence dev/evidence/ (projekt ještě neprošel migrací na RBAD 1.0.0?).')
}
else {
    $dovoleneVKoreni = @('README.md', 'INDEX.md', '.gitkeep')
    foreach ($f in Get-ChildItem -LiteralPath $evidenceDir -File) {
        if ($dovoleneVKoreni -notcontains $f.Name) {
            $chyby.Add("dev/evidence/$($f.Name) leží mimo složku druhu; záznam patří do dev/evidence/<druh>/<stav>/.")
        }
    }
    foreach ($sl in Get-ChildItem -LiteralPath $evidenceDir -Directory) {
        if ($sl.Name -ne 'sablony' -and $script:RbadDruhy -notcontains $sl.Name) {
            $chyby.Add("dev/evidence/$($sl.Name)/ není známý druh; povolené: $($script:RbadDruhy -join ', ').")
        }
    }
    foreach ($klic in $script:RbadDruhy) {
        $d = Get-RbadDruh $klic
        $koren = Join-Path $repoRoot $d.Slozka
        if (-not (Test-Path -LiteralPath $koren -PathType Container)) {
            $varovani.Add("Chybí složka $($d.Slozka)/.")
            continue
        }
        foreach ($f in Get-ChildItem -LiteralPath $koren -File) {
            if ($f.Name -notin @('obecne.md', '.gitkeep')) {
                $chyby.Add("$($d.Slozka)/$($f.Name) leží mimo složku stavu; záznam patří do jedné z: $($script:RbadStavySlozek -join ', ').")
            }
        }
        foreach ($sl in Get-ChildItem -LiteralPath $koren -Directory) {
            if ($script:RbadStavySlozek -notcontains $sl.Name) {
                $chyby.Add("$($d.Slozka)/$($sl.Name)/ není známá složka stavu; povolené: $($script:RbadStavySlozek -join ', ').")
                continue
            }
            foreach ($f in Get-ChildItem -LiteralPath $sl.FullName -File) {
                if ($f.Name -eq '.gitkeep') { continue }
                if ($f.Name -notmatch "^$($d.Prefix)-\d{5,}-.+\.md$") {
                    $chyby.Add("$($d.Slozka)/$($sl.Name)/$($f.Name) nemá tvar $($d.Prefix)-NNNNN-popis.md.")
                }
            }
            foreach ($p in Get-ChildItem -LiteralPath $sl.FullName -Directory) {
                $mP = [regex]::Match($p.Name, "^$($d.Prefix)-\d{5,}$")
                if (-not $mP.Success) {
                    $chyby.Add("$($d.Slozka)/$($sl.Name)/$($p.Name)/ není složka příloh záznamu ($($d.Prefix)-NNNNN/).")
                }
                elseif (@(Get-ChildItem -LiteralPath $sl.FullName -Filter "$($p.Name)-*.md" -File).Count -eq 0) {
                    $chyby.Add("$($d.Slozka)/$($sl.Name)/$($p.Name)/ jsou přílohy bez záznamu ve stejné složce; přesouvají se se záznamem.")
                }
            }
        }
    }

    $zaznamy = @(Get-RbadZaznamy -Root $repoRoot)
    foreach ($g in @($zaznamy | Group-Object Id | Where-Object Count -gt 1)) {
        $chyby.Add("$($g.Name) je víckrát: $(($g.Group | ForEach-Object { "$($_.Slozka)/$($_.Soubor.Name)" }) -join ', ').")
    }
    $cislaCitaciEv = @()
    $citaceEvDir = Join-Path $repoRoot '{{CITACE}}'
    if ('{{CITACE}}' -ne 'vypnuto' -and (Test-Path -LiteralPath $citaceEvDir -PathType Container)) {
        $cislaCitaciEv = @(Get-RbadCitace $citaceEvDir | ForEach-Object Cislo)
    }
    foreach ($z in $zaznamy) {
        $d = Get-RbadDruh $z.Druh
        $mapa = Get-RbadStavy $d
        if (-not $mapa.Contains($z.Stav)) {
            $chyby.Add("$($z.Id) má pole Stav '$($z.Stav)', což u $($d.Prefix) není stav; povolené: $(@($mapa.Keys) -join ', ').")
        }
        elseif ($mapa[$z.Stav] -ne $z.Slozka) {
            $chyby.Add("$($z.Id) má Stav '$($z.Stav)', ale leží ve složce $($z.Slozka)/; patří do $($mapa[$z.Stav])/. Stav mění jen set-stav.ps1.")
        }
        if ($z.Slozka -in @('odlozeno', 'zamitnuto') -and (Test-RbadPrazdne $z.Duvod)) {
            $chyby.Add("$($z.Id) je ve složce $($z.Slozka)/, ale nemá pole Důvod.")
        }
        if ($z.Slozka -eq 'realizovano' -and $z.Zadani -notmatch 'Z-\d{3,}|před 1\.0\.0' -and $z.Druh -ne 'gap') {
            $varovani.Add("$($z.Id) je ukončený bez vazby na zadání Z-NNN.")
        }
        # Schválený záznam: doklad autora a žádná otevřená otázka.
        $schvalenyStav = $null -ne $d.Schvaleny -and (
            $z.Stav -eq $d.Schvaleny -or
            ($z.Stav -eq $d.Automaticky -and ($z.Druh -eq 'spec' -or (Test-RbadMaFR $z.Text))))
        if ($schvalenyStav) {
            if (Test-RbadPrazdne $z.Schvalil) {
                $chyby.Add("$($z.Id) je '$($z.Stav)', ale pole Schválil nenese citaci ani výrok autora; schválení zapisuje set-stav.ps1.")
            }
            elseif ('{{CITACE}}' -ne 'vypnuto') {
                $mC = [regex]::Match($z.Schvalil, 'C-(\d+)')
                if (-not $mC.Success -or $cislaCitaciEv -notcontains [int] $mC.Groups[1].Value) {
                    $chyby.Add("$($z.Id) je '$($z.Stav)', ale pole Schválil ('$($z.Schvalil)') neodkazuje na existující citaci C-NNN.")
                }
            }
            if ($z.Stav -eq $d.Schvaleny -and $z.Otevrene -gt 0) {
                $chyby.Add("$($z.Id) je '$($z.Stav)', ale má otevřené otázky: $((@($z.Otazky | Where-Object Otevrena) | ForEach-Object { "Q$($_.Cislo)" }) -join ', ').")
            }
        }
        foreach ($g in @($z.Otazky | Group-Object Cislo | Where-Object Count -gt 1)) {
            $chyby.Add("$($z.Id) má otázku Q$($g.Name) víckrát; číslo otázky se v souboru nepoužije znovu.")
        }
    }
    if (Update-RbadIndex -Root $repoRoot -Check -Zaznamy $zaznamy) {
        $chyby.Add('dev/evidence/INDEX.md neodpovídá souborům; přegeneruje ho kterýkoli zápis nástrojem new-zaznam.ps1 nebo set-stav.ps1.')
    }
}

# Zadání 'čeká' musí mít zdroj, který v evidenci existuje (původní číslo se přeloží přes Původní ID),
# a aspoň jeden z nich mimo závorky.
if ((Test-Path -LiteralPath $zadaniDir -PathType Container) -and (Test-Path -LiteralPath $evidenceDir -PathType Container)) {
    foreach ($task in @(Get-ChildItem -LiteralPath $zadaniDir -Filter 'Z-*.md' -File)) {
        $obsahZ = [IO.File]::ReadAllText($task.FullName)
        if ((Get-RbadPole $obsahZ 'Stav') -ne 'čeká') { continue }
        $idZ = [regex]::Match($task.Name, '^Z-\d{3,}').Value
        $rozbor = Get-RbadIdZeZdroje ([string] (Get-RbadPole $obsahZ 'Zdroj'))
        $vsechny = @($rozbor.Hlavni) + @($rozbor.Vedlejsi) + @($rozbor.HlavniPuvodni) + @($rozbor.VedlejsiPuvodni)
        if ($vsechny.Count -eq 0) {
            $chyby.Add("$idZ čeká, ale pole Zdroj neodkazuje na žádný záznam evidence (REQ/BUG/GAP/SPEC-NNNNN).")
            continue
        }
        # Záznam v závorce jen doplňuje; podmínku schválení nese hlavní zdroj (R-003 N5).
        if ((@($rozbor.Hlavni).Count + @($rozbor.HlavniPuvodni).Count) -eq 0) {
            $chyby.Add("$idZ čeká, ale pole Zdroj má záznam jen v závorce; zadání potřebuje aspoň jeden hlavní zdroj mimo závorky.")
        }
        foreach ($idZdroje in $vsechny) {
            try { $null = Find-RbadZaznam -Root $repoRoot -Id $idZdroje -Zaznamy $zaznamy }
            catch { $chyby.Add("$idZ čeká se zdrojem $idZdroje, který nejde dohledat: $($_.Exception.Message)") }
        }
    }
}

# Soubor otázek, který migrace nepřevedla (klíč OTAZKY_NEPREVEDENO), se připomíná, dokud existuje.
$manifestPath = Join-Path $devDir '.rbad.json'
if (Test-Path -LiteralPath $manifestPath -PathType Leaf) {
    $manifestJson = [IO.File]::ReadAllText($manifestPath, [Text.Encoding]::UTF8) | ConvertFrom-Json
    if ($manifestJson.PSObject.Properties.Name -contains 'hodnoty' -and
        $manifestJson.hodnoty.PSObject.Properties.Name -contains 'OTAZKY_NEPREVEDENO') {
        $nepr = [string] $manifestJson.hodnoty.OTAZKY_NEPREVEDENO
        if (-not [string]::IsNullOrWhiteSpace($nepr) -and (Test-Path -LiteralPath (Join-Path $repoRoot $nepr) -PathType Leaf)) {
            $varovani.Add("$nepr je soubor otázek, který migrace nepřevedla; převeď otázky ručně na GAP a soubor smaž.")
        }
    }
}

# --- revize ----------------------------------------------------------------
# Pracovní data revizí patří do dev/revize/prace/, kterou instalátor dává do .gitignore. Nesledovaný
# soubor vedle ní a velký soubor jsou nejspíš pozůstatek sond revizora (symbolon: 42,8 MB pracovních
# souborů, mezi nimi kopie uživatelské konfigurace).
$revizeDir = Join-Path $devDir 'revize'
if (Test-Path -LiteralPath $revizeDir -PathType Container) {
    $ignore = Join-Path $revizeDir '.gitignore'
    if (-not ((Test-Path -LiteralPath $ignore -PathType Leaf) -and [IO.File]::ReadAllText($ignore) -match '(?m)^/?prace/?\s*$')) {
        $varovani.Add('dev/revize/.gitignore neignoruje prace/; pracovní soubory revizí by skončily v gitu (spusť install.ps1 -Update).')
    }
    foreach ($f in Get-ChildItem -LiteralPath $revizeDir -Recurse -File -Force) {
        $rel = $f.FullName.Substring($repoRoot.Length).TrimStart('\', '/') -replace '\\', '/'
        if ($rel -like 'dev/revize/prace/*') { continue }
        if ($f.Length -gt 1MB) {
            $varovani.Add("$rel má $([math]::Round($f.Length / 1MB, 1)) MB; velký pracovní soubor revize patří do dev/revize/prace/.")
        }
    }
    try {
        $git = Invoke-RbadGit -Root $repoRoot -Argumenty @('ls-files', '--others', '--exclude-standard', '-z', '--', 'dev/revize') -Tichy
        if ($git.Kod -eq 0) {
            $vlastni = @('dev/revize/.gitignore', 'dev/revize/.gitkeep')
            foreach ($rel in @($git.Vystup.Split([char] 0) | Where-Object { $_ -and $_ -notlike 'dev/revize/prace/*' -and $vlastni -notcontains $_ })) {
                $varovani.Add("$rel je v dev/revize/ nesledovaný: záznam revize commitne ARCH za revizora, pracovní soubor patří do dev/revize/prace/.")
            }
        }
    }
    catch { }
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
