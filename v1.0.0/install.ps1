<#
.SYNOPSIS
Nainstaluje nebo aktualizuje procesní flow (RBAD) v cílovém projektu.

.DESCRIPTION
Režim install (výchozí) vytvoří v cílové složce generované procesní soubory a jednorázové
seed soubory. Režim -Update přegeneruje pouze procesní soubory podle aktuálního RBAD;
seed soubory, statusy, zadání ani záznamy sprintů se nedotkne.

Generované soubory nemá v projektu nikdo jako vlastníka – opravují se zde v RBAD
a do projektu se vrací přegenerováním.

Projekt může mít víc autorů (BACKLOG 60). Každý klon nese identitu autora v necommitovaném
dev/.rbad.local.json (prefix a pracovní větev); nová čísla nesou prefix autora. Klon bez identity
potřebuje -Prefix: instalace i -Update bez něj odmítnou a nic nezapíšou. Další autor se do
existujícího projektu přidá režimem -Autor.

.EXAMPLE
.\install.ps1 -Target C:\MyWork\_project\novy-projekt -Prefix RL -Popis 'Jedna věta o projektu.' `
  -Stack 'C# / .NET 9' -Build 'dotnet build' -Test 'dotnet test'

.EXAMPLE
.\install.ps1 -Target C:\MyWork\_project\novy-projekt -Update

.EXAMPLE
.\install.ps1 -Target C:\MyWork\_project\novy-projekt -Update -DevModel sonnet -DevEffort high

.EXAMPLE
.\install.ps1 -Target . -Autor -Prefix KK -Vetev feature/kk
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string] $Target,

    [switch] $Update,

    [string] $Projekt,
    [string] $Popis,
    [string] $Stack,
    [string] $Build,
    [string] $Test,
    # Zdroj pravdy o obsahu: složka, nebo jediný soubor. Bezpečný název bez oddělovačů a bez '..'.
    [ValidatePattern('^[A-Za-z0-9](?:[A-Za-z0-9._-]*[A-Za-z0-9])?$')]
    [string] $Koncept,

    # Zdroj pravdy o architektuře: soubor, nebo složka. Stejné omezení.
    [ValidatePattern('^[A-Za-z0-9](?:[A-Za-z0-9._-]*[A-Za-z0-9])?$')]
    [string] $Architektura,

    # Evidence citací autora. Je to vlastní evidence RBAD, ne část konceptu, proto se
    # konfiguruje zvlášť: když je -Koncept jediný soubor, nedá se do něj nic vnořit.
    # Hodnota 'vypnuto' evidenci nezaloží a nástroj citací se nenainstaluje.
    [ValidatePattern('^(vypnuto|[A-Za-z0-9](?:[A-Za-z0-9._/-]*[A-Za-z0-9])?)$')]
    [string] $Citace,

    # Zaniklo v 1.0.0: soubor otázek nahradily záznamy GAP a otázky Qn u textu. Parametr se ještě
    # přijme, aby staré skripty nespadly, ohlásí se a nic se s ním neudělá.
    [string] $Otazky,
    [string] $VetevVyvoj,
    [string] $VetevVydani,

    # Subagenti (.claude/agents/rbad-dev.md, rbad-rev.md): model a úsilí. DEV je slabší
    # kódovací model, REV jiný model než ARCH (BACKLOG 39.2, 39.3).
    [ValidatePattern('^[A-Za-z0-9._\[\]-]+$')] [string] $DevModel,
    [ValidateSet('low', 'medium', 'high', 'xhigh')] [string] $DevEffort,
    [ValidatePattern('^[A-Za-z0-9._\[\]-]+$')] [string] $RevModel,
    [ValidateSet('low', 'medium', 'high', 'xhigh')] [string] $RevEffort,

    # Cesty k revizorovi v pořadí, ve kterém je ARCH zkouší: codex, susceptor, subagent (výchozí
    # všechny tři v tomhle pořadí). Codex a susceptor jsou jiný dodavatel a dostanou kód projektu;
    # projekt, jehož kód ven nesmí, má jen 'subagent'.
    [string] $RevCesty,

    # Sprint je dávka zadání (BACKLOG 41). Po každém zadání běží jen dílčí ověření dotčené části,
    # plné jednou na konci sprintu. -TestDilci je vzor příkazu (konkrétní filtr nese zadání),
    # -TestPlny příkaz plného ověření; bez něj se bere -Test.
    [string] $TestDilci,
    [string] $TestPlny,
    # Strop počtu zadání ve sprintu a strop neúspěšných běhů plného ověření, než subagent eskaluje.
    [ValidatePattern('^[1-9]\d?$')] [string] $SprintMax,
    [ValidatePattern('^[1-9]\d?$')] [string] $KolOprav,

    # Prefix autora v tomhle klonu (BACKLOG 60): 2–4 velká písmena A-Z, např. RL. Nese ho každé nové
    # číslo. Povinný, dokud klon nemá identitu dev/.rbad.local.json; pak se jen ověří, že sedí.
    [string] $Prefix,

    # Pracovní větev autora do identity klonu; bez ní vývojová větev projektu (VETEV_VYVOJ).
    [string] $Vetev,

    # Nový autor v existujícím projektu: zapíše jen identitu, řádek do autori, stav ARCH a frontu
    # autora a nainstaluje hook. Generované soubory nepřepisuje.
    [switch] $Autor,

    [switch] $Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RBADVerze = '1.0.0'
# Skript žije v <repo>/vX.Y.Z/. Zdroje bere ze své složky, ale do projektu se propisuje kořen
# repozitáře – cesta uložená v projektu tak přežije vydání nové verze.
$RBADRoot = $PSScriptRoot
$RBADRepo = if ((Split-Path -Leaf $PSScriptRoot) -match '^v\d+\.\d+\.\d+$') {
    Split-Path -Parent $PSScriptRoot
}
else { $PSScriptRoot }
$Utf8 = [Text.UTF8Encoding]::new($false)
# Skripty se zapisují s BOM. Windows PowerShell 5.1 čte soubor bez BOM v systémové kódové
# stránce a diakritika mu rozbije parsování; pwsh 7 zvládne obojí. Markdown a JSON zůstávají
# bez BOM. Na otisky v manifestu to nemá vliv – hashuje se text, a ReadAllText BOM odstraní.
$Utf8Bom = [Text.UTF8Encoding]::new($true)

# Soubory, které RBAD vlastní a při -Update přepisuje.
$Generovane = @(
    'AGENTS.md',
    'dev/README.md',
    'dev/zadani/README.md',
    'dev/evidence/README.md',
    'dev/evidence/sablony/req.md',
    'dev/evidence/sablony/bug.md',
    'dev/evidence/sablony/gap.md',
    'dev/evidence/sablony/spec.md',
    'dev/revize/README.md',
    '.claude/agents/rbad-dev.md',
    '.claude/agents/rbad-rev.md',
    'tools/rbad-lib.ps1',
    'tools/new-sprint.ps1',
    'tools/close-sprint.ps1',
    'tools/check-dev.ps1',
    'tools/new-citace.ps1',
    'tools/new-zaznam.ps1',
    'tools/new-revize.ps1',
    'tools/get-otazky.ps1',
    'tools/set-stav.ps1',
    'tools/set-mereni.ps1',
    'tools/set-zadani.ps1',
    'tools/vydani.ps1',
    'tools/sync-zadani.ps1',
    'tools/sync-prehledy.ps1',
    'tools/check-vlastnictvi.ps1',
    'tools/install-hooks.ps1'
)

# Značka, za kterou v generovaném souboru začíná projektový obsah; ten se při -Update zachová.
$Marker = '<!-- RBAD:PROJEKTOVA-CAST'

# Seed soubory, jejichž *procesní hlavička* patří RBAD, zatímco data pod značkou patří projektu.
# Bez tohohle seznamu se procesní pravidla uvnitř seedu nikdy neaktualizovala: -Update seed
# vůbec neprocházel, takže změna pravidla v RBAD nedorazila do založených projektů, přestože
# manifest hlásil novou verzi (nález F08).
$SeedRizeneHlavicky = @(
    'CHANGELOG.md',
    'dev/zadani/FRONTA.md'
)

# Stav ARCH a fronta jsou na autora (BACKLOG 60): seed dev/agent-architekt.md a dev/zadani/FRONTA.md
# se v projektu zakládají jako dev/agent-architekt-<PREFIX>.md a dev/zadani/FRONTA-<PREFIX>.md.
# Řízenou hlavičku má fronta každého autora; starší fronta bez prefixu dál taky.
$VzorFronty = '^dev/zadani/FRONTA(-[A-Z]{2,4})?\.md$'

function Test-RizenaHlavicka {
    param([string] $Relative)
    return ($Relative -eq 'CHANGELOG.md') -or ($Relative -cmatch $VzorFronty)
}

function Get-SeedAutora {
    # Jméno seed souboru v projektu: stav ARCH a fronta dostanou prefix autora, ostatní beze změny.
    param([string] $Relative, [string] $PrefixAutora)
    if ($Relative -eq 'dev/agent-architekt.md') { return "dev/agent-architekt-$PrefixAutora.md" }
    if ($Relative -eq 'dev/zadani/FRONTA.md') { return "dev/zadani/FRONTA-$PrefixAutora.md" }
    return $Relative
}

function Get-TextHash {
    # Otisk se počítá z textu s normalizovanými konci řádků. Git na Windows s core.autocrlf
    # převádí při checkoutu LF na CRLF, takže čerstvý klon projektu měl jiný otisk u každého
    # generovaného souboru a -Update je všechny odmítl jako ručně změněné. Konec řádku není
    # obsahová změna.
    param([string] $Text)
    $bytes = $Utf8.GetBytes($Text.Replace("`r`n", "`n"))
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}

function Get-ProcesniHlava {
    param([string] $Text)
    $index = $Text.IndexOf($Marker)
    if ($index -lt 0) { return $Text }
    return $Text.Substring(0, $index)
}

function Expand-Placeholders {
    param([string] $Text, [hashtable] $Values)
    foreach ($key in $Values.Keys) {
        $Text = $Text.Replace('{{' + $key + '}}', [string] $Values[$key])
    }
    if ($Text -match '\{\{([A-Z_]+)\}\}') {
        throw "Nevyplněný zástupný symbol {{$($Matches[1])}} – doplň ho do install.ps1."
    }
    return $Text
}

function Assert-InsideTarget {
    # Lexikální kontrola sama nestačí: '<cíl>/dev' může vypadat jako vnitřní cesta a přitom být
    # junction mířící jinam. Proto se navíc ověří, že žádná existující složka na cestě od hranice
    # dolů není reparse point. Cíl samotný odkaz být smí – tam uživatel ukázal vědomě.
    param([string] $Path)
    $full = [IO.Path]::GetFullPath($Path)
    $hranice = $script:targetRootFyzicky
    if (-not $hranice.EndsWith([IO.Path]::DirectorySeparatorChar)) {
        $hranice += [IO.Path]::DirectorySeparatorChar
    }
    if (-not $full.StartsWith($hranice, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Cesta míří mimo cílovou složku: $full"
    }

    $probe = Split-Path -Parent $full
    while ($probe -and $probe.Length -ge $hranice.Length) {
        $item = Get-Item -LiteralPath $probe -Force -ErrorAction SilentlyContinue
        if ($null -ne $item -and -not [string]::IsNullOrEmpty($item.LinkType)) {
            throw ("Cesta vede přes odkaz ($($item.LinkType)) a zapisovalo by se mimo cíl: $probe → " +
                "$($item.Target -join ', '). Odstraň odkaz, nebo instaluj přímo do skutečné složky.")
        }
        $probe = Split-Path -Parent $probe
    }
    return $full
}

function Write-TextFile {
    param([string] $Path, [string] $Text)
    $Path = Assert-InsideTarget $Path
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    $kodovani = if ([IO.Path]::GetExtension($Path) -eq '.ps1') { $Utf8Bom } else { $Utf8 }
    [IO.File]::WriteAllText($Path, $Text.Replace("`r`n", "`n"), $kodovani)
}

# --- transakční zápis -----------------------------------------------------
# Postupný WriteAllText přes víc souborů není transakce: když pozdější soubor selže, dřívější
# už mají novou podobu, manifest pořád starou, a další běh označí vlastní předchozí zápis za
# ruční změnu (nález F02). Proto: celý plán se připraví v paměti, žurnál se zapíše před prvním
# dotykem a každý soubor se nahradí atomicky se zálohou.

function Invoke-SOpakovanim {
    param([Parameter(Mandatory)] [scriptblock] $Telo, [int] $Pokusu = 12)
    for ($i = 1; $i -le $Pokusu; $i++) {
        try { return & $Telo }
        catch [IO.IOException] {
            if ($i -eq $Pokusu) { throw }
            Start-Sleep -Milliseconds (30 * $i)
        }
        catch [UnauthorizedAccessException] {
            if ($i -eq $Pokusu) { throw }
            Start-Sleep -Milliseconds (30 * $i)
        }
    }
}

function Set-FileAtomic {
    param([string] $Path, [string] $Text)
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    $kodovani = if ([IO.Path]::GetExtension($Path) -eq '.ps1') { $Utf8Bom } else { $Utf8 }
    $tmp = "$Path.rbad-tmp"
    [IO.File]::WriteAllText($tmp, $Text.Replace("`r`n", "`n"), $kodovani)
    # Na Windows drží soubor krátce i antivir nebo indexer; bez opakování z toho je
    # náhodné selhání, které vypadá jako kolize mezi session, ale žádná není.
    Invoke-SOpakovanim {
        if (Test-Path -LiteralPath $Path -PathType Leaf) {
            [IO.File]::Replace($tmp, $Path, "$Path.rbad-bak", $true)
        }
        else {
            [IO.File]::Move($tmp, $Path)
        }
    }
}

function Get-PolozkaPole {
    # Žurnál může přijít jako hashtable z tohoto běhu, nebo jako objekt načtený z JSON
    # staršího běhu, kterému dané pole úplně chybí. Obojí musí projít pod StrictMode.
    param($Polozka, [string] $Nazev)
    if ($Polozka -is [hashtable]) {
        if ($Polozka.ContainsKey($Nazev)) { return $Polozka[$Nazev] }
        return $null
    }
    if ($Polozka.PSObject.Properties.Name -contains $Nazev) { return $Polozka.$Nazev }
    return $null
}

function Restore-FromJournal {
    param([object[]] $Polozky, [string] $Duvod)
    $selhalo = [Collections.Generic.List[string]]::new()
    # Pozpátku: kdyby se někde vytvořila složka, ruší se v opačném pořadí než vznikala.
    for ($i = $Polozky.Count - 1; $i -ge 0; $i--) {
        $polozka = $Polozky[$i]
        $cesta = [string] (Get-PolozkaPole $polozka 'cesta')
        $presunutoZ = [string] (Get-PolozkaPole $polozka 'presunutoZ')
        $bak = "$cesta.rbad-bak"
        $tmp = "$cesta.rbad-tmp"
        try {
            if (Test-Path -LiteralPath $tmp -PathType Leaf) { Remove-Item -LiteralPath $tmp -Force }
            if (Get-PolozkaPole $polozka 'smazano') {
                # Smazání se dělalo přesunem do .rbad-bak, takže návrat je přesun zpátky.
                if (Test-Path -LiteralPath $bak -PathType Leaf) {
                    if (Test-Path -LiteralPath $cesta -PathType Leaf) { Remove-Item -LiteralPath $cesta -Force }
                    [IO.File]::Move($bak, $cesta)
                }
            }
            elseif (-not [string]::IsNullOrEmpty($presunutoZ)) {
                # Přejmenování se vrací přesunem zpátky, ne obnovou ze zálohy.
                if (Test-Path -LiteralPath $cesta -PathType Leaf) {
                    if (Test-Path -LiteralPath $presunutoZ -PathType Leaf) {
                        Remove-Item -LiteralPath $presunutoZ -Force
                    }
                    [IO.File]::Move($cesta, $presunutoZ)
                }
            }
            elseif (Get-PolozkaPole $polozka 'existoval') {
                if (Test-Path -LiteralPath $bak -PathType Leaf) {
                    # Ne Replace se zálohou $null – ta se ve Windows PowerShellu předá jako
                    # prázdný řetězec a volání selže. Smazat a přesunout projde v obou runtimes.
                    if (Test-Path -LiteralPath $cesta -PathType Leaf) {
                        Remove-Item -LiteralPath $cesta -Force
                    }
                    [IO.File]::Move($bak, $cesta)
                }
            }
            elseif (Test-Path -LiteralPath $cesta -PathType Leaf) {
                Remove-Item -LiteralPath $cesta -Force
            }
        }
        catch {
            $selhalo.Add("$cesta — $($_.Exception.Message)")
        }
    }
    if ($selhalo.Count -gt 0) {
        Write-Warning "Obnova po ${Duvod}: nepodařilo se vrátit $($selhalo.Count) souborů."
        $selhalo | ForEach-Object { Write-Warning "  ! $_" }
    }
    return $selhalo.Count -eq 0
}

function Remove-JournalArtifacts {
    param([object[]] $Polozky, [string] $ZurnalPath)
    foreach ($polozka in $Polozky) {
        foreach ($pripona in @('.rbad-bak', '.rbad-tmp')) {
            $x = [string] (Get-PolozkaPole $polozka 'cesta') + $pripona
            if (Test-Path -LiteralPath $x -PathType Leaf) {
                Remove-Item -LiteralPath $x -Force -ErrorAction SilentlyContinue
            }
        }
    }
    foreach ($x in @($ZurnalPath, "$ZurnalPath.rbad-tmp", "$ZurnalPath.rbad-bak")) {
        if (Test-Path -LiteralPath $x -PathType Leaf) {
            Remove-Item -LiteralPath $x -Force -ErrorAction SilentlyContinue
        }
    }
}

function Set-JournalDokonceno {
    # Transakce je hotová, ještě než se začnou mazat zálohy: bez trvalé značky by přerušení mezi
    # smazáním záloh a smazáním žurnálu vypadalo jako nedokončená operace a obnova by smazala nové
    # soubory, aniž by měla zálohy, ze kterých vrátit staré (R-003 N1). Značka se zapisuje atomicky
    # (nový soubor a výměna), takže žurnál je vždy celý starý, nebo celý nový.
    param([System.Collections.Specialized.OrderedDictionary] $Zurnal, [string] $ZurnalPath)
    $Zurnal['stav'] = 'dokonceno'
    $tmp = "$ZurnalPath.rbad-tmp"
    [IO.File]::WriteAllText($tmp, (($Zurnal | ConvertTo-Json -Depth 5) + "`n").Replace("`r`n", "`n"), $Utf8)
    Invoke-SOpakovanim { [IO.File]::Replace($tmp, $ZurnalPath, "$ZurnalPath.rbad-bak", $true) }
    if (Test-Path -LiteralPath "$ZurnalPath.rbad-bak" -PathType Leaf) {
        Remove-Item -LiteralPath "$ZurnalPath.rbad-bak" -Force -ErrorAction SilentlyContinue
    }
}

function Read-Utf8 {
    # Manifest a žurnál se zapisují jako UTF-8 bez BOM. Get-Content bez -Encoding je ve Windows
    # PowerShellu 5.1 čte v systémové kódové stránce a diakritiku poškodí (R-003 N10).
    param([string] $Path)
    return [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)
}

$targetRoot = [IO.Path]::GetFullPath($Target)
# Procesní knihovna RBAD (tvary čísel, git, hook, čas); funkce instalátoru výš ji nepotřebují.
. (Join-Path $RBADRoot 'generovane/tools/rbad-lib.ps1')

# --- prefix autora (BACKLOG 60) -------------------------------------------
# Kontroluje se dřív, než se cokoli založí: bez identity klonu a bez -Prefix by projekt nedostal
# autora a první nástroj, který vytváří číslo, by selhal. Nové číslo bez prefixu nevznikne nikdy.
$identitaRel = 'dev/.rbad.local.json'
$navodAutora = 'install.ps1 -Target . -Autor -Prefix XX -Vetev <větev>'
if (-not [string]::IsNullOrWhiteSpace($Prefix)) {
    $Prefix = $Prefix.Trim()
    if ($Prefix -cnotmatch '^[A-Z]{2,4}$') {
        throw "-Prefix '$Prefix' není platný prefix autora: 2–4 velká písmena A-Z (například RL). Nic se nezapsalo."
    }
}
elseif (-not (Test-Path -LiteralPath (Join-Path $targetRoot $identitaRel) -PathType Leaf)) {
    throw ("Chybí prefix autora: klon nemá identitu $identitaRel a nové číslo bez prefixu nevznikne. " +
        'Zadej ho (2–4 velká písmena A-Z, například RL): install.ps1 -Target <cíl> -Prefix XX [-Vetev <větev>], ' +
        "s -Update stejně. Další autor existujícího projektu: $navodAutora. Nic se nezapsalo.")
}

if (-not (Test-Path -LiteralPath $targetRoot -PathType Container)) {
    if ($Update) { throw "Cílová složka neexistuje: $targetRoot" }
    if ($PSCmdlet.ShouldProcess($targetRoot, 'Vytvořit cílovou složku')) {
        New-Item -ItemType Directory -Path $targetRoot -Force | Out-Null
    }
}

# Hranicí je fyzická cesta cíle. Když je cíl sám odkaz, rozluskne se – uživatel na něj ukázal
# vědomě. Odkazy uvnitř cíle se pak odmítají proti téhle rozluštěné hranici.
$targetRootFyzicky = $targetRoot
$cilItem = Get-Item -LiteralPath $targetRoot -Force -ErrorAction SilentlyContinue
if ($null -ne $cilItem -and -not [string]::IsNullOrEmpty($cilItem.LinkType)) {
    $skutecny = @($cilItem.Target)[0]
    if (-not [string]::IsNullOrWhiteSpace($skutecny)) {
        $targetRootFyzicky = [IO.Path]::GetFullPath($skutecny)
        Write-Warning "Cíl je odkaz ($($cilItem.LinkType)); hranicí je $targetRootFyzicky."
    }
}
foreach ($vlastni in @($RBADRoot, $RBADRepo)) {
    if ([IO.Path]::GetFullPath($vlastni) -eq $targetRoot) {
        throw 'RBAD nelze instalovat sám do sebe.'
    }
}

$manifestPath = Join-Path $targetRoot 'dev/.rbad.json'
$zurnalPath = Join-Path $targetRoot 'dev/.rbad-journal.json'

# Přerušená operace se pozná podle žurnálu a vrátí se dřív, než se cokoli dalšího udělá.
# Bez toho by další běh viděl napůl zapsané soubory a označil je za ruční změnu.
if (Test-Path -LiteralPath $zurnalPath -PathType Leaf) {
    $stary = Read-Utf8 $zurnalPath | ConvertFrom-Json
    if ((Get-PolozkaPole $stary 'stav') -eq 'dokonceno') {
        # Všechny soubory už mají novou podobu; přerušil se jen úklid záloh. Vracet se nic nesmí.
        Write-Warning "Předchozí operace ($($stary.operace), v$($stary.verze), $($stary.zahajeno)) byla dokončená, přerušil se jen úklid záloh."
        Remove-JournalArtifacts @($stary.polozky) $zurnalPath
        Write-Host 'Zálohy a žurnál uklizeny, pokračuji.'
        Write-Host ''
    }
    else {
        Write-Warning "Předchozí operace ($($stary.operace), v$($stary.verze), $($stary.zahajeno)) skončila přerušená."
        Write-Host 'Vracím projekt do stavu před ní…'
        $ok = Restore-FromJournal @($stary.polozky) 'přerušené operaci'
        if (-not $ok) {
            throw 'Obnovu přerušené operace se nepodařilo dokončit. Zálohy *.rbad-bak zůstaly; zkontroluj soubory výš a spusť znovu.'
        }
        Remove-JournalArtifacts @($stary.polozky) $zurnalPath
        Write-Host 'Hotovo, pokračuji.'
        Write-Host ''
    }
}

$manifestExists = Test-Path -LiteralPath $manifestPath -PathType Leaf

if ($Autor -and $Update) {
    throw '-Autor přidává autora a generované soubory nepřepisuje; s -Update se nekombinuje. Spusť je zvlášť.'
}
if ($Autor -and -not $manifestExists) {
    throw "-Autor přidává autora do projektu, který už RBAD má, ale $manifestPath chybí. Nový projekt založ bez -Autor (s -Prefix)."
}
if ($Update -and -not $manifestExists) {
    throw "V projektu není manifest $manifestPath – nejdřív spusť install bez -Update."
}
if (-not $Update -and -not $Autor -and $manifestExists -and -not $Force) {
    throw "Projekt už RBAD má (dev/.rbad.json). Použij -Update, -Force pro čistou reinstalaci, nebo další autor: $navodAutora."
}

# Hodnoty: z manifestu (při -Update), přepsané tím, co bylo zadáno na příkazové řádce.
$values = @{}
# Co už projekt jednou dostal, se neodvozuje znovu: jinak by -Update přepsal uloženou
# konfiguraci odhadem z aktuálního stavu složek.
$zManifestu = [Collections.Generic.HashSet[string]]::new()
if ($manifestExists) {
    $manifest = Read-Utf8 $manifestPath | ConvertFrom-Json
    foreach ($property in $manifest.hodnoty.PSObject.Properties) {
        $values[$property.Name] = $property.Value
        $null = $zManifestu.Add($property.Name)
    }
}
else {
    $manifest = $null
}

$defaults = @{
    PROJEKT      = Split-Path -Leaf $targetRoot
    POPIS        = 'Doplň jednu až tři věty o tom, co projekt je.'
    STACK        = 'doplň technologie'
    BUILD        = 'doplň příkaz stavby'
    TEST         = 'doplň příkaz testů'
    KONCEPT      = 'koncept'
    ARCHITEKTURA = 'ARCHITEKTURA.md'
    CITACE       = 'koncept/citace'
    VETEV_VYVOJ  = 'dev'
    VETEV_VYDANI = 'main'
    DEV_MODEL    = 'sonnet'
    DEV_EFFORT   = 'medium'
    REV_MODEL    = 'fable'
    REV_EFFORT   = 'high'
    REV_CESTY    = 'codex,susceptor,subagent'
    TEST_DILCI   = 'doplň příkaz dílčího ověření dotčené části'
    SPRINT_MAX   = '5'
    KOL_OPRAV    = '3'
}
foreach ($key in $defaults.Keys) {
    if (-not $values.ContainsKey($key)) { $values[$key] = $defaults[$key] }
}

$overrides = @{
    PROJEKT      = $Projekt
    POPIS        = $Popis
    STACK        = $Stack
    BUILD        = $Build
    TEST         = $Test
    KONCEPT      = $Koncept
    ARCHITEKTURA = $Architektura
    CITACE       = $Citace
    VETEV_VYVOJ  = $VetevVyvoj
    VETEV_VYDANI = $VetevVydani
    DEV_MODEL    = $DevModel
    DEV_EFFORT   = $DevEffort
    REV_MODEL    = $RevModel
    REV_EFFORT   = $RevEffort
    TEST_DILCI   = $TestDilci
    TEST_PLNY    = $TestPlny
    SPRINT_MAX   = $SprintMax
    KOL_OPRAV    = $KolOprav
}
foreach ($key in $overrides.Keys) {
    if (-not [string]::IsNullOrWhiteSpace($overrides[$key])) { $values[$key] = $overrides[$key].Trim() }
}
# Plné ověření na konci sprintu (BACKLOG 41). Projekt, který ho zvlášť nenastavil — typicky
# instalace starší než tahle hodnota — bere příkaz testů, který už má.
if (-not $values.ContainsKey('TEST_PLNY') -or [string]::IsNullOrWhiteSpace($values['TEST_PLNY'])) {
    $values['TEST_PLNY'] = $values['TEST']
}

# --- identita autora a seznam autorů (BACKLOG 60) -------------------------
# Identita klonu je necommitovaný dev/.rbad.local.json: prefix autora a jeho pracovní větev. Sdílený
# manifest vede autory v poli autori; první autor projektu je vlastník. Prefix, který v autori už je,
# patří jinému autorovi, pokud to není tenhle klon (identita se stejným prefixem).
$identitaCesta = Join-Path $targetRoot $identitaRel
$staraIdentita = $null
if (Test-Path -LiteralPath $identitaCesta -PathType Leaf) {
    try { $staraIdentita = Read-Utf8 $identitaCesta | ConvertFrom-Json }
    catch { $staraIdentita = $null }
}
$prefixKlonu = ''
$vetevKlonu = ''
if ($null -ne $staraIdentita) {
    if ($staraIdentita.PSObject.Properties.Name -contains 'prefix') { $prefixKlonu = ([string] $staraIdentita.prefix).Trim() }
    if ($staraIdentita.PSObject.Properties.Name -contains 'vetev') { $vetevKlonu = ([string] $staraIdentita.vetev).Trim() }
}
if ($prefixKlonu -cnotmatch '^[A-Z]{2,4}$') { $prefixKlonu = '' }
if (-not [string]::IsNullOrWhiteSpace($Prefix)) {
    if ($prefixKlonu -and $prefixKlonu -cne $Prefix) {
        throw ("Klon už má identitu autora $prefixKlonu ($identitaRel); prefix se v klonu nemění a -Prefix $Prefix nesedí. " +
            'Nic se nezapsalo.')
    }
    $prefixAutora = $Prefix
}
elseif ($prefixKlonu) { $prefixAutora = $prefixKlonu }
else {
    throw "Identita autora $identitaRel nemá platný prefix (2–4 velká písmena A-Z). Zadej ho: -Prefix XX. Nic se nezapsalo."
}
$vetevZadana = -not [string]::IsNullOrWhiteSpace($Vetev)
$vetevAutora = if ($vetevZadana) { $Vetev.Trim() } elseif ($vetevKlonu) { $vetevKlonu } else { [string] $values['VETEV_VYVOJ'] }
# Platná identita se nepřepisuje, jen když se mění pracovní větev; prázdná větev v ní znamená
# vývojovou větev projektu a zůstane tak. Větev se porovnává ordinálně: git rozlišuje feature/kk
# a Feature/KK (R-005 N6).
$novaIdentita = $null
if (-not $prefixKlonu -or ($vetevZadana -and $vetevAutora -cne $vetevKlonu)) {
    # Jméno větve ověří git: neplatné by nešlo vybrat ani pushnout a kontrola větve by nikdy neprošla.
    if (-not (Test-RbadJmenoVetve $vetevAutora)) {
        throw ("Pracovní větev '$vetevAutora' není platné jméno větve gitu (git check-ref-format --branch). " +
            'Zadej jiné: -Vetev <větev>. Nic se nezapsalo.')
    }
    $novaIdentita = ([ordered]@{ prefix = $prefixAutora; vetev = $vetevAutora } | ConvertTo-Json) + "`n"
}

$autoriSeznam = [Collections.Generic.List[object]]::new()
if ($null -ne $manifest -and $manifest.PSObject.Properties.Name -contains 'autori' -and $null -ne $manifest.autori) {
    foreach ($a in @($manifest.autori)) {
        $autoriSeznam.Add([ordered]@{ prefix = [string] $a.prefix; vlastnik = ($a.vlastnik -eq $true) })
    }
}
$obsazeny = @($autoriSeznam | Where-Object { $_.prefix -ceq $prefixAutora }).Count -gt 0
# Obsazený prefix přijme jen klon, který už má identitu se stejným prefixem (tam se jen doplní chybějící
# soubory). -Force to nepřebije: dva klony se stejným prefixem by vyrobily stejná čísla a sdílený
# manifest by to nepoznal, protože prefix v něm je jen jednou (R-005 N2).
if ($obsazeny -and $prefixKlonu -cne $prefixAutora) {
    throw ("Prefix $prefixAutora už v projektu má jiný autor (autori v dev/.rbad.json); dva klony se stejným prefixem " +
        'by vyrobily stejná čísla. Zvol jiný prefix (2–4 velká písmena A-Z). Nic se nezapsalo.')
}
if ($Autor -and $autoriSeznam.Count -eq 0) {
    throw ('Projekt ještě nevede autory (pole autori v dev/.rbad.json); -Autor přidává dalšího autora k vlastníkovi. ' +
        'Vlastník nejdřív spustí install.ps1 -Target . -Update -Prefix XX. Nic se nezapsalo.')
}
$autorPridan = -not $obsazeny
if ($autorPridan) {
    $autoriSeznam.Add([ordered]@{ prefix = $prefixAutora; vlastnik = ($autoriSeznam.Count -eq 0) })
}

# Cesty k revizorovi (spec 5.12, 6): pořadí určuje autor; cesta, kterou projekt nemá, se nepoužije.
if (-not [string]::IsNullOrWhiteSpace($RevCesty)) {
    $cesty = @($RevCesty -split '[,;\s]+' | Where-Object { $_ } | ForEach-Object { $_.Trim().ToLowerInvariant() })
    $nezname = @($cesty | Where-Object { $_ -notin @('codex', 'susceptor', 'subagent') })
    if ($nezname.Count -gt 0) { throw "-RevCesty zná jen codex, susceptor a subagent; neznámé: $($nezname -join ', ')." }
    if (@($cesty | Select-Object -Unique).Count -ne $cesty.Count) { throw "-RevCesty uvádí některou cestu víckrát: $($cesty -join ', ')." }
    if ($cesty.Count -eq 0) { throw '-RevCesty musí uvést aspoň jednu cestu (codex, susceptor, subagent).' }
    $values['REV_CESTY'] = $cesty -join ','
}

# Revizor s modelem, který kód psal, potvrdí vlastní předpoklady (spec 5.12). Výslovně zadanou
# shodu instalátor odmítne; shodu, kterou projekt už v manifestu má, jen ohlásí, ať -Update nespadne.
if ([string] $values['REV_MODEL'] -eq [string] $values['DEV_MODEL']) {
    $vyslovne = $PSBoundParameters.ContainsKey('RevModel') -or $PSBoundParameters.ContainsKey('DevModel')
    if ($vyslovne -and -not $Force) {
        throw ("-RevModel je stejný jako -DevModel ($($values['DEV_MODEL'])): revizor by četl kód s představou toho, kdo ho psal. " +
            'Zvol jiný model, nebo shodu potvrď -Force.')
    }
    Write-Warning "Subagent rbad-rev má stejný model jako rbad-dev ($($values['DEV_MODEL'])); revize cestou subagent bude 'stejný model'."
}

# Do 1.0.0 byla evidence citací jediný soubor (…/citace-autora.md). Od 1.0.0 je to složka
# malých souborů C-NNN.md; uložená cesta se převede na složku vedle starého souboru a starý
# soubor rozseká migrace níž (BACKLOG 38.5).
$staraCitace = $null
if ($values['CITACE'] -ne 'vypnuto' -and $values['CITACE'] -match '\.md$') {
    $staraCitace = $values['CITACE']
    $rodic = Split-Path -Parent $staraCitace
    $values['CITACE'] = if ([string]::IsNullOrEmpty($rodic)) { 'citace' } else { ($rodic -replace '\\', '/') + '/citace' }
}

if ($PSBoundParameters.ContainsKey('Otazky')) {
    Write-Warning ('Parametr -Otazky v RBAD 1.0.0 zanikl a nic se s ním nedělá: otevřené otázky jsou záznamy GAP ' +
        'v dev/evidence/gap/ a otázky Qn u textu záznamu (tools/get-otazky.ps1). Starý soubor otázek převede -Update.')
}

# Koncept může být jediný soubor; do souboru se nedá nic vnořit, takže evidence citací
# se v tom případě zakládá vedle něj v kořeni (nález F06). Výslovně zadané -Citace má přednost.
# Soubor otázek (dřív -Otazky) od 1.0.0 nevzniká; nahradily ho záznamy GAP.
#
# Koncept je „obsazený“ (cizí, RBAD do něj nic nezakládá), když je to soubor, nebo složka se soubory
# přímo v ní. Složka jen s podsložkami — typicky `podklady/` s původními dokumenty připravenými
# předem — je pořád koncept, který si RBAD zakládá (BACKLOG 43).
$konceptCesta = Join-Path $targetRoot $values['KONCEPT']
$konceptObsazen = (Test-Path -LiteralPath $konceptCesta -PathType Leaf) -or
    ((Test-Path -LiteralPath $konceptCesta -PathType Container) -and
     @(Get-ChildItem -LiteralPath $konceptCesta -File -Force).Count -gt 0)
$konceptJeSoubor = [IO.Path]::HasExtension($values['KONCEPT'])
foreach ($dvojice in @(, @('CITACE', 'citace'))) {
    $klic = $dvojice[0]
    $jmeno = $dvojice[1]
    $zadano = $Citace
    if (-not [string]::IsNullOrWhiteSpace($zadano)) { continue }
    if ($zManifestu.Contains($klic)) { continue }
    # Projekt z doby před 0.13.0 cestu k citacím v manifestu nemá, ale starý soubor v konceptu
    # (nebo vedle konceptu-souboru) ano. Ten se najde a rozdělí do složky vedle něj.
    if ($klic -eq 'CITACE' -and $null -eq $staraCitace) {
        $kandidat = if ($konceptJeSoubor) { 'citace-autora.md' } else { $values['KONCEPT'] + '/citace-autora.md' }
        if (Test-Path -LiteralPath (Join-Path $targetRoot $kandidat) -PathType Leaf) {
            $staraCitace = $kandidat
            $values['CITACE'] = if ($konceptJeSoubor) { 'citace' } else { $values['KONCEPT'] + '/citace' }
            continue
        }
    }
    # Existující evidence má přednost před odhadem. Projekt založený před 0.13.0 ji má
    # uvnitř svého konceptu a manifest o ní nic neví; kdyby se odvodila do kořene, nástroj
    # citací by po migraci hledal soubor, který neexistuje.
    $uvnitr = $values['KONCEPT'] + '/' + $jmeno
    if (-not $konceptJeSoubor -and (Test-Path -LiteralPath (Join-Path $targetRoot $uvnitr))) {
        $values[$klic] = $uvnitr
    }
    # Do cizího konceptu se nesype: když si ho RBAD nezakládá (je to soubor, nebo už
    # v něm něco je), jdou nové registry do kořene projektu.
    elseif ($konceptJeSoubor -or $konceptObsazen) { $values[$klic] = $jmeno }
    elseif ($values[$klic] -like 'koncept/*') {
        $values[$klic] = $values['KONCEPT'] + $values[$klic].Substring('koncept'.Length)
    }
}
foreach ($klic in @('CITACE')) {
    if ($values[$klic] -eq 'vypnuto') { continue }
    $null = Assert-InsideTarget (Join-Path $targetRoot $values[$klic])
    if ($konceptJeSoubor -and $values[$klic] -like ($values['KONCEPT'] + '/*')) {
        throw ("Koncept $($values['KONCEPT']) je soubor, ale -$klic míří dovnitř něj: " +
            "$($values[$klic]). Zadej cestu vedle konceptu, nebo 'vypnuto'.")
    }
}

$values['RBAD_VERZE'] = $RBADVerze
$values['RBAD_CESTA'] = $RBADRepo
$values['DATUM'] = Format-RbadCas 'yyyy-MM-dd'

# --- verze projektu vs. verze této složky ---------------------------------
# Instalace si drží svoji verzi v manifestu; přechod na jinou je vědomá migrace,
# ne vedlejší efekt toho, ze které složky se skript náhodou spustil.
$migrace = $null
if ($null -ne $manifest -and $manifest.PSObject.Properties.Name -contains 'verze') {
    $vProjektu = [string] $manifest.verze
    if ($vProjektu -ne $RBADVerze) {
        $stara = $null
        $nova = $null
        $lzePorovnat = [version]::TryParse($vProjektu, [ref] $stara) -and
            [version]::TryParse($RBADVerze, [ref] $nova)
        if ($lzePorovnat -and $nova -lt $stara -and -not $Force) {
            throw ("Projekt má RBAD v$vProjektu, tahle složka je v$RBADVerze – to by byl downgrade. " +
                "Spusť install.ps1 z v$vProjektu nebo vyšší, nebo vynuť -Force.")
        }
        $migrace = "$vProjektu → $RBADVerze"
    }
}

$hlavicky = @{}
if ($null -ne $manifest -and $manifest.PSObject.Properties.Name -contains 'hlavicky') {
    foreach ($property in $manifest.hlavicky.PSObject.Properties) {
        $hlavicky[$property.Name] = $property.Value
    }
}

$hashes = @{}
if ($null -ne $manifest -and $manifest.PSObject.Properties.Name -contains 'generovane') {
    foreach ($property in $manifest.generovane.PSObject.Properties) {
        $hashes[$property.Name] = $property.Value
    }
}

# Dřívější otisky, které RBAD pro tenhle projekt vygeneroval (BACKLOG 31). Soubor, jehož
# obsah sedí na kterýkoli z nich, je zastaralá podoba z dřívější verze — typicky obnovená
# z gitu — ne ruční úprava, a přepíše se bez -Force. Otisky šablon starých verzí se přepočítat
# nedají (hlavička nese datum a hodnoty projektu), proto si je manifest pamatuje sám.
$MaxPredchozich = 20
$predchozi = @{ generovane = @{}; hlavicky = @{} }
if ($null -ne $manifest -and $manifest.PSObject.Properties.Name -contains 'predchozi') {
    foreach ($druh in @('generovane', 'hlavicky')) {
        if (-not ($manifest.predchozi.PSObject.Properties.Name -contains $druh)) { continue }
        foreach ($property in $manifest.predchozi.$druh.PSObject.Properties) {
            $predchozi[$druh][$property.Name] = [Collections.Generic.List[string]]::new([string[]] @($property.Value))
        }
    }
}

function Test-Predchozi {
    param([string] $Druh, [string] $Relative, [string] $Otisk)
    return $predchozi[$Druh].ContainsKey($Relative) -and $predchozi[$Druh][$Relative].Contains($Otisk)
}

function Add-Predchozi {
    # Zapamatuje si otisk, který se právě nahrazuje novým.
    param([string] $Druh, [string] $Relative, [string] $Stary, [string] $Novy)
    if ([string]::IsNullOrEmpty($Stary) -or $Stary -eq $Novy) { return }
    if (-not $predchozi[$Druh].ContainsKey($Relative)) {
        $predchozi[$Druh][$Relative] = [Collections.Generic.List[string]]::new()
    }
    $seznam = $predchozi[$Druh][$Relative]
    if ($seznam.Contains($Stary)) { $null = $seznam.Remove($Stary) }
    $seznam.Add($Stary)
    while ($seznam.Count -gt $MaxPredchozich) { $seznam.RemoveAt(0) }
}

$zapsano = [Collections.Generic.List[string]]::new()
$obnoveno = [Collections.Generic.List[string]]::new()
$preskoceno = [Collections.Generic.List[string]]::new()
$zachovano = [Collections.Generic.List[string]]::new()
$zastarale = [Collections.Generic.List[string]]::new()

# --- generované soubory ---------------------------------------------------
# Nejdřív preflight nad všemi: jediný konflikt zastaví celou dávku ještě před
# prvním zápisem, aby manifest nehlásil verzi, kterou projekt ve skutečnosti nemá.
$plan = [Collections.Generic.List[hashtable]]::new()
$konflikty = [Collections.Generic.List[string]]::new()

if ($values['CITACE'] -eq 'vypnuto') {
    $Generovane = @($Generovane | Where-Object { $_ -ne 'tools/new-citace.ps1' })
}

# Nový autor (-Autor) generované soubory nepřepisuje: má je z klonu projektu.
foreach ($relative in @(if (-not $Autor) { $Generovane })) {
    $source = Join-Path $RBADRoot (Join-Path 'generovane' $relative)
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { throw "Chybí zdroj RBAD: $source" }

    $rendered = Expand-Placeholders ([IO.File]::ReadAllText($source)) $values
    $destination = Assert-InsideTarget (Join-Path $targetRoot $relative)
    $existing = if (Test-Path -LiteralPath $destination -PathType Leaf) { [IO.File]::ReadAllText($destination) } else { $null }

    if ($null -ne $existing -and -not $Force) {
        $known = if ($hashes.ContainsKey($relative)) { $hashes[$relative] } else { $null }
        $current = Get-TextHash (Get-ProcesniHlava $existing)
        if ($null -eq $known) {
            $konflikty.Add("$relative — soubor už existuje a RBAD ho neeviduje")
            continue
        }
        if ($current -ne $known) {
            if (Test-Predchozi 'generovane' $relative $current) {
                $obnoveno.Add("$relative — měl podobu z dřívější verze RBAD (ne ruční úprava), přepisuje se")
            }
            else {
                $konflikty.Add("$relative — byl v projektu ručně změněn")
                continue
            }
        }
    }

    # Projektový obsah za značkou se zachová.
    if ($null -ne $existing -and $rendered.Contains($Marker) -and $existing.Contains($Marker)) {
        $rendered = (Get-ProcesniHlava $rendered) + $existing.Substring($existing.IndexOf($Marker))
    }
    elseif ($Force -and $null -ne $existing -and $rendered.Contains($Marker) -and
        -not $existing.Contains($Marker) -and -not $hashes.ContainsKey($relative)) {
        # Adopce cizího souboru: bez značky nevíme, co je čí, ale zahodit cizí text
        # jen proto, že uživatel napsal -Force, je ztráta dat. Zachová se celý pod značkou
        # a majitel si ho přebere (nález A05).
        $rendered = $rendered.TrimEnd() + "`n`n" +
            "<!-- Zachováno z původního $relative při adopci RBAD $($values['DATUM']). -->`n`n" +
            $existing.TrimEnd() + "`n"
        $zachovano.Add($relative)
    }

    $plan.Add(@{ Druh = 'generovany'; Relative = $relative; Destination = $destination; Rendered = $rendered })
}

if ($konflikty.Count -gt 0) {
    Write-Host ''
    Write-Host 'Nic se nezapsalo. Tyhle generované soubory se v projektu rozešly s RBAD:' -ForegroundColor Red
    $konflikty | ForEach-Object { Write-Host "  ~ $_" }
    Write-Host ''
    Write-Host 'Přenes změnu do RBAD a spusť znovu, nebo použij -Force (projektovou úpravu tím zahodíš).'
    exit 1
}

# Otisky se počítají z plánu, ne až ze zápisu – plán je to, co se zapíše.
foreach ($polozka in $plan) {
    $novyOtisk = Get-TextHash (Get-ProcesniHlava $polozka.Rendered)
    $staryOtisk = if ($hashes.ContainsKey($polozka.Relative)) { $hashes[$polozka.Relative] } else { $null }
    Add-Predchozi 'generovane' $polozka.Relative $staryOtisk $novyOtisk
    $hashes[$polozka.Relative] = $novyOtisk
}

# --- seed soubory (jen při instalaci, nikdy se nepřepisují) ---------------
if (-not $Update -and -not $Autor) {
    $seedRoot = Join-Path $RBADRoot 'seed'

    # Obsazenost konceptu se zjišťuje JEDNOU, před jakýmkoli zápisem (viz výš). Dokud byl
    # test uvnitř téhle smyčky, první zapsaný soubor složku zaplnil a všechny další se
    # vyhodnotily jako cizí obsah – čistá instalace pak vytvořila jen 01-cile.md (nález F01).

    foreach ($file in Get-ChildItem -LiteralPath $seedRoot -Recurse -File) {
        $relative = $file.FullName.Substring($seedRoot.Length).TrimStart('\', '/').Replace('\', '/')
        # Zdroje pravdy se nezakládají, když je projekt už má jinde (migrace zralého projektu).
        # Evidence citací je vlastní registr RBAD, ne část konceptu.
        # Zakládá se podle své konfigurace i tehdy, když projekt svůj koncept už má.
        if ($relative -like 'koncept/citace/*') {
            if ($values['CITACE'] -eq 'vypnuto') {
                $preskoceno.Add("$relative — evidence je vypnutá (-Citace vypnuto)")
                continue
            }
            $relative = $values['CITACE'] + $relative.Substring('koncept/citace'.Length)
        }
        elseif ($relative -like 'koncept/*') {
            if ($konceptObsazen) {
                $preskoceno.Add("$relative — projekt má koncept v $($values['KONCEPT'])")
                continue
            }
            $relative = $values['KONCEPT'] + $relative.Substring('koncept'.Length)
        }
        if ($relative -eq 'ARCHITEKTURA.md') {
            $relative = $values['ARCHITEKTURA']
            if (Test-Path -LiteralPath (Join-Path $targetRoot $relative)) {
                $preskoceno.Add("$relative — projekt už architekturu má")
                continue
            }
        }
        $relative = Get-SeedAutora $relative $prefixAutora
        $destination = Assert-InsideTarget (Join-Path $targetRoot $relative)
        if (Test-Path -LiteralPath $destination -PathType Leaf) {
            $preskoceno.Add("$relative — už v projektu je, seed se nepřepisuje")
            continue
        }
        $rendered = Expand-Placeholders ([IO.File]::ReadAllText($file.FullName)) $values
        if ((Test-RizenaHlavicka $relative) -and $rendered.Contains($Marker)) {
            $hlavicky[$relative] = Get-TextHash (Get-ProcesniHlava $rendered)
        }
        $plan.Add(@{ Druh = 'seed'; Relative = $relative; Destination = $destination; Rendered = $rendered })
    }
}

# --- stav ARCH a fronta autora (BACKLOG 60) -------------------------------
# Migrace existujícího projektu: dev/agent-architekt.md a dev/zadani/FRONTA.md dostanou prefix autora,
# který -Update spouští. Nic jiného se nepřejmenovává a čísla záznamů zůstávají (pravidlo 4).
# Přejmenování je v pracovním stromu jako nový soubor a smazání starého, ať ho žurnál umí vrátit;
# git index se nemění a přejmenování git pozná při commitu podle obsahu.
$prejmenovani = [ordered]@{}
if ($Update) {
    foreach ($seedRel in @('dev/agent-architekt.md', 'dev/zadani/FRONTA.md')) {
        $novyRel = Get-SeedAutora $seedRel $prefixAutora
        if (-not (Test-Path -LiteralPath (Join-Path $targetRoot $seedRel) -PathType Leaf)) { continue }
        if (Test-Path -LiteralPath (Join-Path $targetRoot $novyRel)) {
            $zastarale.Add("$seedRel — vedle něj už je $novyRel; přenes, co v něm platí, a starý soubor smaž")
            continue
        }
        $prejmenovani[$novyRel] = $seedRel
    }
}
# Nový autor (-Autor) i klon, kterému chybí, dostane svůj stav ARCH a frontu ze seedu. Při instalaci
# je založil seed výš; existující soubor se nepřepisuje.
$souboryAutora = [Collections.Generic.List[string]]::new()
if ($Autor -or $Update) {
    foreach ($seedRel in @('dev/agent-architekt.md', 'dev/zadani/FRONTA.md')) {
        $relative = Get-SeedAutora $seedRel $prefixAutora
        if ($prejmenovani.Contains($relative)) { continue }
        $destination = Assert-InsideTarget (Join-Path $targetRoot $relative)
        if (Test-Path -LiteralPath $destination -PathType Leaf) {
            if ($Autor) { $preskoceno.Add("$relative — už v projektu je, nepřepisuje se") }
            continue
        }
        $rendered = Expand-Placeholders ([IO.File]::ReadAllText((Join-Path $RBADRoot "seed/$seedRel"))) $values
        if ((Test-RizenaHlavicka $relative) -and $rendered.Contains($Marker)) {
            $hlavicky[$relative] = Get-TextHash (Get-ProcesniHlava $rendered)
        }
        $plan.Add(@{ Druh = 'seed'; Relative = $relative; Destination = $destination; Rendered = $rendered })
        $souboryAutora.Add($relative)
    }
}

# --- identita klonu a .gitignore projektu ---------------------------------
if ($null -ne $novaIdentita) {
    $plan.Add(@{ Druh = 'novy'; Relative = $identitaRel; Destination = (Assert-InsideTarget $identitaCesta); Rendered = $novaIdentita })
}
# Identita se necommituje: každý klon má svou. Projektový .gitignore vlastní DEV; RBAD jen hlídá,
# že řádek identity v něm je.
$ignoreProjektuRel = '.gitignore'
$ignoreProjektu = Assert-InsideTarget (Join-Path $targetRoot $ignoreProjektuRel)
# Text v .gitignore nestačí (R-005 N10): identitu, kterou git už sleduje, pravidlo z indexu nevyřadí.
# Účinek pravidla (negace, vnořený .gitignore) ověří git check-ignore až nad zapsaným stavem, v transakci.
$jeGitRepo = Test-Path -LiteralPath (Join-Path $targetRoot '.git')
if ($jeGitRepo) {
    $sledovana = Invoke-RbadGit -Root $targetRoot -Argumenty @('ls-files', '--', $identitaRel) -Tichy
    if ($sledovana.Kod -eq 0 -and -not [string]::IsNullOrWhiteSpace($sledovana.Vystup)) {
        throw ("Identitu autora $identitaRel git sleduje (je v commitu nebo ve stage); každý klon má svou a další klon by " +
            "převzal cizí prefix i větev. Vyndej ji z gitu (soubor zůstane): git rm --cached -- $identitaRel, " +
            'commitni to a spusť instalátor znovu. Nic se nezapsalo.')
    }
}
$ignoreProjektuText = if (Test-Path -LiteralPath $ignoreProjektu -PathType Leaf) { [IO.File]::ReadAllText($ignoreProjektu) } else { $null }
if ($null -eq $ignoreProjektuText -or $ignoreProjektuText -notmatch '(?m)^/?dev/\.rbad\.local\.json\s*$') {
    $radekIdentity = "# Identita autora v tomhle klonu (RBAD): necommituje se, každý klon má svou.`ndev/.rbad.local.json`n"
    $novyIgnoreProjektu = if ([string]::IsNullOrWhiteSpace($ignoreProjektuText)) { $radekIdentity }
    else { $ignoreProjektuText.Replace("`r`n", "`n").TrimEnd() + "`n`n" + $radekIdentity }
    $plan.Add(@{ Druh = 'novy'; Relative = $ignoreProjektuRel; Destination = $ignoreProjektu; Rendered = $novyIgnoreProjektu })
}

# --- pravidla sloučení odvozených přehledů (.gitattributes) ---------------
# Přehledy, do kterých píší všichni autoři, git při sloučení větví spojí (merge=union) a srovná je
# tools/sync-prehledy.ps1. Seed je nese, ale nezakládá se při -Update ani do cíle, který svůj
# .gitattributes už má (R-005 N1). Proto se do existujícího souboru doplní chybějící pravidla, včetně
# nakonfigurované cesty citací; cizí řádky zůstanou a opakovaný běh nic nepřidá. Soubor vlastní DEV.
$atributyRel = '.gitattributes'
$atributyCesta = Assert-InsideTarget (Join-Path $targetRoot $atributyRel)
if (-not $Autor) {
    $prehledySlouceni = @('dev/SPRINTY.md', 'dev/evidence/INDEX.md', 'dev/zadani/README.md')
    if ($values['CITACE'] -ne 'vypnuto') { $prehledySlouceni += "$($values['CITACE'])/INDEX.md" }
    $atributyVPlanu = @($plan | Where-Object { $_.Destination -eq $atributyCesta })
    $atributyText = if ($atributyVPlanu.Count) { [string] $atributyVPlanu[0].Rendered }
    elseif (Test-Path -LiteralPath $atributyCesta -PathType Leaf) { [IO.File]::ReadAllText($atributyCesta) }
    else { $null }
    $chybiPravidla = @($prehledySlouceni | ForEach-Object { "$_ merge=union" } |
            Where-Object { $null -eq $atributyText -or $atributyText -notmatch ('(?m)^' + [regex]::Escape($_) + '[ \t]*\r?$') })
    if ($chybiPravidla.Count) {
        $blok = "# Odvozene prehledy RBAD: pri slouceni vetvi vic autoru je git spoji (merge=union)`n" +
            "# a srovna je tools/sync-prehledy.ps1; konflikt se v nich nerezi rucne.`n" + ($chybiPravidla -join "`n") + "`n"
        $novyAtributy = if ([string]::IsNullOrWhiteSpace($atributyText)) { $blok }
        else { $atributyText.Replace("`r`n", "`n").TrimEnd() + "`n`n" + $blok }
        if ($atributyVPlanu.Count) { $atributyVPlanu[0].Rendered = $novyAtributy }
        else { $plan.Add(@{ Druh = 'novy'; Relative = $atributyRel; Destination = $atributyCesta; Rendered = $novyAtributy }) }
    }
}

# --- generované soubory, které už RBAD nevydává ---------------------------
# Nová verze může soubor přejmenovat nebo zrušit. Bez tohohle kroku by v projektu
# zůstal ležet a nikdo by nevěděl, že už neplatí (nález A05). Maže se jen to, co je
# beze změny proti manifestu; ručně upravený soubor se jen vypíše.
foreach ($stary in @(if (-not $Autor) { $hashes.Keys })) {
    if ($Generovane -contains $stary) { continue }
    $cesta = Join-Path $targetRoot $stary
    if (-not (Test-Path -LiteralPath $cesta -PathType Leaf)) {
        $hashes.Remove($stary)
        continue
    }
    $soucasny = Get-TextHash (Get-ProcesniHlava ([IO.File]::ReadAllText($cesta)))
    if ($soucasny -eq $hashes[$stary] -or (Test-Predchozi 'generovane' $stary $soucasny)) {
        $plan.Add(@{ Druh = 'smazat'; Relative = "$stary (zrušen)"; Destination = (Assert-InsideTarget $cesta); Rendered = $null })
        $hashes.Remove($stary)
    }
    else {
        $zastarale.Add("$stary — RBAD ho už nevydává, ale v projektu byl ručně změněn; smaž ho sám")
    }
}

# --- pracovní data revizí mimo git ----------------------------------------
# Revizor nechává sondy a výpisy v dev/revize/prace/R-NNN/ (symbolon: 42,8 MB, část nesledovaná
# a neignorovaná, spec 5.13 a 6). Složka jde do dev/revize/.gitignore od instalace. Soubor není
# generovaný: vlastní ho ARCH (AGENTS.md § Vlastnictví souborů, check-vlastnictvi.ps1) a smí do něj
# připsat vlastní pravidla; RBAD jen hlídá, že řádek prace/ v něm je.
$gitignoreRel = 'dev/revize/.gitignore'
$gitignoreCesta = Assert-InsideTarget (Join-Path $targetRoot $gitignoreRel)
$gitignoreText = if (Test-Path -LiteralPath $gitignoreCesta -PathType Leaf) { [IO.File]::ReadAllText($gitignoreCesta) } else { $null }
if (-not $Autor -and ($null -eq $gitignoreText -or $gitignoreText -notmatch '(?m)^/?prace/?\s*$')) {
    $novyIgnore = if ($null -eq $gitignoreText) {
        "# Pracovní data revizí (vstup, snímek stromu, výpis běhu, sondy). Doklad k revizi patří do dev/revize/R-NNN/.`nprace/`n"
    }
    else { $gitignoreText.TrimEnd() + "`nprace/`n" }
    $plan.Add(@{ Druh = 'novy'; Relative = $gitignoreRel; Destination = $gitignoreCesta; Rendered = $novyIgnore })
}

# --- řízené hlavičky seedu (jen při -Update) ------------------------------
# Při instalaci se soubor založí celý ze seedu; při aktualizaci se přepíše jen hlavička
# a data pod značkou zůstanou. Kdo značku nemá, je z doby před 0.13.0 a jen se vypíše.
$bezZnacky = [Collections.Generic.List[string]]::new()
if ($Update) {
    $seedRoot2 = Join-Path $RBADRoot 'seed'
    # Fronta je na autora (BACKLOG 60): hlavičku ze seedu dostane fronta každého autora i starší
    # fronta bez prefixu. Přejmenovaná fronta se čte ze starého místa a zapíše pod novým jménem;
    # otisk hlavičky v manifestu jde s ní.
    foreach ($novyRel in $prejmenovani.Keys) {
        $staryRel = $prejmenovani[$novyRel]
        if ($hlavicky.ContainsKey($staryRel)) { $hlavicky[$novyRel] = $hlavicky[$staryRel]; $hlavicky.Remove($staryRel) }
        if ($predchozi.hlavicky.ContainsKey($staryRel)) {
            $predchozi.hlavicky[$novyRel] = $predchozi.hlavicky[$staryRel]
            $predchozi.hlavicky.Remove($staryRel)
        }
    }
    $cileHlavicek = [Collections.Generic.List[object]]::new()
    $cileHlavicek.Add(@{ Seed = 'CHANGELOG.md'; Cil = 'CHANGELOG.md'; Zdroj = 'CHANGELOG.md' })
    $zadaniHlavicky = Join-Path $targetRoot 'dev/zadani'
    if (Test-Path -LiteralPath $zadaniHlavicky -PathType Container) {
        foreach ($f in @(Get-RbadSerazene @(Get-ChildItem -LiteralPath $zadaniHlavicky -Filter 'FRONTA*.md' -File) { param($x) $x.Name })) {
            $rel = "dev/zadani/$($f.Name)"
            if (-not (Test-RizenaHlavicka $rel) -or @($prejmenovani.Values) -contains $rel) { continue }
            $cileHlavicek.Add(@{ Seed = 'dev/zadani/FRONTA.md'; Cil = $rel; Zdroj = $rel })
        }
    }
    foreach ($novyRel in $prejmenovani.Keys) {
        if (Test-RizenaHlavicka $novyRel) { $cileHlavicek.Add(@{ Seed = 'dev/zadani/FRONTA.md'; Cil = $novyRel; Zdroj = $prejmenovani[$novyRel] }) }
    }
    foreach ($cilHlavicky in $cileHlavicek) {
        $relative = $cilHlavicky.Cil
        $source = Join-Path $seedRoot2 $cilHlavicky.Seed
        if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { continue }
        $destination = Assert-InsideTarget (Join-Path $targetRoot $relative)
        $zdrojHlavicky = Assert-InsideTarget (Join-Path $targetRoot $cilHlavicky.Zdroj)
        if (-not (Test-Path -LiteralPath $zdrojHlavicky -PathType Leaf)) { continue }

        $existing = [IO.File]::ReadAllText($zdrojHlavicky)
        if (-not $existing.Contains($Marker)) {
            $bezZnacky.Add($relative)
            continue
        }

        $rendered = Expand-Placeholders ([IO.File]::ReadAllText($source)) $values
        if (-not $rendered.Contains($Marker)) { continue }

        $novaHlavicka = Get-ProcesniHlava $rendered
        $staraHlavicka = Get-ProcesniHlava $existing
        if ($novaHlavicka -eq $staraHlavicka) { continue }

        if (-not $Force) {
            $znamy = if ($hlavicky.ContainsKey($relative)) { $hlavicky[$relative] } else { $null }
            $soucasny = Get-TextHash $staraHlavicka
            if ($null -eq $znamy) {
                $bezZnacky.Add("$relative — hlavičku RBAD zatím neeviduje")
                continue
            }
            if ($soucasny -ne $znamy) {
                if (Test-Predchozi 'hlavicky' $relative $soucasny) {
                    $obnoveno.Add("$relative — hlavička měla podobu z dřívější verze RBAD (ne ruční úprava), přepisuje se")
                }
                else {
                    $konflikty.Add("$relative — procesní hlavička byla v projektu ručně změněna")
                    continue
                }
            }
        }

        $novy = $novaHlavicka + $existing.Substring($existing.IndexOf($Marker))
        $plan.Add(@{
                Druh        = 'hlavicka'
                Relative    = "$relative (hlavička)"
                Destination = $destination
                Rendered    = $novy
            })
        $novyOtisk = Get-TextHash $novaHlavicka
        $staryOtisk = if ($hlavicky.ContainsKey($relative)) { $hlavicky[$relative] } else { $null }
        Add-Predchozi 'hlavicky' $relative $staryOtisk $novyOtisk
        $hlavicky[$relative] = $novyOtisk
    }

    if ($konflikty.Count -gt 0) {
        Write-Host ''
        Write-Host 'Nic se nezapsalo. Procesní hlavičky se v projektu rozešly s RBAD:' -ForegroundColor Red
        $konflikty | ForEach-Object { Write-Host "  ~ $_" }
        Write-Host ''
        Write-Host 'Přenes změnu do RBAD a spusť znovu, nebo použij -Force.'
        exit 1
    }
}

# Přejmenování stavu ARCH a fronty na autora: nový soubor s obsahem starého (u fronty případně
# s novou hlavičkou z kroku výš) a smazání starého. Obojí vrátí žurnál.
$prejmenovaniKroky = [Collections.Generic.List[string]]::new()
foreach ($novyRel in $prejmenovani.Keys) {
    $staryRel = $prejmenovani[$novyRel]
    $cilCesta = Assert-InsideTarget (Join-Path $targetRoot $novyRel)
    $staraCesta = Assert-InsideTarget (Join-Path $targetRoot $staryRel)
    if (@($plan | Where-Object { $_.Destination -eq $cilCesta }).Count -eq 0) {
        $plan.Add(@{ Druh = 'novy'; Relative = $novyRel; Destination = $cilCesta; Rendered = [IO.File]::ReadAllText($staraCesta) })
    }
    $plan.Add(@{ Druh = 'smazat'; Relative = "$staryRel (přejmenován na $novyRel)"; Destination = $staraCesta; Rendered = $null })
    $prejmenovaniKroky.Add("$staryRel → $novyRel")
}

# --- migrace na 1.0.0: evidence REQ, BUG, GAP a citace jako složky malých souborů ---
# BACKLOG.md, BUGS.md a citace-autora.md rostly s projektem a agent je četl celé kvůli jedné
# položce (symbolon: BACKLOG 375 KB, zhruba 100 tisíc tokenů). Od 1.0.0 je každý záznam soubor
# v dev/evidence/<druh>/<stav>/ a stav je složka (BACKLOG 38, 55). Migrace umí tři výchozí podoby:
# registry 0.14.x, složky dev/pozadavky/ a dev/chyby/ rozpracované 1.0.0 a soubor otázek.
#
# Pravidla (spec 5.10): čísla zůstávají, jen se doplní na pět číslic; text záznamu se nemění,
# přibudou jen pole hlavičky a nové číslo v nadpisu. Migrace nesahá na git index: soubory zakládá
# a maže jen v pracovním stromu operacemi, které umí vrátit žurnál (žádný git mv), takže selhání
# uprostřed vrátí celý stav. Nad otevřeným sprintem a nad necommitnutými změnami dotčených souborů
# se odmítne. Stará podoba zůstává v gitu; commit dělá člověk a přejmenování git pozná podle obsahu.
$migracniKroky = [Collections.Generic.List[string]]::new()
$rucne = [Collections.Generic.List[string]]::new()
$citaceMigrovany = $false
$headHash = $null
$otazkyNeprevedeno = $null
$stareKoreny = [Collections.Generic.List[string]]::new()
$gitCesty = [Collections.Generic.List[string]]::new()
$migrovane = [Collections.Generic.List[object]]::new()
$citacePrevedene = [Collections.Generic.List[string]]::new()

function Get-CilovyStav {
    param([string] $Text)
    $t = $Text.ToLowerInvariant()
    if ($t -match 'hotovo|vydáno|opraveno|realizov|převzat|zapracováno|uzavřen') { return 'realizovano' }
    if ($t -match 'zamítnut|zrušen|zavřen|nereprodukov|neopravovat|neplatí') { return 'zamitnuto' }
    if ($t -match 'odlož') { return 'odlozeno' }
    return 'rozpracovano'
}

function Get-StavMigrace {
    # Pole Stav podle složky: koncový stav druhu, nebo jeho první stav u rozpracovaných (spec 5.10).
    param([hashtable] $D, [string] $Slozka)
    switch ($Slozka) {
        'realizovano' { return $D.Konec }
        'odlozeno' { return 'odloženo' }
        'zamitnuto' { return 'zamítnuto' }
    }
    return $D.Pocatek
}

function Split-Evidence {
    # Rozdělí registr na položky. Umí oba tvary, které se v projektech vyvinuly: přehledovou
    # tabulku (| # | … | Stav |) s oddíly '## N — název', i oddíly '## 83) název' se stavem
    # v textu. Co k žádné položce nepatří, vrátí jako obecný text.
    param([string] $Text, [string] $Prefix)
    $Text = $Text.Replace("`r`n", "`n")
    $iZn = $Text.IndexOf($Marker)
    if ($iZn -ge 0) {
        $konecZn = $Text.IndexOf("`n", $iZn)
        $Text = if ($konecZn -lt 0) { '' } else { $Text.Substring($konecZn + 1) }
    }
    $radky = @($Text -split "`n")
    $vzor = if ($Prefix -eq 'B') { '^##\s+B-?(\d+)\b\s*[).:—–-]*\s*(.*)$' } else { '^##\s+(\d+)\b\s*[).:—–-]*\s*(.*)$' }

    # Přehledová tabulka registru stojí mimo oddíly položek a má hlavičku registru: první sloupec
    # číslo (#, ID), mezi ostatními Shrnutí, Název nebo Stav. Tabulka uvnitř oddílu položky je
    # její tělo, i když má číslovaný první sloupec (R-003 N2). Buňky se dělí přes Split-Bunky,
    # escapovaná svislice '\|' buňku nedělí (R-003 N3).
    $tabulka = @{}
    $zTabulky = [Collections.Generic.HashSet[int]]::new()
    $vPolozce = $false
    for ($i = 0; $i -lt $radky.Count; $i++) {
        if ($radky[$i] -match '^#{1,2}\s') { $vPolozce = [regex]::IsMatch($radky[$i], $vzor); continue }
        if ($i + 1 -ge $radky.Count -or $radky[$i] -notmatch '^\|' -or $radky[$i + 1] -notmatch '^\|\s*:?-{3,}') { continue }
        $hlav = @(Split-Bunky $radky[$i])
        $j = $i + 2
        while ($j -lt $radky.Count -and $radky[$j] -match '^\|') { $j++ }
        $maloHlav = @($hlav | ForEach-Object { $_.ToLowerInvariant() })
        $hlavickaRegistru = $maloHlav[0] -in @('#', 'id', 'č.', 'číslo') -and
            @($maloHlav | Where-Object { $_ -in @('shrnutí', 'název', 'stav') }).Count -gt 0
        if (-not $vPolozce -and $hlavickaRegistru) {
            $jePolozkova = $false
            for ($k = $i + 2; $k -lt $j; $k++) {
                $bunky = @(Split-Bunky $radky[$k])
                $idm = [regex]::Match($bunky[0], "^(?:$Prefix-?)?(\d+)$")
                if (-not $idm.Success) { continue }
                $jePolozkova = $true
                $zaznam = [ordered]@{}
                for ($s = 1; $s -lt [Math]::Min($hlav.Count, $bunky.Count); $s++) { $zaznam[$hlav[$s]] = $bunky[$s] }
                $tabulka[[int] $idm.Groups[1].Value] = $zaznam
            }
            if ($jePolozkova) { for ($k = $i; $k -lt $j; $k++) { $null = $zTabulky.Add($k) } }
        }
        $i = $j - 1
    }

    $polozky = @{}
    $obecne = [Collections.Generic.List[string]]::new()
    $aktualni = $null
    for ($i = 0; $i -lt $radky.Count; $i++) {
        if ($zTabulky.Contains($i)) { continue }
        $r = $radky[$i]
        if ($r -match '^##\s') {
            $m = [regex]::Match($r, $vzor)
            if ($m.Success) {
                $c = [int] $m.Groups[1].Value
                if (-not $polozky.ContainsKey($c)) {
                    $polozky[$c] = @{ Nazev = $m.Groups[2].Value.Trim(); Telo = [Collections.Generic.List[string]]::new() }
                }
                else {
                    $polozky[$c].Telo.Add('')
                    $polozky[$c].Telo.Add('### ' + $r.Substring(2).Trim())
                }
                $aktualni = $polozky[$c]
                continue
            }
            $aktualni = $null
        }
        if ($null -ne $aktualni) { $aktualni.Telo.Add($r) } else { $obecne.Add($r) }
    }
    foreach ($c in @($tabulka.Keys)) {
        if (-not $polozky.ContainsKey($c)) { $polozky[$c] = @{ Nazev = ''; Telo = [Collections.Generic.List[string]]::new() } }
    }
    return @{ Polozky = $polozky; Tabulka = $tabulka; Obecne = (($obecne -join "`n").Trim()) }
}

function New-MigrovanaPolozka {
    # Oddíl registru 0.14.x → záznam evidence: hlavička podle šablony druhu, tělo oddílu beze změny.
    param([hashtable] $D, [int] $Cislo, [hashtable] $Polozka, $ZTabulky, [string] $Zdroj, [string] $PuvodniId)
    $id = Format-RbadId $D.Prefix $Cislo
    $telo = @($Polozka.Telo)
    # Oddělovače a prázdné řádky na konci oddílu nejsou obsah položky.
    $konec = $telo.Count
    while ($konec -gt 0 -and ($telo[$konec - 1].Trim() -eq '' -or $telo[$konec - 1].Trim() -eq '---')) { $konec-- }
    $zacatek = 0
    while ($zacatek -lt $konec -and $telo[$zacatek].Trim() -eq '') { $zacatek++ }
    # @(…) kolem celého if: přiřazení výsledku if rozbalí pole a prázdné dá $null.
    $telo = @(if ($konec -gt $zacatek) { $telo[$zacatek..($konec - 1)] })

    $nazev = $Polozka.Nazev
    $shrnuti = ''
    if ($null -ne $ZTabulky) {
        foreach ($k in @('Shrnutí', 'Název')) {
            if ($ZTabulky.Contains($k)) { $shrnuti = [string] $ZTabulky[$k]; break }
        }
    }
    # Buňky tabulky nesou escapovanou svislici '\|'; v nadpisu a v citaci je to obyčejný znak.
    $shrnuti = $shrnuti -replace '\\\|', '|'
    if ([string]::IsNullOrWhiteSpace($nazev)) { $nazev = ($shrnuti -replace '\*\*', '').Trim() }
    if ([string]::IsNullOrWhiteSpace($nazev)) { $nazev = '(bez názvu)' }
    if ($nazev.Length -gt 140) { $nazev = $nazev.Substring(0, 140).TrimEnd() + '…' }

    $puvodni = ''
    if ($null -ne $ZTabulky -and $ZTabulky.Contains('Stav')) { $puvodni = [string] $ZTabulky['Stav'] }
    if ([string]::IsNullOrWhiteSpace($puvodni)) {
        $m = [regex]::Match(($telo -join "`n"), 'Stav\**\s*:\s*\**\s*([^*\n]+)')
        if ($m.Success) { $puvodni = $m.Groups[1].Value.Trim().TrimEnd('.', ' ') }
    }
    if ([string]::IsNullOrWhiteSpace($puvodni)) { $puvodni = 'neuvedeno' }
    $slozka = Get-CilovyStav $puvodni

    $zapsano = 'neuvedeno'
    if ($null -ne $ZTabulky) {
        foreach ($k in @('Zadáno', 'Zapsáno')) { if ($ZTabulky.Contains($k)) { $zapsano = [string] $ZTabulky[$k]; break } }
    }
    if ($zapsano -eq 'neuvedeno') {
        # Živé projekty nosí datum v první řádce oddílu: '*Zadáno 2026-09-21 (autor)*'.
        $md = [regex]::Match((@($telo | Select-Object -First 6) -join "`n"),
            '(?:Zadáno|Nahlášeno|Zapsáno)\**\s*:?\**\s*(\d{4}-\d{2}-\d{2})')
        if ($md.Success) { $zapsano = $md.Groups[1].Value }
    }

    # Pole v pořadí šablony druhu; sloupce přehledové tabulky je doplní, nebo přepíší.
    $pole = [ordered]@{}
    $pole['Zapsáno'] = $zapsano
    $pole['Zdroj'] = $Zdroj
    $pole['Stav'] = Get-StavMigrace $D $slozka
    if ($D.Druh -eq 'bug') { $pole['Závažnost'] = 'neuvedeno'; $pole['Verze'] = 'neuvedeno' }
    else { $pole['Priorita'] = 'neuvedeno'; $pole['Schválil'] = '–' }
    # Položka hotová před 1.0.0 zadání Z-NNN mít nemusí; práce proběhla postaru.
    $pole['Zadání'] = if ($slozka -eq 'realizovano') { 'před 1.0.0' } else { '–' }
    $pole['Souvislosti'] = 'neuvedeno'
    $pole['Původní ID'] = $PuvodniId
    $pole['Původní stav'] = $puvodni -replace '(?<!\\)\|', '\|'
    if ($slozka -in @('odlozeno', 'zamitnuto')) {
        $pole['Důvod'] = "převzato z původního stavu: $($puvodni -replace '(?<!\\)\|', '\|')"
    }
    $chranena = @('Zapsáno', 'Zdroj', 'Stav', 'Schválil', 'Původní ID', 'Původní stav', 'Důvod')
    if ($null -ne $ZTabulky) {
        foreach ($k in @($ZTabulky.Keys)) {
            if ($k -in @('Stav', 'Shrnutí', 'Název', 'Zadáno', 'Zapsáno', '#', 'ID', '')) { continue }
            $klic = if ($chranena -contains $k) { "$k (registr)" } else { $k }
            $pole[$klic] = [string] $ZTabulky[$k]
        }
    }

    $r = [Collections.Generic.List[string]]::new()
    $r.Add("# $id — $nazev")
    $r.Add('')
    $r.Add('| | |')
    $r.Add('|---|---|')
    foreach ($k in $pole.Keys) { $r.Add("| **$k** | $($pole[$k]) |") }
    $r.Add('')
    if ($telo.Count -gt 0) { foreach ($x in $telo) { $r.Add($x) } }
    else {
        $r.Add('## Popis')
        $r.Add('')
        $r.Add("> $shrnuti")
        $r.Add('')
        $r.Add('*(Položka měla před migrací jen řádek v přehledové tabulce.)*')
    }
    return @{ Id = $id; Slozka = $slozka; Nazev = $nazev; Text = (($r -join "`n").TrimEnd() + "`n") }
}

function ConvertFrom-StaryZaznam {
    # Záznam rozpracované 1.0.0 (P-NNN, B-NNN) → záznam evidence. Text se nemění: jen nové číslo
    # v nadpisu a chybějící pole hlavičky (Stav, Původní ID a pole šablony druhu).
    param([string] $Text, [hashtable] $D, [string] $StaryPrefix, [int] $Cislo, [string] $Slozka)
    $t = $Text.Replace("`r`n", "`n")
    $noveId = Format-RbadId $D.Prefix $Cislo
    $nadpis = [regex]::Match($t, "(?m)^(#[ \t]*)$StaryPrefix-?0*$Cislo\b")
    if ($nadpis.Success) {
        $t = $t.Substring(0, $nadpis.Index) + $nadpis.Groups[1].Value + $noveId + $t.Substring($nadpis.Index + $nadpis.Length)
    }
    else {
        $t = "# $noveId — (bez názvu)`n`n" + $t
    }
    if (-not [regex]::IsMatch($t, '(?m)^\|\s*\*\*[^*]+\*\*\s*\|')) {
        # Bez hlavičkové tabulky by pole nebylo kam dát; založí se pod nadpisem.
        $iNadpis = [regex]::Match($t, '(?m)^#[^\n]*\n')
        $za = if ($iNadpis.Success) { $iNadpis.Index + $iNadpis.Length } else { 0 }
        $t = $t.Substring(0, $za) + "`n| | |`n|---|---|`n| **Zapsáno** | neuvedeno |`n" + $t.Substring($za)
    }

    $stav = Get-StavMigrace $D $Slozka
    $mapa = Get-RbadStavy $D
    $stavPole = Get-RbadPole $t 'Stav'
    if ($null -eq $stavPole -or -not $mapa.Contains($stavPole) -or $mapa[$stavPole] -ne $Slozka) {
        $t = Set-RbadPole $t 'Stav' $stav
    }
    $puvodniId = '{0}-{1}' -f $StaryPrefix, $Cislo.ToString('000')
    # Položka, kterou do rozpracované 1.0.0 přinesla migrace z 0.14.x, nese i číslo z registru,
    # aby se daly dohledat starší odkazy („BACKLOG 12“).
    $zdroj = [string] (Get-RbadPole $t 'Zdroj')
    $mReg = [regex]::Match($zdroj, '^migrace z (BACKLOG|CHANGES)\.md$')
    if ($StaryPrefix -eq 'P' -and $mReg.Success) { $puvodniId += ", $($mReg.Groups[1].Value) $Cislo" }

    $chybejici = [ordered]@{}
    if ($D.Druh -eq 'bug') { $chybejici['Závažnost'] = 'neuvedeno'; $chybejici['Verze'] = 'neuvedeno' }
    else { $chybejici['Priorita'] = 'neuvedeno'; $chybejici['Schválil'] = '–' }
    $chybejici['Zadání'] = if ($Slozka -eq 'realizovano') { 'před 1.0.0' } else { '–' }
    $chybejici['Souvislosti'] = 'neuvedeno'
    $chybejici['Původní ID'] = $puvodniId
    if ($Slozka -in @('odlozeno', 'zamitnuto')) {
        $chybejici['Důvod'] = "neuvedeno; záznam ležel v $Slozka/ už před migrací na RBAD 1.0.0"
    }
    foreach ($k in $chybejici.Keys) {
        if ($null -eq (Get-RbadPole $t $k)) { $t = Set-RbadPole $t $k $chybejici[$k] }
    }
    return @{ Id = $noveId; Text = ($t.TrimEnd() + "`n"); PuvodniId = $puvodniId }
}

function Split-Citace {
    param([string] $Text)
    $radky = @($Text.Replace("`r`n", "`n") -split "`n")
    $start = 0
    for ($i = 0; $i -lt $radky.Count; $i++) { if ($radky[$i] -match '^---\s*$') { $start = $i + 1; break } }
    # Klíčem je číslo citace; [ordered] by int bral jako pozici, ne jako klíč.
    $vysledek = [Collections.Generic.SortedDictionary[int, object]]::new()
    $akt = $null
    $odsazeni = 0
    for ($i = $start; $i -lt $radky.Count; $i++) {
        $r = $radky[$i]
        $m = [regex]::Match($r, '^(\d+)\.\s(.*)$')
        if ($m.Success) {
            $c = [int] $m.Groups[1].Value
            if (-not $vysledek.ContainsKey($c)) { $vysledek[$c] = [Collections.Generic.List[string]]::new() }
            else { $vysledek[$c].Add('') }
            $akt = $vysledek[$c]
            $odsazeni = $r.Length - $m.Groups[2].Value.Length
            $akt.Add($m.Groups[2].Value)
            continue
        }
        if ($null -eq $akt) { continue }
        if ($r.Length -ge $odsazeni -and $r.Substring(0, $odsazeni).Trim() -eq '') { $akt.Add($r.Substring($odsazeni)) }
        else { $akt.Add($r.TrimStart()) }
    }
    return $vysledek
}

function Split-Bunky {
    # Buňky řádku tabulky; escapovaná svislice '\|' buňku nedělí.
    param([string] $Radek)
    $s = $Radek.Trim()
    if ($s.StartsWith('|')) { $s = $s.Substring(1) }
    if ($s.EndsWith('|') -and -not $s.EndsWith('\|')) { $s = $s.Substring(0, $s.Length - 1) }
    return @([regex]::Split($s, '(?<!\\)\|') | ForEach-Object { $_.Trim() })
}

function Split-Otazky {
    # Soubor otázek → body. Umí dva tvary (spec 5.10): tabulku ze seedu
    # (| # | Zapsáno | Otázka | Návrh agenta | Odpověď |) a číslovaný seznam (symbolon:
    # '1. ~~Framework~~ → **Svelte** ✔'). Text, který k bodu nepatří, vrátí jako obecný;
    # nadpis souboru a úvodní odstavec ze seedu se zahodí. Tvar $null = neznámý, soubor zůstane.
    param([string] $Text)
    $radky = @($Text.Replace("`r`n", "`n") -split "`n")
    $pouzite = [Collections.Generic.HashSet[int]]::new()
    $body = [Collections.Generic.List[hashtable]]::new()
    $tvar = $null
    $vzorHlavicky = @('#', 'zapsáno', 'otázka', 'návrh agenta', 'odpověď')

    for ($i = 0; $i -lt $radky.Count - 1; $i++) {
        if ($radky[$i] -notmatch '^\s*\|' -or $radky[$i + 1] -notmatch '^\s*\|\s*:?-{3,}') { continue }
        $hlav = @(Split-Bunky $radky[$i] | ForEach-Object { $_.ToLowerInvariant() })
        if (($hlav -join '|') -ne ($vzorHlavicky -join '|')) { continue }
        $tvar = 'tabulka'
        $null = $pouzite.Add($i)
        $null = $pouzite.Add($i + 1)
        $j = $i + 2
        while ($j -lt $radky.Count -and $radky[$j] -match '^\s*\|') {
            $null = $pouzite.Add($j)
            $b = @(Split-Bunky $radky[$j])
            while ($b.Count -lt 5) { $b += '' }
            if ((($b -join '') -replace '[—–\-\s]', '').Length -gt 0) {
                $mC = [regex]::Match($b[0], '\d+')
                $odpoved = $b[4]
                $body.Add(@{
                        Cislo      = if ($mC.Success) { [int] $mC.Value } else { $null }
                        Zapsano    = $b[1]
                        Otazka     = $b[2]
                        Navrh      = $b[3]
                        Vyreseno   = ($odpoved -replace '[—–\-\s]', '').Length -gt 0
                        Rozhodnuti = $odpoved
                        Nazev      = $b[2]
                    })
            }
            $j++
        }
        $i = $j - 1
    }

    if ($null -eq $tvar) {
        $akt = $null
        for ($i = 0; $i -lt $radky.Count; $i++) {
            $r = $radky[$i]
            $m = [regex]::Match($r, '^(\d+)\.\s+(.*)$')
            if ($m.Success) {
                $akt = @{ Cislo = [int] $m.Groups[1].Value; Radky = [Collections.Generic.List[string]]::new() }
                $akt.Radky.Add($r)
                $body.Add($akt)
                $null = $pouzite.Add($i)
                continue
            }
            if ($null -ne $akt -and $r -match '^\s+\S') {
                $akt.Radky.Add($r)
                $null = $pouzite.Add($i)
                continue
            }
            if ($null -ne $akt -and $r.Trim() -eq '') {
                # Prázdný řádek uvnitř bodu, když po něm bod pokračuje odsazeně.
                $k = $i + 1
                while ($k -lt $radky.Count -and $radky[$k].Trim() -eq '') { $k++ }
                if ($k -lt $radky.Count -and $radky[$k] -match '^\s+\S') { $null = $pouzite.Add($i); continue }
            }
            $akt = $null
        }
        if ($body.Count -gt 0) {
            $tvar = 'seznam'
            foreach ($bod in $body) {
                $prvni = $bod.Radky[0] -replace '^\d+\.\s+', ''
                $sipka = [regex]::Match($prvni, '\s*(?:→|->)\s*')
                $pred = if ($sipka.Success) { $prvni.Substring(0, $sipka.Index) } else { $prvni }
                $za = if ($sipka.Success) { $prvni.Substring($sipka.Index + $sipka.Length) } else { '' }
                $vyreseno = $prvni.Contains('~~') -or $prvni.Contains('✔')
                $bod['Otazka'] = ($bod.Radky -join "`n") -replace '^\d+\.\s+', ''
                $bod['Zapsano'] = ''
                $bod['Navrh'] = ''
                $bod['Vyreseno'] = $vyreseno
                $bod['Rozhodnuti'] = if ($vyreseno) { ($za -replace '✔', '').Trim() } else { '' }
                $bod['Nazev'] = $pred
            }
        }
    }

    # Obecný text: všechno mimo body, bez nadpisu souboru a úvodního odstavce ze seedu.
    $zbytek = [Collections.Generic.List[string]]::new()
    $nadpisPryc = $false
    for ($i = 0; $i -lt $radky.Count; $i++) {
        if ($pouzite.Contains($i)) { continue }
        if (-not $nadpisPryc -and $radky[$i] -match '^#\s') { $nadpisPryc = $true; continue }
        $zbytek.Add($radky[$i])
    }
    $obecne = ($zbytek -join "`n").Trim()
    $uvod = [regex]::Match($obecne, '\A(Otázky na autora o tom[^\n]*(?:\n[^\n]+)*)')
    if ($uvod.Success) { $obecne = $obecne.Substring($uvod.Length).Trim() }
    return @{ Tvar = $tvar; Body = $body; Obecne = $obecne }
}

function New-MigrovanyGap {
    # Bod souboru otázek → záznam GAP (spec 5.10, R-002 N4): # do Původního ID, Zapsáno do pole
    # Zapsáno, otázka do Popisu, návrh agenta do Co je potřeba, odpověď do Rozhodnutí.
    param([string] $Id, [hashtable] $Bod, [string] $Zdroj, [string] $PuvodniId)
    $nazev = (($Bod.Nazev -replace '<br\s*/?>', ' ') -replace '~~|\*\*|`|✔', '' -replace '\s+', ' ').Trim()
    if ([string]::IsNullOrWhiteSpace($nazev)) { $nazev = $PuvodniId }
    if ($nazev.Length -gt 80) { $nazev = $nazev.Substring(0, 80).TrimEnd() + '…' }
    $zapsano = ([string] $Bod.Zapsano -replace '(?<!\\)\|', '\|').Trim()
    if (($zapsano -replace '[—–\-\s]', '').Length -eq 0) { $zapsano = 'neuvedeno' }
    $navrh = ([string] $Bod.Navrh).Trim()
    $rozhodnuti = ([string] $Bod.Rozhodnuti).Trim()

    $r = [Collections.Generic.List[string]]::new()
    $r.Add("# $Id — $nazev")
    $r.Add('')
    $r.Add('| | |')
    $r.Add('|---|---|')
    $r.Add("| **Zapsáno** | $zapsano |")
    $r.Add("| **Zdroj** | $Zdroj |")
    $r.Add("| **Stav** | $(if ($Bod.Vyreseno) { 'vyřešeno' } else { 'otevřeno' }) |")
    $r.Add('| **Priorita** | neuvedeno |')
    $r.Add('| **Zadání** | – |')
    $r.Add('| **Souvislosti** | neuvedeno |')
    $r.Add("| **Původní ID** | $PuvodniId |")
    $r.Add('')
    $r.Add('## Popis')
    $r.Add('')
    $r.Add(([string] $Bod.Otazka).Trim())
    $r.Add('')
    $r.Add('## Dopad')
    $r.Add('')
    $r.Add('- neuvedeno; převzato ze souboru otázek při migraci na RBAD 1.0.0')
    $r.Add('')
    $r.Add('## Co je potřeba')
    $r.Add('')
    $r.Add($(if (($navrh -replace '[—–\-\s]', '').Length -gt 0) { "- Návrh ARCH (ze souboru otázek): $navrh" } else { '- rozhodnutí autora' }))
    $r.Add('')
    $r.Add('## Rozhodnutí')
    $r.Add('')
    $r.Add($(if ($Bod.Vyreseno -and $rozhodnuti) { "- $rozhodnuti" }
            elseif ($Bod.Vyreseno) { '- bod byl v souboru otázek označený jako vyřešený; znění je v Popisu' }
            else { '- zatím žádné' }))
    return ($r -join "`n").TrimEnd() + "`n"
}

function Add-PlanMigrace {
    param([string] $Druh, [string] $Rel, [string] $Text, [string] $Zdroj)
    $cil = Assert-InsideTarget (Join-Path $targetRoot $Rel)
    $polozka = @{ Druh = $Druh; Relative = $Rel; Destination = $cil; Rendered = $Text; Migrace = $true }
    if ($Druh -eq 'presun') {
        $polozka.Zdroj = Assert-InsideTarget $Zdroj
        $polozka.Relative = "$Rel (přesun)"
    }
    $plan.Add($polozka)
}

if ($Update) {
    # Otevřený sprint, kterému chybí data pro nástroje 1.0.0 (Výchozí commit, tabulka Průběh zadání),
    # by po aktualizaci nešel odevzdat ani uzavřít; jeho rozsah by nešel určit (R-005 N8). Odmítne se
    # vždy, i když migrace nemá co převádět, a dřív, než se cokoli zapíše.
    $devKoren = Join-Path $targetRoot 'dev'
    $staraOsnova = @(if (Test-Path -LiteralPath $devKoren -PathType Container) {
            Get-ChildItem -LiteralPath $devKoren -Filter 'sprint-*.md' -File | Where-Object {
                $t = [IO.File]::ReadAllText($_.FullName)
                (Test-RbadPrazdne ([string] (Get-RbadPole $t 'Výchozí commit'))) -or $null -eq (Get-RbadOddil $t 'Průběh zadání')
            } })
    if ($staraOsnova.Count -gt 0) {
        $verzeProjektu = if ($null -ne $manifest -and $manifest.PSObject.Properties.Name -contains 'verze') { "v$($manifest.verze)" } else { 'projektu' }
        throw ("Aktualizace nad otevřeným sprintem $(@($staraOsnova | ForEach-Object Name) -join ', ') nejde: sprint nemá data, se kterými pracují nástroje RBAD v${RBADVerze} " +
            "(pole Výchozí commit a tabulku Průběh zadání); po aktualizaci by nešel odevzdat ani uzavřít. Dokonči ho starými " +
            "nástroji projektu ($verzeProjektu, tools/close-sprint.ps1), commitni uzávěrku a spusť -Update znovu. Nic se nezapsalo.")
    }

    $druhReq = Get-RbadDruh 'req'
    $druhBug = Get-RbadDruh 'bug'
    $existujici = @(Get-RbadZaznamy -Root $targetRoot)
    $pocty = @{}
    function Add-Pocet {
        param([string] $Prefix, [string] $Slozka)
        $k = "$Prefix/$Slozka"
        $pocty[$k] = 1 + $(if ($pocty.ContainsKey($k)) { $pocty[$k] } else { 0 })
    }

    # --- co je k převodu ---------------------------------------------------
    $stare = [ordered]@{}
    foreach ($par in @(@('pozadavky', $druhReq, 'P'), @('chyby', $druhBug, 'B'))) {
        $rel = "dev/$($par[0])"
        $abs = Join-Path $targetRoot $rel
        if (-not (Test-Path -LiteralPath $abs -PathType Container)) { continue }
        $stare[$rel] = @{ D = $par[1]; Prefix = $par[2]; Abs = $abs }
    }

    $zdrojeMigrace = [ordered]@{}
    foreach ($par in @(@($druhReq, 'P', @('BACKLOG.md', 'CHANGES.md'), 'dev/pozadavky'), @($druhBug, 'B', @('BUGS.md'), 'dev/chyby'))) {
        $d = $par[0]
        $maPolozky = $stare.Contains($par[3]) -or @($existujici | Where-Object Druh -eq $d.Druh).Count -gt 0
        foreach ($jmeno in $par[2]) {
            $cesta = Join-Path $targetRoot $jmeno
            if (-not (Test-Path -LiteralPath $cesta -PathType Leaf)) { continue }
            if ($maPolozky) {
                $zastarale.Add("$jmeno — evidence už záznamy $($d.Prefix) má, soubor se nerozdělil; přenes zbytek ručně a smaž ho")
                break
            }
            $zdrojeMigrace[$jmeno] = @{ D = $d; Prefix = $par[1] }
            break
        }
    }
    if ($null -ne $staraCitace) {
        $cesta = Join-Path $targetRoot $staraCitace
        $cilCitaci = Join-Path $targetRoot $values['CITACE']
        $maCitace = (Test-Path -LiteralPath $cilCitaci -PathType Container) -and
            @(Get-ChildItem -LiteralPath $cilCitaci -File -Filter 'C-*.md').Count -gt 0
        if ((Test-Path -LiteralPath $cesta -PathType Leaf) -and -not $maCitace) {
            $zdrojeMigrace[$staraCitace] = @{ D = $null; Prefix = 'C' }
        }
    }

    # Soubor otázek: cesta z manifestu (OTAZKY, nebo nepřevedený z minula), u projektů bez ní
    # výchozí místo. 'vypnuto' znamená, že žádný není.
    $otazkyRel = $null
    $kandidati = @()
    if ($values.ContainsKey('OTAZKY_NEPREVEDENO') -and -not [string]::IsNullOrWhiteSpace([string] $values['OTAZKY_NEPREVEDENO'])) {
        $kandidati = @([string] $values['OTAZKY_NEPREVEDENO'])
    }
    elseif ($values.ContainsKey('OTAZKY')) {
        if ([string] $values['OTAZKY'] -ne 'vypnuto') { $kandidati = @([string] $values['OTAZKY']) }
    }
    else {
        $kandidati = @('otevrene-otazky.md')
        if (-not $konceptJeSoubor) { $kandidati = @($values['KONCEPT'] + '/otevrene-otazky.md') + $kandidati }
    }
    foreach ($k in $kandidati) {
        $plna = Assert-InsideTarget (Join-Path $targetRoot $k)
        if (Test-Path -LiteralPath $plna -PathType Leaf) { $otazkyRel = ($k -replace '\\', '/'); break }
    }
    # Ne $otazky: proměnné nerozlišují velikost písmen a parametr -Otazky je [string].
    $rozborOtazek = $null
    if ($null -ne $otazkyRel) {
        $rozborOtazek = Split-Otazky ([IO.File]::ReadAllText((Join-Path $targetRoot $otazkyRel)))
        if ($null -eq $rozborOtazek.Tvar) {
            $otazkyNeprevedeno = $otazkyRel
            $rucne.Add("$otazkyRel — soubor otázek nemá tvar tabulky ani číslovaného seznamu; převeď otázky ručně na GAP (new-zaznam.ps1 -Druh gap) a soubor smaž")
            $rozborOtazek = $null
        }
        elseif ($rozborOtazek.Obecne -and (Test-Path -LiteralPath (Join-Path $targetRoot 'dev/evidence/gap/obecne.md') -PathType Leaf)) {
            $otazkyNeprevedeno = $otazkyRel
            $rucne.Add("$otazkyRel — text mimo otázky by přepsal existující dev/evidence/gap/obecne.md; převeď soubor ručně")
            $rozborOtazek = $null
        }
    }

    # --- rozpracovaná 1.0.0: dev/pozadavky/, dev/chyby/ → dev/evidence/ ----------
    $vzorSlozky = '^(rozpracovano|realizovano|odlozeno|zamitnuto)$'
    foreach ($rel in @($stare.Keys)) {
        $info = $stare[$rel]
        $d = $info.D
        $predTim = $plan.Count
        $pocetZaznamu = 0
        foreach ($f in @(Get-ChildItem -LiteralPath $info.Abs -File -Force)) {
            if ($f.Name -eq 'obecne.md') {
                # Beze změny textu (R-002 N3): přesun, ne přepis.
                Add-PlanMigrace 'presun' "$($d.Slozka)/obecne.md" $null $f.FullName
            }
            elseif ($f.Name -in @('INDEX.md', '.gitkeep')) {
                $plan.Add(@{ Druh = 'smazat'; Relative = "$rel/$($f.Name) (zaniká)"; Destination = (Assert-InsideTarget $f.FullName); Rendered = $null; Migrace = $true })
            }
            elseif ($f.Name -eq 'README.md') {
                # Generovaný soubor rozpracované 1.0.0: smaže ho krok „generované soubory, které už RBAD
                # nevydává“, nebo ho tam ohlásí jako ručně změněný.
                $planovano = @($plan | Where-Object { $_.Destination -eq $f.FullName }).Count -gt 0
                if (-not $planovano -and -not $hashes.ContainsKey("$rel/README.md")) {
                    $rucne.Add("$rel/README.md — RBAD ho neeviduje, migrace ho nechala; nahrazuje ho dev/evidence/README.md, smaž ho sám")
                }
            }
            else {
                $rucne.Add("$rel/$($f.Name) — nepatří k žádnému záznamu, migrace ho nechala na místě")
            }
        }
        foreach ($sl in @(Get-ChildItem -LiteralPath $info.Abs -Directory -Force)) {
            if ($sl.Name -notmatch $vzorSlozky) {
                $rucne.Add("$rel/$($sl.Name)/ — není složka stavu, migrace ji nechala na místě")
                continue
            }
            foreach ($f in @(Get-ChildItem -LiteralPath $sl.FullName -File -Force)) {
                if ($f.Name -eq '.gitkeep') {
                    $plan.Add(@{ Druh = 'smazat'; Relative = "$rel/$($sl.Name)/.gitkeep (zaniká)"; Destination = (Assert-InsideTarget $f.FullName); Rendered = $null; Migrace = $true })
                    continue
                }
                $m = [regex]::Match($f.Name, "^$($info.Prefix)-(\d+)-(.+)\.md$")
                if (-not $m.Success) {
                    $rucne.Add("$rel/$($sl.Name)/$($f.Name) — nemá tvar $($info.Prefix)-NNN-popis.md, migrace ho nechala na místě")
                    continue
                }
                $cislo = [int] $m.Groups[1].Value
                $novy = ConvertFrom-StaryZaznam ([IO.File]::ReadAllText($f.FullName)) $d $info.Prefix $cislo $sl.Name
                Add-PlanMigrace 'novy' "$($d.Slozka)/$($sl.Name)/$($novy.Id)-$($m.Groups[2].Value).md" $novy.Text
                $plan.Add(@{ Druh = 'smazat'; Relative = "$rel/$($sl.Name)/$($f.Name) (převeden)"; Destination = (Assert-InsideTarget $f.FullName); Rendered = $null; Migrace = $true })
                $migrovane.Add([pscustomobject]@{ Id = $novy.Id; Prefix = $d.Prefix; PuvodniId = $novy.PuvodniId; Slozka = $sl.Name })
                Add-Pocet $d.Prefix $sl.Name
                $pocetZaznamu++
            }
            foreach ($pr in @(Get-ChildItem -LiteralPath $sl.FullName -Directory -Force)) {
                $mP = [regex]::Match($pr.Name, "^$($info.Prefix)-(\d+)$")
                if (-not $mP.Success) {
                    $rucne.Add("$rel/$($sl.Name)/$($pr.Name)/ — není složka příloh záznamu, migrace ji nechala na místě")
                    continue
                }
                # Přílohy se nemění, jen se přesouvají se záznamem.
                $noveJmeno = Format-RbadId $d.Prefix ([int] $mP.Groups[1].Value)
                foreach ($priloha in @(Get-ChildItem -LiteralPath $pr.FullName -Recurse -File -Force)) {
                    $vnitrni = $priloha.FullName.Substring($pr.FullName.Length).TrimStart('\', '/').Replace('\', '/')
                    Add-PlanMigrace 'presun' "$($d.Slozka)/$($sl.Name)/$noveJmeno/$vnitrni" $null $priloha.FullName
                }
            }
        }
        if ($plan.Count -gt $predTim) {
            $stareKoreny.Add($info.Abs)
            $gitCesty.Add($rel)
            $migracniKroky.Add("$rel/ → $($d.Slozka)/: $pocetZaznamu záznamů $($d.Prefix).")
        }
    }
    # --- 0.14.x: BACKLOG.md, BUGS.md, citace-autora.md ------------------------
    foreach ($jmeno in @($zdrojeMigrace.Keys)) {
        $info = $zdrojeMigrace[$jmeno]
        $zdroj = Join-Path $targetRoot $jmeno
        $text = [IO.File]::ReadAllText($zdroj)
        $gitCesty.Add(($jmeno -replace '\\', '/'))

        if ($info.Prefix -eq 'C') {
            # Ne $citace: proměnné v PowerShellu nerozlišují velikost písmen a parametr -Citace
            # má ValidatePattern, takže přiřazení slovníku by skript shodilo.
            $mapaCitaci = Split-Citace $text
            foreach ($c in @($mapaCitaci.Keys)) {
                $radkyC = @($mapaCitaci[$c])
                $konec = $radkyC.Count
                while ($konec -gt 0 -and $radkyC[$konec - 1].Trim() -eq '') { $konec-- }
                $obsah = @("# Citace $c", '', '| | |', '|---|---|', '| **Zapsáno** | před migrací na RBAD 1.0.0 |', '') +
                    @(if ($konec -gt 0) { $radkyC[0..($konec - 1)] })
                Add-PlanMigrace 'novy' "$($values['CITACE'])/C-$($c.ToString('000')).md" (($obsah -join "`n") + "`n")
                $citacePrevedene.Add("C-$($c.ToString('000'))")
            }
            $plan.Add(@{ Druh = 'smazat'; Relative = "$jmeno (rozdělen)"; Destination = (Assert-InsideTarget $zdroj); Rendered = $null; Migrace = $true })
            $citaceMigrovany = $true
            $gitCesty.Add($values['CITACE'])
            $migracniKroky.Add("$jmeno → $($values['CITACE'])/: $($mapaCitaci.Count) citací C-NNN.md.")
            continue
        }

        $d = $info.D
        $rozdeleno = Split-Evidence $text $info.Prefix
        $registr = [IO.Path]::GetFileNameWithoutExtension($jmeno).ToUpperInvariant()
        foreach ($c in @($rozdeleno.Polozky.Keys | Sort-Object)) {
            $zTab = if ($rozdeleno.Tabulka.ContainsKey($c)) { $rozdeleno.Tabulka[$c] } else { $null }
            $puvodniId = if ($info.Prefix -eq 'B') { 'B-{0}' -f $c.ToString('000') } else { "$registr $c" }
            $pol = New-MigrovanaPolozka $d $c $rozdeleno.Polozky[$c] $zTab "migrace z $jmeno" $puvodniId
            Add-PlanMigrace 'novy' "$($d.Slozka)/$($pol.Slozka)/$($pol.Id)-$(ConvertTo-RbadSlug $pol.Nazev).md" $pol.Text
            $migrovane.Add([pscustomobject]@{ Id = $pol.Id; Prefix = $d.Prefix; PuvodniId = $puvodniId; Slozka = $pol.Slozka })
            Add-Pocet $d.Prefix $pol.Slozka
        }
        # Samotné oddělovače ze seedu (---) nejsou obecný text.
        if (($rozdeleno.Obecne -replace '(?m)^\s*-{3,}\s*$', '').Trim()) {
            $obecneText = "# Obecné poznámky`n`n*(Text z $jmeno, který nepatřil k jedné položce; převzato při migraci na RBAD 1.0.0.)*`n`n" + $rozdeleno.Obecne + "`n"
            Add-PlanMigrace 'novy' "$($d.Slozka)/obecne.md" $obecneText
        }
        $plan.Add(@{ Druh = 'smazat'; Relative = "$jmeno (rozdělen)"; Destination = (Assert-InsideTarget $zdroj); Rendered = $null; Migrace = $true })
        $migracniKroky.Add("$jmeno → $($d.Slozka)/: $($rozdeleno.Polozky.Count) záznamů $($d.Prefix).")
    }

    # --- soubor otázek → GAP ------------------------------------------------
    if ($null -ne $rozborOtazek) {
        $druhGap = Get-RbadDruh 'gap'
        $obsazena = [Collections.Generic.HashSet[long]]::new()
        foreach ($z in @($existujici | Where-Object Druh -eq 'gap')) { $null = $obsazena.Add($z.Cislo) }
        $dalsi = 1
        $poradi = @($rozborOtazek.Body | Where-Object { $null -ne $_.Cislo }) + @($rozborOtazek.Body | Where-Object { $null -eq $_.Cislo })
        foreach ($bod in $poradi) {
            $cislo = $bod.Cislo
            if ($null -eq $cislo -or $obsazena.Contains([long] $cislo)) {
                while ($obsazena.Contains([long] $dalsi) -or @($rozborOtazek.Body | Where-Object { $_.Cislo -eq $dalsi }).Count -gt 0) { $dalsi++ }
                $cislo = $dalsi
            }
            $null = $obsazena.Add([long] $cislo)
            $id = Format-RbadId 'GAP' $cislo
            $puvodniId = if ($null -ne $bod.Cislo) { "otázka $($bod.Cislo)" } else { 'otázka bez čísla' }
            $slozka = if ($bod.Vyreseno) { 'realizovano' } else { 'rozpracovano' }
            $nazevSouboru = (($bod.Nazev -replace '<br\s*/?>', ' ') -replace '~~|\*\*|`|✔', '').Trim()
            if ([string]::IsNullOrWhiteSpace($nazevSouboru)) { $nazevSouboru = $puvodniId }
            Add-PlanMigrace 'novy' "$($druhGap.Slozka)/$slozka/$id-$(ConvertTo-RbadSlug $nazevSouboru).md" (New-MigrovanyGap $id $bod "migrace z $otazkyRel" $puvodniId)
            $migrovane.Add([pscustomobject]@{ Id = $id; Prefix = 'GAP'; PuvodniId = $puvodniId; Slozka = $slozka })
            Add-Pocet 'GAP' $slozka
        }
        if ($rozborOtazek.Obecne) {
            $obecneText = "# Obecné poznámky`n`n*(Text z $otazkyRel, který nebyl otázkou; převzato při migraci na RBAD 1.0.0.)*`n`n" + $rozborOtazek.Obecne + "`n"
            Add-PlanMigrace 'novy' "$($druhGap.Slozka)/obecne.md" $obecneText
        }
        $plan.Add(@{ Druh = 'smazat'; Relative = "$otazkyRel (převeden)"; Destination = (Assert-InsideTarget (Join-Path $targetRoot $otazkyRel)); Rendered = $null; Migrace = $true })
        $gitCesty.Add($otazkyRel)
        $migracniKroky.Add("$otazkyRel ($($rozborOtazek.Tvar)) → $($druhGap.Slozka)/: $($rozborOtazek.Body.Count) záznamů GAP.")
    }

    # --- pole Zdroj otevřených zadání ----------------------------------------
    # Odkazy se nepřepisují (dohledají se přes Původní ID), kromě pole Zdroj u zadání, která ještě
    # půjdou do sprintu: to čte new-sprint.ps1 (spec 5.10).
    $mapaId = @{}
    foreach ($z in $migrovane) {
        foreach ($cast in ($z.PuvodniId -split '[,;]')) {
            if (-not [string]::IsNullOrWhiteSpace($cast)) { $mapaId[(ConvertTo-RbadIdKlic $cast)] = $z.Id }
        }
    }
    $zadaniDir = Join-Path $targetRoot 'dev/zadani'
    if ($mapaId.Count -gt 0 -and (Test-Path -LiteralPath $zadaniDir -PathType Container)) {
        $vzorPuvodni = '(?i)\b(?:[PB]-?\d+|(?:BACKLOG|CHANGES)\s+\d+)\b|otázka\s+\d+'
        foreach ($task in @(Get-ChildItem -LiteralPath $zadaniDir -Filter 'Z-*.md' -File)) {
            $obsahZ = [IO.File]::ReadAllText($task.FullName)
            if ((Get-RbadPole $obsahZ 'Stav') -notin @('čeká', 'v práci', 'blokováno')) { continue }
            $zdrojZ = Get-RbadPole $obsahZ 'Zdroj'
            if ([string]::IsNullOrWhiteSpace($zdrojZ)) { continue }
            $nezname = [Collections.Generic.List[string]]::new()
            $novyZdroj = [regex]::Replace($zdrojZ, $vzorPuvodni, {
                    param($shoda)
                    $klic = ConvertTo-RbadIdKlic $shoda.Value
                    if ($mapaId.ContainsKey($klic)) { return $mapaId[$klic] }
                    $nezname.Add($shoda.Value)
                    return $shoda.Value
                })
            foreach ($n in $nezname) {
                $rucne.Add("dev/zadani/$($task.Name) — Zdroj '$n' migrace v evidenci nenašla; oprav ho ručně")
            }
            if ($novyZdroj -eq $zdrojZ) { continue }
            Add-PlanMigrace 'novy' "dev/zadani/$($task.Name)" (Set-RbadPole $obsahZ.Replace("`r`n", "`n") 'Zdroj' $novyZdroj)
            $gitCesty.Add("dev/zadani/$($task.Name)")
            $migracniKroky.Add("dev/zadani/$($task.Name): Zdroj '$zdrojZ' → '$novyZdroj'.")
        }
    }

    # --- otevřený sprint, kolize a necommitnuté změny ----------------------------
    # Otevřený sprint nemá Výchozí commit, takže by po migraci nešel sestavit rozsah jeho revize
    # (R-002 N2). Odmítá se jen skutečný převod; -Update projektu, který už převedený je, projde.
    $jePrace = @($plan | Where-Object { $_.ContainsKey('Migrace') }).Count -gt 0
    $sprinty = @(if (Test-Path -LiteralPath (Join-Path $targetRoot 'dev') -PathType Container) {
            Get-ChildItem -LiteralPath (Join-Path $targetRoot 'dev') -Filter 'sprint-*.md' -File })
    if ($jePrace -and $sprinty.Count -gt 0) {
        throw ("Migrace na RBAD 1.0.0 nejde provést nad otevřeným sprintem ($($sprinty.Name -join ', ')). " +
            'Dokonči ho starými nástroji (close-sprint.ps1) a spusť -Update znovu; bez Výchozího commitu ' +
            'by nešel sestavit rozsah jeho revize. Nic se nezapsalo.')
    }

    # Čísla se zachovávají, takže záznam, který už v dev/evidence/ je, by se přepsal. To se nedělá.
    $kolize = [Collections.Generic.List[string]]::new()
    $videne = @{}
    foreach ($z in $migrovane) {
        if ($videne.ContainsKey($z.Id)) { $kolize.Add("$($z.Id) vzniká dvakrát (Původní ID $($videne[$z.Id]) a $($z.PuvodniId))") }
        else { $videne[$z.Id] = $z.PuvodniId }
        $uz = @($existujici | Where-Object Id -eq $z.Id)
        if ($uz.Count -gt 0) { $kolize.Add("$($z.Id) už v evidenci je ($($uz[0].Slozka)/$($uz[0].Soubor.Name))") }
    }
    foreach ($polozka in @($plan | Where-Object { $_.ContainsKey('Migrace') -and $_.Druh -in @('novy', 'presun') -and $_.Relative -notlike 'dev/zadani/*' })) {
        if (Test-Path -LiteralPath $polozka.Destination) { $kolize.Add("$($polozka.Relative) už existuje") }
    }
    if ($kolize.Count -gt 0) {
        throw ("Migrace evidence by přepsala existující záznamy; nic se nezapsalo:`n  " + ($kolize -join "`n  ") +
            "`nSrovnej evidenci ručně (číslo se při migraci zachovává) a spusť -Update znovu.")
    }

    if ($gitCesty.Count -gt 0) {
        $jeGit = Test-Path -LiteralPath (Join-Path $targetRoot '.git')
        if (-not $jeGit -and -not $Force) {
            throw ("Migrace na 1.0.0 převede a smaže $(@($gitCesty) -join ', '). Cíl není git " +
                'repozitář, takže by nezůstala záloha. Zazálohuj projekt a spusť s -Force.')
        }
        if ($jeGit) {
            $zmeny = @(& git -C $targetRoot status --porcelain --untracked-files=all -- @($gitCesty) 2>$null | Where-Object { $_ })
            if ($zmeny.Count -gt 0 -and -not $Force) {
                throw ("Migrace na 1.0.0 převede a smaže soubory, které mají necommitnuté změny:`n" +
                    ($zmeny -join "`n") + "`nCommitni je — git je záloha stavu před migrací — a spusť znovu.")
            }
            $headHash = (& git -C $targetRoot rev-parse --short HEAD 2>$null)
        }
    }

    if ($migrovane.Count -gt 0) {
        # Ne $prefix: proměnné nerozlišují velikost písmen a parametr -Prefix nese prefix autora.
        $souhrn = foreach ($druhPrefix in @('REQ', 'BUG', 'GAP')) {
            $casti = @(foreach ($sl in @('rozpracovano', 'realizovano', 'odlozeno', 'zamitnuto')) {
                    $n = if ($pocty.ContainsKey("$druhPrefix/$sl")) { $pocty["$druhPrefix/$sl"] } else { 0 }
                    "$sl $n"
                })
            $celkem = @($migrovane | Where-Object Prefix -eq $druhPrefix).Count
            if ($celkem -gt 0) { "$druhPrefix $celkem ($($casti -join ', '))" }
        }
        $migracniKroky.Add("Evidence po převodu: $(@($souhrn) -join '; ').")
    }

    foreach ($pozustatek in @('dev/agent-vyvojar.md', 'dev/OTEVRENE.md')) {
        if (Test-Path -LiteralPath (Join-Path $targetRoot $pozustatek) -PathType Leaf) {
            $zastarale.Add("$pozustatek — v RBAD 1.0.0 zaniká (DEV je subagent); přenes, co platí, a smaž ho")
        }
    }

    # Kostra nové evidence, i když projekt neměl co převést.
    $novePlanovane = @($plan | ForEach-Object { $_.Destination })
    $kostra = @()
    foreach ($druh in @('evidence/req', 'evidence/bug', 'evidence/gap', 'evidence/spec')) {
        foreach ($st in @('rozpracovano', 'realizovano', 'odlozeno', 'zamitnuto')) { $kostra += "dev/$druh/$st/.gitkeep" }
    }
    $kostra += 'dev/changelog/nevydano/.gitkeep'
    foreach ($rel in $kostra) {
        $cesta = Assert-InsideTarget (Join-Path $targetRoot $rel)
        $slozka = Split-Path -Parent $cesta
        $uzJe = (Test-Path -LiteralPath $slozka -PathType Container) -or
            @($novePlanovane | Where-Object { $_.StartsWith($slozka + [IO.Path]::DirectorySeparatorChar) }).Count -gt 0
        if (-not $uzJe) { $plan.Add(@{ Druh = 'novy'; Relative = $rel; Destination = $cesta; Rendered = '' }) }
    }
}

# --- odvozené přehledy a hook v téže transakci (R-005 N4) ---------------------
# Přehledy jsou odvozené ze souborů, proto se jejich text sestaví až nad zapsaným stavem, ale zápis je
# položka plánu: žurnál ho vrátí jako všechno ostatní. Hook nového autora taky; dřív se psal až po
# uzavření transakce a jeho selhání nechalo instalaci napůl.
function Add-PlanPrehled {
    # Přehled jde na konec plánu (před manifest), aby se sestavil nad zapsanými záznamy. Když už plán
    # ten soubor zapisuje (seed), položka se nahradí: dvě položky téže cesty by si přepsaly zálohu
    # .rbad-bak a obnova by vrátila mezistav. Původní text zůstane jako náhradní, kdyby generátor nic nedal.
    param([string] $Relative, [string] $Cesta, [scriptblock] $Generator)
    $nahradni = $null
    $drive = @($plan | Where-Object { $_.Destination -eq $Cesta })
    foreach ($d in $drive) {
        $nahradni = $d.Rendered
        $null = $plan.Remove($d)
    }
    $plan.Add(@{ Druh = 'prehled'; Relative = $Relative; Destination = $Cesta; Rendered = $nahradni; Generator = $Generator })
}
Add-PlanPrehled 'dev/evidence/INDEX.md' (Assert-InsideTarget (Join-Path $targetRoot 'dev/evidence/INDEX.md')) {
    if ([IO.Directory]::Exists((Join-Path $targetRoot 'dev/evidence'))) { New-RbadIndexText -Root $targetRoot } }
$slozkaCitaci = if ($values['CITACE'] -ne 'vypnuto') { Join-Path $targetRoot $values['CITACE'] } else { $null }
if ($citaceMigrovany -and $null -ne $slozkaCitaci) {
    Add-PlanPrehled "$($values['CITACE'])/INDEX.md" (Assert-InsideTarget (Join-Path $slozkaCitaci 'INDEX.md')) {
        if ([IO.Directory]::Exists($slozkaCitaci)) { New-RbadCitaceIndexText $slozkaCitaci } }
}

# Nový autor dostane pre-commit hook hned: hooky git neklonuje. Proveditelnost se ověří teď, před
# prvním zápisem; vlastní (cizí) hook projektu se nepřepisuje a instalace jen vypíše řádek k doplnění.
$hookUpozorneni = $null
if ($Autor) {
    $hookCesta = if (Test-Path -LiteralPath (Join-Path $targetRoot '.git')) { Get-RbadHookCesta -Root $targetRoot } else { $null }
    if ($null -eq $hookCesta) {
        $hookUpozorneni = 'Cíl není git repozitář; hook nainstaluj po git init: tools/install-hooks.ps1'
    }
    elseif (Test-Path -LiteralPath $hookCesta -PathType Container) {
        throw "Místo pre-commit hooku je složka ($hookCesta); hook nejde zapsat. Odstraň ji a spusť znovu. Nic se nezapsalo."
    }
    else {
        $hookObsah = Get-RbadHookObsah
        $hookPridat = $true
        if (Test-Path -LiteralPath $hookCesta -PathType Leaf) {
            $stavajici = [IO.File]::ReadAllText($hookCesta)
            if ($stavajici -notmatch [regex]::Escape($script:RbadHookZnacka)) {
                $hookPridat = $false
                $hookUpozorneni = ("V projektu už je vlastní pre-commit hook ($hookCesta); nepřepisuje se. Doplň do něj řádek: " +
                    'pwsh -NoProfile -File "$(git rev-parse --show-toplevel)/tools/check-vlastnictvi.ps1" -Staged || exit 1')
            }
            elseif ($stavajici.Replace("`r`n", "`n") -eq $hookObsah) { $hookPridat = $false }
            else {
                try { ([IO.File]::Open($hookCesta, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::ReadWrite)).Dispose() }
                catch { throw "Pre-commit hook $hookCesta nejde přepsat ($($_.Exception.Message)); oprav práva nebo atribut jen pro čtení a spusť znovu. Nic se nezapsalo." }
            }
        }
        else {
            $slozkaHooku = Split-Path -Parent $hookCesta
            if (Test-Path -LiteralPath $slozkaHooku -PathType Container) {
                $sonda = Join-Path $slozkaHooku ('.rbad-sonda-' + [Guid]::NewGuid().ToString('N'))
                try { [IO.File]::WriteAllText($sonda, ''); Remove-Item -LiteralPath $sonda -Force }
                catch { throw "Do složky hooků $slozkaHooku nejde zapsat pre-commit hook ($($_.Exception.Message)). Nic se nezapsalo." }
            }
        }
        if ($hookPridat) {
            $plan.Add(@{ Druh = 'hook'; Relative = '.git/hooks/pre-commit'; Destination = $hookCesta; Rendered = $hookObsah })
        }
    }
}

# --- manifest -------------------------------------------------------------
# Pořadí klíčů musí být stabilní, jinak i -Update beze změn vyrobí jiný soubor
# a v gitu z toho je šum, který se nedá odlišit od skutečné změny.
$ulozene = [ordered]@{}
# OTAZKY zaniká (soubor otázek nahradily záznamy GAP). Soubor, který migrace nepřevedla, si cestu
# nechá pod OTAZKY_NEPREVEDENO; klíč zmizí při -Update, kdy už soubor neexistuje (R-002 N5).
foreach ($key in @('PROJEKT', 'POPIS', 'STACK', 'BUILD', 'TEST', 'KONCEPT', 'ARCHITEKTURA', 'CITACE', 'OTAZKY_NEPREVEDENO', 'VETEV_VYVOJ', 'VETEV_VYDANI', 'DEV_MODEL', 'DEV_EFFORT', 'REV_MODEL', 'REV_EFFORT', 'REV_CESTY', 'TEST_DILCI', 'TEST_PLNY', 'SPRINT_MAX', 'KOL_OPRAV')) {
    if ($key -eq 'OTAZKY_NEPREVEDENO') {
        if ($null -ne $otazkyNeprevedeno) { $ulozene[$key] = $otazkyNeprevedeno }
        continue
    }
    $ulozene[$key] = $values[$key]
}
# Klíče se řadí ordinálně: podle kultury by se pořadí (třeba front FRONTA-CH a FRONTA-HA) lišilo mezi
# autory a každý -Update by manifest přeskládal (R-005 N13).
$ordinalne = { param($k) [string] $k }
$serazeneHashe = [ordered]@{}
foreach ($key in @(Get-RbadSerazene @($hashes.Keys) $ordinalne)) { $serazeneHashe[$key] = $hashes[$key] }
$serazeneHlavicky = [ordered]@{}
# Hlavičky, které RBAD už neřídí (BACKLOG.md a BUGS.md do 1.0.0), z manifestu vypadnou.
foreach ($key in @(Get-RbadSerazene @($hlavicky.Keys | Where-Object { Test-RizenaHlavicka $_ }) $ordinalne)) {
    $serazeneHlavicky[$key] = $hlavicky[$key]
}
$serazenePredchozi = [ordered]@{}
foreach ($druh in @('generovane', 'hlavicky')) {
    $platne = if ($druh -eq 'generovane') { $hashes } else { $serazeneHlavicky }
    $sekce = [ordered]@{}
    foreach ($key in @(Get-RbadSerazene @($predchozi[$druh].Keys | Where-Object { $platne.Contains($_) }) $ordinalne)) {
        if ($predchozi[$druh][$key].Count -gt 0) { $sekce[$key] = @($predchozi[$druh][$key]) }
    }
    if ($sekce.Count -gt 0) { $serazenePredchozi[$druh] = $sekce }
}
$novyManifest = [ordered]@{
    RBAD       = 'https://local/_dev'
    verze       = $RBADVerze
    instalovano = if ($null -ne $manifest -and $manifest.PSObject.Properties.Name -contains 'instalovano') { $manifest.instalovano } else { $values['DATUM'] }
    aktualizace = $values['DATUM']
    hodnoty     = $ulozene
    # Autoři projektu (BACKLOG 60): prefix a vlastník; prefix se neopakuje, vlastník je právě jeden.
    autori      = @($autoriSeznam)
    generovane  = $serazeneHashe
    hlavicky    = $serazeneHlavicky
}
if ($serazenePredchozi.Count -gt 0) { $novyManifest['predchozi'] = $serazenePredchozi }
# Čísla bez prefixu, která převedla migrace (60.B): za stará je check-dev a kontrola vlastnictví
# berou hned, ne až po commitu; samotný git index starý záznam nedokazuje (R-005 N3).
$prevedena = [Collections.Generic.List[string]]::new()
if ($null -ne $manifest -and $manifest.PSObject.Properties.Name -contains 'prevedena' -and $null -ne $manifest.prevedena) {
    foreach ($id in @($manifest.prevedena)) { if ($id -and -not $prevedena.Contains([string] $id)) { $prevedena.Add([string] $id) } }
}
foreach ($id in @(@($migrovane | ForEach-Object Id) + @($citacePrevedene))) {
    if ($id -and -not $prevedena.Contains([string] $id)) { $prevedena.Add([string] $id) }
}
if ($prevedena.Count -gt 0) {
    $novyManifest['prevedena'] = @(Get-RbadSerazene $prevedena.ToArray() { param($id) $x = ConvertFrom-RbadIdLibovolne $id; if ($x) { "$($x.Druh)|" + (Get-RbadRazeni $x.Druh $id) } else { "~$id" } })
}
if ($Autor) {
    # Nový autor mění ve sdíleném manifestu jen seznam autorů a otisk hlavičky své fronty; verze,
    # hodnoty a otisky generovaných souborů zůstávají, jak je projekt má.
    $novyManifest = [ordered]@{}
    foreach ($p in $manifest.PSObject.Properties) { $novyManifest[$p.Name] = $p.Value }
    if (-not $novyManifest.Contains('autori')) {
        $uprava = [ordered]@{}
        foreach ($k in @($novyManifest.Keys)) {
            $uprava[$k] = $novyManifest[$k]
            if ($k -eq 'hodnoty') { $uprava['autori'] = $null }
        }
        $novyManifest = $uprava
    }
    $novyManifest['autori'] = @($autoriSeznam)
    $novyManifest['hlavicky'] = $serazeneHlavicky
}
$manifestText = ($novyManifest | ConvertTo-Json -Depth 5) + "`n"
# Nový autor ve vlastním klonu, kde už všechno je, manifest nemění: necommitoval by se prázdný commit.
$manifestBeze = $Autor -and $manifestExists -and
    (Read-Utf8 $manifestPath).Replace("`r`n", "`n") -eq $manifestText.Replace("`r`n", "`n")
if (-not $manifestBeze) {
    $plan.Add(@{
            Druh        = 'manifest'
            Relative    = 'dev/.rbad.json'
            Destination = Assert-InsideTarget $manifestPath
            Rendered    = $manifestText
        })
}

# --- provedení plánu v jedné transakci ------------------------------------
# Manifest je v plánu záměrně poslední: když cokoli selže, vrátí se všechno včetně něj,
# takže projekt nikdy nezůstane mezi starým manifestem a novými soubory.
if ($PSCmdlet.ShouldProcess($targetRoot, "Zapsat $($plan.Count) souborů RBAD")) {
    $zurnalPolozky = @($plan | ForEach-Object {
            @{
                cesta      = $_.Destination
                existoval  = Test-Path -LiteralPath $_.Destination -PathType Leaf
                # Přesun (migrace příloh a obecne.md) se vrací přesunem zpátky, ne obnovou ze zálohy.
                presunutoZ = if ($_.Druh -eq 'presun') { [string] $_.Zdroj } else { '' }
                smazano    = ($_.Druh -eq 'smazat')
            }
        })

    $zurnal = [ordered]@{
        operace  = if ($Update) { 'update' } else { 'install' }
        verze    = $RBADVerze
        zahajeno = Format-RbadCas 's'
        # 'probiha' → obnova vrací; 'dokonceno' (zapíše se před mazáním záloh) → jen úklid.
        stav     = 'probiha'
        polozky  = $zurnalPolozky
    }
    Write-TextFile $zurnalPath (($zurnal | ConvertTo-Json -Depth 5) + "`n")

    try {
        foreach ($polozka in $plan) {
            if ($polozka.Druh -eq 'smazat') {
                # Přesun do .rbad-bak, ne smazání: při chybě se soubor vrátí jako všechno ostatní.
                Invoke-SOpakovanim { [IO.File]::Move($polozka.Destination, "$($polozka.Destination).rbad-bak") }
            }
            elseif ($polozka.Druh -eq 'presun') {
                # Jen pracovní strom, žádný git mv: index migrace nemění (R-002 N1).
                $slozkaCile = Split-Path -Parent $polozka.Destination
                if (-not (Test-Path -LiteralPath $slozkaCile -PathType Container)) {
                    New-Item -ItemType Directory -Path $slozkaCile -Force | Out-Null
                }
                Invoke-SOpakovanim { [IO.File]::Move($polozka.Zdroj, $polozka.Destination) }
            }
            elseif ($polozka.Druh -eq 'prehled') {
                # Odvozený přehled: text až nad zapsanými záznamy; beze změny se nepřepisuje.
                $text = & $polozka.Generator
                if ($null -eq $text) { $text = $polozka.Rendered }
                if ($null -eq $text) { continue }
                $text = ([string] $text).Replace("`r`n", "`n")
                if ((Test-Path -LiteralPath $polozka.Destination -PathType Leaf) -and
                    [IO.File]::ReadAllText($polozka.Destination).Replace("`r`n", "`n") -ceq $text) { continue }
                Set-FileAtomic $polozka.Destination $text
            }
            else {
                Set-FileAtomic $polozka.Destination $polozka.Rendered
                if ($polozka.Druh -eq 'hook' -and (Test-RbadUnix)) {
                    & chmod +x $polozka.Destination
                    if ($LASTEXITCODE -ne 0) { throw "chmod +x $($polozka.Destination) selhal" }
                }
            }
            $zapsano.Add($polozka.Relative)
        }
        # Účinek pravidla identity ověří git nad zapsaným .gitignore, ještě v transakci: negace nebo
        # vnořený .gitignore by identitu pustily do commitu a další klon by převzal cizí prefix (R-005 N10).
        if ($jeGitRepo) {
            $polozka = @{ Relative = "$ignoreProjektuRel (git check-ignore $identitaRel)" }
            $ci = Invoke-RbadGit -Root $targetRoot -Argumenty @('check-ignore', '-q', '--', $identitaRel) -Tichy
            if ($ci.Kod -ne 0) {
                throw ("git neignoruje $identitaRel, ačkoli .gitignore řádek má (negace '!' nebo vnořený .gitignore?). " +
                    "Které pravidlo rozhoduje, ukáže: git check-ignore -v --no-index -n $identitaRel. Oprav pravidla a spusť znovu.")
            }
        }
        # Poslední krok transakce: od téhle chvíle se nic nevrací, jen uklízí (R-003 N1). Selže-li
        # sám zápis značky, catch vrátí všechno jako u každé jiné chyby zápisu.
        $polozka = @{ Relative = 'dev/.rbad-journal.json (značka dokončení)' }
        Set-JournalDokonceno $zurnal $zurnalPath
    }
    catch {
        $chyba = $_
        Write-Host ''
        Write-Host "Zápis selhal na $($polozka.Relative): $($chyba.Exception.Message)" -ForegroundColor Red
        Write-Host 'Vracím projekt do stavu před spuštěním…'
        $ok = Restore-FromJournal $zurnalPolozky 'chybě zápisu'
        Write-Host ''
        if ($ok) {
            Remove-JournalArtifacts $zurnalPolozky $zurnalPath
            Write-Host 'Projekt je ve stavu před spuštěním. Odstraň příčinu a spusť znovu; -Force není potřeba.'
        }
        else {
            # Zálohy ani žurnál se nemažou: .rbad-bak je jediná kopie původního souboru
            # a žurnál řekne dalšímu běhu, že má obnovu dokončit.
            Write-Host 'Obnova nebyla úplná. Původní podoba zůstala v souborech *.rbad-bak;' -ForegroundColor Red
            Write-Host 'další spuštění install.ps1 se ji pokusí dokončit.' -ForegroundColor Red
        }
        exit 1
    }

    Remove-JournalArtifacts $zurnalPolozky $zurnalPath

    # Prázdné složky staré evidence (dev/pozadavky/, dev/chyby/) po převodu zmizí. Co v nich zůstalo
    # (ohlášeno k ručnímu dořešení), zůstane i se složkou.
    foreach ($koren in $stareKoreny) {
        if (-not (Test-Path -LiteralPath $koren -PathType Container)) { continue }
        $slozky = @(Get-ChildItem -LiteralPath $koren -Recurse -Directory -Force | Sort-Object { $_.FullName.Length } -Descending)
        foreach ($s in @($slozky) + @(Get-Item -LiteralPath $koren -Force)) {
            if (@(Get-ChildItem -LiteralPath $s.FullName -Force).Count -eq 0) {
                Remove-Item -LiteralPath $s.FullName -Force -ErrorAction SilentlyContinue
            }
        }
    }
}

# --- kontrola instrukčních souborů ---------------------------------------
# Projekt mohl mít CLAUDE.md dřív než RBAD. Seed ho nepřepisuje, takže když neobsahuje
# import AGENTS.md, Claude Code pravidla vůbec nenačte a nikdo se to nedozví (nález A05).
$instrukce = [Collections.Generic.List[string]]::new()
foreach ($jmeno in @('CLAUDE.md', '.github/copilot-instructions.md', '.cursorrules')) {
    $cesta = Join-Path $targetRoot $jmeno
    if (-not (Test-Path -LiteralPath $cesta -PathType Leaf)) { continue }
    $text = [IO.File]::ReadAllText($cesta)
    if ($text -notmatch 'AGENTS\.md') {
        $instrukce.Add("$jmeno — neodkazuje na AGENTS.md; nástroj tím pravidla nenačte")
    }
}

# --- shrnutí --------------------------------------------------------------
$rezim = if ($Autor) { 'Nový autor' } elseif ($Update) { 'Aktualizace' } else { 'Instalace' }
Write-Host ''
Write-Host "$rezim RBAD v$RBADVerze → $targetRoot"
if ($migrace) { Write-Host "Migrace verze: $migrace" -ForegroundColor Yellow }
$popisVetve = if ($vetevAutora) { $vetevAutora } else { 'vývojová větev projektu' }
Write-Host "Autor v tomhle klonu: $prefixAutora (pracovní větev $popisVetve)$(if ($autorPridan) { ', nově v autori' } else { '' })"
Write-Host ''
if ($zapsano.Count -gt 0) {
    Write-Host 'Zapsáno:'
    $zapsano | ForEach-Object { Write-Host "  + $_" }
}
if ($preskoceno.Count -gt 0) {
    Write-Host ''
    Write-Host 'Přeskočeno:'
    $preskoceno | ForEach-Object { Write-Warning "  ~ $_" }
}
if ($obnoveno.Count -gt 0) {
    Write-Host ''
    Write-Host 'Zastaralé podoby z dřívějších verzí RBAD (otisk sedí na dřívější vygenerovaný), přepsáno bez -Force:'
    $obnoveno | ForEach-Object { Write-Host "  ~ $_" }
}
if ($zachovano.Count -gt 0) {
    Write-Host ''
    Write-Warning 'Původní obsah těchto souborů byl zachován pod značkou projektové části.'
    Write-Warning 'Projdi je a nech si jen to, co pořád platí:'
    $zachovano | ForEach-Object { Write-Warning "  ~ $_" }
}
if ($zastarale.Count -gt 0) {
    Write-Host ''
    Write-Warning 'Zastaralé soubory:'
    $zastarale | ForEach-Object { Write-Warning "  ~ $_" }
}
if ($instrukce.Count -gt 0) {
    Write-Host ''
    Write-Warning 'Instrukční soubory nástrojů:'
    $instrukce | ForEach-Object { Write-Warning "  ~ $_" }
    Write-Warning '  Do CLAUDE.md patří jediný řádek: @AGENTS.md'
}
if ($bezZnacky.Count -gt 0) {
    Write-Host ''
    Write-Warning 'Tyhle soubory nemají značku projektové části, takže jejich procesní hlavičku'
    Write-Warning 'RBAD neaktualizuje. Vlož do nich řádek se značkou nad projektová data:'
    $bezZnacky | ForEach-Object { Write-Warning "  ~ $_" }
}
if ($migracniKroky.Count -gt 0) {
    Write-Host ''
    Write-Host 'Migrace na 1.0.0 — evidence převedena do malých souborů:'
    $migracniKroky | ForEach-Object { Write-Host "  > $_" -ForegroundColor Yellow }
    if ($headHash) {
        # Migrace index nemění (spec 5.10); přejmenování git pozná při commitu podle obsahu.
        $kPridani = @(@('dev') + @($gitCesty | Where-Object { $_ -notlike 'dev/*' }) | Select-Object -Unique)
        Write-Host ''
        Write-Host "Původní soubory jsou v gitu naposledy v commitu $headHash; doporučený commit:"
        Write-Host "  git add -A -- $($kPridani -join ' ') && git commit -m 'RBAD 1.0.0: evidence REQ, BUG, GAP (před migrací $headHash)'"
        # Převedené záznamy mají starý tvar čísla (60.B); manifest je vede v poli prevedena, takže je
        # check-dev i kontrola vlastnictví berou za staré hned, bez git add (R-005 N3).
    }
}
if ($prejmenovaniKroky.Count -gt 0) {
    Write-Host ''
    Write-Host "Stav ARCH a fronta patří autorovi ${prefixAutora}:"
    $prejmenovaniKroky | ForEach-Object { Write-Host "  > $_" -ForegroundColor Yellow }
}
# Zapsané soubory podle vlastníka (AGENTS.md § Vlastnictví souborů): hook nedovolí vlastníky míchat,
# proto zvláštní commity (R-004 N3). Výjimka v hooku se nezavádí. Identita klonu se necommituje.
$zapsaneCesty = @($zapsano | ForEach-Object { $_ -replace ' \([^)]*\)$', '' } | Where-Object { $_ -ne $identitaRel -and $_ -notlike '.git/*' } | Select-Object -Unique)
$archCesty = @($zapsaneCesty | Where-Object { $_ -eq $gitignoreRel -or $_ -cmatch '^dev/agent-architekt(-[A-Z]{2,4})?\.md$' -or $_ -cmatch $VzorFronty })
$devCesty = @($zapsaneCesty | Where-Object { $_ -eq $ignoreProjektuRel -or $_ -eq $atributyRel })
$devText = $devCesty -join ' '
$devZprava = @($devCesty | ForEach-Object { if ($_ -eq $ignoreProjektuRel) { ".gitignore ignoruje $identitaRel" } else { '.gitattributes slučuje přehledy' } }) -join ', '
if ($Update -and ($archCesty.Count -gt 0 -or $devCesty.Count -gt 0)) {
    $generovaneCesty = @($zapsaneCesty | Where-Object { $archCesty -notcontains $_ -and $devCesty -notcontains $_ })
    Write-Host ''
    Write-Host 'Doporučené commity (hook nedovolí míchat vlastníky: generované soubory, ARCH a DEV zvlášť):'
    if ($generovaneCesty.Count) {
        $g = $generovaneCesty -join ' '
        Write-Host "  git add -A -- $g; git commit -m `"RBAD v${RBADVerze}: aktualizace procesních souborů`" -- $g"
    }
    if ($archCesty.Count) {
        $a = $archCesty -join ' '
        $zprava = if ($archCesty.Count -eq 1 -and $archCesty[0] -eq $gitignoreRel) { "$gitignoreRel ignoruje prace/" } else { "stav ARCH a fronta autora $prefixAutora" }
        Write-Host "  git add -A -- $a; git -c rbad.role=arch commit -m `"RBAD v${RBADVerze}: $zprava`" -- $a"
    }
    if ($devCesty.Count) {
        Write-Host "  git add -- $devText; git -c rbad.role=dev commit -m `"RBAD v${RBADVerze}: $devZprava`" -- $devText"
    }
}
if ($Autor) {
    $commityAutora = [Collections.Generic.List[string]]::new()
    if ($zapsaneCesty -contains 'dev/.rbad.json') {
        $commityAutora.Add("  git add -- dev/.rbad.json; git commit -m `"RBAD: autor $prefixAutora`" -- dev/.rbad.json")
    }
    if ($devCesty.Count) {
        $commityAutora.Add("  git add -- $devText; git -c rbad.role=dev commit -m `"RBAD: $devZprava`" -- $devText")
    }
    if ($souboryAutora.Count) {
        $a = $souboryAutora -join ' '
        $commityAutora.Add("  git add -- $a; git -c rbad.role=arch commit -m `"ARCH ${prefixAutora}: stav ARCH a fronta`" -- $a")
    }
    Write-Host ''
    if ($commityAutora.Count) {
        Write-Host 'Doporučené commity (hook nedovolí míchat vlastníky):'
        $commityAutora | ForEach-Object { Write-Host $_ }
    }
    Write-Host "Pracuj na větvi $popisVetve; po uzavření sprintu ji pushni a otevři MR do $($values['VETEV_VYVOJ']) (check-dev.ps1 -PredMR)."
    if ($hookUpozorneni) {
        Write-Host ''
        Write-Warning $hookUpozorneni
    }
}
if ($rucne.Count -gt 0) {
    Write-Host ''
    Write-Warning 'K ručnímu dořešení po migraci:'
    $rucne | ForEach-Object { Write-Warning "  ~ $_" }
}
if (-not $Update -and -not $Autor) {
    Write-Host ''
    Write-Host 'Dál doplň ručně:'
    Write-Host "  1. $($values['KONCEPT']) — cíle a kritéria, kterými se poměřuje každý nápad"
    Write-Host "  2. $($values['ARCHITEKTURA']) — strukturu řešení"
    Write-Host '  3. AGENTS.md § Zásady projektu — pokud pro tenhle projekt platí jiné'
    $gitDir = Join-Path $targetRoot '.git'
    if (-not (Test-Path -LiteralPath $gitDir)) {
        Write-Host ''
        Write-Warning 'Cíl není git repozitář; new-sprint.ps1 a close-sprint.ps1 to vyžadují.'
    }
}
Write-Host ''
Write-Host 'Skript nic necommitoval.'

# Výslovná nula: bez ní zůstane $LASTEXITCODE z předchozího běhu a volající
# nepozná úspěch od cizího selhání.
exit 0
