<#
.SYNOPSIS
Testy revize po sprintu a revize návrhu: new-revize.ps1, dvě fáze close-sprint.ps1, opravy ve sprintu.

.DESCRIPTION
Scénáře z kapitoly 8 specifikace evidence a revize (docs/spec-evidence-a-revize-po-sprintu.md).
Všechno běží nad dočasnými projekty, bez sítě a bez skutečného Codexu: revizora nahrazuje test,
který vyplní připravený záznam, cestu codex podvržený skript, který se chová jako `codex exec`.

.EXAMPLE
pwsh -NoProfile -File .\tests\test-revize.ps1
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

$koren = Join-Path ([IO.Path]::GetTempPath()) ('rbad-rev-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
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
    # Hlášení chyby pwsh zalamuje na šířku konzole a pokračování odsazuje „     | “; spojí se zpět.
    $vystup = [regex]::Replace($vystup, '\r?\n[ \t]*\|[ \t]?', ' ')
    return [pscustomobject]@{ Kod = $kod; Vystup = $vystup }
}

function Invoke-Git {
    param([string] $Projekt, [string[]] $Argumenty)
    $v = & git -C $Projekt -c user.email=t@t -c user.name=T @Argumenty 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0) { throw "git $($Argumenty -join ' ') selhal: $v" }
    return $v.Trim()
}

function Save-Commit {
    # Commitne jen kód (src/), ať se nemíchá s procesními soubory; vrátí hash.
    param([string] $Projekt, [string] $Soubor, [string] $Obsah, [string] $Zprava)
    $cesta = Join-Path $Projekt $Soubor
    New-Item -ItemType Directory -Path (Split-Path -Parent $cesta) -Force | Out-Null
    [IO.File]::WriteAllText($cesta, $Obsah, $utf8)
    $null = Invoke-Git $Projekt @('add', '--', $Soubor)
    $null = Invoke-Git $Projekt @('commit', '-q', '-m', $Zprava, '--', $Soubor)
    return (Invoke-Git $Projekt @('rev-parse', 'HEAD'))
}

function New-Projekt {
    param([string] $Jmeno, [string[]] $Instalace = @())
    $p = Join-Path $koren $Jmeno
    New-Item -ItemType Directory -Path $p -Force | Out-Null
    # Identitu klonu (BACKLOG 60) založí instalátor: nástroje přidělí číslo s prefixem RL a pracovní
    # větev je vývojová větev projektu (scénáře s -VetevVyvoj ji tak dál ověřují). Manifest zůstává
    # úplný (R-005 N9); repozitář se zakládá na pracovní větvi, jinak ji nástroje odmítnou (R-005 N6).
    $v = & pwsh -NoProfile -File $installer -Target $p -Popis 'test' -Prefix RL @Instalace 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0) { throw "Instalace selhala: $v" }
    $null = Invoke-Git $p @('init', '-q', '-b', (Get-TestVetev $p))
    $null = Invoke-Git $p @('add', '-A')
    $null = Invoke-Git $p @('commit', '-q', '-m', 'init')
    return $p
}

function Add-Zadani {
    # Zadání Z-RL-NNN ve stavu čeká se zdrojem BUG-RL-00001 a polem Ověření.
    param([string] $Projekt, [int[]] $Cisla)
    if (@(Get-ChildItem -LiteralPath (Join-Path $Projekt 'dev/evidence/bug') -Recurse -Filter 'BUG-RL-00001-*.md' -File).Count -eq 0) {
        $null = Invoke-Nastroj $Projekt 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'zdroj davky')
    }
    foreach ($i in $Cisla) {
        $id = 'Z-RL-{0:000}' -f $i
        $obsah = "# $id — zadani $i`n`n| | |`n|---|---|`n| **Stav** | čeká |`n| **Revize** | 1 |`n| **Zdroj** | BUG-RL-00001 |`n" +
            "| **Ověření** | test -- `"cast $i`" |`n| **Vazba** | – |`n| **Výsledek** | – |`n"
        [IO.File]::WriteAllText((Join-Path $Projekt "dev/zadani/$id-zadani.md"), $obsah, $utf8)
    }
    $null = Invoke-Nastroj $Projekt 'sync-zadani.ps1'
}

function Complete-Zadani {
    # DEV: kód, commit a set-zadani hotovo. Commit zadání je „Z-RL-NNN: název“; oprava už hotového
    # nebo vráceného zadání má vlastní commit „Z-RL-NNN: oprava …“ (-Oprava 'R-RL-001 N1').
    param([string] $Projekt, [int] $Cislo, [string] $Obsah = '', [string] $Oprava)
    $id = 'Z-RL-{0:000}' -f $Cislo
    $zprava = if ($Oprava) { "${id}: oprava $Oprava" } else { "${id}: zadani $Cislo" }
    $hash = Save-Commit $Projekt "src/kod$Cislo.txt" "kod $Cislo $Obsah`n" $zprava
    $r = Invoke-Nastroj $Projekt 'set-zadani.ps1' @('-Id', $id, '-Stav', 'hotovo', '-Commit', $hash.Substring(0, 7), '-Vysledek', "Hotovo $id.", '-Overeni', "cast ${Cislo}: 1 OK")
    if ($r.Kod -ne 0) { throw "set-zadani $id selhal: $($r.Vystup)" }
}

function Submit-Sprint {
    param([string] $Projekt, [string[]] $Zmeny = @())
    # Přes -Command: s -File se víc hodnot za -Zmena nesloží do pole.
    $skript = Join-Path $Projekt 'tools/close-sprint.ps1'
    $prikaz = "& '$skript' -Faze odevzdani -Vysledek 'Davka hotova.' -CommitOrVersion abc1234 -PlneOvereni 'plne: 9 OK / 0 FAIL'"
    if ($Zmeny.Count) { $prikaz += ' -Zmena ' + (($Zmeny | ForEach-Object { "'" + $_.Replace("'", "''") + "'" }) -join ',') }
    $vystup = & pwsh -NoProfile -Command "$prikaz; exit `$LASTEXITCODE" 2>&1 | Out-String
    return [pscustomobject]@{ Kod = $LASTEXITCODE; Vystup = [regex]::Replace($vystup, '\r?\n[ \t]*\|[ \t]?', ' ') }
}

function New-OdevzdanySprint {
    # Projekt se sprintem nad Z-RL-001, Z-RL-002 (kód commitnutý), odevzdaným k revizi.
    param([string] $Jmeno, [string[]] $Instalace = @())
    $p = New-Projekt $Jmeno $Instalace
    Add-Zadani $p @(1, 2)
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Davka', '-Scope', 'Z-RL-001, Z-RL-002')
    if ($r.Kod -ne 0) { throw "new-sprint selhal: $($r.Vystup)" }
    Complete-Zadani $p 1
    Complete-Zadani $p 2
    $r = Submit-Sprint $p @('Přidáno: **Export.** Jde to.')
    if ($r.Kod -ne 0) { throw "Odevzdání selhalo: $($r.Vystup)" }
    return $p
}

function Get-Sprint {
    param([string] $Projekt)
    $a = @(Get-ChildItem -LiteralPath (Join-Path $Projekt 'dev') -Filter 'sprint-*.md' -File)
    if ($a.Count -eq 1) { return [IO.File]::ReadAllText($a[0].FullName) }
    return $null
}

function Get-Pole {
    param([string] $Text, [string] $Nazev)
    $m = [regex]::Match($Text, "(?m)^\|\s*\*\*$([regex]::Escape($Nazev))\*\*\s*\|\s*(.*?)\s*\|\s*$")
    if ($m.Success) { return $m.Groups[1].Value }
    return $null
}

function Get-StavZadani {
    param([string] $Projekt, [string] $Id)
    return Get-Pole ([IO.File]::ReadAllText(@(Get-ChildItem -LiteralPath (Join-Path $Projekt 'dev/zadani') -Filter "$Id-*.md" -File)[0].FullName)) 'Stav'
}

function Start-Revize {
    # -Priprav; vrátí číslo revize (nejvyšší R-NNN záznam).
    param([string] $Projekt, [string[]] $Argumenty = @('-Cesta', 'subagent'))
    $r = Invoke-Nastroj $Projekt 'new-revize.ps1' (@('-Priprav') + $Argumenty)
    if ($r.Kod -ne 0) { throw "-Priprav selhal: $($r.Vystup)" }
    $posledni = @(Get-ChildItem -LiteralPath (Join-Path $Projekt 'dev/revize') -Filter 'R-*.md' -File | Sort-Object Name)[-1]
    return [regex]::Match($posledni.Name, '^R-(?:[A-Z]{2,4}-)?\d+').Value
}

function Get-ZaznamRevize {
    param([string] $Projekt, [string] $Id)
    return @(Get-ChildItem -LiteralPath (Join-Path $Projekt 'dev/revize') -Filter "$Id-*.md" -File)[0].FullName
}

function Write-Revizor {
    # Revizora nahrazuje test: vyplní oddíly Nálezy a Prověřeno připraveného záznamu.
    param([string] $Projekt, [string] $Id, [string] $Nalezy = 'žádné', [string] $Provereno = '- testy projektu: 9 OK')
    $f = Get-ZaznamRevize $Projekt $Id
    $t = [IO.File]::ReadAllText($f)
    $od = $t.IndexOf('## Nálezy')
    $do = $t.IndexOf('## Zařazení')
    $t = $t.Substring(0, $od) + "## Nálezy`n`n$Nalezy`n`n## Prověřeno`n`n$Provereno`n`n" + $t.Substring($do)
    [IO.File]::WriteAllText($f, $t, $utf8)
}

function Add-Zarazeni {
    param([string] $Projekt, [string] $Id, [string] $Radek)
    $f = Get-ZaznamRevize $Projekt $Id
    [IO.File]::WriteAllText($f, [IO.File]::ReadAllText($f).TrimEnd() + "`n$Radek`n", $utf8)
}

$nalezP1 = @"
### [P1] N1 — export zapisuje mimo složku

**Místo:** ``src/kod1.txt:1``
**Reprodukce:** ``Get-Content src/kod1.txt`` vypíše „kod 1“ místo prázdného souboru.
**Dopad:** data mimo hranice.
**Doporučení:** omezit cestu.

### [P3] N2 — drobnost

**Místo:** ``src/kod2.txt:1``
**Nepotvrzeno:** chybí vstup, kterým by šlo chování vyvolat.
**Dopad:** žádný viditelný.
**Doporučení:** sjednotit text.
"@

Write-Host "Revize po sprintu a revize návrhu — $Verze"
Write-Host "Dočasný prostor: $koren"
Write-Host ''

# --- instalace --------------------------------------------------------------------

Test-Scenar 'instalace: -RevCesty do manifestu, .gitignore pro prace/, RevModel shodný s DevModel odmítnut' {
    $p = New-Projekt 'instalace' @('-RevCesty', 'subagent,codex')
    $m = [IO.File]::ReadAllText((Join-Path $p 'dev/.rbad.json')) | ConvertFrom-Json
    Assert-True ($m.hodnoty.REV_CESTY -eq 'subagent,codex') "Manifest nenese pořadí cest: '$($m.hodnoty.REV_CESTY)'."
    $ignore = Join-Path $p 'dev/revize/.gitignore'
    Assert-True ((Test-Path -LiteralPath $ignore) -and [IO.File]::ReadAllText($ignore) -match '(?m)^prace/$') 'dev/revize/.gitignore neignoruje prace/.'
    Assert-True ([IO.File]::ReadAllText((Join-Path $p 'dev/revize/README.md')) -match 'subagent,codex') 'README revize nenese pořadí cest projektu.'
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'tools/new-revize.ps1')) 'Nástroj new-revize.ps1 se nenainstaloval.'

    $v = & pwsh -NoProfile -File $installer -Target $p -Update -RevCesty 'codex,nesmysl' 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -ne 0 -and $v -match 'nesmysl') "Neznámá cesta prošla: $v"
    $v = & pwsh -NoProfile -File $installer -Target $p -Update -RevModel sonnet -DevModel sonnet 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -ne 0 -and $v -match 'RevModel') "Shodný model revizora a DEV prošel: $v"
    $v = & pwsh -NoProfile -File $installer -Target $p -Update 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "-Update beze změny selhal: $v"
    Assert-True (@([IO.File]::ReadAllText($ignore) -split "`n" | Where-Object { $_ -eq 'prace/' }).Count -eq 1) '-Update přidal prace/ do .gitignore podruhé.'

    # Projekt s vlastním .gitignore bez prace/ dostane řádek připsaný, nic se nepřepíše.
    [IO.File]::WriteAllText($ignore, "*.tmp`n", $utf8)
    $v = & pwsh -NoProfile -File $installer -Target $p -Update 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "-Update s vlastním .gitignore selhal: $v"
    $t = [IO.File]::ReadAllText($ignore)
    Assert-True ($t -match '\*\.tmp' -and $t -match '(?m)^prace/$') "Vlastní .gitignore se přepsal, nebo nedostal prace/: $t"
}

# --- new-revize: tři kroky --------------------------------------------------------

Test-Scenar 'new-revize: tři kroky; platný záznam zapíše řádky do sprintu, neúplný ne' {
    $p = New-OdevzdanySprint 'trikroky'
    $id = Start-Revize $p
    Assert-True ($id -eq 'R-RL-001') "První revize nemá číslo R-RL-001: $id"
    $vstup = [IO.File]::ReadAllText((Join-Path $p "dev/revize/prace/$id/vstup.md"))
    Assert-True ($vstup -match 'dev/zadani/Z-RL-001-zadani\.md' -and $vstup -match 'dev/zadani/Z-RL-002-zadani\.md') 'Vstup nenese cesty k zadáním.'
    Assert-True ($vstup.IndexOf('Z-RL-001-zadani') -lt $vstup.IndexOf('Z-RL-002-zadani')) 'Zadání ve vstupu nejsou v pořadí práce.'
    Assert-True ($vstup -match 'Co nečteš' -and $vstup -match 'dev/agent-architekt\*\.md' -and $vstup -match 'ARCHITEKTURA\.md') 'Vstup neříká, co revizor smí a nesmí číst.'
    $vychozi = Get-Pole (Get-Sprint $p) 'Výchozí commit'
    Assert-True ($vstup -match [regex]::Escape("$vychozi..HEAD")) 'Rozsah první revize nezačíná Výchozím commitem sprintu.'
    Assert-True ($vstup -match '(?m)^[0-9a-f]{7,} Z-RL-001: zadani 1$' -and $vstup -match '(?m)^[0-9a-f]{7,} Z-RL-002: zadani 2$')'Vstup nenese commity sprintu.'

    # Neúplný záznam: nález bez místa a bez reprodukce, nález bez priority.
    Write-Revizor $p $id "### [P2] N1 — bez dokladu`n`nNěco je špatně.`n`n### N2 — bez priority`n`n**Místo:** x"
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -ne 0) "Neúplný záznam prošel: $($r.Vystup)"
    Assert-True ($r.Vystup -match 'N1: chybí \*\*Místo' -and $r.Vystup -match 'N1: chybí \*\*Reprodukce' -and $r.Vystup -match 'N2 . bez priority') "Chybí konkrétní důvody: $($r.Vystup)"
    Assert-True ((Get-Pole (Get-Sprint $p) 'Revize') -eq '–') 'Neplatná revize zapsala řádek Revize do sprintu.'
    Assert-True ((Get-Pole ([IO.File]::ReadAllText((Get-ZaznamRevize $p $id))) 'Ověřeno') -match '^neplatná') 'Neplatná revize není v záznamu označená.'

    # Platný záznam.
    Write-Revizor $p $id $nalezP1
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -eq 0) "Platný záznam neprošel: $($r.Vystup)"
    $z = [IO.File]::ReadAllText((Get-ZaznamRevize $p $id))
    Assert-True ((Get-Pole $z 'Ověřeno') -match '^new-revize\.ps1 -Zaver .*; commit [0-9a-f]{40}; otisk [0-9a-f]{64}$') "Záznam nemá značku platnosti: $(Get-Pole $z 'Ověřeno')"
    Assert-True ((Get-Pole $z 'Cesta') -eq 'subagent' -and (Get-Pole $z 'Nezávislost') -eq 'jiný model') 'Cesta nebo nezávislost se nezapsala.'
    Assert-True ((Get-Pole $z 'Model') -eq 'fable; kód psal sonnet') "Model se nezapsal: $(Get-Pole $z 'Model')"
    Assert-True ((Get-Pole $z 'Nálezy') -eq '2 (P1: 1, P2: 0, P3: 1)') "Počty nálezů nesedí: $(Get-Pole $z 'Nálezy')"
    Assert-True ((Get-Pole $z 'Trvání') -match '^\d+ min$') 'Trvání se nezapsalo.'
    $s = Get-Sprint $p
    $head = Invoke-Git $p @('rev-parse', 'HEAD')
    Assert-True ((Get-Pole $s 'Revize') -eq "$id, odevzdání 1, $head") "Řádek Revize nesedí: $(Get-Pole $s 'Revize')"
    Assert-True ((Get-Pole $s 'Nálezy revize') -eq '2 (P1: 1, P2: 0, P3: 1)' -and (Get-Pole $s 'Doba revize') -match 'min \(subagent\)') 'Doba nebo nálezy revize se nezapsaly do sprintu.'

    # Úprava nálezu po potvrzení revizi zneplatní; zápis do Zařazení ne.
    Add-Zarazeni $p $id '| N1 | opravit teď | BUG-00002 | čeká |'
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -notmatch 'otisk' -and $r.Vystup -match 'N2') "Zápis do Zařazení zneplatnil revizi, nebo chybí nezařazený N2: $($r.Vystup)"
    $f = Get-ZaznamRevize $p $id
    [IO.File]::WriteAllText($f, ([IO.File]::ReadAllText($f) -replace '### \[P3\] N2', '### [P3] N9'), $utf8)
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'otisk nesedí') "Upravený záznam revize prošel: $($r.Vystup)"
}

Test-Scenar 'R-003 N11 — -Zaver odmítne nevyplněnou šablonu, prázdné oddíly a prázdné značky nálezu' {
    $p = New-OdevzdanySprint 'prazdnasablona'
    $id = Start-Revize $p
    $f = Get-ZaznamRevize $p $id
    # Šablona dotčená jen prázdným řádkem.
    [IO.File]::WriteAllText($f, [IO.File]::ReadAllText($f) + "`n", $utf8)
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Nálezy' -and $r.Vystup -match 'Prověřeno') "Nevyplněná šablona prošla: $($r.Vystup)"
    Assert-True ((Get-Pole (Get-Sprint $p) 'Revize') -eq '–') 'Neplatná revize zapsala řádek Revize do sprintu.'

    # Nález s prázdnými značkami Místo a Reprodukce.
    Write-Revizor $p $id "### [P2] N1 — prázdné značky`n`n**Místo:**`n**Reprodukce:**`n**Dopad:** něco."
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'N1: chybí \*\*Místo' -and $r.Vystup -match 'N1: chybí \*\*Reprodukce') "Nález s prázdnými značkami prošel: $($r.Vystup)"
    Write-Revizor $p $id "### [P2] N1 — prázdné značky`n`n**Místo:** ``src/kod1.txt:1```n**Nepotvrzeno:**`n**Dopad:** něco."
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'N1: chybí \*\*Reprodukce') "Prázdná značka Nepotvrzeno prošla: $($r.Vystup)"

    # Oddíl Nálezy bez nálezů a bez výslovného „žádné“; Prověřeno jen s větou šablony.
    Write-Revizor $p $id 'Prošel jsem to.'
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'žádné') "Nálezy bez nálezů i bez „žádné“ prošly: $($r.Vystup)"
    Write-Revizor $p $id 'žádné' '- co bylo skutečně spuštěno nebo přečteno a s jakým výsledkem; i to, co je v pořádku'
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Prověřeno') "Prověřeno jen s větou šablony prošlo: $($r.Vystup)"

    Write-Revizor $p $id 'žádné'
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -eq 0) "Vyplněný záznam bez nálezů neprošel: $($r.Vystup)"
}

Test-Scenar 'snímek stromu: starší změna a zápis ARCH revizi nezneplatní, změna DEV a nový commit ano' {
    $p = New-OdevzdanySprint 'snimek'
    # Starší necommitnutá práce, která v pracovním stromu leží už před revizí.
    [IO.File]::WriteAllText((Join-Path $p 'src/rozdelane.txt'), "rozdělané`n", $utf8)
    $id = Start-Revize $p
    Write-Revizor $p $id
    # ARCH během revize zapíše citaci, evidenci a status; revizor sondu do prace/ a doklad do R-NNN/.
    $null = Invoke-Nastroj $p 'new-citace.ps1' @('-Text', 'autor mezitím řekl něco jiného')
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'gap', '-Nazev', 'nove rozhodnuti')
    [IO.File]::AppendAllText((Join-Path $p 'dev/agent-architekt-RL.md'), "`nposun debaty`n")
    [IO.File]::WriteAllText((Join-Path $p "dev/revize/prace/$id/sonda.txt"), "x`n", $utf8)
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -eq 0) "Starší změna nebo zápis ARCH zneplatnil revizi: $($r.Vystup)"

    # Změna souboru DEV během revize.
    $id2 = Start-Revize $p
    Write-Revizor $p $id2
    [IO.File]::WriteAllText((Join-Path $p 'src/kod1.txt'), "revizor opravil`n", $utf8)
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id2)
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'src/kod1\.txt') "Změna souboru DEV během revize prošla: $($r.Vystup)"
    $null = Invoke-Git $p @('checkout', '--', 'src/kod1.txt')

    # Nový commit během revize.
    $id3 = Start-Revize $p
    Write-Revizor $p $id3
    $null = Save-Commit $p 'src/novy.txt' "novy`n" 'commit během revize'
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id3)
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'nový commit') "Nový commit během revize prošel: $($r.Vystup)"
    # Neplatné revize nezapsaly řádek; v záznamu sprintu zůstala první platná.
    Assert-True ((Get-Pole (Get-Sprint $p) 'Revize') -match "^$id, ") "Řádek Revize přepsala neplatná revize: $(Get-Pole (Get-Sprint $p) 'Revize')"

    # check-dev: pracovní soubor v prace/ je ignorovaný, nesledovaný soubor vedle ní ne.
    [IO.File]::WriteAllText((Join-Path $p 'dev/revize/zbytek.txt'), "x`n", $utf8)
    $v = & pwsh -NoProfile -File (Join-Path $p 'tools/check-dev.ps1') 2>&1 | Out-String
    Assert-True ($v -match 'dev/revize/zbytek\.txt je v dev/revize/ nesledovaný') "check-dev nevaruje před nesledovaným souborem: $v"
    Assert-True ($v -notmatch 'dev/revize/prace/R-') "check-dev varuje před pracovními soubory v prace/: $v"
}

# --- uzavření sprintu ------------------------------------------------------------

Test-Scenar 'uzavření: bez revize selže, s nezařazeným nálezem selže, s otevřeným P1 selže, opravené projde' {
    $p = New-OdevzdanySprint 'uzavreni'
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'nemá řádek Revize' -and $r.Vystup -match 'BezRevize') "Uzavření bez revize prošlo: $($r.Vystup)"
    Add-Zadani $p @(9)
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Dalsi', '-Scope', 'Z-RL-009', '-Jedine')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'odevzdáno') "Další sprint vznikl, i když předchozí čeká na revizi: $($r.Vystup)"

    $id = Start-Revize $p
    Write-Revizor $p $id $nalezP1
    $null = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'bez řádku v tabulce Zařazení: N1, N2') "Nezařazené nálezy prošly: $($r.Vystup)"

    Add-Zarazeni $p $id '| N2 | zamítnout: nereprodukováno | – | zamítnuto |'
    Add-Zarazeni $p $id '| N1 | k autorovi | BUG-00002 | čeká na autora |'
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match "N1 \[P1\] je 'čeká na autora'") "Otevřené P1 prošlo: $($r.Vystup)"

    # Zamítnutí P1 autorem chce existující citaci.
    $f = Get-ZaznamRevize $p $id
    [IO.File]::WriteAllText($f, [IO.File]::ReadAllText($f).Replace('| N1 | k autorovi | BUG-00002 | čeká na autora |', '| N1 | k autorovi | BUG-00002 | zamítnuto autorem, C-009 |'), $utf8)
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'existující citace') "Zamítnutí P1 s neexistující citací prošlo: $($r.Vystup)"
    [IO.File]::WriteAllText($f, [IO.File]::ReadAllText($f).Replace('zamítnuto autorem, C-009', 'opraveno, reprodukce neprojde'), $utf8)
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -eq 0) "Uzavření se zařazenými nálezy selhalo: $($r.Vystup)"
    $archiv = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev/sprinty') -Filter 'sprint-RL-001-*.md' -File)
    Assert-True ($archiv.Count -eq 1 -and $null -eq (Get-Sprint $p)) 'Záznam sprintu se nepřesunul do archivu.'
    $t = [IO.File]::ReadAllText($archiv[0].FullName)
    Assert-True ((Get-Pole $t 'Stav') -eq 'hotovo' -and $t -match '\]\(\.\./zadani/Z-RL-001-zadani\.md\)') 'Archivní záznam nemá stav hotovo, nebo odkazy do ../zadani/.'
    Assert-True ([IO.File]::ReadAllText((Join-Path $p 'dev/SPRINTY.md')) -match '\| RL-001 \|.*\| hotovo \|.*\(sprinty/sprint-RL-001-') 'Přehled sprintů nehlásí hotovo s odkazem do archivu.'
    $v = & pwsh -NoProfile -File (Join-Path $p 'tools/check-dev.ps1') 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "check-dev po uzavření hlásí chybu: $v"
}

Test-Scenar 'R-003 N13 — platně potvrzená revize jiného sprintu uzavření nepovolí' {
    $p = New-OdevzdanySprint 'cizisprint'
    $id1 = Start-Revize $p
    Write-Revizor $p $id1
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id1)
    Assert-True ($r.Kod -eq 0) "-Zaver revize sprintu 001 selhal: $($r.Vystup)"
    $radekRevize = Get-Pole (Get-Sprint $p) 'Revize'
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -eq 0) "Uzavření sprintu 001 selhalo: $($r.Vystup)"

    # Sprint 002 s vlastními commity zadání (BACKLOG 57: každé hotové zadání má commit Z-NNN).
    # Příslušnost revize ke sprintu close-sprint ověřuje dřív než pokrytí commitu, takže odmítnutí
    # musí přijít s důvodem „k sprintu 001“, ne s nepokrytým odevzdáním.
    Add-Zadani $p @(4, 5)
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Druhy', '-Scope', 'Z-RL-004, Z-RL-005')
    Assert-True ($r.Kod -eq 0) "Sprint 002 nevznikl: $($r.Vystup)"
    Complete-Zadani $p 4
    Complete-Zadani $p 5
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -eq 0) "Odevzdání sprintu 002 selhalo: $($r.Vystup)"
    Assert-True ($radekRevize -match "^$id1, odevzdání 1, ") "Řádek Revize sprintu 001 nemá očekávaný tvar: $radekRevize"
    $s = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-*.md' -File)[0].FullName
    [IO.File]::WriteAllText($s, ([IO.File]::ReadAllText($s) -replace '(?m)^\| \*\*Revize\*\* \| – \|', "| **Revize** | $radekRevize |"), $utf8)
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match "revize $id1 je k sprintu 'RL-001', ne k sprintu RL-002") "Platná revize jiného sprintu uzavřela sprint 002: $($r.Vystup)"
}

Test-Scenar 'uzavření: ručně psaná revize nestačí, -BezRevize projde a zapíše důvod' {
    $p = New-OdevzdanySprint 'bezrevize'
    # Ručně zapsaný řádek Revize s ručně psaným záznamem (bez -Zaver).
    $rucni = Join-Path $p 'dev/revize/R-007-2026-12-01-rucne.md'
    [IO.File]::WriteAllText($rucni, "# R-007 — sprint RL-001`n`n| | |`n|---|---|`n| **Sprint** | RL-001 |`n`n## Nálezy`n`nžádné`n`n## Prověřeno`n`n- nic`n", $utf8)
    $s = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-*.md' -File)[0].FullName
    $head = Invoke-Git $p @('rev-parse', 'HEAD')
    [IO.File]::WriteAllText($s, ([IO.File]::ReadAllText($s) -replace '(?m)^\| \*\*Revize\*\* \| – \|', "| **Revize** | R-007, odevzdání 1, $head |"), $utf8)
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'nepotvrdil úspěšný new-revize') "Ručně psaná revize uzavřela sprint: $($r.Vystup)"
    [IO.File]::WriteAllText($s, ([IO.File]::ReadAllText($s) -replace '(?m)^\| \*\*Revize\*\* \| .* \|$', '| **Revize** | – |'), $utf8)
    Remove-Item -LiteralPath $rucni

    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni', '-BezRevize', 'Sprint jen přepsal texty.')
    Assert-True ($r.Kod -eq 0) "-BezRevize neprošlo: $($r.Vystup)"
    Assert-True ($r.Vystup -match 'src/kod1\.txt' -and $r.Vystup -match 'src/kod2\.txt') "-BezRevize nevypsalo změněné soubory mimo dev/: $($r.Vystup)"
    $t = [IO.File]::ReadAllText(@(Get-ChildItem -LiteralPath (Join-Path $p 'dev/sprinty') -Filter 'sprint-RL-001-*.md' -File)[0].FullName)
    Assert-True ((Get-Pole $t 'Revize') -eq 'bez revize — Sprint jen přepsal texty.') "Důvod se nezapsal: $(Get-Pole $t 'Revize')"
}

# --- opravy ve sprintu, opakované odevzdání a vrácení -----------------------------

Test-Scenar 'opravy: -Pridat vrátí sprint do běží, druhé odevzdání připíše do úlomku bez duplicit, -Vratit vrátí zadání i sprint' {
    $p = New-OdevzdanySprint 'opravy'
    Assert-True ((Get-Pole (Get-Sprint $p) 'Stav') -eq 'odevzdáno') 'Sprint po odevzdání není odevzdáno.'
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -ne 0) 'Odevzdaný sprint šlo odevzdat znovu bez vrácení.'
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', 'aaa1111', '-Vysledek', 'x.', '-Overeni', 'x: 1 OK')
    Assert-True ($r.Kod -ne 0) 'set-zadani zapsal do odevzdaného sprintu.'

    $id = Start-Revize $p
    Write-Revizor $p $id $nalezP1
    $null = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)

    # Opravné zadání Z-RL-003 do odevzdaného sprintu (strop sprintu se nepočítá).
    Add-Zadani $p @(3)
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Pridat', 'Z-RL-001', '-Nalez', "$id N1")
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Vratit') "-Pridat zadání, které ve sprintu je, prošlo: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Pridat', 'Z-RL-003', '-Nalez', "$id N1")
    Assert-True ($r.Kod -eq 0) "-Pridat selhal: $($r.Vystup)"
    $s = Get-Sprint $p
    Assert-True ((Get-Pole $s 'Stav') -eq 'běží') 'Sprint se po -Pridat nevrátil do běží.'
    Assert-True ($s -match '(?m)^\| Z-RL-003 \| v práci \| – \| – \|$' -and $s -match '\[Z-RL-003\]\(zadani/Z-RL-003-zadani\.md\)') 'Z-RL-003 není v Průběhu zadání nebo v seznamu.'
    $opravy = [regex]::Match($s, '(?ms)^## Opravy po revizi.*?(?=^## )').Value
    Assert-True ($opravy -match '(?m)^- \d{4}-\d\d-\d\d \d\d:\d\d -Pridat Z-RL-003 \(R-RL-001 N1\)$' -and $opravy -notmatch '- žádné') "Oddíl Opravy po revizi nenese -Pridat: $opravy"
    Assert-True ([IO.File]::ReadAllText((Join-Path $p 'dev/SPRINTY.md')) -match '\| běží \| abc1234 \| Z-RL-001, Z-RL-002, Z-RL-003 \|') 'Přehled nenese stav běží a rozšířený rozsah.'
    Assert-True ((Get-StavZadani $p 'Z-RL-003') -eq 'v práci') 'Z-RL-003 není v práci.'
    $v = & pwsh -NoProfile -File (Join-Path $p 'tools/check-dev.ps1') 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "check-dev po -Pridat hlásí chybu: $v"

    # Druhé odevzdání: stejná položka podruhé ne, nová se připíše.
    Complete-Zadani $p 3 'oprava'
    $r = Submit-Sprint $p @('Přidáno: **Export.** Jde to.', 'Opraveno: **Cesta exportu.** Zůstává ve složce.')
    Assert-True ($r.Kod -eq 0) "Druhé odevzdání selhalo: $($r.Vystup)"
    $u = [IO.File]::ReadAllText((Join-Path $p 'dev/changelog/nevydano/sprint-RL-001.md'))
    Assert-True (@([regex]::Matches($u, [regex]::Escape('**Export.** Jde to.'))).Count -eq 1) "Položka je v úlomku dvakrát: $u"
    Assert-True ($u -match '### Opraveno' -and $u -match 'Cesta exportu') "Nová položka se nepřipsala: $u"
    $s = Get-Sprint $p
    Assert-True (@(([regex]::Match($s, '(?ms)^## Odevzdání.*?(?=^## )').Value -split "`n") | Where-Object { $_ -match '^\| \d+ \|' }).Count -eq 2) 'Tabulka Odevzdání nemá dvě odevzdání.'
    Assert-True ((Get-Pole $s 'Běhy plného ověření') -eq '2') "Běhy plného ověření se nesečetly: $(Get-Pole $s 'Běhy plného ověření')"

    # Reprodukce opravy pořád projde: -Vratit.
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Vratit', 'Z-RL-009', '-Nalez', "$id N1", '-Duvod', 'Není ve sprintu.')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'není ve sprintu') "-Vratit zadání mimo sprint prošlo: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Vratit', 'Z-RL-003', '-Nalez', "$id N1", '-Duvod', 'Reprodukce N1 pořád projde.')
    Assert-True ($r.Kod -eq 0) "-Vratit selhal: $($r.Vystup)"
    Assert-True ((Get-StavZadani $p 'Z-RL-003') -eq 'v práci') 'Z-RL-003 se nevrátilo do v práci.'
    $zt = [IO.File]::ReadAllText(@(Get-ChildItem -LiteralPath (Join-Path $p 'dev/zadani') -Filter 'Z-RL-003-*.md' -File)[0].FullName)
    Assert-True ((Get-Pole $zt 'Výsledek') -match '^vráceno .*: Reprodukce N1 pořád projde\.; předtím: ') "Důvod není ve Výsledku zadání: $(Get-Pole $zt 'Výsledek')"
    $s = Get-Sprint $p
    Assert-True ((Get-Pole $s 'Stav') -eq 'běží') 'Sprint se po -Vratit nevrátil do běží.'
    Assert-True (@([regex]::Matches($s, '(?m)^\| Z-RL-003 \|')).Count -eq 2 -and $s -match '(?m)^\| Z-RL-003 \| v práci \| – \| – \|$') 'Průběh zadání nemá nový řádek pro vrácené zadání.'
    $v = & pwsh -NoProfile -File (Join-Path $p 'tools/check-dev.ps1') 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0 -and $v -notmatch 'Průběh zadání v otevřeném sprintu hlásí') "check-dev po -Vratit hlásí rozpor: $v"

    # Třetí odevzdání a uzavření s revizí, která revidovala první odevzdání.
    Complete-Zadani $p 3 'oprava podruhe' -Oprava "$id N1"
    $s = Get-Sprint $p
    Assert-True ($s -match '(?m)^\| Z-RL-003 \| hotovo \| [0-9a-f]{7} \| cast 3: 1 OK \|$') 'set-zadani nezapsal do posledního řádku vráceného zadání.'
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -eq 0) "Třetí odevzdání selhalo: $($r.Vystup)"
    Add-Zarazeni $p $id '| N1 | opravit teď | BUG-00002, Z-RL-003 | opraveno, reprodukce neprojde |'
    Add-Zarazeni $p $id '| N2 | zamítnout: nereprodukováno | – | zamítnuto |'
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -eq 0) "Uzavření po opravách selhalo: $($r.Vystup)"
    Assert-True ($r.Vystup -match 'po revizi') "Výstup neříká, že pozdější odevzdání jsou opravy: $($r.Vystup)"
}

Test-Scenar 'R-003 N8 — -Pridat chce vazbu na nález platné revize sprintu; nová práce bez ní chce novou revizi' {
    $p = New-OdevzdanySprint 'pridatnalez'
    $id = Start-Revize $p
    Write-Revizor $p $id
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -eq 0) "-Zaver selhal: $($r.Vystup)"
    Add-Zadani $p @(3)

    # Revize bez nálezů: přidat novou práci jako „opravu“ nejde.
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Pridat', 'Z-RL-003')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Nalez') "-Pridat bez vazby na nález prošel: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Pridat', 'Z-RL-003', '-Nalez', "$id N1")
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match "$id .*N1") "-Pridat s neexistujícím nálezem prošel: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Pridat', 'Z-RL-003', '-Nalez', 'R-077 N1')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'R-077') "-Pridat s neexistující revizí prošel: $($r.Vystup)"
    Assert-True ((Get-Pole (Get-Sprint $p) 'Stav') -eq 'odevzdáno' -and (Get-StavZadani $p 'Z-RL-003') -eq 'čeká') 'Odmítnuté -Pridat něco zapsalo.'

    # Revize s nálezem: -Pridat s vazbou projde. Řádek bez vazby (zapsaný ručně, nebo starším
    # nástrojem) uzavření neodpustí: pozdější odevzdání pak chtějí novou revizi.
    $id2 = Start-Revize $p
    Write-Revizor $p $id2 $nalezP1
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id2)
    Assert-True ($r.Kod -eq 0) "-Zaver druhé revize selhal: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Pridat', 'Z-RL-003', '-Nalez', "$id2 N1, N2")
    Assert-True ($r.Kod -eq 0) "-Pridat s vazbou na nálezy selhal: $($r.Vystup)"
    Assert-True ((Get-Sprint $p) -match "(?m)^- .* -Pridat Z-RL-003 \($id2 N1, N2\)$") "Vazba na nálezy není v oddílu Opravy po revizi: $(Get-Sprint $p)"
    Complete-Zadani $p 3 'nova funkce'
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -eq 0) "Druhé odevzdání selhalo: $($r.Vystup)"
    Add-Zarazeni $p $id2 '| N1 | opravit teď | Z-RL-003 | opraveno, reprodukce neprojde |'
    Add-Zarazeni $p $id2 '| N2 | zamítnout: nereprodukováno | – | zamítnuto |'
    $s = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-*.md' -File)[0].FullName
    $sText = [IO.File]::ReadAllText($s)
    [IO.File]::WriteAllText($s, ($sText -replace "(?m)^(- .* -Pridat Z-RL-003) \($id2 N1, N2\)$", '$1'), $utf8)
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-RL-003' -and $r.Vystup -match 'novou revizi') "Uzavření prošlo s přidaným zadáním bez vazby na nález: $($r.Vystup)"
    [IO.File]::WriteAllText($s, $sText, $utf8)
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -eq 0 -and $r.Vystup -match 'po revizi') "Uzavření s opravou navázanou na nálezy selhalo: $($r.Vystup)"
}

Test-Scenar 'R-003 N8 — -Vratit po revizi bez vazby na nález neobejde novou revizi' {
    $p = New-OdevzdanySprint 'vratitbeznalezu'
    $id = Start-Revize $p
    Write-Revizor $p $id
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -eq 0) "-Zaver selhal: $($r.Vystup)"

    # Revize bez nálezů: vrátit zadání „kvůli drobnosti“ a odevzdat nový kód. Kdyby -Vratit prošel,
    # close-sprint by druhé odevzdání vzal jako opravy nálezů a uzavřel sprint bez nové revize.
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Vratit', 'Z-RL-002', '-Duvod', 'Drobnost z převzetí.')
    if ((Get-StavZadani $p 'Z-RL-002') -eq 'v práci') {
        Complete-Zadani $p 2 'kod bez revize' -Oprava 'drobnost z převzetí'
        $r2 = Submit-Sprint $p
        Assert-True ($r2.Kod -eq 0) "Druhé odevzdání selhalo: $($r2.Vystup)"
        $r2 = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
        Assert-True ($r2.Kod -ne 0) "Uzavření prošlo s kódem, který žádná revize neviděla: $($r2.Vystup)"
    }
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Nalez' -and $r.Vystup -match 'evidence' -and $r.Vystup -match 'novou revizi') "-Vratit po revizi bez vazby na nález prošel, nebo nenavádí: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Vratit', 'Z-RL-002', '-Nalez', "$id N1", '-Duvod', 'Drobnost z převzetí.')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match "$id .*N1") "-Vratit s neexistujícím nálezem prošel: $($r.Vystup)"
    Assert-True ((Get-Pole (Get-Sprint $p) 'Stav') -eq 'odevzdáno' -and (Get-StavZadani $p 'Z-RL-002') -eq 'hotovo') 'Odmítnuté -Vratit něco zapsalo.'
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -eq 0) "Uzavření revidovaného sprintu selhalo: $($r.Vystup)"
}

Test-Scenar 'R-003 N8 — -Vratit s vazbou na nález uzavře bez nové revize, před revizí jde bez -Nalez' {
    $p = New-OdevzdanySprint 'vratitsnalezem'
    # Před revizí (převzetí před odevzdáním k revizi) jde -Vratit bez -Nalez; revize pak pokryje opravu.
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Vratit', 'Z-RL-002', '-Duvod', 'Chybí text ze zadání.')
    Assert-True ($r.Kod -eq 0) "-Vratit před revizí selhal: $($r.Vystup)"
    Assert-True ((Get-Sprint $p) -match '(?m)^- .* -Vratit Z-RL-002 \(kolo 1; před revizí, po odevzdání 1\): ') "Vrácení před revizí nemá značku: $(Get-Sprint $p)"
    Complete-Zadani $p 2 'oprava pred revizi' -Oprava 'chybějící text ze zadání'
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -eq 0) "Druhé odevzdání selhalo: $($r.Vystup)"

    $id = Start-Revize $p
    Write-Revizor $p $id $nalezP1
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -eq 0) "-Zaver selhal: $($r.Vystup)"
    Assert-True ((Get-Pole (Get-Sprint $p) 'Revize') -match "^$id, odevzdání 2, ") "Revize nepokrývá druhé odevzdání: $(Get-Pole (Get-Sprint $p) 'Revize')"

    # Po revizi: -Vratit s vazbou na nález projde a vazba je v oddílu Opravy po revizi.
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Vratit', 'Z-RL-001', '-Nalez', "$id N1", '-Duvod', 'Reprodukce N1 pořád projde.')
    Assert-True ($r.Kod -eq 0) "-Vratit s vazbou na nález selhal: $($r.Vystup)"
    Assert-True ((Get-Sprint $p) -match "(?m)^- .* -Vratit Z-RL-001 \(kolo 1; $id N1\): Reprodukce N1 pořád projde\.$") "Vazba není v řádku -Vratit: $(Get-Sprint $p)"
    Complete-Zadani $p 1 'oprava N1' -Oprava "$id N1"
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -eq 0) "Třetí odevzdání selhalo: $($r.Vystup)"
    Add-Zarazeni $p $id '| N1 | opravit teď | Z-RL-001 | opraveno, reprodukce neprojde |'
    Add-Zarazeni $p $id '| N2 | zamítnout: nereprodukováno | – | zamítnuto |'

    # Řádek -Vratit bez vazby (ručně, nebo starším nástrojem) uzavření neodpustí.
    $s = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-*.md' -File)[0].FullName
    $sText = [IO.File]::ReadAllText($s)
    [IO.File]::WriteAllText($s, ($sText -replace "(?m)^(- .* -Vratit Z-RL-001 \(kolo 1); $id N1\)", '$1)'), $utf8)
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-RL-001' -and $r.Vystup -notmatch 'Z-RL-002' -and $r.Vystup -match 'novou revizi') "Uzavření prošlo s vrácením bez vazby, nebo vadí vrácení před revizí: $($r.Vystup)"
    [IO.File]::WriteAllText($s, $sText, $utf8)
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -eq 0 -and $r.Vystup -match 'po revizi') "Uzavření s vrácením navázaným na nález selhalo: $($r.Vystup)"
}

Test-Scenar 'rozsah po opravách: opravný commit z konce sprintu je v rozsahu příští revize' {
    $p = New-OdevzdanySprint 'rozsah'
    $id = Start-Revize $p
    Write-Revizor $p $id $nalezP1
    $null = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    $revidovany = Invoke-Git $p @('rev-parse', 'HEAD')
    # Oprava z konce sprintu: zadání vrácené k nálezu revize (oprava neprošla reprodukcí), opravný
    # commit, druhé odevzdání, uzavření. Drobnost z převzetí bez nálezu by do sprintu nešla (R-003 N8).
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Vratit', 'Z-RL-002', '-Nalez', "$id N2", '-Duvod', 'Reprodukce N2 pořád projde.')
    Assert-True ($r.Kod -eq 0) "-Vratit s vazbou na nález selhal: $($r.Vystup)"
    Complete-Zadani $p 2 'oprava z konce' -Oprava "$id N2"
    $oprava = Invoke-Git $p @('rev-parse', '--short=7', 'HEAD')
    $null = Submit-Sprint $p
    Add-Zarazeni $p $id '| N1 | opravit teď | Z-RL-001 | opraveno, reprodukce neprojde |'
    Add-Zarazeni $p $id '| N2 | opravit teď | Z-RL-002 | opraveno, reprodukce neprojde |'
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -eq 0) "Uzavření selhalo: $($r.Vystup)"

    # Další sprint: rozsah revize začíná revidovaným commitem minulé revize, ne Výchozím commitem.
    Add-Zadani $p @(4, 5)
    $null = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Druhy', '-Scope', 'Z-RL-004, Z-RL-005')
    Complete-Zadani $p 4
    Complete-Zadani $p 5
    $null = Submit-Sprint $p
    $id2 = Start-Revize $p
    $vstup = [IO.File]::ReadAllText((Join-Path $p "dev/revize/prace/$id2/vstup.md"))
    Assert-True ($vstup -match [regex]::Escape("$revidovany..HEAD")) 'Rozsah příští revize nezačíná revidovaným commitem poslední platné revize.'
    Assert-True ($vstup -match "(?m)^$oprava Z-RL-002: oprava $id N2$")"Opravný commit z konce sprintu není v rozsahu příští revize:`n$vstup"
}

# --- cesta codex -------------------------------------------------------------------

$falesnyCodex = Join-Path $koren 'codex-falesny.ps1'
[IO.File]::WriteAllText($falesnyCodex, @'
$vstup = [Console]::In.ReadToEnd()
$o = $null
for ($i = 0; $i -lt $args.Count; $i++) { if ($args[$i] -eq '-o') { $o = $args[$i + 1] } }
[Console]::Error.WriteLine('OpenAI Codex (falešný pro testy)')
[Console]::Error.WriteLine('model: gpt-test-7')
[IO.File]::WriteAllText((Join-Path (Split-Path -Parent $o) 'argumenty.txt'), ($args -join "`n"))
if ($env:RBAD_FALESNY_KOD) { [Console]::Error.WriteLine('chyba: nepřihlášen'); exit [int] $env:RBAD_FALESNY_KOD }
$id = [regex]::Match($vstup, '# Vstup revize (R-(?:[A-Z]{2,4}-)?\d+)').Groups[1].Value
$zaznam = "# $id — sprint`n`n| | |`n|---|---|`n| **Datum** | dnes |`n`n## Nálezy`n`nžádné`n`n## Prověřeno`n`n- falešný Codex nic nespouštěl`n"
[IO.File]::WriteAllText($o, "Tady je záznam:`n`n" + '```markdown' + "`n" + $zaznam + '```' + "`n", [Text.UTF8Encoding]::new($false))
exit 0
'@, [Text.UTF8Encoding]::new($true))

Test-Scenar 'cesta codex: -Spust pustí Codex, záznam z poslední zprávy, model z výpisu běhu' {
    $p = New-OdevzdanySprint 'codex'
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Priprav', '-Codex', $falesnyCodex)
    Assert-True ($r.Kod -eq 0 -and $r.Vystup -match 'Cesta: codex') "Bez -Cesta nebyl zvolen dostupný Codex: $($r.Vystup)"
    $id = 'R-RL-001'
    $env:RBAD_FALESNY_KOD = '3'
    try { $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Spust', '-Revize', $id, '-Codex', $falesnyCodex) }
    finally { Remove-Item Env:RBAD_FALESNY_KOD }
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'kódem 3' -and $r.Vystup -match 'chyba: nep') "Chyba Codexu se neohlásila s jeho výstupem: $($r.Vystup)"

    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Spust', '-Revize', $id, '-Codex', $falesnyCodex)
    Assert-True ($r.Kod -eq 0) "-Spust selhal: $($r.Vystup)"
    $argumenty = [IO.File]::ReadAllText((Join-Path $p "dev/revize/prace/$id/argumenty.txt")) -split "`n"
    Assert-True ($argumenty[0] -eq 'exec' -and $argumenty -contains 'read-only' -and $argumenty -contains '--ephemeral' -and $argumenty[-1] -eq '-') "Codex nedostal očekávané argumenty: $($argumenty -join ' ')"
    $z = [IO.File]::ReadAllText((Get-ZaznamRevize $p $id))
    Assert-True ($z -match '(?m)^# R-RL-001 — sprint' -and $z -notmatch '```') "Záznam z poslední zprávy se neuložil čistě: $z"
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -eq 0) "-Zaver po Codexu selhal: $($r.Vystup)"
    $z = [IO.File]::ReadAllText((Get-ZaznamRevize $p $id))
    Assert-True ((Get-Pole $z 'Cesta') -eq 'codex' -and (Get-Pole $z 'Model') -eq 'gpt-test-7; kód psal sonnet' -and (Get-Pole $z 'Nezávislost') -eq 'jiný dodavatel') "Cesta, model nebo nezávislost z běhu Codexu nesedí: $z"
    Assert-True ((Get-Pole $z 'Sprint') -eq 'RL-001' -and (Get-Pole $z 'Rozsah') -match '\.\.') 'Pole z -Priprav se do záznamu od Codexu nedoplnila.'
    Assert-True ($z -match '## Zařazení') 'Záznam od Codexu nedostal tabulku Zařazení.'
}

Test-Scenar 'cesta codex: trvání z výpisu běhu nezávisle na kultuře (cs-CZ, den po 12.)' {
    # Pwsh 7 načte ISO čas z beh.json jako DateTime; převod na text dá '12/18/2026 18:56:46',
    # který česká kultura od 13. dne v měsíci nepřečte. Čas běhu je pevný, ať scénář nezávisí na dnešku.
    $p = New-OdevzdanySprint 'codexkultura'
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Priprav', '-Codex', $falesnyCodex)
    Assert-True ($r.Kod -eq 0) "-Priprav selhal: $($r.Vystup)"
    $id = 'R-RL-001'
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Spust', '-Revize', $id, '-Codex', $falesnyCodex)
    Assert-True ($r.Kod -eq 0) "-Spust selhal: $($r.Vystup)"
    $beh = Join-Path $p "dev/revize/prace/$id/beh.json"
    $t = [IO.File]::ReadAllText($beh)
    $t = [regex]::Replace($t, '"zacatek":\s*"[^"]*"', '"zacatek": "2026-12-18T18:56:46"')
    $t = [regex]::Replace($t, '"konec":\s*"[^"]*"', '"konec": "2026-12-18T19:01:10"')
    [IO.File]::WriteAllText($beh, $t, $utf8)
    $skript = Join-Path $p 'tools/new-revize.ps1'
    # Výjimka skriptu by v -Command nechala kód 0; try ji převede na nenulový kód.
    $prikaz = "[cultureinfo]::CurrentCulture = [cultureinfo]::new('cs-CZ'); " +
        "try { & '$skript' -Zaver -Revize $id; exit `$LASTEXITCODE } catch { Write-Output `$_.Exception.Message; exit 1 }"
    $vystup = & pwsh -NoProfile -Command $prikaz 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "-Zaver v kultuře cs-CZ selhal: $vystup"
    $z = [IO.File]::ReadAllText((Get-ZaznamRevize $p $id))
    Assert-True ((Get-Pole $z 'Trvání') -eq '5 min') "Trvání z výpisu běhu nesedí (čekalo se 5 min): '$(Get-Pole $z 'Trvání')'; výpis: $vystup"
}

Test-Scenar 'cesta codex mimo -RevCesty projektu se nepoužije' {
    $p = New-OdevzdanySprint 'jensubagent' @('-RevCesty', 'subagent')
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Priprav', '-Codex', $falesnyCodex)
    Assert-True ($r.Kod -eq 0 -and $r.Vystup -match 'Cesta: subagent') "Projekt jen se subagentem dostal jinou cestu: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Spust', '-Revize', 'R-RL-001', '-Codex', $falesnyCodex)
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'RevCesty') "Codex běžel v projektu, který ho nemá: $($r.Vystup)"
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $p 'dev/revize/prace/R-RL-001/argumenty.txt'))) 'Falešný Codex se spustil.'
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Priprav', '-Cesta', 'codex')
    Assert-True ($r.Kod -ne 0) '-Priprav s cestou, kterou projekt nemá, prošel.'
}

# --- revize návrhu -----------------------------------------------------------------

Test-Scenar 'revize návrhu: vstup se specifikací a zdroji, záznam bez reprodukcí platí, schválení podle otisku' {
    $p = New-Projekt 'navrh'
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'req', '-Nazev', 'export')
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'spec', '-Nazev', 'navrh exportu', '-VychaziZ', 'REQ-RL-00001')
    $null = Invoke-Nastroj $p 'new-citace.ps1' @('-Text', 'schvaluji navrh')
    $spec = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev/evidence/spec') -Recurse -Filter 'SPEC-RL-00001-*.md' -File)[0].FullName
    $otisk = (& pwsh -NoProfile -Command ". '$(Join-Path $p 'tools/rbad-lib.ps1')'; Get-RbadOtiskTela ([IO.File]::ReadAllText('$spec'))" | Select-Object -Last 1).Trim()

    # Ručně psaný záznam (bez -Zaver) schválení nepovolí, i když má správný předmět.
    $rucni = Join-Path $p 'dev/revize/R-RL-001-2026-12-01-rucne.md'
    [IO.File]::WriteAllText($rucni, "# R-RL-001 — návrh`n`n| | |`n|---|---|`n| **Rozsah** | návrh |`n| **Předmět** | SPEC-RL-00001, verze 0.1, SHA-256 $otisk |`n`n## Nálezy`n`nžádné`n", $utf8)
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'SPEC-RL-00001', '-Stav', 'schvalena', '-Citace', 'C-RL-001', '-Revize', 'R-RL-001')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'nepotvrdil') "Ručně psaná revize návrhu schválila SPEC: $($r.Vystup)"

    $id = Start-Revize $p @('-Rozsah', 'navrh', '-Spec', 'SPEC-RL-00001', '-Cesta', 'subagent')
    Assert-True ($id -eq 'R-RL-002') "Číslo revize nepokračuje za existujícím záznamem: $id"
    $vstup = [IO.File]::ReadAllText((Join-Path $p "dev/revize/prace/$id/vstup.md"))
    Assert-True ($vstup -match 'dev/evidence/spec/rozpracovano/SPEC-RL-00001-navrh-exportu\.md' -and $vstup -match 'dev/evidence/req/rozpracovano/REQ-RL-00001-export\.md') "Vstup nenese specifikaci a její zdroj:`n$vstup"
    $z = [IO.File]::ReadAllText((Get-ZaznamRevize $p $id))
    Assert-True ((Get-Pole $z 'Předmět') -eq "SPEC-RL-00001, verze 0.1, SHA-256 $otisk") "Předmět nemá tvar, který čte set-stav: $(Get-Pole $z 'Předmět')"

    Write-Revizor $p $id "### [P2] N1 — chybí případ`n`n**Místo:** kapitola 5, první věta.`n**Dopad:** x.`n**Doporučení:** y."
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -eq 0) "Záznam revize návrhu bez reprodukcí neprošel: $($r.Vystup)"

    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'SPEC-RL-00001', '-Stav', 'schvalena', '-Citace', 'C-RL-001', '-Revize', $id)
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'N1') "Schválení s nezařazeným nálezem prošlo: $($r.Vystup)"
    Add-Zarazeni $p $id '| N1 | zapracováno | – | hotovo |'

    # Změna textu po revizi bez zápisu do historie: schválení selže a řekne, který otisk čeká.
    $t = [IO.File]::ReadAllText($spec)
    [IO.File]::WriteAllText($spec, $t.Replace("## 5. Návrh řešení`n", "## 5. Návrh řešení`n`nDoplněný případ.`n"), $utf8)
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'SPEC-RL-00001', '-Stav', 'schvalena', '-Citace', 'C-RL-001', '-Revize', $id)
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match [regex]::Escape($otisk)) "Schválení s otiskem jiného textu prošlo: $($r.Vystup)"
    $t = [IO.File]::ReadAllText($spec)
    [IO.File]::WriteAllText($spec, $t.Replace('| 0.1 | ', "| 0.2 | 2026-12-01 | ARCH | Zapracován nález $id N1 |`n| 0.1 | "), $utf8)
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'SPEC-RL-00001', '-Stav', 'schvalena', '-Citace', 'C-RL-001', '-Revize', $id)
    Assert-True ($r.Kod -eq 0 -and $r.Vystup -match 'zapsané k jejím nálezům') "Schválení se změnou zapsanou k nálezům selhalo: $($r.Vystup)"

    # Revize jiné specifikace nestačí.
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'spec', '-Nazev', 'druhy')
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'SPEC-RL-00002', '-Stav', 'schvalena', '-Citace', 'C-RL-001', '-Revize', $id)
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'jinému předmětu') "Revize jiné specifikace prošla: $($r.Vystup)"
}

Test-Scenar 'R-003 N7 — změna SPEC po revizi projde jen s řádkem historie, který jmenuje existující nález' {
    $p = New-Projekt 'navrhnalez'
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'spec', '-Nazev', 'navrh')
    $null = Invoke-Nastroj $p 'new-citace.ps1' @('-Text', 'schvaluji navrh')
    $spec = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev/evidence/spec') -Recurse -Filter 'SPEC-RL-00001-*.md' -File)[0].FullName

    # Revize bez nálezů: změna po ní k nálezům patřit nemůže.
    $id = Start-Revize $p @('-Rozsah', 'navrh', '-Spec', 'SPEC-RL-00001', '-Cesta', 'subagent')
    Write-Revizor $p $id
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -eq 0) "-Zaver revize návrhu selhal: $($r.Vystup)"
    $t = [IO.File]::ReadAllText($spec)
    $t = $t.Replace("## 5. Návrh řešení`n", "## 5. Návrh řešení`n`nÚplně jiné řešení.`n").Replace('| 0.1 | ', "| 0.2 | 2026-12-01 | ARCH | Viz $id |`n| 0.1 | ")
    [IO.File]::WriteAllText($spec, $t, $utf8)
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'SPEC-RL-00001', '-Stav', 'schvalena', '-Citace', 'C-RL-001', '-Revize', $id)
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'nález') "Změna po revizi bez nálezů schválila SPEC: $($r.Vystup)"
    $t = [IO.File]::ReadAllText($spec).Replace("| Viz $id |", "| Zapracován nález $id N1 |")
    [IO.File]::WriteAllText($spec, $t, $utf8)
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'SPEC-RL-00001', '-Stav', 'schvalena', '-Citace', 'C-RL-001', '-Revize', $id)
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'N1') "Řádek historie s nálezem, který revize nemá, schválil SPEC: $($r.Vystup)"

    # Revize s nálezem N1: řádek historie jmenující N2 nestačí, N1 ano.
    $id2 = Start-Revize $p @('-Rozsah', 'navrh', '-Spec', 'SPEC-RL-00001', '-Cesta', 'subagent')
    Write-Revizor $p $id2 "### [P2] N1 — chybí případ`n`n**Místo:** kapitola 5, první věta.`n**Dopad:** x.`n**Doporučení:** y."
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id2)
    Assert-True ($r.Kod -eq 0) "-Zaver druhé revize návrhu selhal: $($r.Vystup)"
    Add-Zarazeni $p $id2 '| N1 | zapracováno | – | hotovo |'
    $t = [IO.File]::ReadAllText($spec)
    $t = $t.Replace("## 5. Návrh řešení`n", "## 5. Návrh řešení`n`nDoplněný případ.`n").Replace('| 0.2 | ', "| 0.3 | 2026-12-01 | ARCH | Zapracován nález $id2 N2 |`n| 0.2 | ")
    [IO.File]::WriteAllText($spec, $t, $utf8)
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'SPEC-RL-00001', '-Stav', 'schvalena', '-Citace', 'C-RL-001', '-Revize', $id2)
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'N2') "Řádek historie s neexistujícím nálezem N2 schválil SPEC: $($r.Vystup)"
    [IO.File]::WriteAllText($spec, [IO.File]::ReadAllText($spec).Replace("nález $id2 N2", "nález $id2 N1"), $utf8)
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'SPEC-RL-00001', '-Stav', 'schvalena', '-Citace', 'C-RL-001', '-Revize', $id2)
    Assert-True ($r.Kod -eq 0) "Změna zapsaná k existujícímu nálezu neschválila SPEC: $($r.Vystup)"
}

Test-Scenar 'R-003 N12 — pravidla revizora výslovně dovolují u revize návrhu číst specifikaci a její zdroje' {
    $p = New-Projekt 'pravidlarev'
    foreach ($soubor in @('.claude/agents/rbad-rev.md', 'dev/revize/README.md')) {
        $t = [IO.File]::ReadAllText((Join-Path $p $soubor))
        Assert-True ($t -match 'revize návrhu' -and $t -match 'jmenované ve vstupu') "$soubor nemá výjimku pro revizi návrhu (specifikace a zdroje jmenované ve vstupu)."
    }
}

# --- 57: push po uzavření sprintu a jeden commit za zadání ---------------------------

function Invoke-Check {
    param([string] $Projekt)
    $v = & pwsh -NoProfile -File (Join-Path $Projekt 'tools/check-dev.ps1') 2>&1 | Out-String
    return [pscustomobject]@{ Kod = $LASTEXITCODE; Vystup = $v }
}

function New-BezicSprint {
    # Projekt se sprintem nad Z-RL-001, Z-RL-002 ve stavu běží; Z-RL-003 čeká mimo sprint.
    param([string] $Jmeno)
    $p = New-Projekt $Jmeno
    Add-Zadani $p @(1, 2, 3)
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Davka', '-Scope', 'Z-RL-001, Z-RL-002')
    if ($r.Kod -ne 0) { throw "new-sprint selhal: $($r.Vystup)" }
    return $p
}

Test-Scenar '57 A — uzavření vypíše commit uzávěrky a push; check-dev varuje před nepushnutými commity' {
    $p = New-OdevzdanySprint 'push'
    $null = Invoke-Git $p @('config', 'user.email', 't@t')
    $null = Invoke-Git $p @('config', 'user.name', 'T')
    $null = Invoke-Git $p @('branch', '-M', 'dev')
    $origin = Join-Path $koren 'push-origin.git'
    $null = & git init -q --bare $origin 2>&1
    $null = Invoke-Git $p @('remote', 'add', 'origin', $origin)
    # DEV commitne procesní zápisy odevzdání; vývojová větev je na origin.
    $null = Invoke-Git $p @('add', '-A', '--', 'dev')
    $null = Invoke-Git $p @('commit', '-q', '-m', 'Sprint RL-001: odevzdáno')
    $null = Invoke-Git $p @('push', '-q', 'origin', 'dev')

    $id = Start-Revize $p
    Write-Revizor $p $id
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -eq 0) "-Zaver selhal: $($r.Vystup)"
    $null = Invoke-Git $p @('add', '-A', '--', 'dev')
    $null = Invoke-Git $p @('commit', '-q', '-m', "${id}: revize sprintu 001")
    # Otevřený sprint: nepushnutý commit je běžný stav, check-dev mlčí.
    $c = Invoke-Check $p
    Assert-True ($c.Vystup -notmatch 'origin/dev') "check-dev varuje před nepushnutými commity při otevřeném sprintu: $($c.Vystup)"

    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni')
    Assert-True ($r.Kod -eq 0) "Uzavření selhalo: $($r.Vystup)"
    $radkyVystupu = @($r.Vystup -split "`r?`n")
    $commitRadek = @($radkyVystupu | Where-Object { $_ -match '^\s*git add .*git commit -m "Sprint RL-001: uzavřeno" -- ' })
    Assert-True ($commitRadek.Count -eq 1) "Uzavření nevypsalo příkaz pro commit uzávěrky: $($r.Vystup)"
    Assert-True ($commitRadek[0] -match 'dev/SPRINTY\.md' -and $commitRadek[0] -match 'dev/sprinty/sprint-RL-001-' -and $commitRadek[0] -match ' dev/sprint-RL-001-')"Příkaz commitu nejmenuje cesty, které uzavření změnilo: $($commitRadek[0])"
    $pushRadek = @($radkyVystupu | Where-Object { $_ -match "^\s*git push origin 'dev'\s*$" })
    Assert-True ($pushRadek.Count -eq 1) "Uzavření nevypsalo příkaz git push origin dev: $($r.Vystup)"
    Assert-True ($r.Vystup -match 'nic necommitoval ani neodeslal') "Nástroj tvrdí, že něco odeslal: $($r.Vystup)"

    # Vypsaný příkaz commitu jde spustit, jak je.
    $v = & pwsh -NoProfile -Command "Set-Location -LiteralPath '$p'; $($commitRadek[0].Trim()); exit `$LASTEXITCODE" 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "Vypsaný commit uzávěrky selhal: $v"
    # Zprávu porovná git sám: výstup nativního programu čte konzole v kódové stránce systému, argument ne.
    $head = Invoke-Git $p @('rev-parse', 'HEAD')
    $uzaverka = Invoke-Git $p @('log', '-1', '--format=%H', '-E', '--grep=^Sprint RL-001: uzavřeno$', 'HEAD')
    Assert-True ($uzaverka -eq $head) "Poslední commit není uzávěrka 'Sprint RL-001: uzavřeno'; příkaz: $($commitRadek[0]); výstup: $v"
    Assert-True ((Invoke-Git $p @('status', '--porcelain', '--', 'dev/SPRINTY.md', 'dev/sprinty')) -eq '') 'Commit uzávěrky nechal změny uzavření mimo commit.'

    $c = Invoke-Check $p
    Assert-True ($c.Kod -eq 0) "check-dev po uzavření hlásí chybu: $($c.Vystup)"
    Assert-True ($c.Vystup -match 'origin/dev' -and $c.Vystup -match '\b2\b') "check-dev nevaruje před dvěma nepushnutými commity: $($c.Vystup)"
    $v = & pwsh -NoProfile -Command "Set-Location -LiteralPath '$p'; $($pushRadek[0].Trim()) 2>&1; exit `$LASTEXITCODE" 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "Vypsaný push selhal: $v"
    $c = Invoke-Check $p
    Assert-True ($c.Vystup -notmatch 'origin/dev') "check-dev varuje i po pushi: $($c.Vystup)"
}

Test-Scenar '57 A — check-dev bez origin nebo bez sledované větve kontrolu tiše přeskočí' {
    $p = New-Projekt 'bezorigin'
    $null = Invoke-Git $p @('branch', '-M', 'dev')
    $null = Save-Commit $p 'src/a.txt' "a`n" 'kod'
    $c = Invoke-Check $p
    Assert-True ($c.Kod -eq 0 -and $c.Vystup -notmatch 'origin') "check-dev bez origin hlásí push: $($c.Vystup)"
    $origin = Join-Path $koren 'bezvetve-origin.git'
    $null = & git init -q --bare $origin 2>&1
    $null = Invoke-Git $p @('remote', 'add', 'origin', $origin)
    $c = Invoke-Check $p
    Assert-True ($c.Kod -eq 0 -and $c.Vystup -notmatch 'origin') "check-dev bez origin/dev hlásí push: $($c.Vystup)"
}

Test-Scenar '57 B — set-zadani přijme jen commit pojmenovaný podle zadání, při opravě i opravný' {
    $p = New-BezicSprint 'zpravacommitu'
    $spatny = Save-Commit $p 'src/kod1.txt' "kod 1`n" 'export do PDF'
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', $spatny.Substring(0, 7), '-Vysledek', 'x.', '-Overeni', 'x: 1 OK')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-RL-001: ' -and $r.Vystup -match 'amend') "Commit se špatnou zprávou prošel, nebo chybí návod: $($r.Vystup)"
    Assert-True ((Get-StavZadani $p 'Z-RL-001') -eq 'v práci') 'Odmítnutý zápis změnil stav zadání.'
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', 'abc1234', '-Vysledek', 'x.', '-Overeni', 'x: 1 OK')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'abc1234') "Neexistující commit prošel: $($r.Vystup)"
    $null = Invoke-Git $p @('commit', '-q', '--amend', '-m', 'Z-RL-001: oprava exportu')
    $opr = Invoke-Git $p @('rev-parse', '--short=7', 'HEAD')
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', $opr, '-Vysledek', 'x.', '-Overeni', 'x: 1 OK')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'oprava') "Opravný commit jako první commit zadání prošel: $($r.Vystup)"

    $null = Invoke-Git $p @('commit', '-q', '--amend', '-m', 'Z-RL-001: zadani 1')
    $c1 = Invoke-Git $p @('rev-parse', '--short=7', 'HEAD')
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', $c1, '-Vysledek', 'Prvni.', '-Overeni', 'x: 1 OK')
    Assert-True ($r.Kod -eq 0) "Správně pojmenovaný commit neprošel: $($r.Vystup)"

    # Oprava nad hotovým zadáním: vlastní opravný commit i společný pro víc zadání.
    $c2 = (Save-Commit $p 'src/kod1.txt' "kod 1 opraveny`n" 'Z-RL-001: oprava regrese exportu').Substring(0, 7)
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', $c2, '-Vysledek', 'Po oprave.', '-Overeni', 'x: 2 OK')
    Assert-True ($r.Kod -eq 0) "Opravný commit nad hotovým zadáním neprošel: $($r.Vystup)"
    $c3 = (Save-Commit $p 'src/spolecny.txt' "x`n" 'Z-RL-002, Z-RL-001: oprava sdílené cesty').Substring(0, 7)
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', $c3, '-Vysledek', 'Po oprave 2.', '-Overeni', 'x: 3 OK')
    Assert-True ($r.Kod -eq 0) "Společný opravný commit neprošel: $($r.Vystup)"
    Assert-True ((Get-Sprint $p) -match "(?m)^\| Z-RL-001 \| hotovo \| $c1, $c2, $c3 \| x: 3 OK \|$") "Průběh zadání nenese commit zadání s opravami: $(Get-Sprint $p)"
    $c4 = (Save-Commit $p 'src/kod2.txt' "kod 2`n" 'Z-RL-002: zadani 2').Substring(0, 7)
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', $c4, '-Vysledek', 'Cizi.', '-Overeni', 'x: 3 OK')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-RL-001') "Commit cizího zadání se připsal k hotovému zadání: $($r.Vystup)"
}

Test-Scenar '57 B — odevzdání odmítne druhý commit zadání a pustí ho přejmenovaný na opravu' {
    $p = New-BezicSprint 'dvacommity'
    Complete-Zadani $p 1
    Complete-Zadani $p 2
    $null = Save-Commit $p 'src/kod1.txt' "kod 1 znovu`n" 'Z-RL-001: dodělávka'
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-RL-001' -and $r.Vystup -match 'oprava') "Zadání se dvěma commity prošlo odevzdáním: $($r.Vystup)"
    Assert-True ((Get-Pole (Get-Sprint $p) 'Stav') -eq 'běží') 'Odmítnuté odevzdání změnilo stav sprintu.'
    $null = Invoke-Git $p @('commit', '-q', '--amend', '-m', 'Z-RL-001: oprava dodělávka')
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -eq 0) "Odevzdání s přejmenovanou opravou selhalo: $($r.Vystup)"
}

Test-Scenar '57 B — odevzdání odmítne opravu cizího zadání a zapsaný hash, který není commit zadání' {
    $p = New-BezicSprint 'cizioprava'
    Complete-Zadani $p 1
    Complete-Zadani $p 2
    $null = Save-Commit $p 'src/kod3.txt' "kod 3`n" 'Z-RL-003: oprava mimo sprint'
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-RL-003') "Oprava zadání mimo sprint prošla odevzdáním: $($r.Vystup)"

    $p = New-BezicSprint 'zapsanyhash'
    Complete-Zadani $p 1
    Complete-Zadani $p 2
    # Commit zadání přepsaný po zápisu: Průběh nese hash, který v rozsahu sprintu není.
    $null = Invoke-Git $p @('commit', '-q', '--amend', '-m', 'Z-RL-002: zadani 2 jinak')
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-RL-002' -and $r.Vystup -match 'Průběh') "Zapsaný hash mimo commit zadání prošel odevzdáním: $($r.Vystup)"
}

Test-Scenar 'R-004 N1 — jediné zadání: zkratka zapíše commit zadání, oprava po -Vratit projde' {
    $p = New-Projekt 'jedinevratit'
    Add-Zadani $p @(1)
    $null = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Jedno', '-Scope', 'Z-RL-001', '-Jedine', '-Cil', 'Jedna veta.')
    $c1 = (Save-Commit $p 'src/kod1.txt' "kod 1`n" 'Z-RL-001: implementace').Substring(0, 7)
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -eq 0) "Odevzdání jediného zadání selhalo: $($r.Vystup)"
    Assert-True ((Get-Sprint $p) -match "(?m)^\| Z-RL-001 \| hotovo \| $c1 \|") "Průběh zadání nenese commit zadání ze zkratky: $(Get-Sprint $p)"
    $zt = [IO.File]::ReadAllText(@(Get-ChildItem -LiteralPath (Join-Path $p 'dev/zadani') -Filter 'Z-RL-001-*.md' -File)[0].FullName)
    Assert-True ((Get-Pole $zt 'Výsledek') -match "^$c1 — ") "Výsledek zadání nenese commit zadání: $(Get-Pole $zt 'Výsledek')"
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Vratit', 'Z-RL-001', '-Duvod', 'Chyba při ověření.')
    Assert-True ($r.Kod -eq 0) "-Vratit před revizí selhal: $($r.Vystup)"
    $c2 = (Save-Commit $p 'src/kod1.txt' "kod 1 opraveny`n" 'Z-RL-001: oprava chyby').Substring(0, 7)
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', $c2, '-Vysledek', 'Opraveno.', '-Overeni', 'x: 1 OK')
    Assert-True ($r.Kod -eq 0) "Oprava vráceného jediného zadání neprošla set-zadani: $($r.Vystup)"
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -eq 0) "Druhé odevzdání po opravě selhalo: $($r.Vystup)"
}

Test-Scenar 'R-004 N1 — jediné zadání: po -Pridat projde další odevzdání' {
    $p = New-Projekt 'jedinepridat'
    Add-Zadani $p @(1)
    $null = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Jedno', '-Scope', 'Z-RL-001', '-Jedine', '-Cil', 'Jedna veta.')
    $null = Save-Commit $p 'src/kod1.txt' "kod 1`n" 'Z-RL-001: implementace'
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -eq 0) "Odevzdání jediného zadání selhalo: $($r.Vystup)"
    $id = Start-Revize $p
    Write-Revizor $p $id $nalezP1
    $r = Invoke-Nastroj $p 'new-revize.ps1' @('-Zaver', '-Revize', $id)
    Assert-True ($r.Kod -eq 0) "-Zaver selhal: $($r.Vystup)"
    Add-Zadani $p @(2)
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Pridat', 'Z-RL-002', '-Nalez', "$id N1")
    Assert-True ($r.Kod -eq 0) "-Pridat selhal: $($r.Vystup)"
    Complete-Zadani $p 2
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -eq 0) "Odevzdání po -Pridat selhalo: $($r.Vystup)"
}

Test-Scenar 'R-004 N2 — commit pro víc zadání bez slova oprava odmítne odevzdání i set-zadani' {
    $p = New-BezicSprint 'vicezadani'
    Complete-Zadani $p 1
    Complete-Zadani $p 2
    $c = (Save-Commit $p 'src/spolecny.txt' "x`n" 'Z-RL-001, Z-RL-002: další implementace').Substring(0, 7)
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', $c, '-Vysledek', 'x.', '-Overeni', 'x: 1 OK')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'víc zadání' -and $r.Vystup -match 'oprava') "set-zadani přijal commit pro víc zadání bez opravy, nebo chybí návod: $($r.Vystup)"
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'víc zadání' -and $r.Vystup -match 'Z-RL-001, Z-RL-002: oprava') "Commit pro víc zadání bez opravy prošel odevzdáním: $($r.Vystup)"
    $null = Invoke-Git $p @('commit', '-q', '--amend', '-m', 'Z-RL-001, Z-RL-002: oprava společné cesty')
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -eq 0) "Odevzdání s přejmenovanou společnou opravou selhalo: $($r.Vystup)"
}

Test-Scenar 'R-004 N4 — oprava cizího zadání se kontroluje i bez hotových zadání' {
    $p = New-BezicSprint 'bezhotovych'
    $null = Save-Commit $p 'src/kod9.txt' "x`n" 'Z-RL-003: oprava mimo sprint'
    foreach ($z in @('Z-RL-001', 'Z-RL-002')) {
        $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', $z, '-Stav', 'blokováno', '-Vysledek', 'ESKALACE: chybí údaj.')
        Assert-True ($r.Kod -eq 0) "set-zadani $z blokováno selhal: $($r.Vystup)"
    }
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-RL-003') "Oprava zadání mimo sprint prošla odevzdáním bez hotových zadání: $($r.Vystup)"
}

Test-Scenar 'R-004 N5 — Výchozí commit musí existovat a být předkem HEAD' {
    $p = New-BezicSprint 'vychozi'
    Complete-Zadani $p 1
    Complete-Zadani $p 2
    $s = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-*.md' -File)[0].FullName
    $puvodni = [IO.File]::ReadAllText($s)
    # Odbočka: commit nad předkem HEAD~2, který na historii HEAD neleží.
    $odbocka = Invoke-Git $p @('commit-tree', 'HEAD^{tree}', '-p', 'HEAD~2', '-m', 'odbocka')
    $pripady = [ordered]@{
        'odbočka' = $puvodni -replace '(?m)^\| \*\*Výchozí commit\*\* \| .* \|$', "| **Výchozí commit** | $odbocka |"
        'neexistující' = $puvodni -replace '(?m)^\| \*\*Výchozí commit\*\* \| .* \|$', '| **Výchozí commit** | abcdef1234567 |'
        'poškozené' = $puvodni -replace '(?m)^\| \*\*Výchozí commit\*\* \| .* \|$', '| **Výchozí commit** | nevím |'
        'chybějící' = $puvodni -replace '(?m)^\| \*\*Výchozí commit\*\* \| .* \|\r?\n', ''
    }
    foreach ($k in $pripady.Keys) {
        Assert-True ($pripady[$k] -ne $puvodni) "Případ $k nezměnil záznam."
        [IO.File]::WriteAllText($s, $pripady[$k], $utf8)
        $r = Submit-Sprint $p
        Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Výchozí commit') "Odevzdání s Výchozím commitem ($k) prošlo: $($r.Vystup)"
    }
    [IO.File]::WriteAllText($s, $puvodni, $utf8)
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -eq 0) "Odevzdání s platným Výchozím commitem selhalo: $($r.Vystup)"
}

Test-Scenar 'R-004 N6 — název větve ve vypsaném push a ve varování check-dev je v uvozovkách' {
    $vetev = 'dev$work'
    $p = New-OdevzdanySprint 'vetevdolar' @('-VetevVyvoj', $vetev)
    $null = Invoke-Git $p @('config', 'user.email', 't@t')
    $null = Invoke-Git $p @('config', 'user.name', 'T')
    $null = Invoke-Git $p @('branch', '-M', $vetev)
    $origin = Join-Path $koren 'vetevdolar-origin.git'
    $null = & git init -q --bare $origin 2>&1
    $null = Invoke-Git $p @('remote', 'add', 'origin', $origin)
    $null = Invoke-Git $p @('add', '-A', '--', 'dev')
    $null = Invoke-Git $p @('commit', '-q', '-m', 'Sprint RL-001: odevzdáno')
    $null = Invoke-Git $p @('push', '-q', 'origin', $vetev)
    $r = Invoke-Nastroj $p 'close-sprint.ps1' @('-Faze', 'uzavreni', '-BezRevize', 'zkouška názvu větve')
    Assert-True ($r.Kod -eq 0) "Uzavření selhalo: $($r.Vystup)"
    $radky = @($r.Vystup -split "`r?`n")
    $push = @($radky | Where-Object { $_ -match '^\s*git push origin ' })
    Assert-True ($push.Count -eq 1 -and $push[0].Trim() -eq "git push origin 'dev`$work'") "Push nemá název větve v uvozovkách: $($push -join ' / ')"
    $commit = @($radky | Where-Object { $_ -match '^\s*git add ' })
    $v = & pwsh -NoProfile -Command "Set-Location -LiteralPath '$p'; $($commit[0].Trim()); exit `$LASTEXITCODE" 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "Commit uzávěrky selhal: $v"
    $c = Invoke-Check $p
    Assert-True ($c.Vystup -match [regex]::Escape("git push origin 'dev`$work'")) "Varování check-dev nemá název větve v uvozovkách: $($c.Vystup)"
    $v = & pwsh -NoProfile -Command "Set-Location -LiteralPath '$p'; $($push[0].Trim()) 2>&1; exit `$LASTEXITCODE" 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "Vypsaný push selhal: $v"
    $lok = Invoke-Git $p @('rev-parse', $vetev)
    $vzd = Invoke-Git $p @('--git-dir', $origin, 'rev-parse', $vetev)
    Assert-True ($lok -eq $vzd) 'Push neposlal větev dev$work.'
}

Test-Scenar '57 B — odevzdání odmítne hotové zadání bez commitu' {
    $p = New-Projekt 'bezcommitu'
    Add-Zadani $p @(1)
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Jedno', '-Scope', 'Z-RL-001', '-Jedine', '-Cil', 'Jedna veta.')
    Assert-True ($r.Kod -eq 0) "Sprint s -Jedine nevznikl: $($r.Vystup)"
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-RL-001: ') "Zadání bez commitu prošlo odevzdáním: $($r.Vystup)"
    Assert-True ((Get-StavZadani $p 'Z-RL-001') -eq 'v práci') 'Odmítnuté odevzdání uzavřelo zadání.'
    $null = Save-Commit $p 'src/kod1.txt' "kod 1`n" 'Z-RL-001: zadani 1'
    $r = Submit-Sprint $p
    Assert-True ($r.Kod -eq 0) "Odevzdání s commitem zadání selhalo: $($r.Vystup)"
}

Remove-Item -LiteralPath $koren -Recurse -Force -ErrorAction SilentlyContinue

$selhalo = @($vysledky | Where-Object { -not $_.Ok })
Write-Host ''
if ($selhalo.Count -eq 0) {
    Write-Host "Revize: $($vysledky.Count) scénářů, všechny prošly." -ForegroundColor Green
    exit 0
}
Write-Host "Selhalo $($selhalo.Count) z $($vysledky.Count) scénářů." -ForegroundColor Red
exit 1
