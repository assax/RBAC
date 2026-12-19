<#
.SYNOPSIS
Testy serializace procesních zápisů (A01) a hooku vlastnictví (32).

.DESCRIPTION
Souběh se testuje skutečným paralelním během, ne náhodou: startuje se osm procesů naráz
a kontroluje se výsledný stav souborů. Proti verzi bez zámku tenhle scénář spolehlivě
ztrácel zápisy, takže není jen teoretický. Od 1.0.0 zapisují současně ARCH a subagent;
držení rolí (claim-role, F04) zaniklo spolu se stálou session DEV.

.EXAMPLE
pwsh -NoProfile -File .\tests\test-role-soubeh.ps1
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

$koren = Join-Path ([IO.Path]::GetTempPath()) ('rbad-role-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $koren -Force | Out-Null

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

function New-Projekt {
    param([string] $Jmeno, [switch] $Git)
    $p = Join-Path $koren $Jmeno
    New-Item -ItemType Directory -Path $p -Force | Out-Null
    # Větev repozitáře je pracovní větev z identity (VETEV_VYVOJ dev), jinak ji nástroje odmítnou (R-005 N6).
    if ($Git) { & git -C $p init -q -b dev }
    # Identitu klonu (BACKLOG 60) založí instalátor: nástroje přidělí číslo s prefixem RL. Manifest
    # zůstává úplný, i s autori (R-005 N9).
    $null = & pwsh -NoProfile -File $installer -Target $p -Popis 'test' -Prefix RL 2>&1
    if ($Git) {
        & git -C $p add -A | Out-Null
        & git -C $p -c user.email=t@t -c user.name=T commit -qm init | Out-Null
    }
    return $p
}

function Invoke-Nastroj {
    param([string] $Cesta, [string[]] $Argumenty)
    $vystup = & pwsh -NoProfile -File $Cesta @Argumenty 2>&1 | Out-String
    return [pscustomobject]@{ Kod = $LASTEXITCODE; Vystup = $vystup }
}

function Get-PoleStatusu {
    param([string] $Cesta, [string] $Nazev)
    $m = [regex]::Match([IO.File]::ReadAllText($Cesta), "(?m)^\|\s*\*\*$([regex]::Escape($Nazev))\*\*\s*\|\s*(.*?)\s*\|\s*$")
    if (-not $m.Success) { return $null }
    return $m.Groups[1].Value
}

Write-Host "Role a souběh — $Verze"
Write-Host "Dočasný prostor: $koren"
Write-Host ''

# --- A01 ------------------------------------------------------------------
Test-Scenar 'A01 — osm souběžných citací se všechny zapíše s unikátním číslem' {
    $p = New-Projekt 'a01a'
    $skript = Join-Path $p 'tools/new-citace.ps1'

    $joby = 1..8 | ForEach-Object {
        Start-Job -ScriptBlock {
            param($s, $i)
            & pwsh -NoProfile -File $s -Text "soubezna citace $i" 2>&1 | Out-String
        } -ArgumentList $skript, $_
    }
    $null = $joby | Wait-Job
    $null = $joby | Receive-Job
    $joby | Remove-Job

    $soubory = @(Get-ChildItem -LiteralPath (Join-Path $p 'koncept/citace') -Filter 'C-*.md' -File)
    Assert-True ($soubory.Count -eq 8) "Citací je $($soubory.Count) místo 8 — zápisy se ztratily."
    $texty = @($soubory | ForEach-Object { [IO.File]::ReadAllText($_.FullName) })
    foreach ($i in 1..8) {
        Assert-True (@($texty | Where-Object { $_ -match "soubezna citace $i\b" }).Count -eq 1) "Citace $i chybí, nebo je dvakrát."
    }
    $index = [IO.File]::ReadAllText((Join-Path $p 'koncept/citace/INDEX.md'))
    Assert-True (@([regex]::Matches($index, '\(C-RL-\d{3}\.md\)')).Count -eq 8) 'Přehled citací nemá všech osm řádků.'
}

Test-Scenar 'A01 — osm souběžných záznamů dostane osm různých čísel' {
    # Do 1.0.0 tenhle scénář náhodně ztrácel jeden zápis: pod zámkem běžela i pomalá první volání
    # cmdletů v čerstvém procesu, osm procesů na sebe čekalo déle než timeout zámku a poslední
    # skončil chybou. Výstup jobů se proto při selhání vypíše, ne zahodí.
    $p = New-Projekt 'a01p'
    $skript = Join-Path $p 'tools/new-zaznam.ps1'
    $joby = 1..8 | ForEach-Object {
        Start-Job -ScriptBlock {
            param($s, $i)
            # Polovina zakládá REQ, polovina BUG: dvě řady čísel pod jedním zámkem.
            $druh = if ($i % 2) { 'req' } else { 'bug' }
            $o = & pwsh -NoProfile -File $s -Druh $druh -Nazev "Soubezny zaznam $i" 2>&1 | Out-String
            "[$i] kód $LASTEXITCODE`n$o"
        } -ArgumentList $skript, $_
    }
    $null = $joby | Wait-Job
    $vystupy = @($joby | Receive-Job)
    $joby | Remove-Job

    foreach ($druh in @('req', 'bug')) {
        $prefix = $druh.ToUpperInvariant()
        $soubory = @(Get-ChildItem -LiteralPath (Join-Path $p "dev/evidence/$druh/rozpracovano") -Filter "$prefix-*.md" -File)
        Assert-True ($soubory.Count -eq 4) "$prefix je $($soubory.Count) místo 4. Výstup jobů:`n$($vystupy -join "`n")"
        $cisla = @($soubory | ForEach-Object { ($_.Name -replace "^$prefix-RL-(\d+)-.*$", '$1') } | Sort-Object -Unique)
        Assert-True ($cisla.Count -eq 4) "Čísla $prefix se opakují: $($soubory.Name -join ', ')"
        Assert-True ((@($cisla) -join ',') -eq '00001,00002,00003,00004') "Čísla $prefix nejsou souvislá řada pěti číslic: $($cisla -join ', ')"
    }
    $r = Invoke-Nastroj (Join-Path $p 'tools/check-dev.ps1') @('-Strict')
    Assert-True ($r.Kod -eq 0) "check-dev po souběhu hlásí problém (přehled?): $($r.Vystup)"
}
Test-Scenar 'A01 — souběžné zakládání sprintů nerozbije index' {
    $p = New-Projekt 'a01b' -Git
    $null = Invoke-Nastroj (Join-Path $p 'tools/new-zaznam.ps1') @('-Druh', 'bug', '-Nazev', 'zdroj')
    foreach ($i in 1..4) {
        $obsah = "# Z-RL-00$i — zadani $i`n`n| | |`n|---|---|`n| **Stav** | čeká |`n| **Revize** | 1 |`n| **Zdroj** | BUG-RL-00001 |`n| **Ověření** | test $i |`n| **Výsledek** | – |`n"
        [IO.File]::WriteAllText((Join-Path $p "dev/zadani/Z-RL-00$i-zadani.md"), $obsah, [Text.UTF8Encoding]::new($false))
    }
    $null = Invoke-Nastroj (Join-Path $p 'tools/sync-zadani.ps1') @()
    $skript = Join-Path $p 'tools/new-sprint.ps1'

    $joby = 1..4 | ForEach-Object {
        Start-Job -ScriptBlock {
            param($s, $i)
            & pwsh -NoProfile -File $s -Title "Soubezny $i" -Cil "Cil $i." -Scope "Z-RL-00$i" -Jedine 2>&1 | Out-String
        } -ArgumentList $skript, $_
    }
    $null = $joby | Wait-Job
    $null = $joby | Receive-Job
    $joby | Remove-Job

    # Pravidlo je jeden otevřený sprint, takže uspět smí právě jeden.
    $index = [IO.File]::ReadAllText((Join-Path $p 'dev/SPRINTY.md'))
    $radky = @([regex]::Matches($index, '(?m)^\|\s*(RL-\d{3})\s*\|'))
    Assert-True ($radky.Count -eq 1) "V indexu je $($radky.Count) sprintů; uspět měl právě jeden."

    $zaznamy = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-*.md' -File)
    Assert-True ($zaznamy.Count -eq $radky.Count) `
        "Záznamů je $($zaznamy.Count), řádků v indexu $($radky.Count) — index a soubory se rozešly."

    $r = Invoke-Nastroj (Join-Path $p 'tools/check-dev.ps1') @()
    Assert-True ($r.Kod -eq 0) "check-dev po souběhu hlásí chyby: $($r.Vystup)"
}

Test-Scenar 'R-003 N9 — zdroj zadání změněný během čekání na zámek se pod zámkem ověří znovu' {
    $p = New-Projekt 'r003-n9' -Git
    $null = Invoke-Nastroj (Join-Path $p 'tools/new-zaznam.ps1') @('-Druh', 'bug', '-Nazev', 'zdroj')
    $null = Invoke-Nastroj (Join-Path $p 'tools/new-zaznam.ps1') @('-Druh', 'spec', '-Nazev', 'neschvaleny navrh')
    $zadani = Join-Path $p 'dev/zadani/Z-RL-001-zadani.md'
    $obsah = "# Z-RL-001 — zadani`n`n| | |`n|---|---|`n| **Stav** | čeká |`n| **Revize** | 1 |`n| **Zdroj** | BUG-RL-00001 |`n| **Ověření** | test 1 |`n| **Výsledek** | – |`n"
    [IO.File]::WriteAllText($zadani, $obsah, [Text.UTF8Encoding]::new($false))
    $null = Invoke-Nastroj (Join-Path $p 'tools/sync-zadani.ps1') @()

    # Proces A drží zámek; proces B (new-sprint) projde kontrolami před zámkem a čeká na něj.
    $zamek = [IO.FileStream]::new((Join-Path $p 'dev/.rbad.lock'), [IO.FileMode]::OpenOrCreate,
        [IO.FileAccess]::ReadWrite, [IO.FileShare]::None, 4096, [IO.FileOptions]::DeleteOnClose)
    $vystupB = Join-Path $koren 'r003-n9-b.txt'
    try {
        $b = Start-Process -FilePath 'pwsh' -PassThru -NoNewWindow -RedirectStandardOutput $vystupB -RedirectStandardError "$vystupB.err" -ArgumentList @(
            '-NoProfile', '-File', (Join-Path $p 'tools/new-sprint.ps1'), '-Title', 'Zkouska', '-Scope', 'Z-RL-001', '-Jedine')
        $konec = [datetime]::UtcNow.AddSeconds(90)
        # Výstup B je otevřený pro zápis; číst jde jen se sdílením.
        $precti = {
            param($cesta)
            if (-not (Test-Path -LiteralPath $cesta)) { return '' }
            $s = [IO.FileStream]::new($cesta, 'Open', 'Read', 'ReadWrite')
            try { return [IO.StreamReader]::new($s, [Text.Encoding]::UTF8).ReadToEnd() } finally { $s.Dispose() }
        }
        while ([datetime]::UtcNow -lt $konec -and -not $b.HasExited) {
            if ((& $precti $vystupB) -match 'Posledních pět commitů') { break }
            Start-Sleep -Milliseconds 200
        }
        Assert-True (-not $b.HasExited) "Proces B skončil dřív, než začal čekat na zámek: $(& $precti $vystupB) $(& $precti "$vystupB.err")"
        # Ať B opravdu visí na zámku, ne těsně před ním.
        Start-Sleep -Milliseconds 500
        # A pod drženým zámkem přepne zdroj zadání na neschválenou SPEC.
        [IO.File]::WriteAllText($zadani, $obsah.Replace('| **Zdroj** | BUG-RL-00001 |', '| **Zdroj** | SPEC-RL-00001 |'), [Text.UTF8Encoding]::new($false))
    }
    finally { $zamek.Dispose() }
    $b.WaitForExit()
    $vystup = [IO.File]::ReadAllText($vystupB) + [IO.File]::ReadAllText("$vystupB.err")
    Assert-True ($b.ExitCode -ne 0) "Sprint vznikl nad zadáním, jehož aktuální zdroj je neschválená SPEC: $vystup"
    Assert-True ($vystup -match 'SPEC-RL-00001') "Odmítnutí nejmenuje aktuální zdroj SPEC-RL-00001: $vystup"
    Assert-True (@(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-*.md' -File).Count -eq 0) 'Odmítnutý sprint po sobě nechal záznam.'
    Assert-True ([IO.File]::ReadAllText($zadani) -match '\| \*\*Stav\*\* \| čeká \|') 'Zadání se přepnulo do práce.'
}

Test-Scenar 'A01 — po zápisech nezůstanou zámky ani dočasné soubory' {
    $p = New-Projekt 'a01c'
    $null = Invoke-Nastroj (Join-Path $p 'tools/new-citace.ps1') @('-Text', 'jedna')
    $zbytky = @(Get-ChildItem -LiteralPath $p -Recurse -File -Force |
        Where-Object { $_.Name -match '\.rbad-(tmp|bak)$' })
    if ($zbytky.Count -gt 0) {
        throw "Zůstaly dočasné soubory: $(($zbytky | Select-Object -ExpandProperty Name) -join ', ')"
    }
}

# --- 32: hook na vlastnictví -----------------------------------------------
function Invoke-Vlastnictvi {
    # Přes -Command, ne -File: s -File se víc hodnot za -Cesty nesloží do pole.
    param([string] $Projekt, [string[]] $Argumenty)
    $cesty = @($Argumenty | Where-Object { $_ -ne '-Cesty' } | ForEach-Object { "'$_'" }) -join ','
    $skript = Join-Path $Projekt 'tools/check-vlastnictvi.ps1'
    $vystup = & pwsh -NoProfile -Command "& '$skript' -Cesty $cesty; exit `$LASTEXITCODE" 2>&1 | Out-String
    return [pscustomobject]@{ Kod = $LASTEXITCODE; Vystup = $vystup }
}

function New-ProjektObeRole {
    param([string] $Jmeno)
    return (New-Projekt $Jmeno -Git)
}

Test-Scenar '32 — hook bez známé role nepadá' {
    $p = New-ProjektObeRole 'h1'
    $r = Invoke-Vlastnictvi $p @('-Cesty', 'src/app.cs')
    Assert-True ($r.Kod -eq 0) "Hook bez role selhal: $($r.Vystup)"
    Assert-True ($r.Vystup -notmatch 'platná hodnota') 'Pořád padá na ValidateSet.'
}

Test-Scenar '1.0.0 — ARCH smí v jednom commitu evidenci, koncept, citace a architekturu' {
    $p = New-ProjektObeRole 'h7'
    $r = Invoke-Vlastnictvi $p @('-Cesty', 'dev/evidence/req/rozpracovano/REQ-00001-x.md', 'dev/evidence/INDEX.md',
        'dev/evidence/bug/rozpracovano/BUG-00001-y.md', 'dev/evidence/spec/odlozeno/SPEC-00002/priloha.png', 'koncept/01-cile.md', 'koncept/citace/C-001.md',
        'ARCHITEKTURA.md', 'dev/agent-architekt.md', 'dev/zadani/Z-001-x.md')
    Assert-True ($r.Kod -eq 0) "Běžný commit ARCH zablokován: $($r.Vystup)"
}

Test-Scenar '1.0.0 — dev/pozadavky/ a dev/chyby/ už nejsou evidence ARCH (migrace je převedla)' {
    $p = New-ProjektObeRole 'h8'
    $r = Invoke-Vlastnictvi $p @('-Cesty', 'dev/evidence/req/rozpracovano/REQ-00001-x.md', 'dev/pozadavky/rozpracovano/P-001-x.md')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'dev/pozadavky/') "Stará evidence se pořád počítá k ARCH: $($r.Vystup)"
}

Test-Scenar '57 C — dev/revize/.gitignore vlastní ARCH, ostatní dev/revize/ revizor' {
    $p = New-ProjektObeRole 'h9'
    $skript = Join-Path $p 'tools/check-vlastnictvi.ps1'
    $vystup = & pwsh -NoProfile -Command "& '$skript' -Show -Cesty 'dev/revize/.gitignore','dev/revize/R-001-x.md'; exit `$LASTEXITCODE" 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "check-vlastnictvi -Show selhal: $vystup"
    Assert-True ($vystup -match '(?m)^arch\s+dev/revize/\.gitignore\s') "dev/revize/.gitignore nemá vlastníka arch: $vystup"
    Assert-True ($vystup -match '(?m)^rev\s+dev/revize/R-001-x\.md\s') "Záznam revize přestal patřit revizorovi: $vystup"
    $r = Invoke-Vlastnictvi $p @('-Cesty', 'dev/revize/.gitignore', 'dev/agent-architekt.md')
    Assert-True ($r.Kod -eq 0) "ARCH nesmí commitnout svá pravidla ignorování revizí se statusem: $($r.Vystup)"
}

Test-Scenar 'R-004 N3 — -Update s novým dev/revize/.gitignore doporučí dva commity a oba projdou hookem' {
    $p = New-ProjektObeRole 'h10'
    & git -C $p config user.email t@t
    & git -C $p config user.name T
    $null = & pwsh -NoProfile -File (Join-Path $p 'tools/install-hooks.ps1') 2>&1
    # Projekt bez .gitignore revizí a s chybějícím generovaným souborem: -Update založí obojí.
    $null = & git -C $p rm -q -- dev/revize/.gitignore tools/get-otazky.ps1 2>&1
    $null = & git -C $p commit -q --no-verify -m 'starsi stav' 2>&1
    $v = & pwsh -NoProfile -File $installer -Target $p -Update 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "-Update selhal: $v"
    $radky = @($v -split "`r?`n" | Where-Object { $_ -match '^\s*git add ' })
    Assert-True ($radky.Count -eq 2) "-Update nedoporučil dva commity: $v"
    Assert-True ($radky[1] -match 'git -c rbad\.role=arch commit -m .* -- dev/revize/\.gitignore\s*$' -and $radky[0] -notmatch 'dev/revize/\.gitignore') "Doporučené commity nedělí .gitignore od generovaných souborů: $($radky -join ' / ')"
    foreach ($radek in $radky) {
        $o = & pwsh -NoProfile -Command "Set-Location -LiteralPath '$p'; $($radek.Trim()); exit `$LASTEXITCODE" 2>&1 | Out-String
        Assert-True ($LASTEXITCODE -eq 0) "Doporučený commit neprošel hookem: $($radek.Trim()) → $o"
    }
    $zbyva = (& git -C $p status --porcelain -- dev/revize/.gitignore tools/get-otazky.ps1 dev/.rbad.json | Out-String).Trim()
    Assert-True ($zbyva -eq '') "Po doporučených commitech zůstaly změny: $zbyva"
}

Test-Scenar '32 — stage míchající ARCH a DEV se odmítne i bez známé role' {
    $p = New-ProjektObeRole 'h2'
    $r = Invoke-Vlastnictvi $p @('-Cesty', 'src/app.cs', 'koncept/01-cile.md')
    Assert-True ($r.Kod -ne 0) 'Smíšená stage prošla.'
    Assert-True ($r.Vystup -match 'míchá') "Chybí vysvětlení: $($r.Vystup)"
}

Test-Scenar '32 — DEV smí v jednom commitu kód, build i stav svého tasku' {
    $p = New-ProjektObeRole 'h3'
    $r = Invoke-Vlastnictvi $p @('-Cesty', 'src/app.cs', 'package.json', 'CHANGELOG.md',
        'dev/zadani/Z-001-x.md', 'dev/zadani/README.md', 'dev/zadani/FRONTA.md', 'dev/SPRINTY.md',
        'dev/sprinty/sprint-001-x.md', 'dev/changelog/nevydano/sprint-001.md')
    Assert-True ($r.Kod -eq 0) "Běžný commit DEV zablokován: $($r.Vystup)"
}

Test-Scenar '32 — commit jen z generovaných souborů projde, smíšený s kódem ne' {
    $p = New-ProjektObeRole 'h4'
    $r = Invoke-Vlastnictvi $p @('-Cesty', 'AGENTS.md', 'tools/check-dev.ps1', 'dev/.rbad.json', 'tools/new-zaznam.ps1',
        'tools/get-otazky.ps1', 'tools/new-revize.ps1', 'dev/evidence/README.md', 'dev/evidence/sablony/req.md')
    Assert-True ($r.Kod -eq 0) "Přegenerování zablokováno: $($r.Vystup)"
    $r = Invoke-Vlastnictvi $p @('-Cesty', 'AGENTS.md', 'src/app.cs')
    Assert-True ($r.Kod -ne 0) 'Generovaný soubor smíchaný s kódem prošel.'
}

Test-Scenar '32 — výslovná role přes git -c chytí zápis DEV do statusu ARCH' {
    $p = New-ProjektObeRole 'h5'
    $null = & pwsh -NoProfile -File (Join-Path $p 'tools/install-hooks.ps1') 2>&1
    & git -C $p add -A
    & git -C $p -c user.email=t@t -c user.name=T commit -q --no-verify -m init 2>&1 | Out-Null

    [IO.File]::AppendAllText((Join-Path $p 'dev/agent-architekt-RL.md'), "`nzmena`n")
    & git -C $p add dev/agent-architekt-RL.md
    # Bez role je to čistý commit jednoho vlastníka (ARCH), takže projde...
    # ...ale DEV, který se výslovně ohlásí, do statusu ARCH psát nesmí.
    $vystup = & git -C $p -c rbad.role=dev -c user.email=t@t -c user.name=T commit -q -m x 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -ne 0) "Hook s rbad.role=dev pustil zápis do statusu ARCH: $vystup"
    Assert-True ($vystup -match 'vlastní ARCH') "Chybí vysvětlení: $vystup"
}

Test-Scenar '32 — hook v gitu: smíšený commit zastaví, čistý pustí' {
    $p = New-ProjektObeRole 'h6'
    $null = & pwsh -NoProfile -File (Join-Path $p 'tools/install-hooks.ps1') 2>&1
    & git -C $p add -A
    & git -C $p -c user.email=t@t -c user.name=T commit -q --no-verify -m init 2>&1 | Out-Null

    New-Item -ItemType Directory -Path (Join-Path $p 'src') -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $p 'src/app.cs'), "x`n")
    [IO.File]::AppendAllText((Join-Path $p 'koncept/01-cile.md'), "`ncizi prace`n")
    & git -C $p add src/app.cs koncept/01-cile.md
    $null = & git -C $p -c user.email=t@t -c user.name=T commit -q -m smiseny 2>&1
    Assert-True ($LASTEXITCODE -ne 0) 'Hook smíšený commit pustil.'

    $null = & git -C $p -c user.email=t@t -c user.name=T commit -q -m jen-kod -- src/app.cs 2>&1
    Assert-True ($LASTEXITCODE -eq 0) 'Commit jen vlastních cest přes -- neprošel.'
    $zbyva = @(& git -C $p diff --cached --name-only)
    Assert-True ($zbyva -contains 'koncept/01-cile.md') 'Cizí změna ze stage zmizela.'
}

# --- shrnutí --------------------------------------------------------------
Remove-Item -LiteralPath $koren -Recurse -Force -ErrorAction SilentlyContinue

$selhalo = @($vysledky | Where-Object { -not $_.Ok })
Write-Host ''
if ($selhalo.Count -eq 0) {
    Write-Host "Role a souběh: $($vysledky.Count) scénářů, všechny prošly." -ForegroundColor Green
    exit 0
}
Write-Host "Selhalo $($selhalo.Count) z $($vysledky.Count) scénářů." -ForegroundColor Red
exit 1
