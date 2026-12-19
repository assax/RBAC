# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Ověří, že commit nemíchá soubory různých vlastníků, případně že patří roli, která commituje.

.DESCRIPTION
Pravidlo „jeden soubor = jeden zapisovatel“ nad sdíleným pracovním stromem nestačí, protože
git index je společný: ARCH a subagent zapisují současně a jeden commit může nechtěně obsahovat
práci toho druhého (nález A02).

Nehoda se pozná **podle obsahu stage**, ne podle toho, kdo commituje. Proto dvě úrovně kontroly:

1. **Bez známé role:** všechny staged soubory musí mít **jednoho vlastníka**. Sdílené soubory
   (registr zadání, soubory `Z-NNN`, fronta, sprinty) se nepočítají — subagent v nich legitimně
   mění stav svého sprintu ve stejném commitu jako kód. Commit jen z generovaných
   souborů je přegenerování autorem a je v pořádku; generované soubory smíchané s jinými ne.
2. **Se známou rolí:** každý staged soubor musí patřit té roli (sdílené soubory může měnit
   ARCH i DEV). Role je známá, jen když ji řekneš výslovně (-Role nebo git -c rbad.role).
   Subagent `rbad-dev` commituje vždy s `git -c rbad.role=dev`.

Pravidlo bylo ověřeno na 200 commitech skutečného projektu: běžnou práci neblokuje a chytí
zápisy DEV do statusu ARCH, do konceptu i do generovaného manifestu.

Bez ohledu na roli neprojde identita autora v klonu (`dev/.rbad.local.json`) a s `-Staged` ani nově
přidaný soubor s číslem bez prefixu autora, které nezná HEAD a nepřevedla ho migrace (BACKLOG 60).

Tenhle nástroj je strojová podoba tabulky z `AGENTS.md` § *Vlastnictví souborů*. Platí
stejné pravidlo přednosti: **konkrétnější vzor přebíjí obecnější**, čte se odshora.

.EXAMPLE
.\tools\check-vlastnictvi.ps1 -Staged

.EXAMPLE
git -c rbad.role=dev commit -m 'Z-012: …'

.EXAMPLE
.\tools\check-vlastnictvi.ps1 -Cesty 'src/app.cs', 'concept/01-cile.md' -Show
#>
[CmdletBinding()]
param(
    # Zkontrolovat soubory připravené ke commitu (git diff --cached).
    [switch] $Staged,

    # Nebo výslovný seznam cest relativních ke kořeni projektu.
    [string[]] $Cesty,

    # Role, za kterou se commituje. Neuvedeš-li ji, vezme se z `git config rbad.role`
    # (tedy z `git -c rbad.role=dev commit`). Z držení rolí se neodvozuje.
    [ValidateSet('arch', 'dev', 'rev')]
    [string] $Role,

    # Jen vypsat vlastníka každé cesty, nic nehodnotit.
    [switch] $Show
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"
$vzorZ = Get-RbadVzorCisla Z
$vzorSprintu = Get-RbadVzorCisla Sprint

# Pořadí je významné: první vyhovující vzor rozhoduje.
# Musí odpovídat tabulce v AGENTS.md § Vlastnictví souborů.
# 'sdilene' = patří ARCH, ale DEV v nich smí měnit stav a výsledek svého tasku.
# Stav ARCH a fronta jsou na autora (BACKLOG 60): dev/agent-architekt-RL.md, dev/zadani/FRONTA-RL.md;
# starší tvar bez prefixu platí dál.
$pravidla = @(
    @{ Vzor = '^dev/\.rbad\.local\.json$'; Kdo = 'nikdo'; Popis = 'identita autora v klonu; necommituje se, každý klon má svou' }
    @{ Vzor = '^AGENTS\.md$'; Kdo = 'rbad'; Popis = 'generovaný soubor (projektová část patří ARCH)' }
    @{ Vzor = '^dev/(README|revize/README|evidence/README)\.md$'; Kdo = 'rbad'; Popis = 'generovaný soubor' }
    @{ Vzor = '^dev/revize/\.gitignore$'; Kdo = 'arch'; Popis = 'pravidla ignorování revizí; řádek prace/ hlídá instalátor' }
    @{ Vzor = '^\.claude/agents/rbad-(dev|rev)\.md$'; Kdo = 'rbad'; Popis = 'generovaná definice subagenta' }
    @{ Vzor = '^dev/evidence/sablony/'; Kdo = 'rbad'; Popis = 'generovaná šablona záznamu' }
    @{ Vzor = '^dev/\.rbad\.json$'; Kdo = 'rbad'; Popis = 'manifest RBAD' }
    @{ Vzor = '^tools/(rbad-lib|new-sprint|close-sprint|check-dev|new-citace|new-zaznam|new-revize|get-otazky|set-stav|set-mereni|set-zadani|vydani|sync-zadani|sync-prehledy|check-vlastnictvi|install-hooks)\.ps1$'; Kdo = 'rbad'; Popis = 'procesní skript' }
    @{ Vzor = '^dev/zadani/README\.md$'; Kdo = 'sdilene'; Popis = 'registr zadání (odvozený nástrojem)' }
    @{ Vzor = '^dev/zadani/FRONTA(-[A-Z]{2,4})?\.md$'; Kdo = 'sdilene'; Popis = 'fronta autora (DEV jen Stav a Výsledek)' }
    @{ Vzor = "^dev/zadani/$vzorZ-"; Kdo = 'sdilene'; Popis = 'zadání (DEV jen Stav, Výsledek a Vazba)' }
    @{ Vzor = "^dev/(SPRINTY\.md|sprint-$vzorSprintu-|sprinty/)"; Kdo = 'sdilene'; Popis = 'sprinty (ARCH zakládá, měří a uzavírá, DEV odevzdává)' }
    @{ Vzor = '^dev/revize/'; Kdo = 'rev'; Popis = 'revize (ARCH jen tabulku Zařazení)' }
    @{ Vzor = '^dev/agent-architekt(-[A-Z]{2,4})?\.md$'; Kdo = 'arch'; Popis = 'stav ARCH autora' }
    @{ Vzor = '^dev/evidence/'; Kdo = 'arch'; Popis = 'evidence REQ, BUG, GAP, SPEC (INDEX.md generují nástroje)' }
    @{ Vzor = '^dev/changelog/'; Kdo = 'dev'; Popis = 'úlomky změn' }
    @{ Vzor = '^dev/'; Kdo = 'dev'; Popis = 'ostatní pracovní soubory vývoje' }
    @{ Vzor = '^(README\.md|{{KONCEPT}}(/|$))'; Kdo = 'arch'; Popis = 'zdroj pravdy o obsahu a rozcestník' }
    @{ Vzor = '^{{CITACE}}(/|$)'; Kdo = 'arch'; Popis = 'citace autora' }
    @{ Vzor = '^{{ARCHITEKTURA}}(/|$)'; Kdo = 'arch'; Popis = 'architektura (návrh je práce ARCH)' }
    @{ Vzor = '.'; Kdo = 'dev'; Popis = 'kód, testy, build, konfigurace, CHANGELOG' }
)

function Get-Vlastnik {
    param([string] $Cesta)
    $normal = $Cesta -replace '\\', '/'
    foreach ($p in $pravidla) {
        if ($normal -match $p.Vzor) { return $p }
    }
    return @{ Kdo = 'dev'; Popis = 'kód, build, konfigurace a registry vývojáře' }
}

# --- seznam cest ----------------------------------------------------------
if ($Staged) {
    $vystup = & git -C $repoRoot diff --cached --name-only
    if ($LASTEXITCODE -ne 0) { throw 'Nelze přečíst git index.' }
    $Cesty = @($vystup | Where-Object { $_ })
}
if (-not $Cesty -or $Cesty.Count -eq 0) {
    Write-Host 'Nic ke kontrole.'
    exit 0
}

if ($Show) {
    foreach ($c in $Cesty) {
        $v = Get-Vlastnik $c
        '{0,-8} {1,-45} {2}' -f $v.Kdo, $c, $v.Popis
    }
    exit 0
}

# --- role -----------------------------------------------------------------
# Do $Role se nic nepřiřazuje: má ValidateSet a $null by skript shodil (BACKLOG 32).
$efektivniRole = $Role
$zdrojRole = 'parametr -Role'
if (-not $efektivniRole) {
    $zGitu = & git -C $repoRoot config --get rbad.role 2>$null
    if ($LASTEXITCODE -eq 0 -and $zGitu -in @('arch', 'dev', 'rev')) {
        $efektivniRole = $zGitu
        $zdrojRole = 'git -c rbad.role'
    }
}
# Role se neodvozuje: commitovat může i autor (přegenerování) a stal by se z něj omylem DEV.
# Identita platí jen výslovná.

# --- soubory, které nesmí do commitu nikdo ---------------------------------
# Identita klonu (R-005 N10): v commitu by ji další klon přečetl jako svou a převzal by prefix
# i pracovní větev. Nové číslo bez prefixu (R-005 N3): starý tvar smí mít jen záznam z HEAD, nebo
# převedený migrací; přidání do indexu z nového čísla starý záznam neudělá.
$zakazane = [Collections.Generic.List[string]]::new()
foreach ($c in $Cesty) {
    if ((Get-Vlastnik $c).Kdo -eq 'nikdo') {
        $zakazane.Add("$c — identita autora v klonu se necommituje (každý klon má svou); vyndej ji ze stage: git rm --cached -- $c")
    }
}
if ($Staged) {
    $maAutory = $null -ne (Get-RbadAutori -Root $repoRoot)
    if (-not $maAutory) {
        try { $maAutory = $null -ne (Get-RbadIdentita -Root $repoRoot) } catch { $maAutory = $true }
    }
    if ($maAutory) {
        $citaceCesta = if ('{{CITACE}}' -ne 'vypnuto') { '{{CITACE}}' } else { $null }
        $pridane = & git -C $repoRoot -c core.quotepath=false diff --cached --name-only --diff-filter=A
        if ($LASTEXITCODE -ne 0) { throw 'Nelze přečíst git index.' }
        $stare = $null
        foreach ($c in @($pridane | Where-Object { $_ })) {
            $x = ConvertFrom-RbadCestaCisla $c $citaceCesta
            if ($null -eq $x -or $x.Autor) { continue }
            if ($null -eq $stare) { $stare = Get-RbadCislaVGitu -Root $repoRoot -Citace $citaceCesta }
            if ($null -ne $stare -and -not $stare.Contains("$($x.Druh)|$($x.Id)")) {
                $zakazane.Add("$c — $($x.Text) je nové číslo bez prefixu autora; nové číslo nese prefix (např. $(Format-RbadCislo $x.Druh 'RL' 1)), bez prefixu zůstávají jen starší záznamy z commitu (HEAD) nebo převedené migrací")
            }
        }
    }
}

# --- vyhodnocení ----------------------------------------------------------
$vlastnici = @{}
foreach ($c in $Cesty) {
    $v = Get-Vlastnik $c
    if ($v.Kdo -eq 'nikdo') { continue }
    if (-not $vlastnici.ContainsKey($v.Kdo)) { $vlastnici[$v.Kdo] = [Collections.Generic.List[string]]::new() }
    $vlastnici[$v.Kdo].Add($c)
}
$bezSdilenych = @($vlastnici.Keys | Where-Object { $_ -ne 'sdilene' })

$problemy = [Collections.Generic.List[string]]::new()

if ($efektivniRole) {
    # Úroveň 2: role je známá, každý soubor jí musí patřit.
    foreach ($kdo in $bezSdilenych) {
        if ($kdo -eq $efektivniRole) { continue }
        foreach ($c in $vlastnici[$kdo]) {
            if ($kdo -eq 'rbad') { $problemy.Add("$c — generovaný; opravuje se v RBAD a vrací přegenerováním") }
            else { $problemy.Add("$c — vlastní $($kdo.ToUpperInvariant())") }
        }
    }
    if ($efektivniRole -eq 'rev' -and $vlastnici.ContainsKey('sdilene')) {
        foreach ($c in $vlastnici['sdilene']) { $problemy.Add("$c — revizor do zadání nepíše") }
    }
    $uvod = "Commituješ jako $($efektivniRole.ToUpperInvariant()) ($zdrojRole), ale ve stage jsou cizí soubory:"
}
elseif ($bezSdilenych.Count -gt 1) {
    # Úroveň 1: role neznámá, stage nesmí míchat vlastníky.
    foreach ($kdo in ($bezSdilenych | Sort-Object)) {
        $nazev = if ($kdo -eq 'rbad') { 'generované (RBAD)' } else { $kdo.ToUpperInvariant() }
        foreach ($c in $vlastnici[$kdo]) { $problemy.Add("$nazev — $c") }
    }
    $uvod = 'Stage míchá soubory různých vlastníků; nejspíš se přibalila práce druhého zapisovatele:'
}

if ($zakazane.Count -gt 0) {
    Write-Host ''
    Write-Host 'Ve stage jsou soubory, které do commitu nepatří u žádné role:' -ForegroundColor Red
    $zakazane | ForEach-Object { Write-Host "  ~ $_" }
    if ($problemy.Count -eq 0) {
        Write-Host ''
        Write-Host 'Výjimku lze potvrdit git commit --no-verify; patří do statusu i s důvodem.'
        exit 1
    }
}

if ($problemy.Count -eq 0) {
    $popis = if ($efektivniRole) { "role $($efektivniRole.ToUpperInvariant())" }
    elseif ($bezSdilenych.Count -eq 1) { "vlastník $($bezSdilenych[0])" }
    else { 'jen sdílené soubory' }
    Write-Host "Vlastnictví v pořádku: $($Cesty.Count) souborů, $popis."
    exit 0
}

Write-Host ''
Write-Host $uvod -ForegroundColor Red
$problemy | ForEach-Object { Write-Host "  ~ $_" }
Write-Host ''
Write-Host 'Commitni jen své soubory:  git commit -m … -- <tvoje cesty>'
Write-Host 'Cizí změny ve stage patří druhému zapisovateli — neodstraňuj je, ozvi se.'
Write-Host 'Je-li cizí jen zdánlivě, řekni roli výslovně:  git -c rbad.role=dev commit …'
Write-Host 'Výjimku lze potvrdit git commit --no-verify; patří do statusu i s důvodem.'
exit 1
