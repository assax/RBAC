<#
.SYNOPSIS
Testy víc autorů v jednom projektu (BACKLOG 60): prefix autora v nových číslech, staré záznamy
bez prefixu, kontroly check-dev, sync-prehledy, sloučení dvou klonů a instalátor (-Prefix, -Autor,
migrace stavu ARCH a fronty).

.DESCRIPTION
Každý autor má svůj klon, pracovní větev a ARCH. Čísla nese prefix autora (`Z-RL-001`,
`REQ-KK-00001`, `C-RL-001`, `R-RL-001`, sprint `RL-001`), takže dva klony nevyrobí stejné číslo.
Identitu klonu zakládá instalátor; pomocná funkce `Set-TestAutor` (`pomocne-autor.ps1`) jen
v jednom adresáři přepíná autory, což instalátor z principu nedovolí.

.EXAMPLE
pwsh -NoProfile -File .\tests\test-autori.ps1
#>
[CmdletBinding()]
# -Jen: jen scénáře, jejichž název odpovídá regulárnímu výrazu (pro ladění; run.ps1 ho nepředává).
param([string] $Verze, [string] $Jen)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent $PSScriptRoot
if (-not $Verze) {
    $Verze = (Get-ChildItem -LiteralPath $repo -Directory |
        Where-Object Name -match '^v\d+\.\d+\.\d+$' |
        Sort-Object { [version] $_.Name.Substring(1) } |
        Select-Object -Last 1).Name
}
$installer = Join-Path $repo "$Verze/install.ps1"
. (Join-Path $PSScriptRoot 'pomocne-autor.ps1')

$koren = Join-Path ([IO.Path]::GetTempPath()) ('rbad-aut-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $koren -Force | Out-Null
$utf8 = [Text.UTF8Encoding]::new($false)

$vysledky = [Collections.Generic.List[hashtable]]::new()

function Test-Scenar {
    param([string] $Nazev, [scriptblock] $Telo)
    if ($Jen -and $Nazev -notmatch $Jen) { return }
    try {
        & $Telo
        $vysledky.Add(@{ Nazev = $Nazev; Ok = $true })
        Write-Host ('  [ok]    {0}' -f $Nazev) -ForegroundColor Green
    }
    catch {
        $vysledky.Add(@{ Nazev = $Nazev; Ok = $false })
        Write-Host ('  [CHYBA] {0}' -f $Nazev) -ForegroundColor Red
        Write-Host ('          {0}' -f $_.Exception.Message)
    }
}

function Assert-True {
    param([bool] $Podminka, [string] $Zprava)
    if (-not $Podminka) { throw $Zprava }
}

function Invoke-Nastroj {
    param([string] $Projekt, [string] $Nastroj, [string[]] $Argumenty = @())
    $vystup = & pwsh -NoProfile -File (Join-Path $Projekt "tools/$Nastroj") @Argumenty 2>&1 | Out-String
    $kod = $LASTEXITCODE
    $vystup = [regex]::Replace($vystup, '\r?\n[ \t]*\|[ \t]?', ' ')
    return [pscustomobject]@{ Kod = $kod; Vystup = $vystup }
}

function Assert-Nastroj {
    # Nástroj musí projít; jinak selže s jeho výpisem.
    param([string] $Projekt, [string] $Nastroj, [string[]] $Argumenty = @())
    $r = Invoke-Nastroj $Projekt $Nastroj $Argumenty
    if ($r.Kod -ne 0) { throw "$Nastroj $($Argumenty -join ' ') selhal: $($r.Vystup)" }
    return $r
}

function Invoke-Git {
    param([string] $Projekt, [string[]] $Argumenty)
    $v = & git -C $Projekt -c user.email=t@t -c user.name=T @Argumenty 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0) { throw "git $($Argumenty -join ' ') selhal: $v" }
    return $v.Trim()
}

function Save-Vse {
    param([string] $Projekt, [string] $Zprava)
    $null = Invoke-Git $Projekt @('add', '-A')
    $null = Invoke-Git $Projekt @('commit', '-q', '--allow-empty', '-m', $Zprava)
}

function Save-Kod {
    # Commit kódu zadání; vrátí krátký hash.
    param([string] $Projekt, [string] $Soubor, [string] $Zprava)
    $cesta = Join-Path $Projekt $Soubor
    New-Item -ItemType Directory -Path (Split-Path -Parent $cesta) -Force | Out-Null
    [IO.File]::WriteAllText($cesta, "$Zprava`n", $utf8)
    $null = Invoke-Git $Projekt @('add', '--', $Soubor)
    $null = Invoke-Git $Projekt @('commit', '-q', '-m', $Zprava, '--', $Soubor)
    return (Invoke-Git $Projekt @('rev-parse', '--short=7', 'HEAD'))
}

function Invoke-Instalator {
    # Instalátor v podprocesu; vrátí kód a výpis.
    param([string[]] $Argumenty)
    $vystup = & pwsh -NoProfile -File $installer @Argumenty 2>&1 | Out-String
    $kod = $LASTEXITCODE
    return [pscustomobject]@{ Kod = $kod; Vystup = [regex]::Replace($vystup, '\r?\n[ \t]*\|[ \t]?', ' ') }
}

function New-Projekt {
    # Projekt vlastníka RL: identitu klonu a autori založí instalátor.
    param([string] $Jmeno, [string[]] $Instalace = @())
    $p = Join-Path $koren $Jmeno
    New-Item -ItemType Directory -Path $p -Force | Out-Null
    $r = Invoke-Instalator (@('-Target', $p, '-Popis', 'test', '-Prefix', 'RL') + $Instalace)
    if ($r.Kod -ne 0) { throw "Instalace selhala: $($r.Vystup)" }
    $null = Invoke-Git $p @('init', '-q', '-b', 'dev')
    Save-Vse $p 'init'
    return $p
}

function Get-OtiskyStromu {
    # Otisky souborů projektu bez .git.
    param([string] $Cesta)
    $mapa = @{}
    if (-not (Test-Path -LiteralPath $Cesta)) { return $mapa }
    foreach ($f in Get-ChildItem -LiteralPath $Cesta -Recurse -File -Force) {
        if ($f.FullName -match '[\\/]\.git([\\/]|$)') { continue }
        $mapa[$f.FullName.Substring($Cesta.Length)] = (Get-FileHash -LiteralPath $f.FullName).Hash
    }
    return $mapa
}

function Assert-StejnyStrom {
    param([hashtable] $Pred, [hashtable] $Po, [string] $Co)
    $zmenene = @($Pred.Keys | Where-Object { $Po[$_] -ne $Pred[$_] })
    $nove = @($Po.Keys | Where-Object { -not $Pred.ContainsKey($_) })
    Assert-True ($zmenene.Count -eq 0 -and $nove.Count -eq 0) "$Co — změněno: $($zmenene -join ', '); přibylo: $($nove -join ', ')."
}

function Invoke-DoporuceneCommity {
    # Provede řádky 'git add …; git … commit …', které vypsal instalátor; každý musí projít hookem.
    param([string] $Projekt, [string] $Vystup, [int] $Pocet)
    $radky = @($Vystup -split "`r?`n" | Where-Object { $_ -match '^\s*git add ' })
    Assert-True ($radky.Count -eq $Pocet) "Instalátor nedoporučil $Pocet commity: $Vystup"
    foreach ($radek in $radky) {
        $prikaz = $radek.Trim() -replace '\bgit ', 'git -c user.email=t@t -c user.name=T '
        $o = & pwsh -NoProfile -Command "Set-Location -LiteralPath '$Projekt'; $prikaz; exit `$LASTEXITCODE" 2>&1 | Out-String
        Assert-True ($LASTEXITCODE -eq 0) "Doporučený commit neprošel: $($radek.Trim()) → $o"
    }
}

function Get-Citace {
    param([string] $Projekt)
    $m = [IO.File]::ReadAllText((Join-Path $Projekt 'dev/.rbad.json')) | ConvertFrom-Json
    return (Join-Path $Projekt $m.hodnoty.CITACE)
}

function Write-Zadani {
    param([string] $Projekt, [string] $Id, [string] $Zdroj, [string] $Stav = 'čeká')
    $obsah = "# $Id — zadani $Id`n`n| | |`n|---|---|`n| **Stav** | $Stav |`n| **Revize** | 1 |`n| **Zdroj** | $Zdroj |`n" +
        "| **Ověření** | test -- `"$Id`" |`n| **Vazba** | – |`n| **Výsledek** | – |`n"
    [IO.File]::WriteAllText((Join-Path $Projekt "dev/zadani/$Id-zadani.md"), $obsah, $utf8)
}

function Write-StaraChyba {
    # Záznam z doby před prefixy, zapsaný přímo (nástroje bez prefixu číslo nepřidělí).
    param([string] $Projekt, [string] $Id, [string] $Druh = 'bug', [string] $Stav = 'nový', [string] $Telo = '')
    $obsah = "# $Id — stary zaznam`n`n| | |`n|---|---|`n| **Stav** | $Stav |`n| **Zdroj** | chat |`n| **Zadání** | – |`n| **Schválil** | – |`n`n$Telo`n"
    [IO.File]::WriteAllText((Join-Path $Projekt "dev/evidence/$Druh/rozpracovano/$Id-stary-zaznam.md"), $obsah, $utf8)
}

function Get-Odevzdani {
    param([string] $Projekt)
    $skript = Join-Path $Projekt 'tools/close-sprint.ps1'
    $vystup = & pwsh -NoProfile -Command "& '$skript' -Faze odevzdani -Vysledek 'Hotovo.' -CommitOrVersion abc1234 -PlneOvereni 'plne: 3 OK'; exit `$LASTEXITCODE" 2>&1 | Out-String
    return [pscustomobject]@{ Kod = $LASTEXITCODE; Vystup = [regex]::Replace($vystup, '\r?\n[ \t]*\|[ \t]?', ' ') }
}

function Get-Pole {
    param([string] $Text, [string] $Nazev)
    $m = [regex]::Match($Text, "(?m)^\|\s*\*\*$([regex]::Escape($Nazev))\*\*\s*\|\s*(.*?)\s*\|\s*$")
    if ($m.Success) { return $m.Groups[1].Value }
    return $null
}

function Get-Soubor {
    param([string] $Slozka, [string] $Filtr)
    # Čárka: prázdný výsledek zůstane polem (Count 0), ne $null.
    return , @(Get-ChildItem -LiteralPath $Slozka -Filter $Filtr -File -Recurse -ErrorAction SilentlyContinue)
}

Write-Host "Víc autorů v jednom projektu — $Verze"
Write-Host "Dočasný prostor: $koren"
Write-Host ''

# --- identita -------------------------------------------------------------------

Test-Scenar 'bez identity: nástroje, které vytvářejí číslo, selžou s návodem a nic nezapíšou' {
    $p = New-Projekt 'bezidentity'
    # Čerstvý klon: identita je v .gitignore, takže v klonu chybí.
    Assert-True ((Invoke-Git $p @('check-ignore', 'dev/.rbad.local.json')) -eq 'dev/.rbad.local.json') 'Identita klonu není v .gitignore.'
    Remove-Item -LiteralPath (Join-Path $p 'dev/.rbad.local.json')
    $volani = @(
        @('new-citace.ps1', @('-Text', 'vyrok')),
        @('new-zaznam.ps1', @('-Druh', 'bug', '-Nazev', 'chyba')),
        @('new-sprint.ps1', @('-Title', 'Sprint', '-Scope', 'Z-RL-001', '-Jedine')),
        @('new-revize.ps1', @('-Priprav', '-Cesta', 'subagent'))
    )
    foreach ($v in $volani) {
        $r = Invoke-Nastroj $p $v[0] $v[1]
        Assert-True ($r.Kod -ne 0) "$($v[0]) bez identity prošel: $($r.Vystup)"
        Assert-True ($r.Vystup -match 'dev/\.rbad\.local\.json' -and $r.Vystup -match 'install\.ps1 -Target \. -Autor -Prefix XX -Vetev') "$($v[0]) nedal návod: $($r.Vystup)"
    }
    Assert-True ((Get-Soubor (Get-Citace $p) 'C-*.md').Count -eq 0) 'Citace bez identity vznikla.'
    Assert-True ((Get-Soubor (Join-Path $p 'dev/evidence') 'BUG-*.md').Count -eq 0) 'Záznam bez identity vznikl.'
    Assert-True ((Get-Soubor (Join-Path $p 'dev/revize') 'R-*.md').Count -eq 0) 'Revize bez identity vznikla.'

    # Neplatný prefix (malá písmena, příliš dlouhý) se odmítne stejně.
    foreach ($spatny in @('rl', 'ABCDE', 'R')) {
        [IO.File]::WriteAllText((Join-Path $p 'dev/.rbad.local.json'), "{ `"prefix`": `"$spatny`", `"vetev`": `"dev`" }`n", $utf8)
        $r = Invoke-Nastroj $p 'new-citace.ps1' @('-Text', 'vyrok')
        Assert-True ($r.Kod -ne 0 -and $r.Vystup -match [regex]::Escape("'$spatny'") -and $r.Vystup -match 'A-Z') "Neplatný prefix '$spatny' prošel nebo chybí vysvětlení: $($r.Vystup)"
    }
    Assert-True ((Get-Soubor (Get-Citace $p) 'C-*.md').Count -eq 0) 'Citace s neplatným prefixem vznikla.'
}

Test-Scenar 'nová čísla nesou prefix autora a každý autor čísluje svou řadu od 1' {
    $p = New-Projekt 'cisla'
    # Staré záznamy bez prefixu řadu autora neovlivní.
    [IO.File]::WriteAllText((Join-Path (Get-Citace $p) 'C-005.md'), "# Citace 5`n`n| | |`n|---|---|`n| **Zapsáno** | 2026-01-01 10:00 |`n`n> stary vyrok`n", $utf8)
    Write-StaraChyba $p 'BUG-00007'
    Save-Vse $p 'stare zaznamy'

    Set-TestAutor -Projekt $p -Prefix RL -Autori RL, KK
    $r = Assert-Nastroj $p 'new-citace.ps1' @('-Text', 'prvni vyrok RL')
    Assert-True ($r.Vystup -match 'C-RL-001') "Výpis nenese číslo C-RL-001: $($r.Vystup)"
    $null = Assert-Nastroj $p 'new-citace.ps1' @('-Text', 'druhy vyrok RL')
    $null = Assert-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'chyba RL')
    $null = Assert-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'req', '-Nazev', 'pozadavek RL')

    Set-TestAutor -Projekt $p -Prefix KK -Vetev 'feature/kk' -Autori RL, KK
    $null = Assert-Nastroj $p 'new-citace.ps1' @('-Text', 'vyrok KK')
    $r = Assert-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'chyba KK')
    Assert-True ($r.Vystup -match 'BUG-KK-00001') "Výpis nenese číslo BUG-KK-00001: $($r.Vystup)"

    $citace = @((Get-Soubor (Get-Citace $p) 'C-*.md') | ForEach-Object Name | Sort-Object)
    Assert-True (($citace -join ',') -eq 'C-005.md,C-KK-001.md,C-RL-001.md,C-RL-002.md') "Čísla citací nesedí: $($citace -join ', ')"
    $bugy = @((Get-Soubor (Join-Path $p 'dev/evidence/bug') 'BUG-*.md') | ForEach-Object { $_.Name -replace '^(BUG-(?:[A-Z]+-)?\d+)-.*$', '$1' } | Sort-Object)
    Assert-True (($bugy -join ',') -eq 'BUG-00007,BUG-KK-00001,BUG-RL-00001') "Čísla chyb nesedí: $($bugy -join ', ')"
    Assert-True ((Get-Soubor (Join-Path $p 'dev/evidence/req') 'REQ-RL-00001-*.md').Count -eq 1) 'Požadavek nemá číslo REQ-RL-00001.'

    # Přehledy řadí starý záznam první, pak podle prefixu a čísla.
    $index = [IO.File]::ReadAllText((Join-Path $p 'dev/evidence/INDEX.md'))
    $poradi = @([regex]::Matches($index, '\[(BUG-[A-Z0-9-]+?)\]') | ForEach-Object { $_.Groups[1].Value })
    Assert-True (($poradi -join ',') -eq 'BUG-00007,BUG-KK-00001,BUG-RL-00001') "Pořadí v INDEX.md evidence nesedí: $($poradi -join ', ')"
    $indexC = [IO.File]::ReadAllText((Join-Path (Get-Citace $p) 'INDEX.md'))
    $poradiC = @([regex]::Matches($indexC, '\]\((C-[A-Z0-9-]+?)\.md\)') | ForEach-Object { $_.Groups[1].Value })
    Assert-True (($poradiC -join ',') -eq 'C-005,C-KK-001,C-RL-001,C-RL-002') "Pořadí v INDEX.md citací nesedí: $($poradiC -join ', ')"

    # Čtecí nástroje berou nový tvar.
    $r = Assert-Nastroj $p 'get-otazky.ps1' @('-Id', 'REQ-RL-00001')
    $r = Assert-Nastroj $p 'set-stav.ps1' @('-Id', 'BUG-KK-00001', '-Stav', 'potvrzeny')
    Assert-True ($r.Vystup -match 'BUG-KK-00001') "set-stav nevypsal nové číslo: $($r.Vystup)"
}

Test-Scenar 'registr zadání řadí podle prefixu a hodnoty čísla, starý tvar první' {
    $p = New-Projekt 'razeni'
    Set-TestAutor -Projekt $p -Prefix RL -Autori RL, KK
    foreach ($id in @('Z-RL-010', 'Z-001', 'Z-KK-005', 'Z-RL-002')) { Write-Zadani $p $id 'chat' }
    $null = Assert-Nastroj $p 'sync-zadani.ps1'
    $registr = [IO.File]::ReadAllText((Join-Path $p 'dev/zadani/README.md'))
    $poradi = @([regex]::Matches($registr, '(?m)^\|[^|]*\|\s*\[(Z-[A-Z0-9-]+?)\]') | ForEach-Object { $_.Groups[1].Value })
    Assert-True (($poradi -join ',') -eq 'Z-001,Z-KK-005,Z-RL-002,Z-RL-010') "Pořadí v registru nesedí: $($poradi -join ', ')"
}

# --- staré záznamy ----------------------------------------------------------------

Test-Scenar 'staré záznamy bez prefixu: set-stav, set-zadani, close-sprint a -Nalez R-016 dál fungují, nové číslo má prefix' {
    $p = New-Projekt 'stare'
    $citace = Get-Citace $p
    [IO.File]::WriteAllText((Join-Path $citace 'C-030.md'), "# Citace 30`n`n| | |`n|---|---|`n| **Zapsáno** | 2026-01-01 10:00 |`n`n> schvaluji to`n", $utf8)
    Write-StaraChyba $p 'BUG-00041'
    Write-StaraChyba $p 'REQ-00012' 'req' 'nový' "## Požadavek`n`n- **FR-1:** neco"
    Write-Zadani $p 'Z-062' 'BUG-00041'
    $null = Assert-Nastroj $p 'sync-zadani.ps1'
    Save-Vse $p 'stare zaznamy pred prefixy'

    $null = Assert-Nastroj $p 'set-stav.ps1' @('-Id', 'BUG-00041', '-Stav', 'potvrzeny')
    $r = Assert-Nastroj $p 'set-stav.ps1' @('-Id', 'REQ-00012', '-Stav', 'schvaleny', '-Citace', 'C-030')
    $req = [IO.File]::ReadAllText((Get-Soubor (Join-Path $p 'dev/evidence/req') 'REQ-00012-*.md')[0].FullName)
    Assert-True ((Get-Pole $req 'Schválil') -match '^C-030 ') "Schválení starou citací nenese C-030: $(Get-Pole $req 'Schválil')"

    # Rozpracovaný sprint bez prefixu: založí ho nástroj (dostane RL-001) a test ho přejmenuje na
    # starý tvar 010, jako by vznikl před zavedením prefixů.
    $null = Assert-Nastroj $p 'new-sprint.ps1' @('-Title', 'Stara prace', '-Scope', 'Z-062', '-Jedine')
    $novy = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-RL-001-*.md' -File)
    Assert-True ($novy.Count -eq 1) 'Nový sprint nemá číslo RL-001.'
    $staryJmeno = $novy[0].Name -replace '^sprint-RL-001-', 'sprint-010-'
    [IO.File]::WriteAllText((Join-Path $p "dev/$staryJmeno"), [IO.File]::ReadAllText($novy[0].FullName).Replace('RL-001', '010'), $utf8)
    Remove-Item -LiteralPath $novy[0].FullName
    $prehled = Join-Path $p 'dev/SPRINTY.md'
    [IO.File]::WriteAllText($prehled, [IO.File]::ReadAllText($prehled).Replace('RL-001', '010'), $utf8)
    Save-Vse $p 'stary rozpracovany sprint 010'

    $hash = Save-Kod $p 'src/stary.txt' 'Z-062: stara prace'
    $null = Assert-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-062', '-Stav', 'hotovo', '-Commit', $hash, '-Vysledek', 'Hotovo.', '-Overeni', 'test: 1 OK')
    $r = Get-Odevzdani $p
    Assert-True ($r.Kod -eq 0) "Odevzdání starého sprintu selhalo: $($r.Vystup)"
    Save-Vse $p 'Sprint 010: odevzdáno'
    $null = Assert-Nastroj $p 'set-mereni.ps1' @('-Sprint', '010', '-Tokeny', '100', '-Volani', '3', '-DobaMs', '60000')

    # Revize starého sprintu: nová dostane R-RL-001; test ji přejmenuje na starou R-016.
    $r = Assert-Nastroj $p 'new-revize.ps1' @('-Priprav', '-Cesta', 'subagent')
    Assert-True ($r.Vystup -match 'R-RL-001') "Nová revize nemá číslo R-RL-001: $($r.Vystup)"
    $zaznam = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev/revize') -Filter 'R-RL-001-*.md' -File)[0]
    $staryZaznam = $zaznam.Name -replace '^R-RL-001-', 'R-016-'
    $text = [IO.File]::ReadAllText($zaznam.FullName).Replace('R-RL-001', 'R-016')
    $od = $text.IndexOf('## Nálezy')
    $do = $text.IndexOf('## Zařazení')
    $nalezy = "## Nálezy`n`n### [P1] N1 — chyba`n`n**Místo:** ``src/stary.txt:1```n**Reprodukce:** cat vypíše x.`n`n" +
        "### [P2] N2 — druha`n`n**Místo:** ``src/stary.txt:1```n**Reprodukce:** cat vypíše y.`n`n## Prověřeno`n`n- testy: 3 OK`n`n"
    [IO.File]::WriteAllText((Join-Path $p "dev/revize/$staryZaznam"), $text.Substring(0, $od) + $nalezy + $text.Substring($do), $utf8)
    Remove-Item -LiteralPath $zaznam.FullName
    Rename-Item -LiteralPath (Join-Path $p 'dev/revize/prace/R-RL-001') -NewName 'R-016'
    $snimek = Join-Path $p 'dev/revize/prace/R-016/snimek.json'
    [IO.File]::WriteAllText($snimek, [IO.File]::ReadAllText($snimek).Replace('R-RL-001', 'R-016'), $utf8)
    $null = Assert-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', 'R-016')
    $null = Invoke-Git $p @('add', '--', "dev/revize/$staryZaznam")
    $null = Invoke-Git $p @('commit', '-q', '-m', 'R-016: revize sprintu 010', '--', "dev/revize/$staryZaznam")

    # Oprava nálezu staré revize: nové záznamy a zadání mají prefix.
    $r = Assert-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'oprava N1')
    Assert-True ($r.Vystup -match 'BUG-RL-00001') "Nový záznam nemá prefix: $($r.Vystup)"
    Write-Zadani $p 'Z-RL-001' 'BUG-RL-00001'
    $null = Assert-Nastroj $p 'new-sprint.ps1' @('-Pridat', 'Z-RL-001', '-Nalez', 'R-016 N1, N2')
    $hash = Save-Kod $p 'src/oprava.txt' 'Z-RL-001: zaver behu'
    $null = Assert-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', $hash, '-Vysledek', 'Opraveno.', '-Overeni', 'test: 1 OK')
    $r = Get-Odevzdani $p
    Assert-True ($r.Kod -eq 0) "Odevzdání oprav selhalo: $($r.Vystup)"
    $f = Join-Path $p "dev/revize/$staryZaznam"
    [IO.File]::WriteAllText($f, [IO.File]::ReadAllText($f).TrimEnd() + "`n| N1 | opravit teď | BUG-RL-00001 | opraveno, reprodukce neprojde |`n| N2 | opravit teď | BUG-RL-00001 | opraveno |`n", $utf8)
    $r = Assert-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Vystup -match 'Sprint 010: uzavřeno') "Uzávěrka starého sprintu nemá starý tvar commitu: $($r.Vystup)"
    Assert-True ((Get-Soubor (Join-Path $p 'dev/sprinty') 'sprint-010-*.md').Count -eq 1) 'Starý sprint se nearchivoval pod svým číslem.'
    Save-Vse $p 'Sprint 010: uzavřeno'
    $r = Invoke-Nastroj $p 'check-dev.ps1'
    Assert-True ($r.Kod -eq 0) "check-dev po dokončení starého sprintu: $($r.Vystup)"
}

# --- check-dev --------------------------------------------------------------------

Test-Scenar 'check-dev: nové číslo bez prefixu, neznámý prefix, chybějící stav ARCH a -PredMR' {
    $p = New-Projekt 'kontroly'
    $null = Assert-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'zdroj')
    Write-Zadani $p 'Z-005' 'BUG-RL-00001'
    $null = Assert-Nastroj $p 'sync-zadani.ps1'
    Save-Vse $p 'zaklad se starym zadanim v gitu'
    $r = Invoke-Nastroj $p 'check-dev.ps1'
    Assert-True ($r.Kod -eq 0) "Čistý projekt se starým zadáním v gitu neprošel: $($r.Vystup)"

    # Číslo bez prefixu, které git nezná, je nově vzniklé.
    Write-Zadani $p 'Z-007' 'BUG-RL-00001'
    $null = Assert-Nastroj $p 'sync-zadani.ps1'
    $r = Invoke-Nastroj $p 'check-dev.ps1'
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-007' -and $r.Vystup -match 'bez prefixu') "Nové číslo bez prefixu prošlo: $($r.Vystup)"
    Assert-True ($r.Vystup -notmatch 'Z-005[^\n]*bez prefixu') "Staré číslo v gitu se hlásí jako nové: $($r.Vystup)"
    Remove-Item -LiteralPath (Join-Path $p 'dev/zadani/Z-007-zadani.md')

    # Prefix, který není v autori.
    Write-Zadani $p 'Z-XY-001' 'BUG-RL-00001'
    $null = Assert-Nastroj $p 'sync-zadani.ps1'
    $r = Invoke-Nastroj $p 'check-dev.ps1'
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-XY-001' -and $r.Vystup -match 'autori') "Neznámý prefix prošel: $($r.Vystup)"
    Remove-Item -LiteralPath (Join-Path $p 'dev/zadani/Z-XY-001-zadani.md')
    $null = Assert-Nastroj $p 'sync-zadani.ps1'

    # Stav ARCH a fronta autora z identity.
    Rename-Item -LiteralPath (Join-Path $p 'dev/agent-architekt-RL.md') -NewName 'odlozeny.txt'
    $r = Invoke-Nastroj $p 'check-dev.ps1'
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'agent-architekt-RL\.md') "Chybějící stav ARCH autora prošel: $($r.Vystup)"
    Rename-Item -LiteralPath (Join-Path $p 'dev/odlozeny.txt') -NewName 'agent-architekt-RL.md'
    Rename-Item -LiteralPath (Join-Path $p 'dev/zadani/FRONTA-RL.md') -NewName 'odlozena.txt'
    $r = Invoke-Nastroj $p 'check-dev.ps1'
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'FRONTA-RL\.md') "Chybějící fronta autora prošla: $($r.Vystup)"
    Rename-Item -LiteralPath (Join-Path $p 'dev/zadani/odlozena.txt') -NewName 'FRONTA-RL.md'

    # -PredMR: MR jde jen bez otevřeného sprintu vlastního prefixu.
    Write-Zadani $p 'Z-RL-001' 'BUG-RL-00001'
    Write-Zadani $p 'Z-RL-002' 'BUG-RL-00001'
    $null = Assert-Nastroj $p 'new-sprint.ps1' @('-Title', 'Davka', '-Scope', 'Z-RL-001, Z-RL-002')
    $r = Invoke-Nastroj $p 'check-dev.ps1'
    Assert-True ($r.Kod -eq 0) "Otevřený sprint bez -PredMR neprošel: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'check-dev.ps1' @('-PredMR')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'RL-001' -and $r.Vystup -match 'MR') "-PredMR s otevřeným sprintem prošel: $($r.Vystup)"
}

Test-Scenar 'otevřené sprinty: různé prefixy v pořádku, týž prefix chyba' {
    $p = New-Projekt 'dvasprinty'
    Set-TestAutor -Projekt $p -Prefix RL -Autori RL, KK
    $null = Assert-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'zdroj RL')
    Write-Zadani $p 'Z-RL-001' 'BUG-RL-00001'
    Write-Zadani $p 'Z-RL-002' 'BUG-RL-00001'
    $null = Assert-Nastroj $p 'new-sprint.ps1' @('-Title', 'Davka RL', '-Scope', 'Z-RL-001, Z-RL-002')
    Save-Vse $p 'sprint RL'

    Set-TestAutor -Projekt $p -Prefix KK -Vetev 'feature/kk' -Autori RL, KK
    # Sprint autora KK patří na jeho pracovní větev (R-005 N6).
    $null = Invoke-Git $p @('switch', '-q', '-c', 'feature/kk')
    $null = Assert-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'zdroj KK')
    foreach ($i in 1..4) { Write-Zadani $p "Z-KK-00$i" 'BUG-KK-00001' }
    $r = Assert-Nastroj $p 'new-sprint.ps1' @('-Title', 'Davka KK', '-Scope', 'Z-KK-001, Z-KK-002')
    Assert-True ((Get-Soubor (Join-Path $p 'dev') 'sprint-KK-001-*.md').Count -eq 1) 'Sprint KK nemá číslo KK-001.'
    Save-Vse $p 'sprint KK'
    $r = Invoke-Nastroj $p 'check-dev.ps1'
    Assert-True ($r.Kod -eq 0) "Dva otevřené sprinty různých prefixů neprošly: $($r.Vystup)"

    # Nástroje sprintu pracují se sprintem vlastního prefixu.
    $hash = Save-Kod $p 'src/kk1.txt' 'Z-KK-001: prace KK'
    $null = Assert-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-KK-001', '-Stav', 'hotovo', '-Commit', $hash, '-Vysledek', 'Hotovo.', '-Overeni', 'test: 1 OK')
    $null = Assert-Nastroj $p 'set-mereni.ps1' @('-Sprint', 'KK-001', '-Tokeny', '100', '-Volani', '3', '-DobaMs', '60000')

    # Druhý otevřený sprint téhož prefixu nástroj nezaloží.
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Dalsi KK', '-Scope', 'Z-KK-003, Z-KK-004')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'KK-001') "Druhý otevřený sprint téhož prefixu vznikl: $($r.Vystup)"
    Assert-True ((Get-Soubor (Join-Path $p 'dev') 'sprint-KK-002-*.md').Count -eq 0) 'Záznam druhého sprintu KK vznikl.'

    # Dva otevřené záznamy téhož prefixu ohlásí check-dev.
    $kk = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-KK-001-*.md' -File)[0]
    Copy-Item -LiteralPath $kk.FullName -Destination (Join-Path $p 'dev/sprint-KK-002-kopie.md')
    $r = Invoke-Nastroj $p 'check-dev.ps1'
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'KK' -and $r.Vystup -match 'nejvýš jeden') "Dva otevřené sprinty téhož prefixu prošly: $($r.Vystup)"
}

# --- dva klony --------------------------------------------------------------------

# Falešný Codex pro revizi (stejný jako v test-revize.ps1): vrátí záznam bez nálezů.
$falesnyCodex = Join-Path $koren 'codex-falesny.ps1'
[IO.File]::WriteAllText($falesnyCodex, @'
$vstup = [Console]::In.ReadToEnd()
$o = $null
for ($i = 0; $i -lt $args.Count; $i++) { if ($args[$i] -eq '-o') { $o = $args[$i + 1] } }
[Console]::Error.WriteLine('OpenAI Codex (falešný pro testy)')
[Console]::Error.WriteLine('model: gpt-test-7')
$id = [regex]::Match($vstup, '# Vstup revize (R-(?:[A-Z]{2,4}-)?\d+)').Groups[1].Value
$zaznam = "# $id — sprint`n`n| | |`n|---|---|`n| **Datum** | dnes |`n`n## Nálezy`n`nžádné`n`n## Prověřeno`n`n- falešný Codex nic nespouštěl`n"
[IO.File]::WriteAllText($o, "Tady je záznam:`n`n" + '```markdown' + "`n" + $zaznam + '```' + "`n", [Text.UTF8Encoding]::new($false))
exit 0
'@, [Text.UTF8Encoding]::new($true))

function Invoke-PrubehAutora {
    # Jeden autor ve svém klonu: citace, záznam, zadání, sprint, odevzdání, revize (falešný Codex),
    # uzavření a push. MR přichází revidovaný (pravidlo 11, R-005 N5).
    param([string] $Klon, [string] $Prefix, [string] $Vetev)
    $null = Assert-Nastroj $Klon 'new-citace.ps1' @('-Text', "vyrok $Prefix")
    $null = Assert-Nastroj $Klon 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', "chyba $Prefix")
    Write-Zadani $Klon "Z-$Prefix-001" "BUG-$Prefix-00001"
    $null = Assert-Nastroj $Klon 'sync-zadani.ps1'
    Save-Vse $Klon "ARCH ${Prefix}: citace, záznam a zadání"
    $null = Assert-Nastroj $Klon 'new-sprint.ps1' @('-Title', "Sprint $Prefix", '-Scope', "Z-$Prefix-001", '-Jedine')
    $hash = Save-Kod $Klon "src/$Prefix.txt" "Z-$Prefix-001: prace $Prefix"
    $null = Assert-Nastroj $Klon 'set-zadani.ps1' @('-Id', "Z-$Prefix-001", '-Stav', 'hotovo', '-Commit', $hash, '-Vysledek', 'Hotovo.', '-Overeni', 'test: 1 OK')
    $r = Get-Odevzdani $Klon
    if ($r.Kod -ne 0) { throw "Odevzdání $Prefix selhalo: $($r.Vystup)" }
    Save-Vse $Klon "Sprint $Prefix-001: odevzdáno"
    $null = Assert-Nastroj $Klon 'new-revize.ps1' @('-Priprav', '-Codex', $falesnyCodex)
    $null = Assert-Nastroj $Klon 'new-revize.ps1' @('-Spust', '-Revize', "R-$Prefix-001", '-Codex', $falesnyCodex)
    $null = Assert-Nastroj $Klon 'new-revize.ps1' @('-Zaver', '-Revize', "R-$Prefix-001")
    Save-Vse $Klon "Revize R-$Prefix-001"
    $r = Assert-Nastroj $Klon 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Save-Vse $Klon "Sprint $Prefix-001: uzavřeno"
    $null = Invoke-Git $Klon @('push', '-q', 'origin', $Vetev)
    return $r.Vystup
}

Test-Scenar 'dva klony: autoři RL a KK, běžný merge, sync-prehledy a check-dev bez srážky čísel' {
    $origin = Join-Path $koren 'origin.git'
    $null = Invoke-Git $koren @('init', '-q', '--bare', $origin)
    # Vlastník RL založí projekt instalátorem, další autor KK se přidá v klonu přes -Autor.
    $rl = New-Projekt 'klon-rl'
    $null = Invoke-Git $rl @('remote', 'add', 'origin', $origin)
    $null = Invoke-Git $rl @('push', '-q', 'origin', 'dev')

    $kk = Join-Path $koren 'klon-kk'
    $null = Invoke-Git $koren @('clone', '-q', '-b', 'dev', $origin, $kk)
    $null = Invoke-Git $kk @('switch', '-q', '-c', 'feature/kk')
    $r = Invoke-Instalator @('-Target', $kk, '-Autor', '-Prefix', 'KK', '-Vetev', 'feature/kk')
    Assert-True ($r.Kod -eq 0) "install.ps1 -Autor v klonu KK selhal: $($r.Vystup)"
    Invoke-DoporuceneCommity $kk $r.Vystup 2

    $vystupRl = Invoke-PrubehAutora $rl 'RL' 'dev'
    $vystupKk = Invoke-PrubehAutora $kk 'KK' 'feature/kk'
    Assert-True ($vystupRl -match "git push origin 'dev'") "Uzavření RL nevypsalo push větve dev: $vystupRl"
    Assert-True ($vystupKk -match "git push origin 'feature/kk'") "Uzavření KK nevypsalo push pracovní větve: $vystupKk"
    Assert-True ($vystupKk -match 'Sprint KK-001: uzavřeno') "Uzávěrka KK nemá tvar 'Sprint KK-001: uzavřeno': $vystupKk"
    # Kontrola před MR: sprint KK uzavřený revizí, pracovní větev feature/kk.
    $null = Invoke-Git $kk @('fetch', '-q', 'origin')
    $null = Assert-Nastroj $kk 'check-dev.ps1' @('-PredMR')

    # Vlastník sloučí MR běžným merge; přehledy spojí merge=union.
    $null = Invoke-Git $rl @('fetch', '-q', 'origin')
    $null = Invoke-Git $rl @('merge', '--no-ff', '-q', '-m', 'Merge feature/kk', 'origin/feature/kk')
    $r = Invoke-Nastroj $rl 'sync-prehledy.ps1' @('-Check')
    Assert-True ($r.Kod -ne 0) "sync-prehledy -Check po merge nehlásí rozejití přehledů: $($r.Vystup)"
    $r = Assert-Nastroj $rl 'sync-prehledy.ps1'
    $r = Assert-Nastroj $rl 'sync-prehledy.ps1' @('-Check')
    $r = Invoke-Nastroj $rl 'check-dev.ps1'
    Assert-True ($r.Kod -eq 0) "check-dev po sloučení a sync-prehledy: $($r.Vystup)"

    foreach ($soubor in @('C-RL-001.md', 'C-KK-001.md')) {
        Assert-True ((Get-Soubor (Get-Citace $rl) $soubor).Count -eq 1) "Po sloučení chybí citace $soubor."
    }
    foreach ($filtr in @('BUG-RL-00001-*.md', 'BUG-KK-00001-*.md')) {
        Assert-True ((Get-Soubor (Join-Path $rl 'dev/evidence') $filtr).Count -eq 1) "Po sloučení chybí záznam $filtr."
    }
    foreach ($filtr in @('sprint-RL-001-*.md', 'sprint-KK-001-*.md')) {
        Assert-True ((Get-Soubor (Join-Path $rl 'dev/sprinty') $filtr).Count -eq 1) "Po sloučení chybí archiv $filtr."
    }
    $sprinty = [IO.File]::ReadAllText((Join-Path $rl 'dev/SPRINTY.md'))
    foreach ($c in @('RL-001', 'KK-001')) {
        $radky = @([regex]::Matches($sprinty, "(?m)^\|\s*$c\s*\|.*\|\s*hotovo\s*\|"))
        Assert-True ($radky.Count -eq 1) "SPRINTY.md nemá právě jeden hotový řádek sprintu ${c}: $sprinty"
    }
    $registr = [IO.File]::ReadAllText((Join-Path $rl 'dev/zadani/README.md'))
    Assert-True ($registr -match '\[Z-KK-001\]' -and $registr -match '\[Z-RL-001\]') "Registr po sloučení nenese obě zadání: $registr"
    $citaceIndex = [IO.File]::ReadAllText((Join-Path (Get-Citace $rl) 'INDEX.md'))
    Assert-True (@([regex]::Matches($citaceIndex, '\(C-(RL|KK)-001\.md\)')).Count -eq 2) "INDEX.md citací po sloučení nesedí: $citaceIndex"
}

# --- instalátor (dávka B) ---------------------------------------------------------

function Get-HlavickaSeedu {
    # Procesní hlavička fronty ze seedu (text před značkou projektové části).
    $seed = [IO.File]::ReadAllText((Join-Path $repo "$Verze/seed/dev/zadani/FRONTA.md")).Replace("`r`n", "`n")
    return $seed.Substring(0, $seed.IndexOf('<!-- RBAD:PROJEKTOVA-CAST'))
}

Test-Scenar 'instalátor bez -Prefix: nový projekt i -Update bez identity odmítnou s návodem a nic nezapíšou' {
    $p = Join-Path $koren 'inst-bezprefixu'
    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match '-Prefix XX' -and $r.Vystup -match 'dev/\.rbad\.local\.json' -and
        $r.Vystup -match 'install\.ps1 -Target \. -Autor -Prefix XX -Vetev') "Instalace bez -Prefix neodmítla s návodem: $($r.Vystup)"
    Assert-True (-not (Test-Path -LiteralPath $p)) 'Instalace bez -Prefix založila cílovou složku.'
    foreach ($spatny in @('rl', 'R', 'ABCDE')) {
        $r = Invoke-Instalator @('-Target', $p, '-Popis', 'test', '-Prefix', $spatny)
        Assert-True ($r.Kod -ne 0 -and $r.Vystup -match [regex]::Escape("'$spatny'") -and $r.Vystup -match 'A-Z') "Neplatný prefix '$spatny' prošel: $($r.Vystup)"
        Assert-True (-not (Test-Path -LiteralPath $p)) "Instalace s neplatným prefixem '$spatny' něco založila."
    }

    # Klon existujícího projektu bez identity: -Update bez -Prefix odmítne a nic nezmění.
    $p = New-Projekt 'inst-update-bezprefixu'
    Remove-Item -LiteralPath (Join-Path $p 'dev/.rbad.local.json')
    $pred = Get-OtiskyStromu $p
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match '-Prefix XX') "-Update bez identity a bez -Prefix neodmítl: $($r.Vystup)"
    Assert-StejnyStrom $pred (Get-OtiskyStromu $p) '-Update bez -Prefix'
    # Prefix, který v autori už je, patří jinému klonu; klon bez identity ho nedostane ani s -Force (R-005 N2).
    $r = Invoke-Instalator @('-Target', $p, '-Update', '-Prefix', 'RL')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'jiný autor') "Obsazený prefix bez identity prošel: $($r.Vystup)"
    Assert-StejnyStrom $pred (Get-OtiskyStromu $p) '-Update s obsazeným prefixem'
    $r = Invoke-Instalator @('-Target', $p, '-Autor', '-Prefix', 'RL', '-Force')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'jiný autor') "Obsazený prefix s -Autor -Force prošel: $($r.Vystup)"
    Assert-StejnyStrom $pred (Get-OtiskyStromu $p) '-Autor -Force s obsazeným prefixem'
    # Vlastní klon (identita se stejným prefixem): -Autor jen doplní chybějící soubory, sdílené nemění.
    [IO.File]::WriteAllText((Join-Path $p 'dev/.rbad.local.json'), "{`n  `"prefix`": `"RL`",`n  `"vetev`": `"dev`"`n}`n", $utf8)
    $r = Invoke-Instalator @('-Target', $p, '-Autor', '-Prefix', 'RL')
    Assert-True ($r.Kod -eq 0) "Vlastní klon s identitou RL (-Autor) neprošel: $($r.Vystup)"
    $identita = [IO.File]::ReadAllText((Join-Path $p 'dev/.rbad.local.json')) | ConvertFrom-Json
    Assert-True ($identita.prefix -eq 'RL' -and $identita.vetev -eq 'dev') "Identita po -Autor: $($identita | ConvertTo-Json -Compress)"
    $stav = Invoke-Git $p @('status', '--porcelain')
    Assert-True ($stav -eq '') "-Autor ve vlastním klonu změnil sdílené soubory: $stav"
    # Klon s identitou prefix nemění.
    $r = Invoke-Instalator @('-Target', $p, '-Update', '-Prefix', 'KK')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'identitu autora RL') "Změna prefixu klonu prošla: $($r.Vystup)"
}

Test-Scenar 'instalátor -Prefix: identita, .gitignore, autori s vlastníkem, stav ARCH a fronta s prefixem' {
    $p = New-Projekt 'inst-prefix' @('-VetevVyvoj', 'hlavni')
    $identita = [IO.File]::ReadAllText((Join-Path $p 'dev/.rbad.local.json')) | ConvertFrom-Json
    Assert-True ($identita.prefix -eq 'RL' -and $identita.vetev -eq 'hlavni') "Identita nenese prefix a vývojovou větev: $($identita | ConvertTo-Json -Compress)"
    Assert-True ((Invoke-Git $p @('ls-files', '--', 'dev/.rbad.local.json')) -eq '') 'Identita klonu se dostala do gitu.'
    $m = [IO.File]::ReadAllText((Join-Path $p 'dev/.rbad.json')) | ConvertFrom-Json
    $autori = @($m.autori)
    Assert-True ($autori.Count -eq 1 -and $autori[0].prefix -eq 'RL' -and $autori[0].vlastnik -eq $true) "Manifest nemá vlastníka RL v autori: $($m.autori | ConvertTo-Json -Compress)"
    $hlavicky = @($m.hlavicky.PSObject.Properties.Name)
    Assert-True ($hlavicky -contains 'dev/zadani/FRONTA-RL.md' -and $hlavicky -notcontains 'dev/zadani/FRONTA.md') "Manifest neřídí hlavičku fronty s prefixem: $($hlavicky -join ', ')"
    foreach ($f in @('dev/agent-architekt-RL.md', 'dev/zadani/FRONTA-RL.md')) {
        Assert-True (Test-Path -LiteralPath (Join-Path $p $f) -PathType Leaf) "Chybí $f."
    }
    foreach ($f in @('dev/agent-architekt.md', 'dev/zadani/FRONTA.md')) {
        Assert-True (-not (Test-Path -LiteralPath (Join-Path $p $f))) "Seed založil $f bez prefixu."
    }
    $r = Invoke-Nastroj $p 'check-dev.ps1' @('-Strict')
    Assert-True ($r.Kod -eq 0) "check-dev -Strict po instalaci: $($r.Vystup)"

    # -Update identitu ani autory nemění; opakovaný běh nic nezmění.
    $null = Invoke-Instalator @('-Target', $p, '-Update')
    $pred = Get-OtiskyStromu $p
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "-Update s identitou selhal: $($r.Vystup)"
    Assert-StejnyStrom $pred (Get-OtiskyStromu $p) 'Opakovaný -Update'
    # -Vetev změní jen pracovní větev v identitě.
    $r = Invoke-Instalator @('-Target', $p, '-Update', '-Vetev', 'feature/rl')
    Assert-True ($r.Kod -eq 0) "-Update -Vetev selhal: $($r.Vystup)"
    $identita = [IO.File]::ReadAllText((Join-Path $p 'dev/.rbad.local.json')) | ConvertFrom-Json
    Assert-True ($identita.prefix -eq 'RL' -and $identita.vetev -eq 'feature/rl') "-Vetev nezměnil pracovní větev: $($identita | ConvertTo-Json -Compress)"
}

Test-Scenar 'migrace: -Update -Prefix RL přejmenuje stav ARCH a frontu, stará čísla zachová, nové číslo má prefix' {
    $p = Join-Path $koren 'inst-migrace'
    New-Item -ItemType Directory -Path $p -Force | Out-Null
    $null = & pwsh -NoProfile -File (Join-Path $repo 'v0.14.3/install.ps1') -Target $p -Popis 'test' 2>&1
    $bl = Join-Path $p 'BACKLOG.md'
    [IO.File]::WriteAllText($bl, [IO.File]::ReadAllText($bl).Replace("|---|---|---|---|`n", "|---|---|---|---|`n| 1 | 2026-01-01 | Stara zmena | čeká |`n"), $utf8)
    [IO.File]::AppendAllText((Join-Path $p 'koncept/citace-autora.md'), "1. > stary vyrok`n", $utf8)
    [IO.File]::AppendAllText((Join-Path $p 'dev/agent-architekt.md'), "`n- moje rozpracovaná debata`n", $utf8)
    [IO.File]::AppendAllText((Join-Path $p 'dev/zadani/FRONTA.md'), "| 1 | REQ 1 | stary cil | čeká | – |`n", $utf8)
    $null = Invoke-Git $p @('init', '-q', '-b', 'dev')
    Save-Vse $p 'projekt na 0.14.3'

    $pred = Get-OtiskyStromu $p
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match '-Prefix XX') "Migrace bez -Prefix neodmítla: $($r.Vystup)"
    Assert-StejnyStrom $pred (Get-OtiskyStromu $p) 'Migrace bez -Prefix'

    $r = Invoke-Instalator @('-Target', $p, '-Update', '-Prefix', 'RL')
    Assert-True ($r.Kod -eq 0) "Migrace s -Prefix RL selhala: $($r.Vystup)"
    # Šipka „→“ se v zachyceném výstupu podprocesu podle kódové stránky konzole může ztratit.
    Assert-True ($r.Vystup -match '> dev/agent-architekt\.md\s+\S?\s*dev/agent-architekt-RL\.md' -and $r.Vystup -match '> dev/zadani/FRONTA\.md\s+\S?\s*dev/zadani/FRONTA-RL\.md') "Migrace neohlásila přejmenování: $($r.Vystup)"
    foreach ($f in @('dev/agent-architekt.md', 'dev/zadani/FRONTA.md')) {
        Assert-True (-not (Test-Path -LiteralPath (Join-Path $p $f))) "$f po migraci zůstal."
    }
    $arch = [IO.File]::ReadAllText((Join-Path $p 'dev/agent-architekt-RL.md'))
    Assert-True ($arch -match 'moje rozpracovaná debata') "Stav ARCH se nepřenesl: $arch"
    $fronta = [IO.File]::ReadAllText((Join-Path $p 'dev/zadani/FRONTA-RL.md')).Replace("`r`n", "`n")
    Assert-True ($fronta -match 'stary cil') "Data fronty se nepřenesla: $fronta"
    Assert-True ($fronta.StartsWith((Get-HlavickaSeedu))) "Fronta po migraci nemá hlavičku z RBAD $($Verze): $fronta"
    $m = [IO.File]::ReadAllText((Join-Path $p 'dev/.rbad.json')) | ConvertFrom-Json
    $hlavicky = @($m.hlavicky.PSObject.Properties.Name)
    Assert-True ($hlavicky -contains 'dev/zadani/FRONTA-RL.md' -and $hlavicky -notcontains 'dev/zadani/FRONTA.md') "Otisk hlavičky fronty se nepřesunul: $($hlavicky -join ', ')"
    $autori = @($m.autori)
    Assert-True ($autori.Count -eq 1 -and $autori[0].prefix -eq 'RL' -and $autori[0].vlastnik -eq $true) "Migrace nezapsala vlastníka RL: $($m.autori | ConvertTo-Json -Compress)"
    # Převedené záznamy mají starý tvar čísla (60.B).
    Assert-True ((Get-Soubor (Join-Path $p 'dev/evidence/req') 'REQ-00001-*.md').Count -eq 1) 'Převedený záznam nemá starý tvar REQ-00001.'
    Assert-True ((Get-Soubor (Get-Citace $p) 'C-001.md').Count -eq 1) 'Převedená citace nemá starý tvar C-001.'

    # Git pozná přejmenování podle obsahu (index migrace nemění).
    Save-Vse $p 'RBAD 1.0.0: migrace'
    $zmeny = Invoke-Git $p @('diff', '--name-status', '-M', 'HEAD~1', 'HEAD')
    Assert-True ($zmeny -match '(?m)^R\d+\s+dev/agent-architekt\.md\s+dev/agent-architekt-RL\.md\r?$') "Git nepoznal přejmenování stavu ARCH: $zmeny"
    $r = Invoke-Nastroj $p 'check-dev.ps1' @('-Strict')
    Assert-True ($r.Kod -eq 0) "check-dev -Strict po migraci: $($r.Vystup)"

    $r = Assert-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'req', '-Nazev', 'nova zmena')
    Assert-True ($r.Vystup -match 'REQ-RL-00001') "Nový záznam po migraci nemá prefix: $($r.Vystup)"
    $r = Assert-Nastroj $p 'new-citace.ps1' @('-Text', 'novy vyrok')
    Assert-True ($r.Vystup -match 'C-RL-001') "Nová citace po migraci nemá prefix: $($r.Vystup)"
    $null = Assert-Nastroj $p 'set-stav.ps1' @('-Id', 'REQ-00001', '-Stav', 'upresnuje-se')
}

Test-Scenar 'install -Autor: nový autor zapíše identitu, autori, stav ARCH, frontu a hook; cizí obsazený prefix odmítne' {
    $origin = Join-Path $koren 'origin-autor.git'
    $null = Invoke-Git $koren @('init', '-q', '--bare', $origin)
    $rl = New-Projekt 'autor-rl'
    $null = Invoke-Git $rl @('remote', 'add', 'origin', $origin)
    $null = Invoke-Git $rl @('push', '-q', 'origin', 'dev')
    $kk = Join-Path $koren 'autor-kk'
    $null = Invoke-Git $koren @('clone', '-q', '-b', 'dev', $origin, $kk)
    $null = Invoke-Git $kk @('switch', '-q', '-c', 'feature/kk')

    $pred = Get-OtiskyStromu $kk
    $r = Invoke-Instalator @('-Target', $kk, '-Autor', '-Prefix', 'RL', '-Vetev', 'feature/kk')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Prefix RL už v projektu má jiný autor') "Cizí obsazený prefix prošel: $($r.Vystup)"
    Assert-StejnyStrom $pred (Get-OtiskyStromu $kk) 'Odmítnutý -Autor'

    $r = Invoke-Instalator @('-Target', $kk, '-Autor', '-Prefix', 'KK', '-Vetev', 'feature/kk')
    Assert-True ($r.Kod -eq 0) "install.ps1 -Autor selhal: $($r.Vystup)"
    $identita = [IO.File]::ReadAllText((Join-Path $kk 'dev/.rbad.local.json')) | ConvertFrom-Json
    Assert-True ($identita.prefix -eq 'KK' -and $identita.vetev -eq 'feature/kk') "Identita nového autora: $($identita | ConvertTo-Json -Compress)"
    $m = [IO.File]::ReadAllText((Join-Path $kk 'dev/.rbad.json')) | ConvertFrom-Json
    $autori = @($m.autori | ForEach-Object { "$($_.prefix):$($_.vlastnik)" })
    Assert-True (($autori -join ',') -eq 'RL:True,KK:False') "Autori po -Autor: $($autori -join ', ')"
    Assert-True ([IO.File]::ReadAllText((Join-Path $kk 'dev/zadani/FRONTA-KK.md')).Replace("`r`n", "`n").StartsWith((Get-HlavickaSeedu))) 'Fronta KK nevznikla ze seedu.'
    # Generované a cizí soubory zůstaly; přibyla jen identita, stav ARCH a fronta autora.
    $po = Get-OtiskyStromu $kk
    $zmenene = @($pred.Keys | Where-Object { $po[$_] -ne $pred[$_] } | ForEach-Object { $_.TrimStart('\', '/') -replace '\\', '/' })
    $nove = @($po.Keys | Where-Object { -not $pred.ContainsKey($_) } | ForEach-Object { $_.TrimStart('\', '/') -replace '\\', '/' } | Sort-Object)
    Assert-True (($zmenene -join ',') -eq 'dev/.rbad.json') "-Autor změnil víc než manifest: $($zmenene -join ', ')"
    Assert-True (($nove -join ',') -eq 'dev/.rbad.local.json,dev/agent-architekt-KK.md,dev/zadani/FRONTA-KK.md') "-Autor založil jiné soubory: $($nove -join ', ')"
    $hook = Join-Path $kk '.git/hooks/pre-commit'
    Assert-True ((Test-Path -LiteralPath $hook) -and [IO.File]::ReadAllText($hook) -match '# RBAD pre-commit') '-Autor nenainstaloval hook.'

    # Doporučené commity projdou hookem a nic nezůstane.
    Invoke-DoporuceneCommity $kk $r.Vystup 2
    $stav = Invoke-Git $kk @('status', '--porcelain')
    Assert-True ($stav -eq '') "Po doporučených commitech zůstaly změny: $stav"
    $r = Invoke-Nastroj $kk 'check-dev.ps1' @('-Strict')
    Assert-True ($r.Kod -eq 0) "check-dev -Strict u nového autora: $($r.Vystup)"

    # Opakovaný -Autor ve vlastním klonu nic nemění.
    $pred = Get-OtiskyStromu $kk
    $r = Invoke-Instalator @('-Target', $kk, '-Autor', '-Prefix', 'KK')
    Assert-True ($r.Kod -eq 0) "Opakovaný -Autor selhal: $($r.Vystup)"
    Assert-StejnyStrom $pred (Get-OtiskyStromu $kk) 'Opakovaný -Autor'
}

# --- sync-prehledy, vlastnictví, .gitattributes -----------------------------------

Test-Scenar 'sync-prehledy: -Check ohlásí rozbitý přehled, bez -Check ho přegeneruje ze záznamů' {
    $p = New-Projekt 'prehledy'
    $null = Assert-Nastroj $p 'new-citace.ps1' @('-Text', 'vyrok')
    $null = Assert-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'zdroj')
    Write-Zadani $p 'Z-RL-001' 'BUG-RL-00001'
    $null = Assert-Nastroj $p 'new-sprint.ps1' @('-Title', 'Davka', '-Scope', 'Z-RL-001', '-Jedine')
    $r = Assert-Nastroj $p 'sync-prehledy.ps1' @('-Check')

    $prehled = Join-Path $p 'dev/SPRINTY.md'
    $puvodni = [IO.File]::ReadAllText($prehled)
    # Jako po merge=union: řádek sprintu dvakrát, jednou se starým stavem.
    $radek = [regex]::Match($puvodni, '(?m)^\| RL-001 \|.*$').Value
    [IO.File]::WriteAllText($prehled, $puvodni.TrimEnd() + "`n" + $radek.Replace('| běží |', '| hotovo |') + "`n", $utf8)
    $indexC = Join-Path (Get-Citace $p) 'INDEX.md'
    [IO.File]::WriteAllText($indexC, [IO.File]::ReadAllText($indexC) + "| C-RL-009 | 2026-01-01 | [stary](C-RL-009.md) |`n", $utf8)
    $r = Invoke-Nastroj $p 'sync-prehledy.ps1' @('-Check')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'SPRINTY\.md' -and $r.Vystup -match 'INDEX\.md') "-Check rozbitý přehled neohlásil: $($r.Vystup)"
    Assert-True ([IO.File]::ReadAllText($prehled) -ne $puvodni) '-Check přehled opravil, má jen hlásit.'
    $null = Assert-Nastroj $p 'sync-prehledy.ps1'
    Assert-True ([IO.File]::ReadAllText($prehled) -eq $puvodni) "Přegenerovaný SPRINTY.md nesedí s tím, co zapsal new-sprint: $([IO.File]::ReadAllText($prehled))"
    Assert-True ([IO.File]::ReadAllText($indexC) -notmatch 'C-RL-009') 'INDEX.md citací pořád nese řádek bez souboru.'
    $null = Assert-Nastroj $p 'sync-prehledy.ps1' @('-Check')
}

Test-Scenar 'check-vlastnictvi: stav ARCH a fronta s prefixem, sync-prehledy je generovaný' {
    $p = New-Projekt 'vlastnictvi'
    $skript = Join-Path $p 'tools/check-vlastnictvi.ps1'
    $cesty = "'dev/agent-architekt-RL.md','dev/agent-architekt.md','dev/zadani/FRONTA-KK.md','tools/sync-prehledy.ps1','dev/zadani/Z-RL-001-x.md','dev/sprint-RL-001-x.md','dev/sprinty/sprint-KK-002-x.md'"
    $vystup = & pwsh -NoProfile -Command "& '$skript' -Show -Cesty $cesty; exit `$LASTEXITCODE" 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "check-vlastnictvi -Show selhal: $vystup"
    Assert-True ($vystup -match '(?m)^arch\s+dev/agent-architekt-RL\.md\s') "Stav ARCH s prefixem nepatří ARCH: $vystup"
    Assert-True ($vystup -match '(?m)^arch\s+dev/agent-architekt\.md\s') "Stav ARCH bez prefixu přestal patřit ARCH: $vystup"
    Assert-True ($vystup -match '(?m)^sdilene\s+dev/zadani/FRONTA-KK\.md\s') "Fronta s prefixem nemá vlastníka jako fronta bez prefixu: $vystup"
    Assert-True ($vystup -match '(?m)^rbad\s+tools/sync-prehledy\.ps1\s') "sync-prehledy.ps1 není generovaný: $vystup"
    Assert-True ($vystup -match '(?m)^sdilene\s+dev/zadani/Z-RL-001-x\.md\s') "Zadání s prefixem nemá vlastníka zadání: $vystup"
    Assert-True ($vystup -match '(?m)^sdilene\s+dev/sprint-RL-001-x\.md\s' -and $vystup -match '(?m)^sdilene\s+dev/sprinty/sprint-KK-002-x\.md\s') "Sprint s prefixem nemá vlastníka sprintů: $vystup"
}

Test-Scenar 'seed .gitattributes: přehledy se slučují merge=union' {
    $p = New-Projekt 'atributy'
    $citace = ([IO.File]::ReadAllText((Join-Path $p 'dev/.rbad.json')) | ConvertFrom-Json).hodnoty.CITACE
    foreach ($cesta in @('dev/SPRINTY.md', 'dev/evidence/INDEX.md', "$citace/INDEX.md", 'dev/zadani/README.md')) {
        $v = Invoke-Git $p @('check-attr', 'merge', '--', $cesta)
        Assert-True ($v -match 'merge: union$') "$cesta nemá merge=union: $v"
    }
    $v = Invoke-Git $p @('check-attr', 'merge', '--', 'src/kod.txt')
    Assert-True ($v -notmatch 'union') "merge=union platí i pro kód: $v"
}

# --- opravy po revizi R-005 ---------------------------------------------------------

function New-Projekt0143 {
    # Projekt nainstalovaný RBAD 0.14.3 (před víc autory), s gitem na větvi dev.
    param([string] $Jmeno)
    $p = Join-Path $koren $Jmeno
    New-Item -ItemType Directory -Path $p -Force | Out-Null
    $v = & pwsh -NoProfile -File (Join-Path $repo 'v0.14.3/install.ps1') -Target $p -Popis 'test' 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0) { throw "Instalace 0.14.3 selhala: $v" }
    $null = Invoke-Git $p @('init', '-q', '-b', 'dev')
    Save-Vse $p 'projekt na 0.14.3'
    return $p
}

function Invoke-Skript {
    # Skript projektu v podprocesu (i nástroje 0.14.3, které nemají Invoke-Nastroj tvar).
    param([string] $Skript, [string[]] $Argumenty = @())
    $vystup = & pwsh -NoProfile -File $Skript @Argumenty 2>&1 | Out-String
    return [pscustomobject]@{ Kod = $LASTEXITCODE; Vystup = [regex]::Replace($vystup, '\r?\n[ \t]*\|[ \t]?', ' ') }
}

function Invoke-NastrojKultura {
    # Nástroj v podprocesu s danou kulturou (CurrentCulture i CurrentUICulture).
    param([string] $Projekt, [string] $Kultura, [string] $Nastroj, [string[]] $Argumenty = @())
    $skript = Join-Path $Projekt "tools/$Nastroj"
    $arg = @($Argumenty | ForEach-Object { if ($_ -cmatch '^-[A-Za-z]+$') { $_ } else { "'" + $_.Replace("'", "''") + "'" } }) -join ' '
    $prikaz = "[cultureinfo]::CurrentCulture = [cultureinfo]::new('$Kultura'); [cultureinfo]::CurrentUICulture = [cultureinfo]::new('$Kultura'); " +
        "try { & '$skript' $arg; exit `$LASTEXITCODE } catch { Write-Output `$_.Exception.Message; exit 1 }"
    $vystup = & pwsh -NoProfile -Command $prikaz 2>&1 | Out-String
    return [pscustomobject]@{ Kod = $LASTEXITCODE; Vystup = [regex]::Replace($vystup, '\r?\n[ \t]*\|[ \t]?', ' ') }
}

function Get-Manifest {
    param([string] $Projekt)
    return [IO.File]::ReadAllText((Join-Path $Projekt 'dev/.rbad.json')) | ConvertFrom-Json
}

function New-KlonAutora {
    # Holý origin, projekt vlastníka RL na dev a klon dalšího autora na feature/kk (bez identity).
    param([string] $Jmeno)
    $origin = Join-Path $koren "$Jmeno-origin.git"
    $null = Invoke-Git $koren @('init', '-q', '--bare', $origin)
    $rl = New-Projekt "$Jmeno-rl"
    $null = Invoke-Git $rl @('remote', 'add', 'origin', $origin)
    $null = Invoke-Git $rl @('push', '-q', 'origin', 'dev')
    $kk = Join-Path $koren "$Jmeno-kk"
    $null = Invoke-Git $koren @('clone', '-q', '-b', 'dev', $origin, $kk)
    $null = Invoke-Git $kk @('switch', '-q', '-c', 'feature/kk')
    return [pscustomobject]@{ Origin = $origin; Rl = $rl; Kk = $kk }
}

function Start-SprintRl {
    # Projekt RL se zdrojem BUG-RL-00001, zadáním Z-RL-001 a otevřeným sprintem RL-001.
    param([string] $Projekt)
    $null = Assert-Nastroj $Projekt 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'zdroj')
    Write-Zadani $Projekt 'Z-RL-001' 'BUG-RL-00001'
    $null = Assert-Nastroj $Projekt 'sync-zadani.ps1'
    Save-Vse $Projekt 'ARCH RL: zdroj a zadání'
    $null = Assert-Nastroj $Projekt 'new-sprint.ps1' @('-Title', 'Davka', '-Scope', 'Z-RL-001', '-Jedine')
    Save-Vse $Projekt 'Sprint RL-001: založen'
}

Test-Scenar 'R-005 N1: -Update i instalace doplní merge=union do existujícího .gitattributes; merge dvou větí přehled nerozbije' {
    $p = New-Projekt0143 'n1-atributy'
    $ga = Join-Path $p '.gitattributes'
    [IO.File]::WriteAllText($ga, [IO.File]::ReadAllText($ga).Replace("`r`n", "`n").TrimEnd() + "`n*.png binary`n", $utf8)
    Save-Vse $p 'atributy projektu'
    $r = Invoke-Instalator @('-Target', $p, '-Update', '-Prefix', 'RL')
    Assert-True ($r.Kod -eq 0) "Migrace selhala: $($r.Vystup)"
    Save-Vse $p 'RBAD 1.0.0'
    $citace = (Get-Manifest $p).hodnoty.CITACE
    foreach ($cesta in @('dev/SPRINTY.md', 'dev/evidence/INDEX.md', "$citace/INDEX.md", 'dev/zadani/README.md')) {
        $v = Invoke-Git $p @('check-attr', 'merge', '--', $cesta)
        Assert-True ($v -match 'merge: union$') "Po -Update nemá $cesta merge=union: $v"
    }
    $text = [IO.File]::ReadAllText($ga)
    Assert-True ($text -match '(?m)^\*\.png binary$') "Cizí řádek .gitattributes zmizel: $text"
    Assert-True (@([regex]::Matches($text, '(?m)^dev/SPRINTY\.md merge=union$')).Count -eq 1) "Pravidlo pro SPRINTY.md není právě jednou: $text"
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0 -and [IO.File]::ReadAllText($ga) -eq $text) "Opakovaný -Update změnil .gitattributes: $($r.Vystup)"

    # Dva autoři z téhož základu připíšou každý svůj řádek do přehledu; běžný merge projde.
    $prehled = Join-Path $p 'dev/SPRINTY.md'
    foreach ($par in @(@('vetev-a', 'RL-901'), @('vetev-b', 'KK-901'))) {
        $null = Invoke-Git $p @('switch', '-q', '-c', $par[0], 'dev')
        [IO.File]::AppendAllText($prehled, "| $($par[1]) | x | 2026-01-01 10:00 | – | – | hotovo | – | – | [sprint-$($par[1])](sprinty/x.md) |`n", $utf8)
        $null = Invoke-Git $p @('commit', '-q', '-am', "radek $($par[1])")
    }
    $null = Invoke-Git $p @('switch', '-q', 'dev')
    $null = Invoke-Git $p @('merge', '-q', '--no-edit', 'vetev-a')
    $null = Invoke-Git $p @('merge', '-q', '--no-edit', 'vetev-b')
    $sloucene = [IO.File]::ReadAllText($prehled)
    Assert-True ($sloucene -match '\| RL-901 \|' -and $sloucene -match '\| KK-901 \|' -and $sloucene -notmatch '<<<<<<<') "Sloučený přehled nenese oba řádky: $sloucene"

    # Nová instalace do cíle, který už vlastní .gitattributes má (seed se nepřepíše).
    $q = Join-Path $koren 'n1-vlastni-atributy'
    New-Item -ItemType Directory -Path $q -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $q '.gitattributes'), "*.png binary`n", $utf8)
    $r = Invoke-Instalator @('-Target', $q, '-Popis', 'test', '-Prefix', 'RL', '-Citace', 'citace')
    Assert-True ($r.Kod -eq 0) "Instalace selhala: $($r.Vystup)"
    $null = Invoke-Git $q @('init', '-q', '-b', 'dev')
    foreach ($cesta in @('dev/SPRINTY.md', 'dev/evidence/INDEX.md', 'citace/INDEX.md', 'dev/zadani/README.md')) {
        $v = Invoke-Git $q @('check-attr', 'merge', '--', $cesta)
        Assert-True ($v -match 'merge: union$') "Instalace do cíle s .gitattributes: $cesta nemá merge=union: $v"
    }
    Assert-True ([IO.File]::ReadAllText((Join-Path $q '.gitattributes')) -match '(?m)^\*\.png binary$') 'Instalace přepsala cizí .gitattributes.'
}

Test-Scenar 'R-005 N2: obsazený prefix se odmítne i s -Force; vlastní klon jen doplní chybějící soubory' {
    $p = New-Projekt 'n2-force'
    $identita = Join-Path $p 'dev/.rbad.local.json'
    $obsahIdentity = [IO.File]::ReadAllText($identita)
    Remove-Item -LiteralPath $identita
    $pred = Get-OtiskyStromu $p
    $r = Invoke-Instalator @('-Target', $p, '-Autor', '-Prefix', 'RL', '-Force')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Prefix RL už v projektu má jiný autor') "Obsazený prefix s -Force prošel: $($r.Vystup)"
    Assert-True ($r.Vystup -notmatch '-Force\. Nic') "Odmítnutí dál radí -Force: $($r.Vystup)"
    Assert-StejnyStrom $pred (Get-OtiskyStromu $p) '-Autor -Force s obsazeným prefixem'

    # Vlastní klon (identita RL): -Autor jen doplní chybějící stav ARCH.
    [IO.File]::WriteAllText($identita, $obsahIdentity, $utf8)
    Remove-Item -LiteralPath (Join-Path $p 'dev/agent-architekt-RL.md')
    $r = Invoke-Instalator @('-Target', $p, '-Autor', '-Prefix', 'RL')
    Assert-True ($r.Kod -eq 0 -and (Test-Path -LiteralPath (Join-Path $p 'dev/agent-architekt-RL.md'))) "Vlastní klon nedoplnil stav ARCH: $($r.Vystup)"
    Assert-True (@((Get-Manifest $p).autori).Count -eq 1) 'Vlastní klon přidal autora podruhé.'
}

Test-Scenar 'R-005 N3: nové číslo bez prefixu neprojde ani po git add a commit ho odmítne' {
    $p = New-Projekt 'n3-index'
    $null = Assert-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'zdroj')
    $null = Assert-Nastroj $p 'sync-zadani.ps1'
    Save-Vse $p 'zaklad'
    $r = Invoke-Skript (Join-Path $p 'tools/install-hooks.ps1')
    Assert-True ($r.Kod -eq 0) "Hook se nenainstaloval: $($r.Vystup)"
    Write-Zadani $p 'Z-007' 'BUG-RL-00001'
    $null = Assert-Nastroj $p 'sync-zadani.ps1'
    $r = Invoke-Nastroj $p 'check-dev.ps1'
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-007[^\n]*bez prefixu') "Před git add prošlo nové číslo bez prefixu: $($r.Vystup)"
    $null = Invoke-Git $p @('add', '--', 'dev/zadani/Z-007-zadani.md', 'dev/zadani/README.md')
    $r = Invoke-Nastroj $p 'check-dev.ps1'
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-007[^\n]*bez prefixu') "Po git add prošlo nové číslo bez prefixu: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'check-vlastnictvi.ps1' @('-Staged', '-Role', 'arch')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-007') "Kontrola vlastnictví pustila nové číslo bez prefixu: $($r.Vystup)"
    $head = Invoke-Git $p @('rev-parse', 'HEAD')
    $o = & git -C $p -c user.email=t@t -c user.name=T -c rbad.role=arch commit -q -m 'Z-007: nove bez prefixu' 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -ne 0 -and (Invoke-Git $p @('rev-parse', 'HEAD')) -eq $head) "Commit nového čísla bez prefixu prošel hookem: $o"
}

Test-Scenar 'R-005 N3: po migraci projde check-dev bez ručního git add; převedená čísla nese manifest' {
    $p = New-Projekt0143 'n3-migrace'
    $bl = Join-Path $p 'BACKLOG.md'
    [IO.File]::WriteAllText($bl, [IO.File]::ReadAllText($bl).Replace("|---|---|---|---|`n", "|---|---|---|---|`n| 1 | 2026-01-01 | Stara zmena | čeká |`n"), $utf8)
    [IO.File]::AppendAllText((Join-Path $p 'koncept/citace-autora.md'), "1. > stary vyrok`n", $utf8)
    Save-Vse $p 'stare registry'
    $r = Invoke-Instalator @('-Target', $p, '-Update', '-Prefix', 'RL')
    Assert-True ($r.Kod -eq 0) "Migrace selhala: $($r.Vystup)"
    $prevedena = @((Get-Manifest $p).prevedena)
    Assert-True ($prevedena -contains 'REQ-00001' -and $prevedena -contains 'C-001') "Manifest nenese převedená čísla: $($prevedena -join ', ')"
    $r = Invoke-Nastroj $p 'check-dev.ps1'
    Assert-True ($r.Kod -eq 0) "check-dev po migraci bez git add: $($r.Vystup)"
    # Jen záznamy ARCH (převedená evidence a citace), ne generované šablony evidence.
    $null = Invoke-Git $p @('add', '-A', '--', ':(glob)dev/evidence/*/*/*.md', 'dev/evidence/INDEX.md', (Get-Manifest $p).hodnoty.CITACE)
    $r = Invoke-Nastroj $p 'check-vlastnictvi.ps1' @('-Staged', '-Role', 'arch')
    Assert-True ($r.Kod -eq 0) "Kontrola vlastnictví odmítla převedená čísla: $($r.Vystup)"
}

Test-Scenar 'R-005 N4: -Autor ve Windows PowerShellu 5.1 nainstaluje hook a skončí úspěchem' {
    $ps51 = Get-Command powershell.exe -CommandType Application -ErrorAction SilentlyContinue
    if ($null -eq $ps51) { Write-Host '          (Windows PowerShell 5.1 tu není, scénář přeskočen)'; return }
    $k = New-KlonAutora 'n4-ps51'
    $v = & $ps51.Source -NoProfile -ExecutionPolicy Bypass -File $installer -Target $k.Kk -Autor -Prefix KK -Vetev 'feature/kk' 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "-Autor v PS 5.1 selhal: $v"
    $hook = Join-Path $k.Kk '.git/hooks/pre-commit'
    Assert-True ((Test-Path -LiteralPath $hook) -and [IO.File]::ReadAllText($hook) -match '# RBAD pre-commit') "-Autor v PS 5.1 nenainstaloval hook: $v"
}

Test-Scenar 'R-005 N4: hook, který nejde zapsat, instalaci autora nezačne' {
    $k = New-KlonAutora 'n4-readonly'
    $r = Invoke-Skript (Join-Path $k.Kk 'tools/install-hooks.ps1')
    Assert-True ($r.Kod -eq 0) "Hook se nenainstaloval: $($r.Vystup)"
    $hook = Join-Path $k.Kk '.git/hooks/pre-commit'
    # Starší podoba hooku RBAD: instalace ho chce přepsat (stejný hook by nechala být).
    [IO.File]::AppendAllText($hook, "`n# starsi verze`n", $utf8)
    $hookPred = [IO.File]::ReadAllText($hook)
    $pred = Get-OtiskyStromu $k.Kk
    (Get-Item -LiteralPath $hook).IsReadOnly = $true
    try { $r = Invoke-Instalator @('-Target', $k.Kk, '-Autor', '-Prefix', 'KK', '-Vetev', 'feature/kk') }
    finally { (Get-Item -LiteralPath $hook).IsReadOnly = $false }
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'pre-commit') "-Autor s nezapisovatelným hookem neodmítl: $($r.Vystup)"
    Assert-StejnyStrom $pred (Get-OtiskyStromu $k.Kk) '-Autor s nezapisovatelným hookem'
    Assert-True ([IO.File]::ReadAllText($hook) -eq $hookPred) 'Hook se změnil.'
}

Test-Scenar 'R-005 N4: selhání zápisu hooku po zahájení vrátí celou instalaci autora' {
    $k = New-KlonAutora 'n4-zamek'
    $r = Invoke-Skript (Join-Path $k.Kk 'tools/install-hooks.ps1')
    Assert-True ($r.Kod -eq 0) "Hook se nenainstaloval: $($r.Vystup)"
    $hook = Join-Path $k.Kk '.git/hooks/pre-commit'
    # Starší podoba hooku RBAD: instalace ho chce přepsat (stejný hook by nechala být).
    [IO.File]::AppendAllText($hook, "`n# starsi verze`n", $utf8)
    $hookPred = [IO.File]::ReadAllText($hook)
    $pred = Get-OtiskyStromu $k.Kk
    # Hook jde otevřít ke čtení i zápisu (kontrola před zápisem projde), ale ne nahradit: výměna
    # souboru selže až uprostřed transakce.
    $drzi = [IO.File]::Open($hook, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
    try { $r = Invoke-Instalator @('-Target', $k.Kk, '-Autor', '-Prefix', 'KK', '-Vetev', 'feature/kk') }
    finally { $drzi.Dispose() }
    Assert-True ($r.Kod -ne 0) "-Autor s hookem, který nejde nahradit, prošel: $($r.Vystup)"
    Assert-StejnyStrom $pred (Get-OtiskyStromu $k.Kk) 'Selhání hooku po zahájení'
    Assert-True ([IO.File]::ReadAllText($hook) -eq $hookPred) 'Hook se změnil.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $k.Kk 'dev/.rbad-journal.json'))) 'Po obnově zůstal žurnál.'
}

Test-Scenar 'R-005 N5: -PredMR odmítne větev se sprintem uzavřeným bez revize, který změnil kód' {
    $p = New-Projekt 'n5-bezrevize'
    Start-SprintRl $p
    $hash = Save-Kod $p 'src/kod.txt' 'Z-RL-001: prace'
    $null = Assert-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', $hash, '-Vysledek', 'Hotovo.', '-Overeni', 'test: 1 OK')
    $r = Get-Odevzdani $p
    Assert-True ($r.Kod -eq 0) "Odevzdání selhalo: $($r.Vystup)"
    Save-Vse $p 'Sprint RL-001: odevzdáno'
    $null = Assert-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni', '-BezRevize', 'test bez revize')
    Save-Vse $p 'Sprint RL-001: uzavřeno'
    $r = Invoke-Nastroj $p 'check-dev.ps1' @('-PredMR')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'RL-001' -and $r.Vystup -match 'bez revize' -and $r.Vystup -match 'src/kod\.txt') "-PredMR pustil nerevidovanou změnu kódu: $($r.Vystup)"
}

Test-Scenar 'R-005 N6: new-sprint, uzávěrka a -PredMR chtějí pracovní větev z identity' {
    $p = New-Projekt 'n6-vetev'
    $null = Assert-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'zdroj')
    Write-Zadani $p 'Z-RL-001' 'BUG-RL-00001'
    $null = Assert-Nastroj $p 'sync-zadani.ps1'
    Save-Vse $p 'zaklad'
    $null = Invoke-Git $p @('switch', '-q', '-c', 'jina')
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Davka', '-Scope', 'Z-RL-001', '-Jedine')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match "'jina'" -and $r.Vystup -match "git switch 'dev'") "new-sprint na cizí větvi prošel: $($r.Vystup)"
    Assert-True ((Get-Soubor (Join-Path $p 'dev') 'sprint-*.md').Count -eq 0) 'Na cizí větvi vznikl sprint.'
    $null = Invoke-Git $p @('switch', '-q', 'dev')
    $null = Assert-Nastroj $p 'new-sprint.ps1' @('-Title', 'Davka', '-Scope', 'Z-RL-001', '-Jedine')
    Save-Vse $p 'Sprint RL-001: založen'
    $hash = Save-Kod $p 'src/kod.txt' 'Z-RL-001: prace'
    $null = Assert-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', $hash, '-Vysledek', 'Hotovo.', '-Overeni', 'test: 1 OK')
    $r = Get-Odevzdani $p
    Assert-True ($r.Kod -eq 0) "Odevzdání selhalo: $($r.Vystup)"
    Save-Vse $p 'Sprint RL-001: odevzdáno'
    $null = Invoke-Git $p @('switch', '-q', '-c', 'jina2')
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni', '-BezRevize', 'test')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match "'jina2'") "Uzávěrka na cizí větvi prošla: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'check-dev.ps1' @('-PredMR')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match "'jina2'") "-PredMR na cizí větvi prošel: $($r.Vystup)"
    $null = Invoke-Git $p @('switch', '-q', 'dev')
    $null = Assert-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni', '-BezRevize', 'test')
}

Test-Scenar 'R-005 N6: instalátor porovná větev ordinálně a jméno ověří gitem' {
    $p = New-Projekt 'n6-instalator'
    $identita = Join-Path $p 'dev/.rbad.local.json'
    $r = Invoke-Instalator @('-Target', $p, '-Update', '-Vetev', 'feature/kk')
    Assert-True ($r.Kod -eq 0) "-Update -Vetev selhal: $($r.Vystup)"
    $r = Invoke-Instalator @('-Target', $p, '-Update', '-Vetev', 'Feature/KK')
    Assert-True ($r.Kod -eq 0) "-Update -Vetev Feature/KK selhal: $($r.Vystup)"
    $vetev = ([IO.File]::ReadAllText($identita) | ConvertFrom-Json).vetev
    Assert-True ($vetev -ceq 'Feature/KK') "Změna velikosti písmen ve větvi se nezapsala: '$vetev'"
    $pred = [IO.File]::ReadAllText($identita)
    $r = Invoke-Instalator @('-Target', $p, '-Update', '-Vetev', 'spatna..vetev')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'spatna\.\.vetev') "Neplatné jméno větve prošlo: $($r.Vystup)"
    Assert-True ([IO.File]::ReadAllText($identita) -eq $pred) 'Neplatná větev změnila identitu.'
}

Test-Scenar 'R-005 N7: merge aktualizované vývojové větve uprostřed sprintu odevzdání nezablokuje' {
    $p = New-Projekt 'n7-merge'
    Set-TestAutor -Projekt $p -Prefix KK -Vetev 'feature/kk' -Autori RL, KK
    Set-TestAutor -Projekt $p -Prefix RL -Autori RL, KK
    Save-Vse $p 'autori RL a KK'
    $null = Invoke-Git $p @('switch', '-q', '-c', 'feature/kk')
    Set-TestAutor -Projekt $p -Prefix KK -Vetev 'feature/kk' -Autori RL, KK
    $null = Assert-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'zdroj KK')
    Write-Zadani $p 'Z-KK-001' 'BUG-KK-00001'
    $null = Assert-Nastroj $p 'sync-zadani.ps1'
    Save-Vse $p 'ARCH KK: zadání'
    $null = Assert-Nastroj $p 'new-sprint.ps1' @('-Title', 'Sprint KK', '-Scope', 'Z-KK-001', '-Jedine')
    Save-Vse $p 'Sprint KK-001: založen'

    # Vlastník mezitím na dev opraví své zadání; KK si dev připojí běžným merge.
    $null = Invoke-Git $p @('switch', '-q', 'dev')
    $null = Save-Kod $p 'src/export.txt' 'Z-RL-001: oprava exportu'
    $null = Invoke-Git $p @('switch', '-q', 'feature/kk')
    $null = Invoke-Git $p @('merge', '-q', '--no-ff', '--no-edit', 'dev')

    $hash = Save-Kod $p 'src/kk.txt' 'Z-KK-001: prace KK'
    $null = Assert-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-KK-001', '-Stav', 'hotovo', '-Commit', $hash, '-Vysledek', 'Hotovo.', '-Overeni', 'test: 1 OK')
    # Chybná oprava vytvořená v samotném sprintu se dál odmítne.
    $null = Save-Kod $p 'src/cizi.txt' 'Z-RL-002: oprava cizi'
    $r = Get-Odevzdani $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-RL-002') "Chybná oprava ve sprintu prošla: $($r.Vystup)"
    Assert-True ($r.Vystup -notmatch 'Z-RL-001') "Odevzdání posuzuje commit přinesený mergem: $($r.Vystup)"
    $null = Invoke-Git $p @('reset', '-q', 'HEAD~1')
    Remove-Item -LiteralPath (Join-Path $p 'src/cizi.txt')
    $r = Get-Odevzdani $p
    Assert-True ($r.Kod -eq 0) "Odevzdání po merge dev selhalo: $($r.Vystup)"
}

Test-Scenar 'R-005 N8: -Update odmítne před zápisem otevřený sprint ze 0.14.3 bez dat pro nové nástroje' {
    $p = New-Projekt0143 'n8-stary-sprint'
    $r = Invoke-Skript (Join-Path $p 'tools/new-sprint.ps1') @('-Title', 'Stary', '-Scope', 'BACKLOG 1', '-Assignment', 'prace')
    Assert-True ($r.Kod -eq 0) "Sprint nástrojem 0.14.3 nevznikl: $($r.Vystup)"
    # Cíl, ve kterém -Update nemusí převádět evidenci: registry už v projektu nejsou.
    foreach ($f in @('BACKLOG.md', 'BUGS.md', 'koncept/citace-autora.md', 'koncept/otevrene-otazky.md')) {
        $c = Join-Path $p $f
        if (Test-Path -LiteralPath $c) { Remove-Item -LiteralPath $c }
    }
    Save-Vse $p 'otevreny sprint 0.14.3 bez registru'
    $pred = Get-OtiskyStromu $p
    $r = Invoke-Instalator @('-Target', $p, '-Update', '-Prefix', 'RL')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'sprint-001' -and $r.Vystup -match 'Výchozí commit' -and $r.Vystup -match 'close-sprint') "-Update nad otevřeným sprintem 0.14.3 neodmítl: $($r.Vystup)"
    Assert-StejnyStrom $pred (Get-OtiskyStromu $p) '-Update nad otevřeným sprintem 0.14.3'
}

Test-Scenar 'R-005 N9: s identitou je chybějící nebo prázdné autori chyba check-dev' {
    $p = New-Projekt 'n9-autori'
    $null = Assert-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'zdroj')
    Write-Zadani $p 'Z-XY-001' 'BUG-RL-00001'
    $null = Assert-Nastroj $p 'sync-zadani.ps1'
    $cesta = Join-Path $p 'dev/.rbad.json'
    $puvodni = [IO.File]::ReadAllText($cesta)
    foreach ($varianta in @('chybi', 'prazdne')) {
        $m = $puvodni | ConvertFrom-Json
        if ($varianta -eq 'chybi') { $m.PSObject.Properties.Remove('autori') } else { $m.autori = @() }
        [IO.File]::WriteAllText($cesta, (($m | ConvertTo-Json -Depth 20) -replace "`r`n", "`n") + "`n", $utf8)
        $r = Invoke-Nastroj $p 'check-dev.ps1'
        Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'autori') "Manifest s identitou a $varianta autori prošel: $($r.Vystup)"
    }
}

Test-Scenar 'R-005 N10: identitu, kterou git neignoruje nebo sleduje, instalátor odmítne a commit ji nepustí' {
    $p = New-Projekt 'n10-ignore'
    $gi = Join-Path $p '.gitignore'
    $puvodni = [IO.File]::ReadAllText($gi)
    [IO.File]::WriteAllText($gi, $puvodni.TrimEnd() + "`n!dev/.rbad.local.json`n", $utf8)
    # Jen .gitignore: identita by s negací šla do commitu a byla by sledovaná (to je druhá část).
    $null = Invoke-Git $p @('add', '--', '.gitignore')
    $null = Invoke-Git $p @('commit', '-q', '-m', 'negace identity', '--', '.gitignore')
    $pred = Get-OtiskyStromu $p
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'check-ignore') "Negace identity v .gitignore prošla: $($r.Vystup)"
    Assert-StejnyStrom $pred (Get-OtiskyStromu $p) '-Update s negací identity'

    [IO.File]::WriteAllText($gi, $puvodni, $utf8)
    $null = Invoke-Git $p @('commit', '-q', '-m', 'bez negace', '--', '.gitignore')
    $null = Invoke-Git $p @('add', '-f', '--', 'dev/.rbad.local.json')
    $null = Invoke-Git $p @('commit', '-q', '-m', 'identita omylem')
    $pred = Get-OtiskyStromu $p
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'git rm --cached') "Sledovaná identita prošla: $($r.Vystup)"
    Assert-StejnyStrom $pred (Get-OtiskyStromu $p) '-Update se sledovanou identitou'

    # Kontrola vlastnictví odmítne staged identitu u každé role.
    $identita = Join-Path $p 'dev/.rbad.local.json'
    [IO.File]::WriteAllText($identita, [IO.File]::ReadAllText($identita).Replace('"dev"', '"feature/x"'), $utf8)
    $null = Invoke-Git $p @('add', '-f', '--', 'dev/.rbad.local.json')
    foreach ($role in @('dev', 'arch', 'rev')) {
        $r = Invoke-Nastroj $p 'check-vlastnictvi.ps1' @('-Staged', '-Role', $role)
        Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'rbad\.local\.json') "Staged identita prošla s rolí ${role}: $($r.Vystup)"
    }
}

Test-Scenar 'R-005 N11: chybný pokus o odkaz na zadání odevzdání odmítne s hashem' {
    $p = New-Projekt 'n11-zpravy'
    Start-SprintRl $p
    $hash = Save-Kod $p 'src/a.txt' 'Z-RL-001: prace'
    $null = Assert-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', $hash, '-Vysledek', 'Hotovo.', '-Overeni', 'test: 1 OK')
    foreach ($zprava in @('Z-rl-001: druhá změna', 'Z-RL-001:oprava x')) {
        $spatny = Save-Kod $p 'src/b.txt' $zprava
        $r = Get-Odevzdani $p
        Assert-True ($r.Kod -ne 0 -and $r.Vystup -match $spatny) "Zpráva '$zprava' prošla odevzdáním bez chyby s hashem: $($r.Vystup)"
        $null = Invoke-Git $p @('reset', '-q', 'HEAD~1')
        Remove-Item -LiteralPath (Join-Path $p 'src/b.txt')
    }
    $null = Save-Kod $p 'src/c.txt' 'uprava navodu'
    $r = Get-Odevzdani $p
    Assert-True ($r.Kod -eq 0) "Neutrální zpráva zablokovala odevzdání: $($r.Vystup)"
}

Test-Scenar 'R-005 N12: sync-prehledy zachová řádek historického sprintu ze 0.14.3' {
    $p = New-Projekt0143 'n12-historie'
    $r = Invoke-Skript (Join-Path $p 'tools/new-sprint.ps1') @('-Title', 'Stary', '-Scope', 'BACKLOG 12', '-Assignment', 'prace')
    Assert-True ($r.Kod -eq 0) "Sprint nástrojem 0.14.3 nevznikl: $($r.Vystup)"
    $r = Invoke-Skript (Join-Path $p 'tools/close-sprint.ps1') @('-Result', 'Hotovo.', '-CommitOrVersion', 'abc1234')
    Assert-True ($r.Kod -eq 0) "Uzavření nástrojem 0.14.3 selhalo: $($r.Vystup)"
    Save-Vse $p 'sprint 001 uzavřen'
    $prehled = Join-Path $p 'dev/SPRINTY.md'
    $radek = [regex]::Match([IO.File]::ReadAllText($prehled), '(?m)^\| 001 \|.*$').Value
    Assert-True ($radek -match 'BACKLOG 12') "Řádek sprintu 0.14.3 nenese rozsah: $radek"
    $r = Invoke-Instalator @('-Target', $p, '-Update', '-Prefix', 'RL')
    Assert-True ($r.Kod -eq 0) "Migrace selhala: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'sync-prehledy.ps1' @('-Check')
    Assert-True ($r.Kod -eq 0) "-Check po migraci hlásí rozejití: $($r.Vystup)"
    $null = Assert-Nastroj $p 'sync-prehledy.ps1'
    $po = [regex]::Match([IO.File]::ReadAllText($prehled), '(?m)^\| 001 \|.*$').Value
    Assert-True ($po -eq $radek) "sync-prehledy přepsal historický řádek:`n  před: $radek`n  po:   $po"
}

Test-Scenar 'R-005 N13: přehledy řadí prefixy ordinálně v cs-CZ i en-US' {
    $p = New-Projekt 'n13-razeni'
    Set-TestAutor -Projekt $p -Prefix RL -Autori RL, HA, CH, CZ
    foreach ($a in @('HA', 'CH', 'CZ')) {
        Write-Zadani $p "Z-$a-001" 'chat'
        Write-StaraChyba $p "BUG-$a-00001"
        [IO.File]::WriteAllText((Join-Path (Get-Citace $p) "C-$a-001.md"), "# Citace $a`n`n| | |`n|---|---|`n| **Zapsáno** | 2026-01-01 10:00 |`n`n> vyrok $a`n", $utf8)
    }
    $soubory = @('dev/zadani/README.md', 'dev/evidence/INDEX.md', ((Get-Manifest $p).hodnoty.CITACE + '/INDEX.md'))
    $texty = @{}
    foreach ($kultura in @('cs-CZ', 'en-US')) {
        $r = Invoke-NastrojKultura $p $kultura 'sync-prehledy.ps1'
        Assert-True ($r.Kod -eq 0) "sync-prehledy v $kultura selhal: $($r.Vystup)"
        $texty[$kultura] = @($soubory | ForEach-Object { [IO.File]::ReadAllText((Join-Path $p $_)) })
    }
    for ($i = 0; $i -lt $soubory.Count; $i++) {
        Assert-True ($texty['cs-CZ'][$i] -eq $texty['en-US'][$i]) "$($soubory[$i]) se liší podle kultury."
    }
    $registr = $texty['cs-CZ'][0]
    $poradi = @([regex]::Matches($registr, '\[(Z-[A-Z]+-\d+)\]') | ForEach-Object { $_.Groups[1].Value })
    Assert-True (($poradi -join ',') -eq 'Z-CH-001,Z-CZ-001,Z-HA-001') "Registr není ordinálně: $($poradi -join ', ')"
}

Test-Scenar 'R-005 N13: sprint založený v th-TH odevzdá en-US a uzavře cs-CZ; časy jsou gregoriánské' {
    $p = New-Projekt 'n13-kultury'
    $null = Assert-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'zdroj')
    Write-Zadani $p 'Z-RL-001' 'BUG-RL-00001'
    $null = Assert-Nastroj $p 'sync-zadani.ps1'
    Save-Vse $p 'zaklad'
    $rok = (Get-Date).Year.ToString([Globalization.CultureInfo]::InvariantCulture)
    $r = Invoke-NastrojKultura $p 'th-TH' 'new-citace.ps1' @('-Text', 'vyrok v th-TH')
    Assert-True ($r.Kod -eq 0) "new-citace v th-TH selhal: $($r.Vystup)"
    $citace = [IO.File]::ReadAllText((Get-Soubor (Get-Citace $p) 'C-RL-001.md')[0].FullName)
    Assert-True ((Get-Pole $citace 'Zapsáno') -like "$rok-*") "Citace v th-TH nemá gregoriánský rok: $(Get-Pole $citace 'Zapsáno')"
    $r = Invoke-NastrojKultura $p 'th-TH' 'new-sprint.ps1' @('-Title', 'Davka', '-Scope', 'Z-RL-001', '-Jedine')
    Assert-True ($r.Kod -eq 0) "new-sprint v th-TH selhal: $($r.Vystup)"
    $zaznam = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-RL-001-*.md' -File)
    Assert-True ($zaznam.Count -eq 1 -and $zaznam[0].Name -like "sprint-RL-001-$rok-*") "Jméno záznamu sprintu v th-TH: $($zaznam.Name)"
    Assert-True ((Get-Pole ([IO.File]::ReadAllText($zaznam[0].FullName)) 'Začátek') -like "$rok-*") 'Začátek sprintu v th-TH není gregoriánský.'
    Save-Vse $p 'Sprint RL-001: založen'
    $hash = Save-Kod $p 'src/kod.txt' 'Z-RL-001: prace'
    $null = Assert-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', $hash, '-Vysledek', 'Hotovo.', '-Overeni', 'test: 1 OK')
    $r = Invoke-NastrojKultura $p 'en-US' 'close-sprint.ps1' @('-Faze', 'odevzdani', '-Vysledek', 'Hotovo.', '-CommitOrVersion', 'abc1234', '-PlneOvereni', 'plne: 3 OK')
    Assert-True ($r.Kod -eq 0) "Odevzdání v en-US selhalo: $($r.Vystup)"
    Save-Vse $p 'Sprint RL-001: odevzdáno'
    $r = Invoke-NastrojKultura $p 'cs-CZ' 'close-sprint.ps1' @('-Faze', 'uzavreni', '-BezRevize', 'test kultur')
    Assert-True ($r.Kod -eq 0) "Uzavření v cs-CZ selhalo: $($r.Vystup)"
    $archiv = [IO.File]::ReadAllText((Get-Soubor (Join-Path $p 'dev/sprinty') 'sprint-RL-001-*.md')[0].FullName)
    Assert-True ((Get-Pole $archiv 'Konec') -like "$rok-*") "Konec sprintu není gregoriánský: $(Get-Pole $archiv 'Konec')"
}

Write-Host ''
$ok = @($vysledky | Where-Object { $_.Ok }).Count
$celkem = $vysledky.Count
Write-Host "Výsledek: $ok/$celkem"
Remove-Item -LiteralPath $koren -Recurse -Force -ErrorAction SilentlyContinue
if ($ok -ne $celkem) { exit 1 }
exit 0
