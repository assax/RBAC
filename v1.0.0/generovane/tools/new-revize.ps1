# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Revize ve třech krocích: připraví vstup a snímek stromu, pustí Codex, ověří a potvrdí záznam.

.DESCRIPTION
Revize běží po každém sprintu, který změnil kód, a před schválením každé specifikace (`SPEC`).
Revizor dostane jeden vstupní soubor a vrátí jeden záznam; cesta k němu (Codex, pracant susceptoru,
subagent `rbad-rev`) se liší jen spuštěním. Postup a šablona jsou v `dev/revize/README.md`.

- **`-Priprav`** přidělí číslo `R-RL-001` (s prefixem autora z identity klonu; bez ní selže s návodem),
  zjistí rozsah, uloží snímek stromu (`dev/revize/prace/R-RL-001/snimek.json`), zapíše vstup
  (`…/vstup.md`) a připraví záznam `dev/revize/R-RL-001-….md` s vyplněnou hlavičkou.
  - `-Rozsah sprint` (výchozí): odevzdaný otevřený sprint autora; commity od revidovaného commitu
    poslední platné revize autora do `HEAD`, u první revize od Výchozího commitu sprintu.
  - `-Rozsah navrh -Spec SPEC-NNNNN`: text specifikace, její zdroje a architektura; do pole **Předmět**
    jde číslo specifikace, její Verze a SHA-256 jejího těla.
- **`-Spust`** (jen cesta `codex`) pustí `codex exec` nad kořenem projektu se vstupem ze souboru
  a jeho poslední zprávu uloží; v sandboxu jen pro čtení je to celý záznam.
- **`-Zaver`** ověří záznam (hlavička, nálezy s prioritou, místem a reprodukcí), že se strom proti
  snímku nezměnil (mimo `dev/revize/`, cesty ARCH a záznam sprintu), doplní Cestu, Model, Nezávislost,
  Trvání a Nálezy a potvrdí záznam polem **Ověřeno**. Jen úspěšný `-Zaver` zapíše do záznamu sprintu
  řádky Revize, Doba revize a Nálezy revize; neplatná revize je nedostane.

Cesty a jejich pořadí určuje projekt (`install.ps1 -RevCesty`, uloženo v manifestu). Cesta, kterou
projekt nemá, se nepoužije: s ní by kód odešel jinému dodavateli bez rozhodnutí autora.

Nic necommituje. Záznam commitne ARCH za revizora:
`git -c rbad.role=rev commit -m "R-RL-001: …" -- dev/revize/R-RL-001-….md`.

.EXAMPLE
.\tools\new-revize.ps1 -Priprav

.EXAMPLE
.\tools\new-revize.ps1 -Spust -Revize R-RL-004

.EXAMPLE
.\tools\new-revize.ps1 -Zaver -Revize R-RL-004

.EXAMPLE
.\tools\new-revize.ps1 -Priprav -Rozsah navrh -Spec SPEC-RL-00003 -Cesta subagent
#>
[CmdletBinding(DefaultParameterSetName = 'Priprav')]
param(
    [Parameter(Mandatory, ParameterSetName = 'Priprav')] [switch] $Priprav,
    [Parameter(Mandatory, ParameterSetName = 'Spust')] [switch] $Spust,
    [Parameter(Mandatory, ParameterSetName = 'Zaver')] [switch] $Zaver,

    # Co se reviduje: odevzdaný sprint, nebo návrh (specifikace před schválením).
    [Parameter(ParameterSetName = 'Priprav')]
    [ValidateSet('sprint', 'navrh')]
    [string] $Rozsah = 'sprint',

    # Specifikace pro -Rozsah navrh (nové i původní číslo).
    [Parameter(ParameterSetName = 'Priprav')]
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Spec,

    # Cesta k revizorovi. Bez ní -Priprav vezme první dostupnou z pořadí projektu a -Zaver tu,
    # kterou určil -Priprav (nebo codex, když běžel -Spust).
    [Parameter(ParameterSetName = 'Priprav')]
    [Parameter(ParameterSetName = 'Zaver')]
    [ValidateSet('codex', 'susceptor', 'subagent')]
    [string] $Cesta,

    # Číslo revize: R-RL-004, starší R-004.
    [Parameter(Mandatory, ParameterSetName = 'Spust')]
    [Parameter(Mandatory, ParameterSetName = 'Zaver')]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Revize,

    # Spustitelný soubor Codex CLI (název v PATH, nebo cesta).
    [Parameter(ParameterSetName = 'Priprav')]
    [Parameter(ParameterSetName = 'Spust')]
    [string] $Codex = 'codex',

    # Sandbox Codexu. Ověřený je read-only; workspace-write dovolí sondy, ale i zápis do zdrojů.
    [Parameter(ParameterSetName = 'Spust')]
    [ValidateSet('read-only', 'workspace-write')]
    [string] $Sandbox = 'read-only',

    # Model revizora: u -Spust předá Codexu (-m), u -Zaver ho zapíše, když ho nezná výpis běhu.
    [Parameter(ParameterSetName = 'Spust')]
    [Parameter(ParameterSetName = 'Zaver')]
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Model,

    [Parameter(ParameterSetName = 'Spust')]
    [ValidateRange(1, 600)]
    [int] $TimeoutMin = 60
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"
$revizeDir = Join-Path $repoRoot 'dev/revize'
$pracovni = Join-Path $revizeDir 'prace'
$hodnoty = Get-RbadHodnoty -Root $repoRoot
$ted = Get-Date
$datum = Format-RbadCas 'yyyy-MM-dd' $ted
$cas = Format-RbadCas -Cas $ted

$vsechnyCesty = @('codex', 'susceptor', 'subagent')
$povoleneCesty = @(([string] $hodnoty['REV_CESTY']) -split '[,;\s]+' | Where-Object { $vsechnyCesty -contains $_ })
if ($povoleneCesty.Count -eq 0) { $povoleneCesty = $vsechnyCesty }

function Get-Hodnota {
    param([string] $Klic, [string] $Vychozi = 'neuvedeno')
    $h = [string] $hodnoty[$Klic]
    if ([string]::IsNullOrWhiteSpace($h)) { return $Vychozi }
    return $h.Trim()
}

function Assert-Cesta {
    param([string] $Jmeno)
    if ($povoleneCesty -notcontains $Jmeno) {
        throw ("Projekt cestu '$Jmeno' k revizorovi nemá (pořadí projektu: $($povoleneCesty -join ', ')). " +
            'Cestu volí autor parametrem install.ps1 -RevCesty; kód projektu se jinému dodavateli neposílá bez jeho rozhodnutí.')
    }
}

function Resolve-Codex {
    # Spustitelný Codex: přednostně program (codex.exe, codex.cmd), jinak skript PowerShellu.
    $prikaz = @(Get-Command $Codex -CommandType Application -ErrorAction SilentlyContinue)
    if ($prikaz.Count -gt 0) { return [pscustomobject]@{ Soubor = $prikaz[0].Source; Predpona = @() } }
    $prikaz = @(Get-Command $Codex -CommandType ExternalScript -ErrorAction SilentlyContinue)
    if ($prikaz.Count -gt 0) {
        $hostitel = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
        return [pscustomobject]@{ Soubor = $hostitel; Predpona = @('-NoProfile', '-File', $prikaz[0].Source) }
    }
    return $null
}

function Get-PraceRevize {
    param([string] $Id)
    return Join-Path $pracovni $Id
}

# --- snímek stromu --------------------------------------------------------------
# Během revize do kódu nikdo nepíše, ale ARCH dál zapisuje své soubory a nástroje sprintu měření.
# Ty změny revizi nezneplatní; nový commit, změna stage nebo souboru mimo ně ano (R-002 N9).
$vyjimky = [Collections.Generic.List[string]]::new()
foreach ($v in @('^dev/revize/', '^dev/evidence/', '^dev/agent-architekt(-[A-Z]{2,4})?\.md$', '^dev/SPRINTY\.md$',
        '^dev/sprint-[^/]+\.md$', '^dev/\.rbad\.lock$', '^dev/\.rbad-journal\.json$', '^dev/\.rbad\.local\.json$')) { $vyjimky.Add($v) }
foreach ($klic in @('KONCEPT', 'CITACE')) {
    $h = ([string] $hodnoty[$klic]) -replace '\\', '/'
    if (-not [string]::IsNullOrWhiteSpace($h) -and $h -ne 'vypnuto') {
        $vyjimky.Add('^' + [regex]::Escape($h.Trim().TrimEnd('/')) + '(/|$)')
    }
}

function Test-Vyjimka {
    param([string] $Cesta)
    $c = $Cesta -replace '\\', '/'
    foreach ($v in $vyjimky) { if ($c -match "(?i)$v") { return $true } }
    return $false
}

function Get-OtiskSouboru {
    param([string] $Relativni)
    $plna = Join-Path $repoRoot $Relativni
    if ([IO.Directory]::Exists($plna)) { return 'složka' }
    if (-not [IO.File]::Exists($plna)) { return 'smazáno' }
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($plna))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}

function Get-Snimek {
    $head = Get-RbadHead -Root $repoRoot
    $ls = Invoke-RbadGit -Root $repoRoot -Argumenty @('ls-files', '-s', '-z')
    $index = @($ls.Vystup.Split([char] 0) | Where-Object { $_ -and -not (Test-Vyjimka (($_ -split "`t", 2)[-1])) })
    $st = Invoke-RbadGit -Root $repoRoot -Argumenty @('status', '--porcelain=v1', '-z', '--untracked-files=all')
    $polozky = $st.Vystup.Split([char] 0)
    $cesty = [Collections.Generic.List[string]]::new()
    for ($i = 0; $i -lt $polozky.Count; $i++) {
        $p = $polozky[$i]
        if ($p.Length -lt 4) { continue }
        $xy = $p.Substring(0, 2)
        $cesty.Add($p.Substring(3))
        # U přejmenování a kopie následuje původní cesta jako další položka.
        if ($xy -match '[RC]' -and $i + 1 -lt $polozky.Count) { $i++; if ($polozky[$i]) { $cesty.Add($polozky[$i]) } }
    }
    $soubory = [ordered]@{}
    foreach ($c in ($cesty | Sort-Object -Unique)) {
        if (Test-Vyjimka $c) { continue }
        $soubory[$c] = Get-OtiskSouboru $c
    }
    return [ordered]@{
        head    = if ($null -eq $head) { 'žádný' } else { $head }
        index   = Get-RbadSha256 ($index -join "`n")
        soubory = $soubory
    }
}

function Compare-Snimek {
    # Vrátí seznam změn mezi snímkem z -Priprav a dnešním stavem.
    param($Puvodni, $Dnes)
    $zmeny = [Collections.Generic.List[string]]::new()
    if ($Puvodni.head -ne $Dnes.head) { $zmeny.Add("nový commit: HEAD byl $($Puvodni.head), je $($Dnes.head)") }
    if ($Puvodni.index -ne $Dnes.index) { $zmeny.Add('změnil se git index (stage) mimo dev/revize/ a cesty ARCH') }
    $stare = @{}
    foreach ($p in $Puvodni.soubory.PSObject.Properties) { $stare[$p.Name] = [string] $p.Value }
    $nove = @{}
    foreach ($k in $Dnes.soubory.Keys) { $nove[$k] = [string] $Dnes.soubory[$k] }
    foreach ($c in (@($stare.Keys) + @($nove.Keys) | Sort-Object -Unique)) {
        $a = if ($stare.ContainsKey($c)) { $stare[$c] } else { 'jako v HEAD' }
        $b = if ($nove.ContainsKey($c)) { $nove[$c] } else { 'jako v HEAD' }
        if ($a -ne $b) { $zmeny.Add("$c změněn během revize") }
    }
    return , $zmeny.ToArray()
}

# --- šablona záznamu ------------------------------------------------------------
function New-KostraZaznamu {
    param([string] $Id, [string] $Nadpis, [System.Collections.Specialized.OrderedDictionary] $Pole, [bool] $Navrh)
    $r = [Collections.Generic.List[string]]::new()
    $r.Add("# $Id — $Nadpis")
    $r.Add('')
    $r.Add('| | |')
    $r.Add('|---|---|')
    foreach ($k in $Pole.Keys) { $r.Add("| **$k** | $($Pole[$k]) |") }
    $r.Add('')
    $r.Add('## Nálezy')
    $r.Add('')
    if ($Navrh) {
        $r.Add('<!-- Každý nález: nadpis ### [P1] N1 — krátký název, pod ním **Místo:** (kapitola a věta), co je špatně,')
        $r.Add('     **Dopad:** a **Doporučení:**. Revize návrhu dokládá místem v textu, reprodukce se nevyžaduje.')
        $r.Add('     Bez nálezů napiš „žádné“. -->')
    }
    else {
        $r.Add('<!-- Každý nález: nadpis ### [P1] N1 — krátký název, pod ním **Místo:** `soubor:řádek`,')
        $r.Add('     **Reprodukce:** přesný příkaz nebo vstup a pozorovaný výsledek (nebo **Nepotvrzeno:** a důvod),')
        $r.Add('     **Dopad:** a **Doporučení:**. Bez nálezů napiš „žádné“. -->')
    }
    $r.Add('')
    $r.Add('## Prověřeno')
    $r.Add('')
    $r.Add('- co bylo skutečně spuštěno nebo přečteno a s jakým výsledkem; i to, co je v pořádku')
    $r.Add('')
    $r.Add('## Zařazení')
    $r.Add('')
    $r.Add('Vyplňuje ARCH po revizi; revizor tabulku nechává prázdnou.')
    $r.Add('')
    $r.Add('| Nález | Rozhodnutí | Záznam | Stav |')
    $r.Add('|---|---|---|---|')
    return ($r -join "`n") + "`n"
}

# --- -Priprav -------------------------------------------------------------------
if ($Priprav) {
    # Nové číslo revize nese prefix autora; bez identity klonu revize nevznikne.
    $prefix = Get-RbadPrefix -Root $repoRoot
    $vlastnik = Get-RbadVlastnik -Root $repoRoot
    if (-not [IO.Directory]::Exists($revizeDir)) { New-Item -ItemType Directory -Path $revizeDir -Force | Out-Null }
    $head = Get-RbadHead -Root $repoRoot
    $kratky = { param($h) if ($null -eq $h -or $h -eq 'žádný') { 'žádný' } else { $h.Substring(0, [Math]::Min(7, $h.Length)) } }

    # Cesta: zadaná, nebo první dostupná z pořadí projektu. Skript pozná jen Codex v PATH;
    # jestli je v session připojený pracant susceptoru, ví jen ARCH.
    $poznamkaCesty = $null
    if ($Cesta) { Assert-Cesta $Cesta; $zvolena = $Cesta }
    else {
        $zvolena = $null
        foreach ($c in $povoleneCesty) {
            if ($c -eq 'codex' -and $null -eq (Resolve-Codex)) { $poznamkaCesty = "codex není v PATH ($Codex), beru další cestu"; continue }
            $zvolena = $c
            break
        }
        if ($null -eq $zvolena) { throw "Žádná cesta k revizorovi není dostupná (pořadí projektu: $($povoleneCesty -join ', '))." }
    }

    $pole = [ordered]@{}
    $vstupRozsah = [Collections.Generic.List[string]]::new()
    $vstupCist = [Collections.Generic.List[string]]::new()
    $navrh = $Rozsah -eq 'navrh'
    $snimekNavic = [ordered]@{}
    $architektura = Get-Hodnota 'ARCHITEKTURA' 'ARCHITEKTURA.md'

    if ($navrh) {
        if ([string]::IsNullOrWhiteSpace($Spec)) { throw '-Rozsah navrh chce -Spec SPEC-RL-NNNNN.' }
        $zaznam = Find-RbadZaznam -Root $repoRoot -Id $Spec
        if ($zaznam.Druh -ne 'spec') { throw "$($zaznam.Id) není specifikace; revize návrhu je pro záznam SPEC." }
        $verze = [string] (Get-RbadPole $zaznam.Text 'Verze')
        if (Test-RbadPrazdne $verze) { $verze = 'neuvedena' }
        $otisk = Get-RbadOtiskTela $zaznam.Text
        $predmet = "$($zaznam.Id), verze $verze, SHA-256 $otisk"
        $relSpec = $zaznam.Soubor.FullName.Substring($repoRoot.Length).TrimStart('\', '/') -replace '\\', '/'
        $zdroje = [Collections.Generic.List[string]]::new()
        $vzorZdroje = '\b(?:' + (Get-RbadVzorCisla REQ -MinCislic 3) + '|' + (Get-RbadVzorCisla GAP -MinCislic 3) + ')\b'
        foreach ($m in [regex]::Matches([string] (Get-RbadPole $zaznam.Text 'Vychází z'), $vzorZdroje)) {
            try {
                $z = Find-RbadZaznam -Root $repoRoot -Id $m.Value
                $zdroje.Add(($z.Soubor.FullName.Substring($repoRoot.Length).TrimStart('\', '/') -replace '\\', '/'))
            }
            catch { Write-Warning "Zdroj $($m.Value) specifikace $($zaznam.Id) nejde dohledat: $($_.Exception.Message)" }
        }
        $nadpis = "návrh $($zaznam.Id)"
        $pole['Datum'] = $datum
        $pole['Rozsah'] = "návrh $($zaznam.Id)"
        $pole['Předmět'] = $predmet
        $vstupRozsah.Add("Revize návrhu: specifikace **$($zaznam.Id)** před schválením.")
        $vstupRozsah.Add('')
        $vstupRozsah.Add("- Předmět: $predmet")
        $vstupRozsah.Add("- Specifikace: ``$relSpec``")
        foreach ($z in $zdroje) { $vstupRozsah.Add("- Zdroj specifikace: ``$z``") }
        $vstupRozsah.Add('')
        $vstupRozsah.Add('Hledej rozpory, chybějící případy a neproveditelné kroky; proveditelnost ověřuj proti dnešnímu kódu.')
        $vstupRozsah.Add('Nález dokládej **místem v textu** (kapitola, věta); reprodukce se u návrhu nevyžaduje.')
        $vstupCist.Add("- specifikaci a její zdroje výš, ``$architektura`` a kód projektu,")
        $vstupCist.Add('- `dev/revize/README.md`.')
        $snimekNavic['spec'] = $zaznam.Id
        $snimekNavic['predmet'] = $predmet
        $nazevSouboru = "navrh-$(ConvertTo-RbadSlug $zaznam.Id)"
    }
    else {
        if ($null -eq $head) { throw 'Revize po sprintu potřebuje git s aspoň jedním commitem; rozsah se počítá z commitů.' }
        $sprint = Get-RbadOtevrenySprint -Root $repoRoot
        if ($null -eq $sprint) { throw 'Žádný otevřený sprint. Revize po sprintu běží nad odevzdaným sprintem (close-sprint.ps1 -Faze odevzdani).' }
        if ($sprint.Stav -ne 'odevzdáno') {
            throw "Sprint $($sprint.Cislo) je '$($sprint.Stav)'. Revize běží po odevzdání (close-sprint.ps1 -Faze odevzdani), až DEV nepíše."
        }
        $odevzdani = @(Get-RbadOdevzdani $sprint.Text)
        if ($odevzdani.Count -eq 0) { throw "Záznam sprintu $($sprint.Cislo) nemá tabulku Odevzdání; odevzdání zapisuje close-sprint.ps1 -Faze odevzdani." }

        # Od revidovaného commitu poslední platné revize kódu autora; opravy z konce minulého sprintu
        # tak spadnou do rozsahu (R-002 N10). U první revize od Výchozího commitu sprintu. Revize
        # jiného autora pokrývá jeho práci, ne tuhle; starší revize bez prefixu patří vlastníkovi.
        $od = $null
        $odPopis = $null
        $posledni = $null
        if ([IO.Directory]::Exists($revizeDir)) {
            $cisla = @([IO.Directory]::GetFiles($revizeDir, 'R-*.md') | ForEach-Object {
                    $x = ConvertFrom-RbadCislo R ([IO.Path]::GetFileName($_)) -Volne
                    if ($null -ne $x -and (Test-RbadPatriAutorovi $x.Autor $prefix $vlastnik)) { $x }
                } | Sort-Object @{ Expression = { if ($_.Autor) { 1 } else { 0 } } }, Cislo -Descending | ForEach-Object Id | Select-Object -Unique)
            foreach ($c in $cisla) {
                $r = Get-RbadRevize -Root $repoRoot -Id $c
                if (-not $r.Platna -or $r.Rozsah -match 'návrh' -or $r.Commit -eq 'žádný') { continue }
                $anc = Invoke-RbadGit -Root $repoRoot -Argumenty @('merge-base', '--is-ancestor', $r.Commit, 'HEAD') -Tichy
                if ($anc.Kod -ne 0) { Write-Warning "Revidovaný commit revize $($r.Id) není předkem HEAD; beru starší."; continue }
                $posledni = $r
                break
            }
        }
        if ($null -ne $posledni) { $od = $posledni.Commit; $odPopis = "revidovaný commit poslední platné revize $($posledni.Id)" }
        else {
            $vychozi = [string] (Get-RbadPole $sprint.Text 'Výchozí commit')
            if ($vychozi -match '^[0-9a-f]{7,40}$') { $od = $vychozi; $odPopis = "Výchozí commit sprintu $($sprint.Cislo) (první revize v projektu)" }
            else { $odPopis = 'začátek historie (sprint nemá Výchozí commit a projekt nemá platnou revizi)' }
        }
        $rangeArg = if ($od) { "$od..HEAD" } else { 'HEAD' }
        $log = (Invoke-RbadGit -Root $repoRoot -Argumenty @('log', '--oneline', '--no-decorate', $rangeArg)).Vystup.Trim()
        $diff = if ($od) { (Invoke-RbadGit -Root $repoRoot -Argumenty @('diff', '--name-status', $od, 'HEAD')).Vystup.Trim() }
        else { (Invoke-RbadGit -Root $repoRoot -Argumenty @('ls-tree', '-r', '--name-only', 'HEAD')).Vystup.Trim() }
        if ([string]::IsNullOrWhiteSpace($log)) {
            Write-Warning "Rozsah $rangeArg je prázdný: od poslední revize nepřibyl žádný commit. Sprint bez změny kódu se uzavírá s -BezRevize."
        }

        $zadani = @([regex]::Matches([string] (Get-RbadOddil $sprint.Text 'Zadání'), '\[(' + (Get-RbadVzorCisla Z) + ')\]\(([^)]+)\)') | ForEach-Object {
                [pscustomobject]@{ Id = $_.Groups[1].Value; Cesta = 'dev/' + ($_.Groups[2].Value -replace '^\.\./', '') } })
        $ids = @($zadani | ForEach-Object Id | Select-Object -Unique)
        $nadpis = "sprint $($sprint.Cislo)"
        $rozsahText = "$(& $kratky $od)..$(& $kratky $head)" + $(if ($ids.Count) { ", zadání $($ids -join ', ')" } else { '' })
        $pole['Datum'] = $datum
        $pole['Sprint'] = $sprint.Cislo
        $pole['Rozsah'] = $rozsahText
        $vstupRozsah.Add("Revize po sprintu **$($sprint.Cislo)**, odevzdání $($odevzdani.Count).")
        $vstupRozsah.Add('')
        $vstupRozsah.Add("Commity ``$rangeArg`` (od: $odPopis):")
        $vstupRozsah.Add('')
        $vstupRozsah.Add('```text')
        $vstupRozsah.Add($(if ($log) { $log } else { '(žádné)' }))
        $vstupRozsah.Add('```')
        $vstupRozsah.Add('')
        $vstupRozsah.Add('Změněné soubory:')
        $vstupRozsah.Add('')
        $vstupRozsah.Add('```text')
        $vstupRozsah.Add($(if ($diff) { $diff } else { '(žádné)' }))
        $vstupRozsah.Add('```')
        $vstupRozsah.Add('')
        $vstupRozsah.Add('Co mělo vzniknout, víš **jen ze zadání** (v pořadí práce):')
        $vstupRozsah.Add('')
        foreach ($z in $zadani) { $vstupRozsah.Add("- ``$($z.Cesta)``") }
        $vstupRozsah.Add('')
        $vstupRozsah.Add('Ověřování projektu:')
        $vstupRozsah.Add('')
        $vstupRozsah.Add("- stavba: ``$(Get-Hodnota 'BUILD')``")
        $vstupRozsah.Add("- testy: ``$(Get-Hodnota 'TEST')``")
        $vstupRozsah.Add("- dílčí ověření (vzor; konkrétní filtr je v poli Ověření zadání): ``$(Get-Hodnota 'TEST_DILCI')``")
        $vstupRozsah.Add("- plné ověření: ``$(Get-Hodnota 'TEST_PLNY' (Get-Hodnota 'TEST'))``")
        $vstupCist.Add("- kód a testy projektu, zadání výš a ``$architektura`` (jak je kód postavený; bezpečnostní hranice jsou tam),")
        $vstupCist.Add('- `dev/revize/README.md`.')
        $snimekNavic['sprint'] = $sprint.Cislo
        $snimekNavic['odevzdani'] = $odevzdani.Count
        $snimekNavic['od'] = if ($od) { $od } else { '' }
        $nazevSouboru = "sprint-$($sprint.Cislo)"
    }
    $pole['Cesta'] = 'doplní new-revize.ps1 -Zaver'
    $pole['Model'] = '–'
    $pole['Nezávislost'] = 'doplní new-revize.ps1 -Zaver'
    $pole['Trvání'] = 'doplní new-revize.ps1 -Zaver'
    $pole['Nálezy'] = 'doplní new-revize.ps1 -Zaver'
    $pole['Ověřeno'] = '–'

    $snimek = Get-Snimek

    $vysledek = Invoke-Serialized -Root $repoRoot -Telo {
        # Číslo: nejvyšší číslo autora mezi záznamy i pracovními složkami + 1; nepoužije se znovu.
        $jmena = @(@([IO.Directory]::GetFiles($revizeDir, 'R-*.md')) + @(if ([IO.Directory]::Exists($pracovni)) { [IO.Directory]::GetDirectories($pracovni, 'R-*') }) |
                ForEach-Object { [IO.Path]::GetFileName($_) })
        $id = Format-RbadCislo R $prefix (Get-RbadDalsiCisloAutora -Druh R -Autor $prefix -Jmena $jmena)
        $jmeno = "$id-$datum-$nazevSouboru.md"
        $relZaznam = "dev/revize/$jmeno"
        $prace = Get-PraceRevize $id
        $relPrace = "dev/revize/prace/$id"
        $kostra = New-KostraZaznamu -Id $id -Nadpis $nadpis -Pole $pole -Navrh $navrh

        $v = [Collections.Generic.List[string]]::new()
        $v.Add("# Vstup revize $id — $nadpis")
        $v.Add('')
        $v.Add("Jsi nezávislý revizor (REV) projektu $(Get-Hodnota 'PROJEKT'). Tenhle soubor je celé tvoje zadání; postupuj podle něj.")
        $v.Add('')
        $v.Add('## Pravidla')
        $v.Add('')
        $v.Add('- Pravidla revize, priority nálezů a šablona jsou v `dev/revize/README.md`; přečti ho celý, než začneš.')
        $v.Add('- **Nic neopravuješ, necommituješ a nepushuješ.** Zapisuješ jen záznam revize a pracovní soubory (oddíl *Kam psát*).')
        if ($navrh) {
            $v.Add('- Každý nález nese **Místo** v textu: kapitolu a větu, které se týká.')
        }
        else {
            $v.Add('- Každý nález nese **Místo** (`soubor:řádek`) a **Reprodukci**: přesný příkaz nebo vstup a pozorovaný výsledek.')
            $v.Add('  Co reprodukovat nejde, označ **Nepotvrzeno:** s důvodem a dej mu nižší prioritu.')
        }
        $v.Add('- Priority: **P1** ztráta dat, zápis mimo hranice, nefunkční hlavní cesta · **P2** chybný stav, nesoulad s deklarovaným chováním · **P3** srozumitelnost, konzistence, drobnost.')
        $v.Add('- Nečti `.env`, úložiště tajemství ani soubory klíčů a jejich obsah nepiš do záznamu.')
        $v.Add('')
        $v.Add('## Rozsah')
        $v.Add('')
        foreach ($radek in $vstupRozsah) { $v.Add($radek) }
        $v.Add('')
        $v.Add('## Co smíš číst')
        $v.Add('')
        foreach ($radek in $vstupCist) { $v.Add($radek) }
        $v.Add('')
        $v.Add('## Co nečteš')
        $v.Add('')
        $v.Add('Záznamy sprintů (`dev/SPRINTY.md`, `dev/sprint-*.md`, `dev/sprinty/`), závěrečnou zprávu DEV, `dev/agent-architekt*.md`,')
        $v.Add("evidenci ``dev/evidence/``$(if ($navrh) { ' (kromě specifikace a jejích zdrojů výš)' }), koncept ``$(Get-Hodnota 'KONCEPT')`` a citace ``$(Get-Hodnota 'CITACE')``.")
        $v.Add('Říkají, co autor chtěl; to máš znát jen z toho, co je výš.')
        $v.Add('')
        $v.Add('## Kam psát')
        $v.Add('')
        $v.Add("- **Záznam:** ``$relZaznam``. Soubor je připravený: vyplň oddíly *Nálezy* a *Prověřeno*;")
        $v.Add('  hlavičku a tabulku *Zařazení* neměň (hlavičku doplní nástroj, Zařazení ARCH). Model vyplň, jen když ho přesně znáš.')
        $v.Add("- Sondy, které mají cenu jako doklad: ``dev/revize/$id/``. Všechno ostatní: ``$relPrace/``.")
        $v.Add("- Nemůžeš-li zapisovat (sandbox jen pro čtení), vrať **celý záznam jako svou poslední zprávu**, od řádku ``# $id`` dál; nástroj ho uloží.")
        $v.Add('')
        $v.Add('## Šablona záznamu')
        $v.Add('')
        $v.Add('````markdown')
        $v.Add($kostra.TrimEnd())
        $v.Add('````')
        $vstup = ($v -join "`n") + "`n"

        New-Item -ItemType Directory -Path $prace -Force | Out-Null
        New-TextFileExclusive -Path (Join-Path $revizeDir $jmeno) -Text $kostra
        $data = [ordered]@{
            revize   = $id
            rozsah   = $Rozsah
            zaznam   = $relZaznam
            cesta    = $zvolena
            cas      = $cas
            otiskKostry = Get-RbadSha256 $kostra
            pole     = $pole
        }
        foreach ($k in $snimekNavic.Keys) { $data[$k] = $snimekNavic[$k] }
        $data['snimek'] = $snimek
        [IO.File]::WriteAllText((Join-Path $prace 'snimek.json'), ($data | ConvertTo-Json -Depth 6) + "`n", [Text.UTF8Encoding]::new($false))
        [IO.File]::WriteAllText((Join-Path $prace 'vstup.md'), $vstup, [Text.UTF8Encoding]::new($false))
        return [pscustomobject]@{ Id = $id; Zaznam = $relZaznam; Vstup = "$relPrace/vstup.md" }
    }

    $gitignore = Join-Path $revizeDir '.gitignore'
    if (-not ([IO.File]::Exists($gitignore) -and [IO.File]::ReadAllText($gitignore) -match '(?m)^/?prace/?\s*$')) {
        Write-Warning 'dev/revize/.gitignore neignoruje prace/; pracovní soubory revize by skončily v gitu. Spusť install.ps1 -Update.'
    }
    Write-Host "Revize $($vysledek.Id) připravena ($nadpis)."
    Write-Host "Záznam: $($vysledek.Zaznam)"
    Write-Host "Vstup:  $($vysledek.Vstup)"
    if ($poznamkaCesty) { Write-Host "Cesta: $poznamkaCesty." }
    Write-Host "Cesta: $zvolena (pořadí projektu: $($povoleneCesty -join ', '))."
    switch ($zvolena) {
        'codex' { Write-Host "Další krok: .\tools\new-revize.ps1 -Spust -Revize $($vysledek.Id)" }
        'susceptor' {
            Write-Host 'Další krok: předej pracantovi jiného dodavatele (…_ukol) jedinou větu:'
            Write-Host "  Přečti soubor $($vysledek.Vstup) a postupuj podle něj."
            Write-Host '  Když pracant není připojený, vezmi další cestu a zapiš do záznamu sprintu proč.'
        }
        'subagent' {
            Write-Host 'Další krok: spusť subagenta rbad-rev s jedinou větou:'
            Write-Host "  Přečti soubor $($vysledek.Vstup) a postupuj podle něj."
        }
    }
    Write-Host "Po běhu revizora: .\tools\new-revize.ps1 -Zaver -Revize $($vysledek.Id)$(if (-not $Cesta) { ' (jinou cestu dolož -Cesta)' })"
    Write-Host 'Nástroj nic necommitoval.'
    exit 0
}

# --- společné pro -Spust a -Zaver ----------------------------------------------
$rozborRevize = ConvertFrom-RbadRevize $Revize
$idRevize = $rozborRevize.Id
$vzorNadpisu = '(?m)^#[ \t]+' + (Get-RbadVzorId $rozborRevize)
$prace = Get-PraceRevize $idRevize
$snimekCesta = Join-Path $prace 'snimek.json'
if (-not [IO.File]::Exists($snimekCesta)) {
    throw "Revize $idRevize nemá snímek $($snimekCesta.Substring($repoRoot.Length).TrimStart('\', '/')); revizi připravuje new-revize.ps1 -Priprav."
}
$data = [IO.File]::ReadAllText($snimekCesta, [Text.Encoding]::UTF8) | ConvertFrom-Json
$zaznamCesta = Join-Path $repoRoot $data.zaznam
$behCesta = Join-Path $prace 'beh.json'

# --- -Spust ---------------------------------------------------------------------
if ($Spust) {
    Assert-Cesta 'codex'
    $exe = Resolve-Codex
    if ($null -eq $exe) {
        throw "Codex není v PATH ($Codex). Vezmi další cestu z pořadí projektu ($($povoleneCesty -join ', ')) a zapiš do záznamu sprintu proč."
    }
    $posledniZprava = Join-Path $prace 'posledni-zprava.md'
    if ([IO.File]::Exists($posledniZprava)) { Remove-Item -LiteralPath $posledniZprava -Force }
    $argumenty = @($exe.Predpona) + @('exec', '-C', $repoRoot, '-s', $Sandbox, '--ephemeral', '--color', 'never', '-o', $posledniZprava)
    if (-not [string]::IsNullOrWhiteSpace($Model)) { $argumenty += @('-m', $Model.Trim()) }
    $argumenty += '-'
    $vstup = [IO.File]::ReadAllText((Join-Path $prace 'vstup.md'))

    Write-Host "Codex reviduje $idRevize (sandbox $Sandbox, nejvýš $TimeoutMin min)…"
    $zacatek = Get-Date
    $r = Invoke-RbadProces -Soubor $exe.Soubor -Argumenty $argumenty -Vstup $vstup -Slozka $repoRoot -TimeoutS ($TimeoutMin * 60)
    $konec = Get-Date
    $vypis = ($r.Vystup + "`n" + $r.Chyby).Trim()
    [IO.File]::WriteAllText((Join-Path $prace 'codex.log'), $vypis + "`n", [Text.UTF8Encoding]::new($false))
    $mModel = [regex]::Match($vypis, '(?m)^\s*model:\s*(\S+)')
    $beh = [ordered]@{
        cesta   = 'codex'
        model   = if ($mModel.Success) { $mModel.Groups[1].Value } elseif ($Model) { $Model.Trim() } else { '' }
        sandbox = $Sandbox
        zacatek = Format-RbadCas 's' $zacatek
        konec   = Format-RbadCas 's' $konec
        kod     = $r.Kod
    }
    [IO.File]::WriteAllText($behCesta, ($beh | ConvertTo-Json) + "`n", [Text.UTF8Encoding]::new($false))
    if ($r.Kod -ne 0) {
        $konecVypisu = (@($vypis -split "`n") | Select-Object -Last 30) -join "`n"
        throw ("Codex skončil kódem $($r.Kod) (výpis v dev/revize/prace/$idRevize/codex.log):`n$konecVypisu`n" +
            "Vezmi další cestu z pořadí projektu ($($povoleneCesty -join ', ')) a zapiš do záznamu sprintu proč.")
    }

    # V sandboxu jen pro čtení Codex záznam zapsat nemůže a vrátí ho jako poslední zprávu.
    $zapsal = [IO.File]::Exists($zaznamCesta) -and (Get-RbadSha256 ([IO.File]::ReadAllText($zaznamCesta).Replace("`r`n", "`n"))) -ne $data.otiskKostry
    if (-not $zapsal) {
        $zprava = if ([IO.File]::Exists($posledniZprava)) { [IO.File]::ReadAllText($posledniZprava).Replace("`r`n", "`n") } else { '' }
        $mZac = [regex]::Match($zprava, $vzorNadpisu)
        if (-not $mZac.Success) {
            throw ("Codex nevrátil záznam: záznam $($data.zaznam) je pořád prázdná šablona a poslední zpráva nezačíná nadpisem '# $idRevize'. " +
                "Zpráva je v dev/revize/prace/$idRevize/posledni-zprava.md.")
        }
        $text = $zprava.Substring($mZac.Index).TrimEnd()
        $text = [regex]::Replace($text, '\n(```|~~~)[ \t]*$', '')
        Invoke-Serialized -Root $repoRoot -Telo { Set-TextAtomic -Path $zaznamCesta -Text ($text.TrimEnd() + "`n") }
        Write-Host "Záznam uložen z poslední zprávy Codexu: $($data.zaznam)"
    }
    else { Write-Host "Codex zapsal záznam sám: $($data.zaznam)" }
    $min = [int] [Math]::Ceiling(($konec - $zacatek).TotalMinutes)
    Write-Host "Model: $(if ($beh.model) { $beh.model } else { 'výpis běhu ho neuvádí' }); trvání $min min."
    Write-Host "Další krok: .\tools\new-revize.ps1 -Zaver -Revize $idRevize"
    Write-Host 'Nástroj nic necommitoval.'
    exit 0
}

# --- -Zaver ---------------------------------------------------------------------
$problemy = [Collections.Generic.List[string]]::new()
$navrh = $data.rozsah -eq 'navrh'
$text = $null
$nalezy = @()
if (-not [IO.File]::Exists($zaznamCesta)) { $problemy.Add("záznam $($data.zaznam) neexistuje") }
else {
    $text = [IO.File]::ReadAllText($zaznamCesta).Replace("`r`n", "`n")
    if ((Get-RbadSha256 $text) -eq $data.otiskKostry) { $problemy.Add('záznam je pořád prázdná šablona z -Priprav; revizor ho nevyplnil') }
    if (-not [regex]::IsMatch($text, $vzorNadpisu)) { $problemy.Add("záznam nemá nadpis '# $idRevize — …'") }
    if (-not [regex]::IsMatch($text, '(?m)^\|\s*\*\*[^*]+\*\*\s*\|')) { $problemy.Add('záznam nemá hlavičkovou tabulku') }
    foreach ($oddil in @('Nálezy', 'Prověřeno')) {
        if ($null -eq (Get-RbadOddil $text $oddil)) { $problemy.Add("chybí oddíl '## $oddil'") }
    }
    $rozbor = Get-RbadNalezy $text
    $nalezy = @($rozbor.Nalezy)
    foreach ($vadny in $rozbor.Vadne) { $problemy.Add("nález '$vadny' nemá tvar '[P1] N1 — název' (priorita a číslo)") }
    # Skutečný obsah, ne jen nadpisy (R-003 N11): šablona dotčená jen bílým znakem neprojde.
    if ($null -ne (Get-RbadOddil $text 'Nálezy') -and $nalezy.Count -eq 0 -and @($rozbor.Vadne).Count -eq 0 -and -not $rozbor.Zadne) {
        $problemy.Add('oddíl Nálezy nemá žádný nález ani výslovné „žádné“; revize bez nálezů to napíše')
    }
    $provereno = Get-RbadOddil (Remove-RbadKod $text -PonechatVlozeny) 'Prověřeno'
    if ($null -ne $provereno) {
        $obsah = @($provereno -split "`n" | ForEach-Object { $_.Trim() } | Where-Object {
                $_ -ne '' -and $_ -notmatch '^[-*]?\s*(co bylo skutečně spuštěno\b.*|žádné\.?|nic\.?|–|-)$' })
        if ($obsah.Count -eq 0) { $problemy.Add('oddíl Prověřeno je prázdný, nebo nese jen větu šablony; revizor píše, co skutečně spustil a přečetl') }
    }
    foreach ($g in @($nalezy | Group-Object Cislo | Where-Object Count -gt 1)) { $problemy.Add("nález $($g.Name) je v záznamu víckrát") }
    foreach ($n in $nalezy) {
        if (-not $n.MaMisto) { $problemy.Add("$($n.Cislo): chybí **Místo:**") }
        if (-not $navrh -and -not $n.MaReprodukci -and -not $n.Nepotvrzeno) { $problemy.Add("$($n.Cislo): chybí **Reprodukce:**, nebo značka **Nepotvrzeno:**") }
    }
}

$dnes = Get-Snimek
foreach ($z in (Compare-Snimek $data.snimek $dnes)) { $problemy.Add("strom: $z") }

$sprint = $null
if (-not $navrh) {
    $sprint = Get-RbadOtevrenySprint -Root $repoRoot
    if ($null -eq $sprint -or $sprint.Cislo -ne $data.sprint) { $problemy.Add("sprint $($data.sprint) už není otevřený") }
    elseif ($sprint.Stav -ne 'odevzdáno') { $problemy.Add("sprint $($data.sprint) je během revize '$($sprint.Stav)', ne 'odevzdáno'") }
    elseif (@(Get-RbadOdevzdani $sprint.Text).Count -ne [int] $data.odevzdani) { $problemy.Add("sprint $($data.sprint) byl během revize odevzdán znovu") }
}

if ($problemy.Count -gt 0) {
    if ($null -ne $text -and [regex]::IsMatch($text, '(?m)^\|\s*\*\*[^*]+\*\*\s*\|')) {
        $kratce = $problemy[0] + $(if ($problemy.Count -gt 1) { " (a další: $($problemy.Count - 1))" } else { '' })
        Invoke-Serialized -Root $repoRoot -Telo {
            $aktualni = [IO.File]::ReadAllText($zaznamCesta).Replace("`r`n", "`n")
            Set-TextAtomic -Path $zaznamCesta -Text (Set-RbadPoleHlavicky $aktualni 'Ověřeno' "neplatná — $cas`: $kratce")
        }
    }
    Write-Host "Revize $idRevize NENÍ platná; záznam sprintu ani schválení ji nevezmou:" -ForegroundColor Red
    foreach ($p in $problemy) { Write-Host "  - $p" }
    Write-Host ''
    Write-Host 'Nástroj nic nevrací; co s tím, rozhodne ARCH (vrátit revizorovi, změny vrátit a pustit revizi znovu).'
    exit 1
}

# Cesta, model, nezávislost a trvání.
$beh = if ([IO.File]::Exists($behCesta)) { [IO.File]::ReadAllText($behCesta, [Text.Encoding]::UTF8) | ConvertFrom-Json } else { $null }
$cestaRevize = if ($Cesta) { $Cesta } elseif ($null -ne $beh -and $beh.kod -eq 0) { 'codex' } else { [string] $data.cesta }
Assert-Cesta $cestaRevize
$modelZaznamu = [string] (Get-RbadPole $text 'Model')
$devModel = Get-Hodnota 'DEV_MODEL'
$modelRevizora = if ($cestaRevize -eq 'codex' -and $null -ne $beh -and -not [string]::IsNullOrWhiteSpace([string] $beh.model)) { [string] $beh.model }
elseif (-not [string]::IsNullOrWhiteSpace($Model)) { $Model.Trim() }
elseif (-not (Test-RbadPrazdne $modelZaznamu) -and $modelZaznamu -notmatch 'doplní') { ($modelZaznamu -split ';')[0].Trim() }
elseif ($cestaRevize -eq 'subagent') { Get-Hodnota 'REV_MODEL' }
else { 'neuvedeno' }
$nezavislost = switch ($cestaRevize) {
    'subagent' { if ($modelRevizora -eq $devModel) { 'stejný model' } else { 'jiný model' } }
    default { 'jiný dodavatel' }
}
$minuty = if ($cestaRevize -eq 'codex' -and $null -ne $beh -and $beh.kod -eq 0) {
    [int] [Math]::Ceiling(((ConvertTo-RbadCas $beh.konec) - (ConvertTo-RbadCas $beh.zacatek)).TotalMinutes)
}
else {
    [int] [Math]::Ceiling(($ted - [datetime]::ParseExact([string] $data.cas, 'yyyy-MM-dd HH:mm', [Globalization.CultureInfo]::InvariantCulture)).TotalMinutes)
}
$pocty = foreach ($p in @('P1', 'P2', 'P3')) { @($nalezy | Where-Object Priorita -eq $p).Count }
$nalezyText = "$($nalezy.Count) (P1: $($pocty[0]), P2: $($pocty[1]), P3: $($pocty[2]))"
$modelPole = if ($navrh) { $modelRevizora } else { "$modelRevizora; kód psal $devModel" }

Invoke-Serialized -Root $repoRoot -Telo {
    $aktualni = [IO.File]::ReadAllText($zaznamCesta).Replace("`r`n", "`n")
    if ($aktualni -ne $text) { throw "Záznam $($data.zaznam) se změnil během kontroly. Spusť -Zaver znovu." }
    $t = $aktualni
    # Pole, která určil -Priprav, platí z něj; revizor je přepsat nemůže.
    foreach ($p in $data.pole.PSObject.Properties) {
        if ($p.Name -in @('Datum', 'Sprint', 'Rozsah', 'Předmět')) { $t = Set-RbadPoleHlavicky $t $p.Name ([string] $p.Value) }
    }
    $t = Set-RbadPoleHlavicky $t 'Cesta' $cestaRevize
    $t = Set-RbadPoleHlavicky $t 'Model' $modelPole
    $t = Set-RbadPoleHlavicky $t 'Nezávislost' $nezavislost
    $t = Set-RbadPoleHlavicky $t 'Trvání' "$minuty min"
    $t = Set-RbadPoleHlavicky $t 'Nálezy' $nalezyText
    if ($null -eq (Get-RbadOddil $t 'Zařazení')) {
        $t = $t.TrimEnd() + "`n`n## Zařazení`n`nVyplňuje ARCH po revizi; revizor tabulku nechává prázdnou.`n`n| Nález | Rozhodnutí | Záznam | Stav |`n|---|---|---|---|`n"
    }
    $otisk = Get-RbadOtiskRevize $t
    $t = Set-RbadPoleHlavicky $t 'Ověřeno' "new-revize.ps1 -Zaver $cas; commit $($data.snimek.head); otisk $otisk"
    $puvodniSprint = $null
    try {
        Set-TextAtomic -Path $zaznamCesta -Text ($t.TrimEnd() + "`n")
        if (-not $navrh) {
            $s = Get-RbadOtevrenySprint -Root $repoRoot
            $puvodniSprint = $s.Text
            $st = Set-RbadPoleHlavicky $s.Text 'Revize' "$idRevize, odevzdání $($data.odevzdani), $($data.snimek.head)"
            $st = Set-RbadPoleHlavicky $st 'Doba revize' "$minuty min ($cestaRevize)"
            $st = Set-RbadPoleHlavicky $st 'Nálezy revize' $nalezyText
            if ($st -match '(?m)^\|\s*\*\*Revize\*\*\s*\|' -and $s.Text -match '(?m)^\|\s*\*\*Revize\*\*\s*\|\s*R-') {
                Write-Warning "Záznam sprintu už nesl řádek Revize ($(Get-RbadPole $s.Text 'Revize')); nahrazuji ho revizí $idRevize."
            }
            Set-TextAtomic -Path $s.Soubor.FullName -Text $st
        }
    }
    catch {
        Set-TextAtomic -Path $zaznamCesta -Text $aktualni
        if ($null -ne $puvodniSprint) { Set-TextAtomic -Path (Get-RbadOtevrenySprint -Root $repoRoot).Soubor.FullName -Text $puvodniSprint }
        throw
    }
}

Write-Host "Revize $idRevize je platná: $($data.zaznam)"
Write-Host "Cesta $cestaRevize, model $modelRevizora, nezávislost: $nezavislost, trvání $minuty min."
Write-Host "Nálezy: $nalezyText."
if (-not $navrh) { Write-Host "Záznam sprintu $($data.sprint): řádky Revize, Doba revize a Nálezy revize zapsány." }
if ($nalezy.Count -gt 0) {
    Write-Host 'Další krok ARCH: zařadit každý nález do tabulky Zařazení (opravit teď / odložit / zamítnout / k autorovi); P1 se opravuje v témže sprintu.'
}
Write-Host "Záznam commitne ARCH za revizora: git -c rbad.role=rev commit -m `"$($idRevize): …`" -- $($data.zaznam)"
Write-Host 'Nástroj nic necommitoval.'
exit 0
