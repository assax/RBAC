# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Založí sprint nad dávkou zadání Z-RL-NNN: záznam, řádek v SPRINTY.md, zadání na „v práci“
a jejich zdrojové záznamy evidence na „realizuje se“ / „řeší se“.

.DESCRIPTION
Sprint zakládá ARCH těsně před GO, tedy před spuštěním subagenta `rbad-dev`. Platí:

- **Rozsah jsou jen zadání** (`Z-RL-031`, starší `Z-031`). Bez zadání sprint nevznikne (BACKLOG 36.6).
  Čísla zadání i sprintů mají tři a víc číslic.
- **Číslo sprintu nese prefix autora** z identity klonu (`RL-001`, soubor `dev/sprint-RL-001-….md`)
  a každý autor čísluje svou řadu od 1; bez identity nástroj sprint nezaloží a řekne, jak ji založit.
- **Sprint je dávka zadání** (BACKLOG 41): běžně všechna připravená, nejvýš {{SPRINT_MAX}}.
  Pořadí v -Scope je pořadí práce. Sprint nad jediným zadáním je výjimka na výslovný pokyn
  autora a vyžaduje -Jedine, aby nevznikl omylem.
- **Každé zadání musí mít pole Ověření** — příkaz dílčího ověření dotčené části. Plné ověření
  běží jednou na konci sprintu, ne po každém zadání.
- **Zdroj zadání musí podmínku splnit** (`dev/evidence/README.md` § Schvalování): `SPEC` schválená,
  `REQ` s `FR-n` schválený, `GAP` s vyplněným Rozhodnutím; `BUG` a malý `REQ` bez podmínky, protože
  schválením je pokyn „pusť sprint“. Zadání, které podmínku nesplní, sprint nezaloží a nástroj řekne,
  co chybí. Původní čísla (`P-083`) v poli Zdroj se přeloží přes Původní ID.
- Zdrojové záznamy se přepnou na `realizuje se` (`REQ`, `SPEC`), nebo `řeší se` (`BUG`, `GAP`).
- Záznam sprintu nese **Výchozí commit** (`HEAD` při založení); od něj se počítá rozsah revize.
- -Cil je volitelné téma dávky; bez něj se do záznamu zapíše seznam zadání.
- Nejvýš jeden otevřený sprint (`běží` nebo `odevzdáno`) **na autora**; otevřený sprint jiného autora
  nevadí a starý sprint bez prefixu patří vlastníkovi projektu. Zadání v rozsahu se přepnou na `v práci`
  a registr zadání se hned srovná (`sync-zadani.ps1`), aby se nerozešel se zadáními (BACKLOG 33).

**Opravy po revizi** (`dev/revize/README.md` § Zařazení nálezů) dělá ARCH nad odevzdaným sprintem:

- `-Pridat 'Z-…' -Nalez 'R-NNN Nk'` přidá opravné zadání do sprintu ve stavu `odevzdáno` a vrátí
  sprint do `běží`. `-Nalez` jmenuje existující nález platné revize tohoto sprintu, který zadání opravuje;
  vazba se zapíše do oddílu *Opravy po revizi* a podle ní `close-sprint.ps1` pozná, že pozdější
  odevzdání jsou jen opravy nálezů (R-003 N8). Nová práce bez nálezu patří do dalšího sprintu.
  Podmínky zadání (stav, Ověření, zdroj) platí jako při založení; strop počtu zadání ne.
- `-Vratit 'Z-…' -Nalez 'R-NNN Nk' -Duvod '…'` vrátí zadání, jehož oprava nálezu neprošla
  reprodukcí: zadání z `hotovo` do `v práci`, sprint z `odevzdáno` do `běží`, nový řádek v tabulce
  *Průběh zadání* a důvod do Výsledku zadání. Má-li sprint revizi, `-Nalez` je povinný a ověří se
  stejně jako u `-Pridat`; vazba jde do oddílu *Opravy po revizi*. Drobnost z převzetí, která není
  nálezem revize, se po revizi do sprintu nevrací: patří do evidence (`BUG`, `GAP`), nebo se před
  uzavřením pustí nová revize. Před revizí jde `-Vratit` i bez `-Nalez`. Po {{KOL_OPRAV}}
  vráceních téhož zadání nástroj připomene eskalaci k autorovi (R-002 N12).

Pak ARCH obnoví téhož subagenta (`SendMessage`); když už neexistuje, nový naváže podle *Průběhu zadání*.

.EXAMPLE
.\tools\new-sprint.ps1 -Title 'Exporty a tisk' -Scope 'Z-RL-031, Z-RL-032, Z-RL-034, Z-RL-035' -Model 'sonnet / medium'

.EXAMPLE
.\tools\new-sprint.ps1 -Title 'Export do PDF' -Scope 'Z-RL-031' -Jedine `
  -Cil 'Dokument jde uložit jako PDF se stejným vzhledem jako náhled.'

.EXAMPLE
.\tools\new-sprint.ps1 -Pridat 'Z-RL-036' -Nalez 'R-RL-004 N1'

.EXAMPLE
.\tools\new-sprint.ps1 -Vratit 'Z-RL-036' -Nalez 'R-RL-004 N1' -Duvod 'Reprodukce pořád projde: export bez oprávnění zapíše soubor.'
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low', DefaultParameterSetName = 'Zalozit')]
param(
    [Parameter(Mandatory, ParameterSetName = 'Zalozit')]
    [ValidateNotNullOrEmpty()]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Title,

    # Volitelné téma dávky jednou větou. Bez něj se zapíše seznam zadání.
    [Parameter(ParameterSetName = 'Zalozit')]
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Cil,

    # Zadání v pořadí, v jakém se mají dělat: 'Z-RL-031, Z-RL-032, Z-RL-034'.
    [Parameter(Mandatory, ParameterSetName = 'Zalozit')]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Scope,

    # Model subagenta, který sprint provede, případně i úsilí.
    [Parameter(ParameterSetName = 'Zalozit')]
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Model,

    # Sprint nad jediným zadáním — jen na výslovný pokyn autora.
    [Parameter(ParameterSetName = 'Zalozit')]
    [switch] $Jedine,

    # Strop počtu zadání ve sprintu; výchozí hodnota je nastavení projektu.
    [Parameter(ParameterSetName = 'Zalozit')]
    [ValidateRange(1, 99)]
    [int] $Max = {{SPRINT_MAX}},

    # Opravná zadání do odevzdaného sprintu (oprava nálezů revize): 'Z-RL-036, Z-RL-037'.
    [Parameter(Mandatory, ParameterSetName = 'Pridat')]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Pridat,

    # Nález platné revize tohoto sprintu, který opravná zadání opravují: 'R-RL-004 N1' nebo 'R-RL-004 N1, N3'
    # (starší revize 'R-004 N1'). Povinný u -Pridat a u -Vratit po revizi; nástroj ho chce sám
    # s vysvětlením, ne výzvou PowerShellu.
    [Parameter(ParameterSetName = 'Pridat')]
    [Parameter(ParameterSetName = 'Vratit')]
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Nalez,

    # Zadání odevzdaného sprintu, jehož oprava neprošla reprodukcí.
    [Parameter(Mandatory, ParameterSetName = 'Vratit')]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Vratit,

    [Parameter(Mandatory, ParameterSetName = 'Vratit')]
    [ValidateNotNullOrEmpty()]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Duvod
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"
$rezim = $PSCmdlet.ParameterSetName
# Nové číslo sprintu nese prefix autora; bez identity klonu sprint nevznikne.
$prefix = if ($rezim -eq 'Zalozit') { Get-RbadPrefix -Root $repoRoot } else { $null }
$vzorZ = Get-RbadVzorCisla Z
$vzorSeznamuZ = "^\s*$vzorZ(\s*,\s*$vzorZ)*\s*$"
foreach ($par in @(@('Scope', $Scope), @('Pridat', $Pridat), @('Vratit', $Vratit))) {
    if ($PSBoundParameters.ContainsKey($par[0]) -and $par[1] -cnotmatch $vzorSeznamuZ) {
        throw "-$($par[0]) '$($par[1])' nemá tvar 'Z-RL-031, Z-RL-032' (starší zadání Z-031)."
    }
}
if ($Nalez -and $Nalez -cnotmatch ('^\s*' + (Get-RbadVzorCisla R) + '\s+N\d+(\s*,\s*N\d+)*\s*$')) {
    throw "-Nalez '$Nalez' nemá tvar 'R-RL-004 N1' nebo 'R-RL-004 N1, N3' (starší revize R-004)."
}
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

# Sprint si pamatuje výchozí commit z HEAD a uzávěrka pushuje pracovní větev z identity: sprint se
# zakládá i mění jen na ní (R-005 N6).
$chybaVetve = Get-RbadChybaVetve -Root $repoRoot -Akce 'Sprint'
if ($chybaVetve) { throw $chybaVetve }

$rezim = $PSCmdlet.ParameterSetName
$utf8 = [Text.UTF8Encoding]::new($false)
$casTed = Format-RbadCas

function Add-DoOddilu {
    # Připíše řádky na konec oddílu `## Název` záznamu sprintu; zástupné „- žádné“ nahradí.
    # Záznam bez oddílu (starší sprint) ho dostane před oddíl Výsledek.
    param([string] $Text, [string] $Nazev, [string[]] $Radky, [string] $Uvod = '')
    $t = $Text.Replace("`r`n", "`n")
    $m = [regex]::Match($t, "(?ms)^## $([regex]::Escape($Nazev))[ \t]*\n.*?(?=^## |\z)")
    if (-not $m.Success) {
        $novy = "## $Nazev`n`n" + $(if ($Uvod) { "$Uvod`n`n" } else { '' }) + ($Radky -join "`n") + "`n`n"
        $vys = [regex]::Match($t, '(?m)^## Výsledek')
        if ($vys.Success) { return $t.Substring(0, $vys.Index) + $novy + $t.Substring($vys.Index) }
        return $t.TrimEnd() + "`n`n" + $novy
    }
    $telo = [regex]::Replace($m.Value, '(?m)^- žádné[ \t]*\n?', '').TrimEnd("`n")
    if ($telo -notmatch "`n") { $telo += "`n" }
    return $t.Substring(0, $m.Index) + $telo + "`n" + ($Radky -join "`n") + "`n`n" + $t.Substring($m.Index + $m.Length)
}

function Get-OdevzdanySprint {
    # Otevřený sprint ve stavu odevzdáno a jeho řádek v přehledu; jinak selže s vysvětlením.
    param([string] $Akce)
    $s = Get-RbadOtevrenySprint -Root $repoRoot
    if ($null -eq $s) { throw "$Akce jde jen do otevřeného sprintu autora; v kořeni dev/ žádný není." }
    $ix = [IO.File]::ReadAllText($indexPath)
    $radky = [regex]::Matches($ix, "(?m)^\|\s*$([regex]::Escape($s.Cislo))\s*\|.*$")
    if ($radky.Count -ne 1) { throw "V dev/SPRINTY.md není právě jeden řádek sprintu $($s.Cislo)." }
    $sloupce = @($radky[0].Value.TrimEnd("`r").Split('|') | ForEach-Object { $_.Trim() })
    if ($s.Stav -ne 'odevzdáno' -or $sloupce[6] -ne 'odevzdáno') {
        throw ("$Akce jde jen do odevzdaného sprintu (po revizi); sprint $($s.Cislo) je '$($s.Stav)'. " +
            'Do běžícího sprintu se zadání nepřidávají: subagent pracuje podle dávky, kterou dostal.')
    }
    return [pscustomobject]@{ Sprint = $s; Index = $ix; Radek = $radky[0]; Sloupce = $sloupce
        Ids = @([regex]::Matches($sloupce[8], "\b$vzorZ") | ForEach-Object Value) }
}

function ConvertTo-Vazba {
    # Hodnotu -Nalez ('R-RL-004 N1,N3') převede na kanonickou vazbu 'R-RL-004 N1, N3'; prázdnou nechá prázdnou.
    param([string] $Hodnota)
    if ([string]::IsNullOrWhiteSpace($Hodnota)) { return '' }
    $m = [regex]::Match($Hodnota, '^\s*(' + (Get-RbadVzorCisla R) + ')\s+(.*?)\s*$')
    $cisla = @([regex]::Matches($m.Groups[2].Value, 'N\d+') | ForEach-Object Value | Select-Object -Unique)
    return "$($m.Groups[1].Value) $($cisla -join ', ')"
}

function Set-RadekPrehledu {
    param($Kontext, [string[]] $Sloupce)
    $novy = '| ' + (($Sloupce[1..9]) -join ' | ') + ' |'
    $r = $Kontext.Radek
    return $Kontext.Index.Substring(0, $r.Index) + $novy + $Kontext.Index.Substring($r.Index + $r.Value.TrimEnd("`r").Length)
}

# --- -Vratit: oprava neprošla reprodukcí -------------------------------------------
if ($rezim -eq 'Vratit') {
    $kolOprav = {{KOL_OPRAV}}
    $vratit = @([regex]::Matches($Vratit, "\b$vzorZ") | ForEach-Object Value | Select-Object -Unique)
    $vazba = ConvertTo-Vazba $Nalez
    if (-not $PSCmdlet.ShouldProcess("zadání $($vratit -join ', ')", 'Vrátit do práce')) { exit 0 }
    Invoke-Serialized -Root $repoRoot -Telo {
        $k = Get-OdevzdanySprint '-Vratit'
        $zaznam = $k.Sprint.Text
        # Po revizi vrací -Vratit jen zadání, jehož oprava nálezu neprošla reprodukcí, a chce vazbu
        # na ten nález (R-003 N8). Bez ní by se do sprintu vrátila práce, kterou žádná revize neviděla,
        # a close-sprint by další odevzdání vzal jako opravy nálezů.
        $poRevizi = [string] (Get-RbadPole $zaznam 'Revize') -match ('^' + (Get-RbadVzorCisla R -MinCislic 1) + ', odevzdání \d+, ')
        if ($poRevizi -and -not $vazba) {
            throw ("Sprint $($k.Sprint.Cislo) má revizi; -Vratit po ní chce -Nalez 'R-RL-NNN Nk' (nález, jehož oprava " +
                'neprošla reprodukcí). Drobnost z převzetí, která není nálezem revize, zapiš do evidence ' +
                '(new-zaznam.ps1 -Druh bug|gap), nebo před uzavřením pusť novou revizi.')
        }
        if ($vazba) {
            $chybaVazby = Test-RbadVazbaNalezu -Root $repoRoot -Sprint $k.Sprint.Cislo -Vazba $vazba
            if ($chybaVazby) {
                throw ("-Nalez $($vazba): $chybaVazby Vrátit po revizi jde jen zadání k nálezu platné revize " +
                    'tohoto sprintu; drobnost z převzetí patří do evidence, nebo pusť novou revizi.')
            }
        }
        # Řádek nese vazbu, nebo značku, že vrácení předchází revizi (a po kterém odevzdání přišlo):
        # close-sprint podle ní pozná, že vrácený kód revize ještě uvidí.
        $znacka = if ($vazba) { $vazba } else { "před revizí, po odevzdání $(@(Get-RbadOdevzdani $zaznam).Count)" }
        $plan = [Collections.Generic.List[object]]::new()
        $radkyPrubehu = [Collections.Generic.List[string]]::new()
        $radkyOprav = [Collections.Generic.List[string]]::new()
        $varovani = [Collections.Generic.List[string]]::new()
        foreach ($id in $vratit) {
            if ($k.Ids -notcontains $id) { throw "Zadání $id není ve sprintu $($k.Sprint.Cislo); nové opravné zadání přidá -Pridat." }
            $f = Get-RbadZadaniSoubor -Root $repoRoot -Id $id
            if ($null -eq $f) { throw "Zadání $id nemá soubor v dev/zadani/." }
            $text = [IO.File]::ReadAllText($f.FullName)
            $stav = Get-RbadPole $text 'Stav'
            if ($stav -ne 'hotovo') { throw "Zadání $id je '$stav'; vrátit jde jen hotové zadání odevzdaného sprintu." }
            $kolo = @([regex]::Matches($zaznam, "(?m)^- .*-Vratit $([regex]::Escape($id))\b")).Count + 1
            $predtim = [string] (Get-RbadPole $text 'Výsledek')
            $novy = Set-RbadPole $text 'Stav' 'v práci'
            $novy = Set-RbadPole $novy 'Výsledek' "vráceno $($casTed.Substring(0, 10)) (kolo $kolo): $($Duvod.Trim()); předtím: $predtim"
            $plan.Add([pscustomobject]@{ Cesta = $f.FullName; Puvodni = $text; Novy = $novy })
            $radkyPrubehu.Add("| $id | v práci | – | – |")
            $radkyOprav.Add("- $casTed -Vratit $id (kolo $kolo; $znacka): $($Duvod.Trim())")
            if ($kolo -ge $kolOprav) { $varovani.Add("$id je vrácené už ${kolo}×, strop kol oprav je ${kolOprav}: eskaluj k autorovi.") }
        }
        $novyZaznam = Add-DoOddilu $zaznam 'Průběh zadání' @($radkyPrubehu)
        $novyZaznam = Add-DoOddilu $novyZaznam 'Opravy po revizi' @($radkyOprav) 'Zapisuje `new-sprint.ps1 -Pridat` a `-Vratit`.'
        $novyZaznam = Set-RbadPoleHlavicky $novyZaznam 'Stav' 'běží'
        $sloupce = $k.Sloupce.Clone()
        $sloupce[6] = 'běží'
        $novyIndex = Set-RadekPrehledu $k $sloupce
        $zapsane = [Collections.Generic.List[object]]::new()
        try {
            foreach ($p in $plan) { Set-TextAtomic -Path $p.Cesta -Text $p.Novy; $zapsane.Add($p) }
            Set-TextAtomic -Path $k.Sprint.Soubor.FullName -Text $novyZaznam
            [IO.File]::WriteAllText($indexPath, $novyIndex, $utf8)
        }
        catch {
            foreach ($p in $zapsane) { Set-TextAtomic -Path $p.Cesta -Text $p.Puvodni }
            Set-TextAtomic -Path $k.Sprint.Soubor.FullName -Text $zaznam
            [IO.File]::WriteAllText($indexPath, $k.Index, $utf8)
            throw
        }
        $script:hlaseni = @("Sprint $($k.Sprint.Cislo) vrácen do 'běží'; zadání $($vratit -join ', ') zpět 'v práci'.") + @($varovani)
    }
    & "$PSScriptRoot/sync-zadani.ps1" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Srovnání registru zadání selhalo; spusť tools/sync-zadani.ps1 ručně.' }
    foreach ($h in $script:hlaseni) { if ($h -match 'eskaluj') { Write-Warning $h } else { Write-Host $h } }
    Write-Host 'Další krok: obnov téhož subagenta (SendMessage); když už neexistuje, nový naváže podle tabulky Průběh zadání.'
    Write-Host 'Nástroj nic necommitoval.'
    exit 0
}

# --- zadání v rozsahu -----------------------------------------------------
$rozsahZadani = if ($rezim -eq 'Pridat') { $Pridat } else { $Scope }
$povoleneStavy = if ($rezim -eq 'Pridat') { @('čeká', 'blokováno') } else { @('čeká', 'v práci', 'blokováno') }
$ids = @([regex]::Matches($rozsahZadani, "\b$vzorZ") | ForEach-Object Value | Select-Object -Unique)

function Read-ZadaniRozsahu {
    # Načte a ověří hlavičky zadání v rozsahu (stav, Ověření) a vrátí je i s textem. Volá se před
    # zámkem, aby nástroj selhal hned, a znovu pod ním: zápis se staví jen z toho, co se přečetlo
    # pod zámkem, jinak by souběžná změna zdroje, stavu nebo ověření prošla bez kontroly (R-003 N9).
    $vysledek = [Collections.Generic.List[object]]::new()
    foreach ($id in $ids) {
        $f = @(Get-ChildItem -LiteralPath $zadaniDir -Filter "$id-*.md" -File -ErrorAction SilentlyContinue)
        if ($f.Count -ne 1) { throw "Zadání $id musí mít právě jeden soubor v dev/zadani/; nalezeno: $($f.Count)." }
        $textZ = [IO.File]::ReadAllText($f[0].FullName, [Text.Encoding]::UTF8)
        $stav = Get-RbadPole $textZ 'Stav'
        if ($stav -notin $povoleneStavy) {
            $napoveda = if ($rezim -eq 'Pridat' -and $stav -in @('hotovo', 'v práci')) { ' Hotové zadání sprintu, jehož oprava neprošla, vrací -Vratit.' } else { '' }
            throw "Zadání $id je ve stavu '$stav'; do sprintu jde jen zadání $($povoleneStavy -join ', ').$napoveda"
        }
        # Bez dílčího ověření by subagent po zadání pouštěl plné ověření, nebo žádné (BACKLOG 41).
        $overeni = Get-RbadPole $textZ 'Ověření'
        if ([string]::IsNullOrWhiteSpace($overeni) -or ($overeni -replace '[—–-]', '').Trim().Length -eq 0) {
            throw "Zadání $id nemá vyplněné pole Ověření (příkaz dílčího ověření dotčené části); neprošlo by kontrolou před GO."
        }
        $vysledek.Add([pscustomobject]@{ Id = $id; Soubor = $f[0]; Text = $textZ; Zdroj = [string] (Get-RbadPole $textZ 'Zdroj') })
    }
    return , $vysledek.ToArray()
}
$zadani = Read-ZadaniRozsahu

if ($rezim -eq 'Zalozit' -and $ids.Count -gt $Max) {
    throw "Sprint má $($ids.Count) zadání, strop je $Max. Rozděl dávku, nebo strop zvyš parametrem -Max."
}
if ($Jedine -and $ids.Count -ne 1) { throw '-Jedine platí jen pro sprint s jedním zadáním.' }
if ($rezim -eq 'Zalozit' -and $ids.Count -eq 1 -and -not $Jedine) {
    $dalsi = @(Get-ChildItem -LiteralPath $zadaniDir -Filter 'Z-*.md' -File |
        Where-Object { $_.Name -notlike "$($ids[0])-*" -and (Get-RbadPole ([IO.File]::ReadAllText($_.FullName)) 'Stav') -eq 'čeká' } |
        ForEach-Object { [regex]::Match($_.Name, "^$vzorZ").Value })
    $dalsi = @(Get-RbadSerazene $dalsi { param($id) Get-RbadRazeni Z $id })
    $napoveda = if ($dalsi.Count) { " Ve stavu 'čeká' jsou ještě: $($dalsi -join ', ')." } else { '' }
    throw "Sprint je dávka zadání; nad jediným zadáním jde jen na výslovný pokyn autora (-Jedine).$napoveda"
}

# --- zdroje zadání (dev/evidence/README.md § Schvalování) ------------------
function Get-PlanZdroju {
    # Pro každé zadání ověří zdroj podle tabulky podmínek a vrátí záznamy, které se mají přepnout
    # na 'realizuje se' / 'řeší se'. Když některé zadání podmínku nesplní, selže se seznamem všech
    # nedostatků najednou.
    param([object[]] $Zadani)
    $zaznamy = @(Get-RbadZaznamy -Root $repoRoot)
    $problemy = [Collections.Generic.List[string]]::new()
    $plan = [ordered]@{}
    foreach ($z in $Zadani) {
        $rozbor = Get-RbadIdZeZdroje $z.Zdroj
        # Podmínka schválení se kontroluje u hlavního zdroje; záznam v závorce jen doplňuje. Zadání
        # jen se zdrojem v závorce by podmínku obešlo (R-003 N5).
        $pocetHlavnich = @($rozbor.Hlavni).Count + @($rozbor.HlavniPuvodni).Count
        if ($pocetHlavnich -eq 0 -and (@($rozbor.Vedlejsi).Count + @($rozbor.VedlejsiPuvodni).Count) -gt 0) {
            $problemy.Add("$($z.Id): pole Zdroj ('$($z.Zdroj)') má záznam jen v závorce; zadání potřebuje aspoň jeden hlavní zdroj mimo závorky (vzor 'SPEC-00003 (REQ-00083 FR-2)').")
            continue
        }
        $hlavni = [Collections.Generic.List[object]]::new()
        $nalezeno = 0
        $problemuPredtim = $problemy.Count
        foreach ($skupina in @(
                @{ Ids = $rozbor.Hlavni; Hlavni = $true }, @{ Ids = $rozbor.HlavniPuvodni; Hlavni = $true },
                @{ Ids = $rozbor.Vedlejsi; Hlavni = $false }, @{ Ids = $rozbor.VedlejsiPuvodni; Hlavni = $false })) {
            foreach ($idZdroje in $skupina.Ids) {
                try { $zaznam = Find-RbadZaznam -Root $repoRoot -Id $idZdroje -Zaznamy $zaznamy }
                catch { $problemy.Add("$($z.Id): zdroj $idZdroje — $($_.Exception.Message)"); continue }
                $nalezeno++
                if ($skupina.Hlavni) { $hlavni.Add($zaznam) }
            }
        }
        if ($nalezeno -eq 0 -and $problemy.Count -eq $problemuPredtim) {
            $problemy.Add("$($z.Id): pole Zdroj ('$($z.Zdroj)') neodkazuje na žádný záznam evidence (REQ/BUG/GAP/SPEC-NNNNN). Zadání vzniká ze záznamu.")
            continue
        }
        foreach ($zaznam in $hlavni) {
            $d = Get-RbadDruh $zaznam.Druh
            if ($zaznam.Slozka -ne 'rozpracovano') {
                $problemy.Add("$($z.Id): zdroj $($zaznam.Id) je '$($zaznam.Stav)' ve složce $($zaznam.Slozka)/; do sprintu jde jen rozpracovaný záznam.")
                continue
            }
            $chybi = $null
            switch ($zaznam.Druh) {
                'spec' {
                    if ($zaznam.Stav -notin @('schválená', 'realizuje se')) {
                        $chybi = "SPEC musí být 'schválená' (je '$($zaznam.Stav)'); schválení zapíše set-stav.ps1 -Stav schvalena -Citace … -Revize …"
                    }
                }
                'req' {
                    if ((Test-RbadMaFR $zaznam.Text) -and $zaznam.Stav -notin @('schválený', 'realizuje se')) {
                        $chybi = "REQ s FR-n musí být 'schválený' (je '$($zaznam.Stav)'); schválení zapíše set-stav.ps1 -Stav schvaleny -Citace …"
                    }
                }
                'gap' {
                    if (-not (Test-RbadOddilVyplneny $zaznam.Text 'Rozhodnutí')) {
                        $chybi = 'GAP nemá vyplněný oddíl Rozhodnutí'
                    }
                }
            }
            if ($chybi) { $problemy.Add("$($z.Id): zdroj $($zaznam.Id) — $chybi."); continue }
            if ($zaznam.Stav -ne $d.Automaticky) { $plan[$zaznam.Id] = @{ Zaznam = $zaznam; Stav = $d.Automaticky } }
        }
    }
    if ($problemy.Count) {
        throw ("Sprint nevznikl, zdroj zadání nesplňuje podmínku:`n" + (($problemy | ForEach-Object { "  - $_" }) -join "`n"))
    }
    return , @($plan.Values)
}

$null = Get-PlanZdroju $zadani

# --- -Pridat: opravné zadání do odevzdaného sprintu ---------------------------------
if ($rezim -eq 'Pridat') {
    # Vazba na nález (R-003 N8): opravné zadání jde do sprintu jen k nálezu platné revize téhož
    # sprintu. Bez ní by do sprintu šla nová práce, kterou žádná revize neviděla.
    if ([string]::IsNullOrWhiteSpace($Nalez)) {
        throw ("-Pridat chce -Nalez 'R-NNN Nk': nález platné revize tohoto sprintu, který zadání opravuje. " +
            'Nová práce bez nálezu patří do dalšího sprintu.')
    }
    $vazba = ConvertTo-Vazba $Nalez
    if (-not $PSCmdlet.ShouldProcess("zadání $($ids -join ', ') k nálezu $vazba", 'Přidat do odevzdaného sprintu')) { exit 0 }
    Invoke-Serialized -Root $repoRoot -Telo {
        $k = Get-OdevzdanySprint '-Pridat'
        $uzJsou = @($ids | Where-Object { $k.Ids -contains $_ })
        if ($uzJsou.Count) { throw "Zadání $($uzJsou -join ', ') už ve sprintu $($k.Sprint.Cislo) je; hotové zadání, jehož oprava neprošla, vrací -Vratit." }
        $chybaVazby = Test-RbadVazbaNalezu -Root $repoRoot -Sprint $k.Sprint.Cislo -Vazba $vazba
        if ($chybaVazby) {
            throw ("-Nalez $($vazba): $chybaVazby Opravné zadání jde do sprintu jen k nálezu platné revize tohoto sprintu; " +
                'nová práce patří do dalšího sprintu.')
        }
        # Hlavičky zadání a jejich zdroje se ověří znovu pod zámkem a zapisuje se jen z nich (R-003 N9).
        $zadaniPodZamkem = Read-ZadaniRozsahu
        $planZdroju = Get-PlanZdroju $zadaniPodZamkem
        $zaznam = $k.Sprint.Text
        $novyZaznam = Add-DoOddilu $zaznam 'Zadání' @($zadaniPodZamkem | ForEach-Object { "- [$($_.Id)](zadani/$($_.Soubor.Name))" })
        $novyZaznam = Add-DoOddilu $novyZaznam 'Průběh zadání' @($zadaniPodZamkem | ForEach-Object { "| $($_.Id) | v práci | – | – |" })
        $novyZaznam = Add-DoOddilu $novyZaznam 'Opravy po revizi' @("- $casTed -Pridat $($ids -join ', ') ($vazba)") 'Zapisuje `new-sprint.ps1 -Pridat` a `-Vratit`.'
        $novyZaznam = Set-RbadPoleHlavicky $novyZaznam 'Stav' 'běží'
        $sloupce = $k.Sloupce.Clone()
        $sloupce[6] = 'běží'
        $sloupce[8] = (@($k.Ids) + @($ids)) -join ', '
        $novyIndex = Set-RadekPrehledu $k $sloupce
        $puvodni = [ordered]@{}
        try {
            foreach ($z in $zadaniPodZamkem) {
                $puvodni[$z.Soubor.FullName] = $z.Text
                Set-TextAtomic -Path $z.Soubor.FullName -Text (Set-RbadPole $z.Text 'Stav' 'v práci')
            }
            foreach ($p in $planZdroju) {
                $cesta = $p.Zaznam.Soubor.FullName
                $text = [IO.File]::ReadAllText($cesta)
                $puvodni[$cesta] = $text
                Set-TextAtomic -Path $cesta -Text (Set-RbadPole $text 'Stav' $p.Stav)
            }
            if ($planZdroju.Count -gt 0) { $null = Update-RbadIndex -Root $repoRoot }
            Set-TextAtomic -Path $k.Sprint.Soubor.FullName -Text $novyZaznam
            [IO.File]::WriteAllText($indexPath, $novyIndex, $utf8)
        }
        catch {
            foreach ($cesta in $puvodni.Keys) { Set-TextAtomic -Path $cesta -Text $puvodni[$cesta] }
            if ($planZdroju.Count -gt 0) { try { $null = Update-RbadIndex -Root $repoRoot } catch { } }
            Set-TextAtomic -Path $k.Sprint.Soubor.FullName -Text $zaznam
            [IO.File]::WriteAllText($indexPath, $k.Index, $utf8)
            throw
        }
        $script:hlaseni = "Sprint $($k.Sprint.Cislo) vrácen do 'běží'; přidáno $($ids -join ', ') (strop počtu zadání se na opravy nevztahuje)."
        $script:prepnuto = @($planZdroju | ForEach-Object { "$($_.Zaznam.Id) → $($_.Stav)" })
    }
    & "$PSScriptRoot/sync-zadani.ps1" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Srovnání registru zadání selhalo; spusť tools/sync-zadani.ps1 ručně.' }
    Write-Host $script:hlaseni
    if ($script:prepnuto.Count) { Write-Host "Zdroje: $($script:prepnuto -join ', ')." }
    Write-Host 'Další krok: obnov téhož subagenta (SendMessage); když už neexistuje, nový naváže podle tabulky Průběh zadání.'
    Write-Host 'Nástroj nic necommitoval.'
    exit 0
}

Write-Host 'Posledních pět commitů:'
$hasCommits = $null -ne (& git -C $repoRoot rev-parse --verify -q HEAD 2>$null)
if ($hasCommits) {
    & git -C $repoRoot log --oneline -5
    if ($LASTEXITCODE -ne 0) { throw 'Nelze přečíst git log.' }
    $vychozi = ([string] (& git -C $repoRoot rev-parse HEAD)).Trim()
}
else {
    Write-Host '(zatím žádné commity)'
    $vychozi = 'žádný (repozitář bez commitu)'
}
Write-Host ''

$index = [IO.File]::ReadAllText($indexPath)
# Nejvýš jeden otevřený sprint na autora: sprint jiného autora založení nebrání, starý sprint bez
# prefixu patří vlastníkovi projektu.
$vlastnik = Get-RbadVlastnik -Root $repoRoot
$vzorRadku = '^\|\s*(' + (Get-RbadVzorCisla Sprint) + ')\s*\|'
$openRows = @($index -split "`r?`n" | Where-Object {
        $_ -match "$vzorRadku.*\|\s*(běží|odevzdáno)\s*\|" -and
        (Test-RbadPatriAutorovi (ConvertFrom-RbadCislo Sprint $Matches[1]).Autor $prefix $vlastnik) })
if ($openRows.Count -gt 0) {
    throw ("Nelze založit další sprint: v dev/SPRINTY.md je otevřený sprint autora $prefix ('běží' nebo 'odevzdáno'). " +
        "Odevzdaný sprint čeká na revizi a uzavření (close-sprint.ps1 -Faze uzavreni):`n$($openRows -join "`n")")
}
$activeRecords = @(Get-RbadOtevreneSprinty -Root $repoRoot | Where-Object { Test-RbadPatriAutorovi $_.Autor $prefix $vlastnik })
if ($activeRecords.Count -gt 0) {
    throw "Nelze založit další sprint: v kořeni dev/ už existuje aktivní záznam autora ${prefix}:`n$(($activeRecords | ForEach-Object { $_.Soubor.Name }) -join "`n")"
}

# Další číslo v řadě autora: řádky přehledu, otevřené záznamy i archiv.
$jmenaSprintu = [Collections.Generic.List[string]]::new()
$index -split "`r?`n" | ForEach-Object { if ($_ -match $vzorRadku) { $jmenaSprintu.Add($Matches[1]) } }
foreach ($slozka in @($devDir, $archiveDir)) {
    foreach ($record in @(Get-ChildItem -LiteralPath $slozka -Filter 'sprint-*.md' -File)) {
        $c = ConvertFrom-RbadSprintSoubor $record.Name
        if ($null -ne $c) { $jmenaSprintu.Add($c.Text) }
    }
}
$number = Format-RbadCislo Sprint $prefix (Get-RbadDalsiCisloAutora -Druh Sprint -Autor $prefix -Jmena $jmenaSprintu.ToArray())
$now = Get-Date
$started = Format-RbadCas -Cas $now
$fileName = "sprint-$number-$(Format-RbadCas 'yyyy-MM-dd' $now)-$(ConvertTo-RbadSlug $Title).md"
$recordPath = Join-Path $devDir $fileName

$modelValue = if ([string]::IsNullOrWhiteSpace($Model)) { 'neuvedeno' } else { $Model.Trim() }
$odkazy = @($zadani | ForEach-Object { "- [$($_.Id)](zadani/$($_.Soubor.Name))" })
$rozsah = ($ids -join ', ')
$cilValue = if ([string]::IsNullOrWhiteSpace($Cil)) { "dávka zadání: $rozsah" } else { $Cil.Trim() }
$prubehZadani = @($zadani | ForEach-Object { "| $($_.Id) | v práci | – | – |" })

$record = @"
# Sprint $number – $Title

| | |
|---|---|
| **Cíl** | $cilValue |
| **Začátek** | $started |
| **Výchozí commit** | $vychozi |
| **Konec** | – |
| **Délka** | – |
| **Stav** | běží |
| **Subagent** | $modelValue |
| **Verze / commit** | nevydáno |
| **Tokeny** | – |
| **Volání nástrojů** | – |
| **Doba subagenta** | – |
| **Eskalace** | 0 |
| **Plné ověření** | – |
| **Běhy plného ověření** | 0 |
| **Revize** | – |
| **Doba revize** | – |
| **Nálezy revize** | – |
| **Průběh** | – |

## Zadání

$($odkazy -join "`n")

## Průběh zadání

Zapisuje `set-zadani.ps1` po každém zadání. Podle tabulky naváže nový subagent, kdyby běh skončil dřív.

| Zadání | Stav | Commit | Dílčí ověření |
|---|---|---|---|
$($prubehZadani -join "`n")

## Odevzdání

Zapisuje ``close-sprint.ps1 -Faze odevzdani``; revize se váže na číslo odevzdání.

| # | Čas | Commit | Plné ověření |
|---|---|---|---|

## Opravy po revizi

Zapisuje ``new-sprint.ps1 -Pridat`` a ``-Vratit``.

- žádné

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
        $puvodni = [ordered]@{}
        try {
            # Hlavičky zadání i jejich zdroje se ověří znovu pod zámkem: mezi první kontrolou a zápisem
            # je mohl změnit ARCH. Zapisuje se jen z toho, co se přečetlo tady (R-003 N9).
            $zadaniPodZamkem = Read-ZadaniRozsahu
            $planZdroju = Get-PlanZdroju $zadaniPodZamkem

            New-TextFileExclusive -Path $recordPath -Text ($record.TrimEnd() + "`n")
            $recordCreated = $true

            $aktualniIndex = [IO.File]::ReadAllText($indexPath)
            if ($aktualniIndex -ne $index) {
                throw 'dev/SPRINTY.md se od načtení změnil (souběžný zápis). Spusť nástroj znovu.'
            }
            $novyIndex = if ($index.EndsWith("`n")) { $index } else { $index + "`n" }
            [IO.File]::WriteAllText($indexPath, $novyIndex + $row + "`n", $utf8)
            $indexWritten = $true

            foreach ($z in $zadaniPodZamkem) {
                $puvodni[$z.Soubor.FullName] = $z.Text
                $novy = Set-RbadPole $z.Text 'Stav' 'v práci'
                if ($novy -ne $z.Text) { Set-TextAtomic -Path $z.Soubor.FullName -Text $novy }
            }
            foreach ($p in $planZdroju) {
                $cesta = $p.Zaznam.Soubor.FullName
                $text = [IO.File]::ReadAllText($cesta)
                $puvodni[$cesta] = $text
                Set-TextAtomic -Path $cesta -Text (Set-RbadPole $text 'Stav' $p.Stav)
            }
            if ($planZdroju.Count -gt 0) { $null = Update-RbadIndex -Root $repoRoot }
            $script:prepnuto = @($planZdroju | ForEach-Object { "$($_.Zaznam.Id) → $($_.Stav)" })
        }
        catch {
            foreach ($cesta in $puvodni.Keys) { Set-TextAtomic -Path $cesta -Text $puvodni[$cesta] }
            if ($puvodni.Count -gt 0 -and (Test-Path -LiteralPath (Join-Path $repoRoot 'dev/evidence') -PathType Container)) {
                try { $null = Update-RbadIndex -Root $repoRoot } catch { Write-Warning "Přehled evidence se nepodařilo vrátit: $($_.Exception.Message)" }
            }
            if ($indexWritten) { [IO.File]::WriteAllText($indexPath, $index, $utf8) }
            if ($recordCreated -and (Test-Path -LiteralPath $recordPath)) { Remove-Item -LiteralPath $recordPath -Force }
            throw
        }
    }

    # Registr se srovná až za zámkem: sync-zadani si ho bere sám a zámek není reentrantní.
    & "$PSScriptRoot/sync-zadani.ps1" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Srovnání registru zadání selhalo; spusť tools/sync-zadani.ps1 ručně.' }

    Write-Host "Vytvořeno: $recordPath"
    Write-Host "Výchozí commit: $vychozi"
    Write-Host "Zadání $rozsah přepnuto na 'v práci', registr srovnán."
    if ($script:prepnuto.Count) { Write-Host "Zdroje: $($script:prepnuto -join ', ')." }
    Write-Host 'Nástroj nic necommitoval. Další krok: kontrola zadání před GO a spuštění subagenta rbad-dev.'
}

exit 0
