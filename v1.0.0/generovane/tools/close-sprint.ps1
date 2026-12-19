# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Uzavírá sprint ve dvou fázích: DEV ho odevzdá, ARCH ho po revizi a zařazení nálezů uzavře.

.DESCRIPTION
Deterministické kroky dělá skript, ne model. Mezi fázemi běží revize (`new-revize.ps1`) a opravy
nálezů P1 v témže sprintu (`new-sprint.ps1 -Pridat`, `-Vratit`).

**`-Faze odevzdani`** — poslední krok subagenta `rbad-dev` před závěrečnou zprávou:

- záznam sprintu dostane stav `odevzdáno`, commit, **výsledek plného ověření** a řádek v tabulce
  *Odevzdání* (pořadí, čas, `HEAD`); záznam **zůstává** v kořeni `dev/`,
- **zadání se uzavírají po jednom** nástrojem `set-zadani.ps1` už během sprintu; tady se jen ověří,
  že žádné nezůstalo `v práci`. Sprint s jediným zadáním ho uzavře rovnou tady,
- plné ověření běží **jednou na konci sprintu**; `-BehuPlneho` říká, kolikrát běželo v tomhle kole
  (víc než jednou jen při regresi). Strop je {{KOL_OPRAV}} neúspěšných běhů, pak má subagent eskalovat,
- změny viditelné uživateli jdou do **úlomku** `dev/changelog/nevydano/sprint-NNN.md`. Při dalším
  odevzdání (po opravách) se nové položky připíšou a stejná položka se podruhé nepřidá (R-002 N11),
- `-Status přerušeno` a `-Status blokováno` sprint uzavřou rovnou, jako dřív: revizi nevyžadují.

**`-Faze uzavreni`** — ARCH po revizi. Uzavře jen odevzdaný sprint, když:

- záznam sprintu má řádek **Revize**, který zapsal úspěšný `new-revize.ps1 -Zaver`, revize je platná,
  patří k tomuto sprintu a její revidovaný commit obsahuje odevzdání, které revidovala (R-002 N8);
  pozdější odevzdání jsou opravy nálezů, ty ověřuje reprodukce ARCH, ne nová revize — ale jen když
  každé zadání přidané i vrácené po revizi (`new-sprint.ps1 -Pridat`/`-Vratit -Nalez`) má vazbu
  na existující nález platné revize tohoto sprintu; jinak sprint chce novou revizi (R-003 N8),
  **nebo** je předán `-BezRevize 'důvod'` (sprint, který nezměnil kód; nástroj vypíše, co se změnilo),
- každý nález revize má řádek v tabulce *Zařazení*,
- každý nález P1 je „opraveno, reprodukce neprojde“, nebo „zamítnuto autorem“ s citací (při vypnutých
  citacích s doslovným výrokem),
- žádné zadání sprintu není `v práci`.

Pak záznam dostane konec, délku a stav `hotovo`, přesune se do `dev/sprinty/` a registr zadání se srovná.
Na konci vypíše dva příkazy pro ARCH: commit uzávěrky (`Sprint RL-001: uzavřeno`) s cestami, které
uzavření změnilo, a `git push origin <pracovní větev>` (jedno uzavření sprintu = jeden push). Pracovní
větev je z identity klonu (`dev/.rbad.local.json`), bez ní vývojová větev z manifestu.

Nástroj pracuje s otevřeným sprintem autora z identity klonu; starý sprint bez prefixu patří
vlastníkovi projektu a dokončí se starým tvarem (`Sprint 010: uzavřeno`).

Odevzdání (`hotovo`) navíc ověří **jeden commit za zadání** v rozsahu od Výchozího commitu po HEAD
(jen první rodičovská linie: commity, které do pracovní větve přinesl merge, sprint nevytvořil):
každé hotové zadání má právě jeden commit `Z-NNN: …` bez slova oprava, Průběh zadání nese ten
commit (případně s opravami), každý commit `…: oprava` jmenuje jen zadání tohoto sprintu a žádná
zpráva nezačíná odkazem na zadání v chybném tvaru (`Z-rl-001: …`, `Z-RL-001:oprava`).

Uzavření chce vybranou pracovní větev autora z identity klonu: na ni patří uzávěrka i push.

Nic necommituje ani neodesílá.

.EXAMPLE
.\tools\close-sprint.ps1 -Faze odevzdani -Vysledek 'Exporty a tisk: čtyři zadání hotová.' -CommitOrVersion 'abc1234' `
  -PlneOvereni 'npm run test:e2e: 215 OK / 7 SKIP / 0 FAIL' `
  -Zmena 'Přidáno: **Export do PDF.** Dokument jde uložit jako PDF se stejným vzhledem jako náhled.'

.EXAMPLE
.\tools\close-sprint.ps1 -Faze uzavreni

.EXAMPLE
.\tools\close-sprint.ps1 -Faze uzavreni -BezRevize 'Sprint jen přepsal dokumentaci v docs/.'
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    # odevzdani = DEV po plném ověření; uzavreni = ARCH po revizi a zařazení nálezů.
    [Parameter(Mandatory)]
    [ValidateSet('odevzdani', 'uzavreni')]
    [string] $Faze,

    # Jedna věta, co ze sprintu je. U sprintu s jediným zadáním se zapíše i do jeho Výsledku.
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Vysledek,

    [ValidatePattern('^[^|\r\n]*$')]
    [string] $CommitOrVersion,

    [ValidateSet('hotovo', 'přerušeno', 'blokováno')]
    [string] $Status = 'hotovo',

    # Výsledek plného ověření na konci sprintu: příkaz a čísla. Pro stav hotovo povinné.
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $PlneOvereni,

    # Kolikrát plné ověření běželo v tomhle kole. Víc než jednou jen při regresi.
    [ValidateRange(0, 99)]
    [int] $BehuPlneho = -1,

    # Změny viditelné uživateli: 'Kategorie: text'. Kategorie Přidáno, Změněno, Opraveno, Vývojářské.
    [string[]] $Zmena = @(),

    # Uzavření bez revize: sprint nezměnil kód. Důvod se zapíše do záznamu.
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $BezRevize
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$kategorie = @('Přidáno', 'Změněno', 'Opraveno', 'Vývojářské')
$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"
$devDir = Join-Path $repoRoot 'dev'
$archiveDir = Join-Path $devDir 'sprinty'
$indexPath = Join-Path $devDir 'SPRINTY.md'
$zadaniDir = Join-Path $devDir 'zadani'
$ulomkyDir = Join-Path $devDir 'changelog/nevydano'
$citaceNastaveni = '{{CITACE}}'
$culture = [Globalization.CultureInfo]::InvariantCulture
$endText = Format-RbadCas
$utf8 = [Text.UTF8Encoding]::new($false)

if (-not (Test-Path -LiteralPath $indexPath -PathType Leaf)) { throw "Chybí přehled sprintů: $indexPath" }
if (-not (Test-Path -LiteralPath $archiveDir -PathType Container)) { throw "Chybí archiv sprintů: $archiveDir" }

# --- parametry podle fáze ---------------------------------------------------
$jenOdevzdani = @('Vysledek', 'CommitOrVersion', 'Status', 'PlneOvereni', 'BehuPlneho', 'Zmena')
if ($Faze -eq 'uzavreni') {
    $navic = @($jenOdevzdani | Where-Object { $PSBoundParameters.ContainsKey($_) })
    if ($navic.Count) { throw "-$($navic -join ', -') patří k -Faze odevzdani (DEV). Fáze uzavreni bere jen -BezRevize." }
}
else {
    if ($PSBoundParameters.ContainsKey('BezRevize')) { throw '-BezRevize patří k -Faze uzavreni (ARCH).' }
    if ([string]::IsNullOrWhiteSpace($Vysledek)) { throw '-Faze odevzdani chce -Vysledek: jednu větu, co ze sprintu je.' }
    if ([string]::IsNullOrWhiteSpace($CommitOrVersion)) { throw '-Faze odevzdani chce -CommitOrVersion.' }
}

# --- otevřený sprint a jeho řádek v přehledu ---------------------------------
# Otevřený sprint autora z identity klonu; starý sprint bez prefixu patří vlastníkovi projektu.
$sprint = Get-RbadOtevrenySprint -Root $repoRoot
if ($null -eq $sprint) { throw 'Žádný otevřený sprint autora v kořeni dev/.' }
$active = $sprint.Soubor
$number = $sprint.Cislo
$record = $sprint.Text
$vzorZ = Get-RbadVzorCisla Z
$index = [IO.File]::ReadAllText($indexPath)
$rowMatches = [regex]::Matches($index, "(?m)^\|\s*$([regex]::Escape($number))\s*\|.*$")
if ($rowMatches.Count -ne 1) { throw "V dev/SPRINTY.md není právě jeden řádek sprintu $number (po sloučení větví ho srovná tools/sync-prehledy.ps1)." }
$columns = @($rowMatches[0].Value.TrimEnd("`r").Split('|') | ForEach-Object { $_.Trim() })
if ($columns.Count -lt 11) { throw "Řádek sprintu $number v dev/SPRINTY.md nemá očekávané sloupce." }
$ids = @([regex]::Matches($columns[8], "\b$vzorZ") | ForEach-Object Value | Select-Object -Unique)

function Set-Radek {
    # Nový text přehledu s upraveným řádkem sprintu.
    param([string[]] $Sloupce)
    $novy = '| ' + (($Sloupce[1..9]) -join ' | ') + ' |'
    return $index.Substring(0, $rowMatches[0].Index) + $novy + $index.Substring($rowMatches[0].Index + $rowMatches[0].Value.TrimEnd("`r").Length)
}

function Get-Zadani {
    # Soubory a stavy zadání v rozsahu sprintu.
    foreach ($id in $ids) {
        $f = @(Get-ChildItem -LiteralPath $zadaniDir -Filter "$id-*.md" -File)
        if ($f.Count -ne 1) { throw "Zadání $id z rozsahu sprintu nemá právě jeden soubor." }
        $text = [IO.File]::ReadAllText($f[0].FullName)
        [pscustomobject]@{ Id = $id; Soubor = $f[0]; Text = $text; Stav = [string] (Get-RbadPole $text 'Stav') }
    }
}

function Get-Delka {
    $startText = Get-RbadPole $record 'Začátek'
    if (-not $startText) { throw 'Záznam nemá čas začátku.' }
    $start = [datetime]::ParseExact($startText, 'yyyy-MM-dd HH:mm', $culture)
    $end = [datetime]::ParseExact($endText, 'yyyy-MM-dd HH:mm', $culture)
    if ($end -lt $start) { throw 'Čas konce je před časem začátku.' }
    $minutes = [int][math]::Floor(($end - $start).TotalMinutes)
    if ($minutes -ge 60) { return '{0} h {1} min' -f [math]::Floor($minutes / 60), ($minutes % 60) }
    return "$minutes min"
}

function Save-Archiv {
    # Přesune záznam do archivu a přepíše řádek přehledu. Plán je hotový předem; když cokoli
    # selže, vrátí se všechno, co tenhle proces zapsal.
    param([string] $Zaverecny, [string] $NovyIndex, [object[]] $PlanZadani = @(), $Ulomek, $UlomekPuvodni)
    $destination = Join-Path $archiveDir $active.Name
    if (Test-Path -LiteralPath $destination) { throw "Cílový archivní záznam už existuje: $destination" }
    Invoke-Serialized -Root $repoRoot -Telo {
        $destinationWritten = $false
        $indexWritten = $false
        $puvodniZadani = @{}
        $ulomekZapsan = $false
        try {
            if ([IO.File]::ReadAllText($active.FullName) -ne $record) { throw 'Záznam sprintu se od načtení změnil (souběžný zápis). Spusť nástroj znovu.' }
            New-TextFileExclusive -Path $destination -Text ($Zaverecny.TrimEnd() + "`n")
            $destinationWritten = $true
            if ([IO.File]::ReadAllText($indexPath) -ne $index) { throw 'dev/SPRINTY.md se od načtení změnil (souběžný zápis). Spusť nástroj znovu.' }
            [IO.File]::WriteAllText($indexPath, $NovyIndex, $utf8)
            $indexWritten = $true
            foreach ($p in $PlanZadani) {
                if ([IO.File]::ReadAllText($p.Cesta) -ne $p.Puvodni) { throw "Zadání $($p.Cesta) se od načtení změnilo (souběžný zápis). Spusť nástroj znovu." }
                $puvodniZadani[$p.Cesta] = $p.Puvodni
                Set-TextAtomic -Path $p.Cesta -Text $p.Novy
            }
            if ($Ulomek) { Write-Ulomek $Ulomek $UlomekPuvodni; $ulomekZapsan = $true }
            Remove-Item -LiteralPath $active.FullName -Force
        }
        catch {
            if ($ulomekZapsan) { Undo-Ulomek $UlomekPuvodni }
            foreach ($cesta in $puvodniZadani.Keys) { Set-TextAtomic -Path $cesta -Text $puvodniZadani[$cesta] }
            if ($indexWritten) { [IO.File]::WriteAllText($indexPath, $index, $utf8) }
            if ($destinationWritten -and (Test-Path -LiteralPath $destination)) { Remove-Item -LiteralPath $destination -Force }
            throw
        }
    }
    return $destination
}

# --- jeden commit za zadání (BACKLOG 57) -------------------------------------

$bezCommituZnacka = 'žádný (repozitář bez commitu)'   # zapisuje new-sprint.ps1, když repozitář nemá commit

function Get-RozsahSprintu {
    # Commity sprintu označující zadání, od Výchozího commitu po HEAD. Výchozí commit musí existovat
    # a být předkem HEAD (R-004 N5); celá historie HEAD se bere jen u sprintu, který podle záznamu
    # začal v repozitáři bez commitu. Chybějící nebo poškozené pole je chyba, ne celá historie.
    # Jen první rodičovská linie (--first-parent): commity, které do pracovní větve přinesl merge
    # (aktualizovaný dev s prací vlastníka), sprint nevytvořil a neposuzují se (R-005 N7).
    # Zpráva, která se o odkaz na zadání pokusí v chybném tvaru, jde do seznamu Chybne (R-005 N11).
    $vysledek = [pscustomobject]@{ Chyby = [Collections.Generic.List[string]]::new(); Commity = [Collections.Generic.List[object]]::new(); Chybne = [Collections.Generic.List[object]]::new(); Odkud = '' }
    $vychozi = ([string] (Get-RbadPole $record 'Výchozí commit')).Trim()
    $head = Get-RbadHead -Root $repoRoot
    $rozsah = $null
    if ($vychozi -eq $bezCommituZnacka) {
        $vysledek.Odkud = 'v historii po HEAD (sprint začal bez commitu)'
        if ($null -ne $head) { $rozsah = 'HEAD' }
    }
    elseif ($vychozi -notmatch '^[0-9a-fA-F]{7,40}$') {
        $popis = if (Test-RbadPrazdne $vychozi) { 'chybí' } else { "je '$vychozi'" }
        $vysledek.Chyby.Add("pole Výchozí commit v záznamu sprintu $popis; zapisuje ho new-sprint.ps1 (hash HEAD, nebo '$bezCommituZnacka') a bez něj nejde určit rozsah sprintu")
        return $vysledek
    }
    else {
        $info = Get-RbadCommit -Root $repoRoot -Ref $vychozi
        if ($null -eq $info) {
            $vysledek.Chyby.Add("Výchozí commit $vychozi v repozitáři není; rozsah sprintu nejde určit")
            return $vysledek
        }
        $anc = if ($null -ne $head) { Invoke-RbadGit -Root $repoRoot -Argumenty @('merge-base', '--is-ancestor', $info.Hash, 'HEAD') -Tichy } else { $null }
        if ($null -eq $anc -or $anc.Kod -ne 0) {
            $vysledek.Chyby.Add("Výchozí commit $($info.Hash.Substring(0, 7)) není předkem HEAD: sprint pokračuje na jiné historii, než na které začal; vrať se na ni (git switch), rozsah sprintu jinak nejde určit")
            return $vysledek
        }
        $vysledek.Odkud = "od Výchozího commitu $($info.Hash.Substring(0, 7)) po HEAD"
        $rozsah = "$($info.Hash)..HEAD"
    }
    if ($null -ne $rozsah) {
        $log = (Invoke-RbadGit -Root $repoRoot -Argumenty @('log', '--first-parent', '--format=%H%x09%s', $rozsah)).Vystup
        foreach ($radek in ($log -split "`n")) {
            $m = [regex]::Match($radek.TrimEnd("`r"), '^([0-9a-f]{40})\t(.*)$')
            if (-not $m.Success) { continue }
            $rozbor = Get-RbadCommitZadani $m.Groups[2].Value
            if ($null -eq $rozbor) { continue }
            if ($rozbor.Chybny) {
                $vysledek.Chybne.Add([pscustomobject]@{ Hash = $m.Groups[1].Value; Zprava = $m.Groups[2].Value })
                continue
            }
            $vysledek.Commity.Add([pscustomobject]@{ Hash = $m.Groups[1].Value; Zprava = $m.Groups[2].Value; Rozbor = $rozbor })
        }
    }
    return $vysledek
}

function Get-ChybyCommitu {
    # Commity v rozsahu sprintu proti pravidlu: každé hotové zadání má právě jeden commit
    # „Z-NNN: název“, Průběh zadání nese ten commit (a případně opravy), oprava jmenuje jen zadání
    # sprintu a víc zadání smí jmenovat jen oprava. Commity, které zadání neoznačují, se nekontrolují.
    # Opravy se kontrolují i bez hotových zadání (R-004 N4).
    param([string[]] $Hotova = @(), [Parameter(Mandatory)] [string] $Zaznam, [Parameter(Mandatory)] $Rozsah)
    $chyby = [Collections.Generic.List[string]]::new()
    if ($Rozsah.Chyby.Count) { return $Rozsah.Chyby.ToArray() }
    $odkud = $Rozsah.Odkud
    $commity = $Rozsah.Commity
    foreach ($c in $Rozsah.Chybne) {
        $chyby.Add(("commit $($c.Hash.Substring(0, 7)) '$($c.Zprava)' začíná jako odkaz na zadání, ale tvar neplatí " +
            "(prefix velkými písmeny, mezera za dvojtečkou: 'Z-RL-001: <název>', oprava 'Z-RL-001: oprava <co>'); přejmenuj ho"))
    }
    foreach ($id in $Hotova) {
        $vlastni = @($commity | Where-Object { $_.Rozbor.CommitZad -and $_.Rozbor.Zadani[0] -eq $id })
        if ($vlastni.Count -eq 0) {
            $chyby.Add("$id je hotovo, ale $odkud nemá commit '${id}: <název zadání>'; pojmenuj commit zadání tak (git commit --amend -m … u posledního commitu)")
            continue
        }
        if ($vlastni.Count -gt 1) {
            $seznam = ($vlastni | ForEach-Object { "$($_.Hash.Substring(0, 7)) '$($_.Zprava)'" }) -join ', '
            $chyby.Add("$id má $($vlastni.Count) commity '${id}: …' bez slova oprava ($seznam); commit zadání je jeden, ostatní přejmenuj na '${id}: oprava <co>'")
            continue
        }
        $hlavni = $vlastni[0]
        $zapsane = @([regex]::Matches($Zaznam,"(?m)^\|\s*$([regex]::Escape($id))\s*\|[ \t]*(.*?)[ \t]*\|[ \t]*(.*?)[ \t]*\|[ \t]*(.*?)[ \t]*\|[ \t]*$") |
                ForEach-Object { $_.Groups[2].Value -split ',\s*' } | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -ne '–' })
        $plne = @{}
        foreach ($h in $zapsane) {
            $info = Get-RbadCommit -Root $repoRoot -Ref $h
            $plne[$h] = if ($null -ne $info) { $info.Hash } else { $null }
        }
        if (@($plne.Values) -notcontains $hlavni.Hash) {
            $chyby.Add("Průběh zadání u $id nenese commit zadání $($hlavni.Hash.Substring(0, 7)) '$($hlavni.Zprava)'; zapiš ho set-zadani.ps1")
        }
        foreach ($h in $zapsane) {
            $patri = @($commity | Where-Object { $_.Hash -eq $plne[$h] -and ($_.Hash -eq $hlavni.Hash -or ($_.Rozbor.Oprava -and $_.Rozbor.Zadani -contains $id)) })
            if ($patri.Count -eq 0) {
                $chyby.Add("Průběh zadání u $id nese commit $h, který $odkud není commit zadání '${id}: …' ani oprava '${id}: oprava …'")
            }
        }
    }
    foreach ($c in @($commity | Where-Object { -not $_.Rozbor.Oprava -and $_.Rozbor.Zadani.Count -gt 1 })) {
        $chyby.Add(("commit $($c.Hash.Substring(0, 7)) '$($c.Zprava)' jmenuje víc zadání bez slova oprava; commit zadání jmenuje jedno " +
            "zadání ('Z-NNN: <název>'), společná oprava se jmenuje '$($c.Rozbor.Zadani -join ', '): oprava <co>'; přejmenuj ho"))
    }
    foreach ($c in @($commity | Where-Object { $_.Rozbor.Oprava })) {
        $cizi = @($c.Rozbor.Zadani | Where-Object { $ids -notcontains $_ })
        if ($cizi.Count) {
            $chyby.Add("commit $($c.Hash.Substring(0, 7)) '$($c.Zprava)' opravuje $($cizi -join ', '), které ve sprintu $number není; oprava jmenuje jen zadání tohoto sprintu, přejmenuj ji")
        }
    }
    return $chyby.ToArray()
}

# --- úlomek změn ----------------------------------------------------------
$ulomekPath = Join-Path $ulomkyDir "sprint-$number.md"

function Merge-Ulomek {
    # Připíše položky do existujícího úlomku; položka, která v kategorii už je, se nepřidá podruhé.
    # Vrátí nový text, nebo $null, když není co přidat.
    param($Stary, [System.Collections.Specialized.OrderedDictionary] $Nove)
    $hlavicka = "<!-- Úlomek změn ze sprintu $number. Složí ho tools/vydani.ps1 do CHANGELOG.md. -->"
    $sekce = [ordered]@{}
    if ($null -ne $Stary) {
        $t = $Stary.Replace("`r`n", "`n")
        $prvni = [regex]::Match($t, '(?m)^###[ \t]')
        $hlavicka = if ($prvni.Success) { $t.Substring(0, $prvni.Index).TrimEnd() } else { $t.TrimEnd() }
        foreach ($m in [regex]::Matches($t, '(?ms)^###[ \t]+(.+?)[ \t]*\n(.*?)(?=^###[ \t]|\z)')) {
            $sekce[$m.Groups[1].Value] = [Collections.Generic.List[string]]::new([string[]] @($m.Groups[2].Value.Trim("`n") -split "`n"))
        }
    }
    $pridano = 0
    foreach ($k in $kategorie) {
        foreach ($polozka in $Nove[$k]) {
            if (-not $sekce.Contains($k)) { $sekce[$k] = [Collections.Generic.List[string]]::new() }
            $radky = $sekce[$k]
            if (@($radky | Where-Object { $_.Trim() -eq "- $polozka" }).Count -gt 0) { continue }
            # Za poslední neprázdný řádek sekce.
            $i = $radky.Count
            while ($i -gt 0 -and [string]::IsNullOrWhiteSpace($radky[$i - 1])) { $i-- }
            $radky.Insert($i, "- $polozka")
            $pridano++
        }
    }
    if ($pridano -eq 0) { return $null }
    $r = [Collections.Generic.List[string]]::new()
    $r.Add($hlavicka)
    foreach ($k in $sekce.Keys) {
        $obsah = (@($sekce[$k]) -join "`n").Trim("`n")
        if ($obsah.Trim().Length -eq 0) { continue }
        $r.Add('')
        $r.Add("### $k")
        $r.Add('')
        $r.Add($obsah)
    }
    return ($r -join "`n") + "`n"
}

function Write-Ulomek {
    param([string] $Text, $Puvodni)
    if ($null -eq $Puvodni) { New-TextFileExclusive -Path $ulomekPath -Text $Text }
    else {
        if ([IO.File]::ReadAllText($ulomekPath).Replace("`r`n", "`n") -ne $Puvodni.Replace("`r`n", "`n")) {
            throw "Úlomek $ulomekPath se od načtení změnil (souběžný zápis). Spusť nástroj znovu."
        }
        Set-TextAtomic -Path $ulomekPath -Text $Text
    }
}

function Undo-Ulomek {
    param($Puvodni)
    if ($null -eq $Puvodni) { Remove-Item -LiteralPath $ulomekPath -Force -ErrorAction SilentlyContinue }
    else { Set-TextAtomic -Path $ulomekPath -Text $Puvodni }
}

# =============================================================================
# Fáze odevzdani (DEV)
# =============================================================================
if ($Faze -eq 'odevzdani') {
    if ($sprint.Stav -ne 'běží' -or $columns[6] -ne 'běží') {
        throw ("Sprint $number je '$($sprint.Stav)' (v přehledu '$($columns[6])'); odevzdat jde jen běžící sprint. " +
            'Odevzdaný sprint vrací do práce ARCH (new-sprint.ps1 -Pridat, -Vratit).')
    }
    $podleKategorie = [ordered]@{}
    foreach ($k in $kategorie) { $podleKategorie[$k] = [Collections.Generic.List[string]]::new() }
    foreach ($z in $Zmena) {
        if ($z -notmatch '^\s*([^:]+?)\s*:\s*(.+)$') { throw "Změna '$z' nemá tvar 'Kategorie: text'." }
        $k = $Matches[1]
        if ($kategorie -notcontains $k) { throw "Neznámá kategorie '$k'; povolené: $($kategorie -join ', ')." }
        $t = $Matches[2].Trim()
        if (-not $podleKategorie[$k].Contains($t)) { $podleKategorie[$k].Add($t) }
    }

    # --- plné ověření -----------------------------------------------------
    $maPlne = -not [string]::IsNullOrWhiteSpace($PlneOvereni)
    if ($Status -eq 'hotovo' -and -not $maPlne) {
        throw "Stav 'hotovo' vyžaduje -PlneOvereni: výsledek plného ověření na konci sprintu (příkaz a čísla)."
    }
    $behu = if ($BehuPlneho -ge 0) { $BehuPlneho } elseif ($maPlne) { 1 } else { 0 }
    if ($maPlne -and $behu -lt 1) { throw '-PlneOvereni uvádí výsledek, ale -BehuPlneho je 0.' }
    $stropKol = {{KOL_OPRAV}}
    if ($Status -eq 'hotovo' -and $behu -gt $stropKol) {
        Write-Warning "Plné ověření běželo ${behu}×, strop neúspěšných běhů je $stropKol. Po dosažení stropu má subagent eskalovat, ne pouštět další kolo; zapisuje se to do záznamu."
    }
    $behuCelkem = $behu
    $dosud = Get-RbadPole $record 'Běhy plného ověření'
    if ($dosud -match '^\d+$') { $behuCelkem += [int] $dosud }

    # --- zadání: uzavírají se po jednom už během sprintu (set-zadani.ps1) --
    $closed = $record
    $planZadani = [Collections.Generic.List[object]]::new()
    $stavyZadani = [ordered]@{}
    $nezapsana = [Collections.Generic.List[string]]::new()
    # Rozsah sprintu pro kontrolu commitů; zkratka jediného zadání z něj bere commit zadání (R-004 N1).
    $rozsahSprintu = if ($Status -eq 'hotovo') { Get-RozsahSprintu } else { $null }
    foreach ($z in @(Get-Zadani)) {
        $stavZ = $z.Stav
        if ($stavZ -eq 'v práci') {
            $novyStav = switch ($Status) {
                'hotovo' { if ($ids.Count -eq 1) { 'hotovo' } else { $null } }
                'blokováno' { 'blokováno' }
                default { 'v práci' }
            }
            if ($null -eq $novyStav) { $nezapsana.Add($z.Id); continue }
            if ($novyStav -ne 'v práci') {
                # Zkratka jediného zadání zapíše commit zadání tam, kam ho jinak zapisuje set-zadani.ps1:
                # do Průběhu zadání i do Výsledku. Bez něj by oprava po -Vratit nebo další odevzdání
                # po -Pridat neměly na co navázat (R-004 N1). Chybí-li commit, ohlásí to kontrola níž.
                $commitZadani = $null
                if ($novyStav -eq 'hotovo' -and $null -ne $rozsahSprintu -and $rozsahSprintu.Chyby.Count -eq 0) {
                    $vlastni = @($rozsahSprintu.Commity | Where-Object { $_.Rozbor.CommitZad -and $_.Rozbor.Zadani[0] -eq $z.Id })
                    if ($vlastni.Count -eq 1) { $commitZadani = $vlastni[0].Hash.Substring(0, 7) }
                }
                $vysledekCommit = if ($commitZadani) { $commitZadani } else { $CommitOrVersion }
                $novy = Set-RbadPole $z.Text 'Stav' $novyStav
                $novy = Set-RbadPole $novy 'Výsledek' "$vysledekCommit — $($Vysledek.Trim())"
                $planZadani.Add([pscustomobject]@{ Cesta = $z.Soubor.FullName; Puvodni = $z.Text; Novy = $novy })
                # Poslední řádek zadání v tabulce Průběh zadání (po vrácení jich má zadání víc).
                $radky = [regex]::Matches($closed, "(?m)^\|\s*$($z.Id)\s*\|\s*v práci\s*\|[ \t]*(.*?)[ \t]*\|[ \t]*(.*?)[ \t]*\|[ \t]*$")
                if ($radky.Count -gt 0) {
                    $posl = $radky[$radky.Count - 1]
                    $bunkaCommit = if ($commitZadani) { $commitZadani } else { $posl.Groups[1].Value }
                    $closed = $closed.Substring(0, $posl.Index) + "| $($z.Id) | $novyStav | $bunkaCommit | $($posl.Groups[2].Value) |" + $closed.Substring($posl.Index + $posl.Length)
                }
            }
            $stavZ = $novyStav
        }
        $stavyZadani[$z.Id] = $stavZ
    }
    if ($nezapsana.Count) {
        throw ("Sprint nejde odevzdat: zadání $($nezapsana -join ', ') jsou pořád 'v práci'. " +
            "Každé uzavři nástrojem set-zadani.ps1 (hotovo, nebo blokováno), nebo sprint uzavři s -Status přerušeno.")
    }
    if ($Status -eq 'hotovo') {
        $hotova = @($stavyZadani.Keys | Where-Object { $stavyZadani[$_] -eq 'hotovo' })
        $chybyCommitu = @(Get-ChybyCommitu -Hotova $hotova -Zaznam $closed -Rozsah $rozsahSprintu)
        if ($chybyCommitu.Count) {
            throw ("Sprint $number nejde odevzdat, commity zadání neodpovídají pravidlu jeden commit za zadání (AGENTS.md § Sprint):`n" +
                (($chybyCommitu | ForEach-Object { "  - $_" }) -join "`n"))
        }
    }

    $closed = Set-RbadPoleHlavicky $closed 'Verze / commit' $CommitOrVersion
    if ($maPlne) { $closed = Set-RbadPoleHlavicky $closed 'Plné ověření' $PlneOvereni.Trim() }
    $closed = Set-RbadPoleHlavicky $closed 'Běhy plného ověření' "$behuCelkem"

    $odkaz = if ($Status -eq 'hotovo') { 'zadani' } else { '../zadani' }
    $vysledekRadky = [Collections.Generic.List[string]]::new()
    foreach ($z in @(Get-Zadani)) { $vysledekRadky.Add("- [$($z.Id)]($odkaz/$($z.Soubor.Name)) — $($stavyZadani[$z.Id])") }
    $vysledekRadky.Add("- $($Vysledek.Trim())")
    if ($maPlne) { $vysledekRadky.Add("- Plné ověření (${behu}×): $($PlneOvereni.Trim())") }
    $resultMatches = [regex]::Matches($closed, '(?ms)^## Výsledek\s*\r?\n.*?(?=^## |\z)')
    if ($resultMatches.Count -ne 1) { throw "Záznam nemá právě jednu sekci 'Výsledek'." }
    $rm = $resultMatches[0]
    $closed = $closed.Substring(0, $rm.Index) + "## Výsledek`n`n$($vysledekRadky -join "`n")`n`n" + $closed.Substring($rm.Index + $rm.Length)

    # Úlomek: založí se, nebo se do něj připíše (opakované odevzdání po opravách).
    $ulomekPuvodni = if ([IO.File]::Exists($ulomekPath)) { [IO.File]::ReadAllText($ulomekPath) } else { $null }
    $maZmeny = @($podleKategorie.Values | Where-Object { $_.Count -gt 0 }).Count -gt 0
    $ulomek = if ($maZmeny) { Merge-Ulomek $ulomekPuvodni $podleKategorie } else { $null }

    # --- přerušený a blokovaný sprint se uzavírá rovnou, bez revize ---------
    if ($Status -ne 'hotovo') {
        $closed = Set-RbadPoleHlavicky $closed 'Konec' $endText
        $closed = Set-RbadPoleHlavicky $closed 'Délka' (Get-Delka)
        $closed = Set-RbadPoleHlavicky $closed 'Stav' $Status
        $closed = $closed.Replace('](zadani/', '](../zadani/')
        $columns[4] = $endText
        $columns[5] = Get-Delka
        $columns[6] = $Status
        $columns[7] = $CommitOrVersion
        $columns[9] = "[sprint-$number](sprinty/$($active.Name))"
        if (-not $PSCmdlet.ShouldProcess("sprint $number ($Status)", 'Uzavřít sprint')) { exit 0 }
        $cil = Save-Archiv -Zaverecny $closed -NovyIndex (Set-Radek $columns) -PlanZadani @($planZadani) -Ulomek $ulomek -UlomekPuvodni $ulomekPuvodni
        & "$PSScriptRoot/sync-zadani.ps1" | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Srovnání registru zadání selhalo; spusť tools/sync-zadani.ps1 ručně.' }
        Write-Host "Sprint $number uzavřen jako '$Status' (bez revize): $cil"
        Write-Host "Zadání: $((@($stavyZadani.Keys) | ForEach-Object { "$_ $($stavyZadani[$_])" }) -join ', ')."
        if ($ulomek) { Write-Host "Úlomek změn: dev/changelog/nevydano/sprint-$number.md" }
        Write-Host 'Nástroj nic necommitoval ani neodeslal.'
        exit 0
    }

    # --- odevzdání: záznam zůstává v dev/, čeká na revizi ------------------
    $head = $null
    try { $head = Get-RbadHead -Root $repoRoot } catch { $head = $null }
    $odevzdani = @(Get-RbadOdevzdani $closed)
    $poradi = $odevzdani.Count + 1
    $radekOdevzdani = "| $poradi | $endText | $(if ($head) { $head } else { '–' }) | $($PlneOvereni.Trim()) |"
    $oddil = [regex]::Match($closed, '(?ms)^## Odevzdání[ \t]*\n.*?(?=^## |\z)')
    if ($oddil.Success) {
        $telo = $oddil.Value.TrimEnd("`n")
        if ($telo -notmatch '(?m)^\|\s*#\s*\|') { $telo += "`n`n| # | Čas | Commit | Plné ověření |`n|---|---|---|---|" }
        $closed = $closed.Substring(0, $oddil.Index) + $telo + "`n$radekOdevzdani`n`n" + $closed.Substring($oddil.Index + $oddil.Length)
    }
    else {
        $novy = "## Odevzdání`n`nZapisuje ``close-sprint.ps1 -Faze odevzdani``; revize se váže na číslo odevzdání.`n`n" +
            "| # | Čas | Commit | Plné ověření |`n|---|---|---|---|`n$radekOdevzdani`n`n"
        $vys = [regex]::Match($closed, '(?m)^## Výsledek')
        $closed = $closed.Substring(0, $vys.Index) + $novy + $closed.Substring($vys.Index)
    }
    $closed = Set-RbadPoleHlavicky $closed 'Stav' 'odevzdáno'
    $columns[6] = 'odevzdáno'
    $columns[7] = $CommitOrVersion
    $newIndex = Set-Radek $columns

    if (-not $PSCmdlet.ShouldProcess("sprint $number, zadání $($ids -join ', ')", 'Odevzdat sprint')) { exit 0 }
    Invoke-Serialized -Root $repoRoot -Telo {
        $zaznamZapsan = $false
        $indexWritten = $false
        $ulomekZapsan = $false
        $puvodniZadani = @{}
        try {
            if ([IO.File]::ReadAllText($active.FullName) -ne $record) { throw 'Záznam sprintu se od načtení změnil (souběžný zápis). Spusť nástroj znovu.' }
            if ([IO.File]::ReadAllText($indexPath) -ne $index) { throw 'dev/SPRINTY.md se od načtení změnil (souběžný zápis). Spusť nástroj znovu.' }
            Set-TextAtomic -Path $active.FullName -Text ($closed.TrimEnd() + "`n")
            $zaznamZapsan = $true
            [IO.File]::WriteAllText($indexPath, $newIndex, $utf8)
            $indexWritten = $true
            foreach ($p in $planZadani) {
                if ([IO.File]::ReadAllText($p.Cesta) -ne $p.Puvodni) { throw "Zadání $($p.Cesta) se od načtení změnilo (souběžný zápis). Spusť nástroj znovu." }
                $puvodniZadani[$p.Cesta] = $p.Puvodni
                Set-TextAtomic -Path $p.Cesta -Text $p.Novy
            }
            if ($ulomek) { Write-Ulomek $ulomek $ulomekPuvodni; $ulomekZapsan = $true }
        }
        catch {
            if ($ulomekZapsan) { Undo-Ulomek $ulomekPuvodni }
            foreach ($cesta in $puvodniZadani.Keys) { Set-TextAtomic -Path $cesta -Text $puvodniZadani[$cesta] }
            if ($indexWritten) { [IO.File]::WriteAllText($indexPath, $index, $utf8) }
            if ($zaznamZapsan) { Set-TextAtomic -Path $active.FullName -Text $record }
            throw
        }
    }
    & "$PSScriptRoot/sync-zadani.ps1" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Srovnání registru zadání selhalo; spusť tools/sync-zadani.ps1 ručně.' }

    Write-Host "Sprint $number odevzdán (odevzdání $poradi, commit $(if ($head) { $head.Substring(0, 7) } else { 'žádný' })); záznam zůstává v dev/."
    Write-Host "Zadání: $((@($stavyZadani.Keys) | ForEach-Object { "$_ $($stavyZadani[$_])" }) -join ', ')."
    Write-Host "Plné ověření (${behu}×): $($PlneOvereni.Trim())"
    if ($ulomek) { Write-Host "Úlomek změn: dev/changelog/nevydano/sprint-$number.md$(if ($null -ne $ulomekPuvodni) { ' (připsáno)' })" }
    elseif ($maZmeny) { Write-Host 'Úlomek změn: položky už v něm jsou, nic nepřibylo.' }
    Write-Host 'Další krok ARCH: revize (new-revize.ps1 -Priprav), zařazení nálezů a close-sprint.ps1 -Faze uzavreni.'
    Write-Host 'Nástroj nic necommitoval ani neodeslal.'
    exit 0
}

# =============================================================================
# Fáze uzavreni (ARCH)
# =============================================================================
if ($sprint.Stav -ne 'odevzdáno' -or $columns[6] -ne 'odevzdáno') {
    throw ("Sprint $number je '$($sprint.Stav)' (v přehledu '$($columns[6])'); uzavřít jde jen odevzdaný sprint. " +
        'Odevzdání dělá DEV: close-sprint.ps1 -Faze odevzdani.')
}
# Uzávěrka vzniká na vybrané větvi a nástroj vypíše push pracovní větve z identity: musí to být táž (R-005 N6).
$chybaVetve = Get-RbadChybaVetve -Root $repoRoot -Akce "Uzávěrka sprintu $number"
if ($chybaVetve) { throw $chybaVetve }
$problemy = [Collections.Generic.List[string]]::new()
$info = [Collections.Generic.List[string]]::new()

$zadaniSprintu = @(Get-Zadani)
$vPraci = @($zadaniSprintu | Where-Object Stav -eq 'v práci' | ForEach-Object Id)
if ($vPraci.Count) { $problemy.Add("zadání $($vPraci -join ', ') je 'v práci'; odevzdání po opravě dělá DEV (close-sprint.ps1 -Faze odevzdani)") }

$poleRevize = [string] (Get-RbadPole $record 'Revize')
$mRadek = [regex]::Match($poleRevize, '^(' + (Get-RbadVzorCisla R -MinCislic 1) + '), odevzdání (\d+), (\S+)$')
$zaznamRevize = $null
if ($PSBoundParameters.ContainsKey('BezRevize')) {
    if ([string]::IsNullOrWhiteSpace($BezRevize)) { throw '-BezRevize chce důvod: proč sprint nepotřebuje revizi.' }
    if ($mRadek.Success) { throw "Sprint má revizi $($mRadek.Groups[1].Value); uzavírá se s ní, ne -BezRevize. Nálezy revize se nezahazují." }
    # Nic neblokuje, jen to dělá viditelným: co se ve sprintu změnilo mimo dev/, koncept a architekturu.
    # Před MR takový sprint odmítne check-dev.ps1 -PredMR (R-005 N5).
    $vychozi = ([string] (Get-RbadPole $record 'Výchozí commit')).Trim()
    try {
        $head = Get-RbadHead -Root $repoRoot
        if ($null -ne $head) {
            $od = if ($vychozi -match '^[0-9a-fA-F]{7,40}$') { $vychozi } else { '' }
            $kod = @(Get-RbadZmenyKodu -Root $repoRoot -Od $od -Do 'HEAD')
            if ($kod.Count) {
                Write-Warning "Sprint $number se uzavírá bez revize, ale v jeho rozsahu se změnily soubory mimo dev/, koncept a architekturu:"
                $kod | ForEach-Object { Write-Warning "  ~ $_" }
                Write-Warning 'Kontrola před MR (check-dev.ps1 -PredMR) takovou větev odmítne: MR přichází revidovaný.'
            }
            else { $info.Add('V rozsahu sprintu se mimo dev/, koncept a architekturu nic nezměnilo.') }
        }
    }
    catch { Write-Warning "Změny ve sprintu nejde vypsat: $($_.Exception.Message)" }
}
elseif (-not $mRadek.Success) {
    $problemy.Add("záznam sprintu nemá řádek Revize od úspěšného new-revize.ps1 -Zaver$(if (-not (Test-RbadPrazdne $poleRevize)) { " (je tam '$poleRevize')" }). " +
        "Pusť revizi (new-revize.ps1 -Priprav), nebo u sprintu, který nezměnil kód, předej -BezRevize 'důvod'")
}
else {
    $rev = Get-RbadRevize -Root $repoRoot -Id $mRadek.Groups[1].Value
    $poradi = [int] $mRadek.Groups[2].Value
    if (-not $rev.Platna) { $problemy.Add($rev.Duvod) }
    elseif ($rev.Sprint -ne $number) { $problemy.Add("revize $($rev.Id) je k sprintu '$($rev.Sprint)', ne k sprintu $number") }
    elseif ($rev.Commit -ne $mRadek.Groups[3].Value) { $problemy.Add("řádek Revize nese commit $($mRadek.Groups[3].Value), ale revize $($rev.Id) revidovala $($rev.Commit)") }
    else {
        $zaznamRevize = $rev
        $odevzdani = @(Get-RbadOdevzdani $record)
        $revidovane = @($odevzdani | Where-Object Poradi -eq $poradi)
        if ($revidovane.Count -ne 1) { $problemy.Add("revize $($rev.Id) se odvolává na odevzdání $poradi, které tabulka Odevzdání nemá") }
        elseif ($revidovane[0].Commit -match '^[0-9a-f]{7,40}$') {
            $anc = Invoke-RbadGit -Root $repoRoot -Argumenty @('merge-base', '--is-ancestor', $revidovane[0].Commit, $rev.Commit) -Tichy
            if ($anc.Kod -ne 0) { $problemy.Add("revidovaný commit $($rev.Commit) nepokrývá odevzdání $poradi (commit $($revidovane[0].Commit))") }
        }
        if ($odevzdani.Count -gt $poradi) {
            # Pozdější odevzdání jsou opravy nálezů, jen když každé zadání přidané i vrácené po revizi
            # má vazbu na nález platné revize tohoto sprintu (new-sprint.ps1 -Pridat/-Vratit -Nalez).
            # Jinak je v nich práce, kterou žádná revize neviděla, a sprint chce novou revizi (R-003 N8).
            # Vrácení před revizí (značka „před revizí, po odevzdání k“ s k menším než revidované
            # odevzdání) revize pokryla.
            $bezVazby = [Collections.Generic.List[string]]::new()
            $opravy = Get-RbadOddil $record 'Opravy po revizi'
            if ($null -ne $opravy) {
                foreach ($mP in [regex]::Matches($opravy, "(?m)^- .*?-Pridat ($vzorZ(?:\s*,\s*$vzorZ)*)[ \t]*(?:\(([^)\n]*)\))?[ \t]*$")) {
                    $vazba = $mP.Groups[2].Value
                    $duvod = if ([string]::IsNullOrWhiteSpace($vazba)) { 'bez vazby na nález' }
                    else { Test-RbadVazbaNalezu -Root $repoRoot -Sprint $number -Vazba $vazba }
                    if ($duvod) { $bezVazby.Add("$($mP.Groups[1].Value): $($duvod.TrimEnd('.'))") }
                }
                foreach ($mV in [regex]::Matches($opravy, "(?m)^- .*?-Vratit ($vzorZ)[ \t]*(?:\(([^)\n]*)\))?")) {
                    $vazba = (($mV.Groups[2].Value -split ';', 2) + @(''))[1].Trim()
                    $mPred = [regex]::Match($vazba, '^před revizí, po odevzdání (\d+)$')
                    if ($mPred.Success -and [int] $mPred.Groups[1].Value -lt $poradi) { continue }
                    $duvod = if ([string]::IsNullOrWhiteSpace($vazba) -or $mPred.Success) { 'vráceno bez vazby na nález' }
                    else { Test-RbadVazbaNalezu -Root $repoRoot -Sprint $number -Vazba $vazba }
                    if ($duvod) { $bezVazby.Add("$($mV.Groups[1].Value): $($duvod.TrimEnd('.'))") }
                }
            }
            if ($bezVazby.Count) {
                $problemy.Add(("odevzdání $($poradi + 1)–$($odevzdani.Count) přišla po revizi $($rev.Id) a nejsou jen opravy nálezů, " +
                    "protože zadání přidaná nebo vrácená po revizi nemají vazbu na nález platné revize tohoto sprintu " +
                    "($($bezVazby -join '; ')): pusť novou revizi (new-revize.ps1 -Priprav), která pokryje poslední odevzdání"))
            }
            else {
                $info.Add("Odevzdání $($poradi + 1)–$($odevzdani.Count) přišla po revizi: opravy nálezů. Ověřuje je reprodukce ARCH; do rozsahu příští revize spadnou samy.")
            }
        }
        # Každý nález má zařazení; P1 je opravené, nebo zamítnuté autorem.
        $nezarazene = @(Test-RbadNalezyZarazene $rev.Text)
        if ($nezarazene.Count) { $problemy.Add("nálezy revize $($rev.Id) bez řádku v tabulce Zařazení: $($nezarazene -join ', ')") }
        $zarazeni = Get-RbadZarazeni $rev.Text
        $slozkaCitaci = Join-Path $repoRoot $citaceNastaveni
        $vzorCitace = '\b' + (Get-RbadVzorCisla C -MinCislic 1)
        foreach ($n in @((Get-RbadNalezy $rev.Text).Nalezy | Where-Object Priorita -eq 'P1')) {
            if (-not $zarazeni.ContainsKey($n.Cislo)) { continue }
            $z = $zarazeni[$n.Cislo]
            $stavSlug = ConvertTo-RbadSlug $z.Stav 200
            if ($stavSlug -like 'opraveno-reprodukce-neprojde*') { continue }
            if ($stavSlug -like 'zamitnuto-autorem*') {
                if ($citaceNastaveni -eq 'vypnuto') {
                    if ($z.Radek -notmatch '[„"“]') { $problemy.Add("$($rev.Id) $($n.Cislo) [P1]: zamítnutí autorem chce doslovný výrok autora v uvozovkách (projekt má vypnuté citace)") }
                }
                else {
                    $mC = [regex]::Match($z.Radek, $vzorCitace)
                    if ($citaceNastaveni -eq 'vypnuto' -or -not $mC.Success -or $null -eq (Find-RbadCitace -Slozka $slozkaCitaci -Id $mC.Value)) {
                        $problemy.Add("$($rev.Id) $($n.Cislo) [P1]: zamítnutí autorem chce číslo existující citace (C-RL-NNN)")
                    }
                }
                continue
            }
            $problemy.Add("$($rev.Id) $($n.Cislo) [P1] je '$($z.Stav)'; uzavřít jde, až je 'opraveno, reprodukce neprojde', nebo 'zamítnuto autorem' s citací")
        }
    }
}

if ($problemy.Count) {
    throw ("Sprint $number nejde uzavřít:`n" + (($problemy | ForEach-Object { "  - $_" }) -join "`n"))
}

$closed = $record
if ($PSBoundParameters.ContainsKey('BezRevize')) { $closed = Set-RbadPoleHlavicky $closed 'Revize' "bez revize — $($BezRevize.Trim())" }
$delka = Get-Delka
$closed = Set-RbadPoleHlavicky $closed 'Konec' $endText
$closed = Set-RbadPoleHlavicky $closed 'Délka' $delka
$closed = Set-RbadPoleHlavicky $closed 'Stav' 'hotovo'
$closed = $closed.Replace('](zadani/', '](../zadani/')
$columns[4] = $endText
$columns[5] = $delka
$columns[6] = 'hotovo'
$columns[9] = "[sprint-$number](sprinty/$($active.Name))"

if (-not $PSCmdlet.ShouldProcess("sprint $number", 'Uzavřít sprint')) { exit 0 }
$registrPath = Join-Path $zadaniDir 'README.md'
$registrPred = if ([IO.File]::Exists($registrPath)) { [IO.File]::ReadAllText($registrPath) } else { $null }
$cil = Save-Archiv -Zaverecny $closed -NovyIndex (Set-Radek $columns)
& "$PSScriptRoot/sync-zadani.ps1" | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Srovnání registru zadání selhalo; spusť tools/sync-zadani.ps1 ručně.' }

# Cesty, které uzavření změnilo: pro commit uzávěrky (AGENTS.md § Větve). Smazaný otevřený záznam
# jen tehdy, když ho git zná; jinak by git add s ním selhal.
$cestyUzaverky = [Collections.Generic.List[string]]::new()
$aktivniRel = "dev/$($active.Name)"
try {
    if ((Invoke-RbadGit -Root $repoRoot -Argumenty @('ls-files', '--error-unmatch', '--', $aktivniRel) -Tichy).Kod -eq 0) { $cestyUzaverky.Add($aktivniRel) }
}
catch { }
$cestyUzaverky.Add("dev/sprinty/$($active.Name)")
$cestyUzaverky.Add('dev/SPRINTY.md')
$registrPo = if ([IO.File]::Exists($registrPath)) { [IO.File]::ReadAllText($registrPath) } else { $null }
if ($registrPo -ne $registrPred) { $cestyUzaverky.Add('dev/zadani/README.md') }
$cestyText = $cestyUzaverky -join ' '
# Pracovní větev autora z identity klonu (vlastník dev, další autor např. feature/kk); bez identity
# vývojová větev z manifestu. V jednoduchých uvozovkách: smí obsahovat $ i apostrof (R-004 N6).
$identita = Get-RbadIdentita -Root $repoRoot
$vetevVyvoj = if ($null -ne $identita -and $identita.Vetev) { $identita.Vetev } else { Get-RbadVetevVyvoj -Root $repoRoot }
$vetevText = if ($null -ne $vetevVyvoj) { ConvertTo-RbadPsLiteral $vetevVyvoj } else { '<vývojová větev z dev/.rbad.json, VETEV_VYVOJ>' }

Write-Host "Uzavřen sprint ${number}: $cil"
if ($null -ne $zaznamRevize) { Write-Host "Revize: $($zaznamRevize.Id), všechny nálezy zařazené." }
else { Write-Host "Bez revize: $($BezRevize.Trim())" }
foreach ($i in $info) { Write-Host $i }
Write-Host 'Další krok ARCH: commit uzávěrky a push pracovní větve (AGENTS.md § Větve):'
Write-Host "  git add -A -- $cestyText; git commit -m `"Sprint ${number}: uzavřeno`" -- $cestyText"
Write-Host "  git push origin $vetevText"
Write-Host 'Pak převzetí po zadáních (set-mereni.ps1, „Hotovo, když“).'
Write-Host 'Nástroj nic necommitoval ani neodeslal.'
exit 0
