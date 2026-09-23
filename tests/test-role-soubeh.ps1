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
param([string] $Verze)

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

$koren = Join-Path ([IO.Path]::GetTempPath()) ('rbad-role-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $koren -Force | Out-Null

$vysledky = [Collections.Generic.List[hashtable]]::new()

function Test-Scenar {
    param([string] $Nazev, [scriptblock] $Telo)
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
    if ($Git) { & git -C $p init -q }
    $null = & pwsh -NoProfile -File $installer -Target $p -Popis 'test' 2>&1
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
    Assert-True (@([regex]::Matches($index, '\(C-\d{3}\.md\)')).Count -eq 8) 'Přehled citací nemá všech osm řádků.'
}

Test-Scenar 'A01 — osm souběžných požadavků dostane osm různých čísel' {
    $p = New-Projekt 'a01p'
    $skript = Join-Path $p 'tools/new-polozka.ps1'
    $joby = 1..8 | ForEach-Object {
        Start-Job -ScriptBlock {
            param($s, $i)
            & pwsh -NoProfile -File $s -Druh pozadavek -Nazev "Soubezny pozadavek $i" 2>&1 | Out-String
        } -ArgumentList $skript, $_
    }
    $null = $joby | Wait-Job
    $null = $joby | Receive-Job
    $joby | Remove-Job

    $soubory = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev/pozadavky/rozpracovano') -Filter 'P-*.md' -File)
    Assert-True ($soubory.Count -eq 8) "Požadavků je $($soubory.Count) místo 8."
    $cisla = @($soubory | ForEach-Object { ($_.Name -replace '^P-(\d+)-.*$', '$1') } | Sort-Object -Unique)
    Assert-True ($cisla.Count -eq 8) 'Čísla požadavků se opakují.'
    $r = Invoke-Nastroj (Join-Path $p 'tools/check-dev.ps1') @('-Strict')
    Assert-True ($r.Kod -eq 0) "check-dev po souběhu hlásí problém (přehled?): $($r.Vystup)"
}

Test-Scenar 'A01 — souběžné zakládání sprintů nerozbije index' {
    $p = New-Projekt 'a01b' -Git
    foreach ($i in 1..4) {
        $obsah = "# Z-00$i — zadani $i`n`n| | |`n|---|---|`n| **Stav** | čeká |`n| **Revize** | 1 |`n| **Výsledek** | – |`n"
        [IO.File]::WriteAllText((Join-Path $p "dev/zadani/Z-00$i-zadani.md"), $obsah, [Text.UTF8Encoding]::new($false))
    }
    $null = Invoke-Nastroj (Join-Path $p 'tools/sync-zadani.ps1') @()
    $skript = Join-Path $p 'tools/new-sprint.ps1'

    $joby = 1..4 | ForEach-Object {
        Start-Job -ScriptBlock {
            param($s, $i)
            & pwsh -NoProfile -File $s -Title "Soubezny $i" -Cil "Cil $i." -Scope "Z-00$i" 2>&1 | Out-String
        } -ArgumentList $skript, $_
    }
    $null = $joby | Wait-Job
    $null = $joby | Receive-Job
    $joby | Remove-Job

    # Pravidlo je jeden otevřený sprint, takže uspět smí právě jeden.
    $index = [IO.File]::ReadAllText((Join-Path $p 'dev/SPRINTY.md'))
    $radky = @([regex]::Matches($index, '(?m)^\|\s*(\d{3})\s*\|'))
    Assert-True ($radky.Count -eq 1) "V indexu je $($radky.Count) sprintů; uspět měl právě jeden."

    $zaznamy = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-*.md' -File)
    Assert-True ($zaznamy.Count -eq $radky.Count) `
        "Záznamů je $($zaznamy.Count), řádků v indexu $($radky.Count) — index a soubory se rozešly."

    $r = Invoke-Nastroj (Join-Path $p 'tools/check-dev.ps1') @()
    Assert-True ($r.Kod -eq 0) "check-dev po souběhu hlásí chyby: $($r.Vystup)"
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
    $r = Invoke-Vlastnictvi $p @('-Cesty', 'dev/pozadavky/rozpracovano/P-001-x.md', 'dev/pozadavky/INDEX.md',
        'dev/chyby/rozpracovano/B-001-y.md', 'koncept/01-cile.md', 'koncept/citace/C-001.md',
        'ARCHITEKTURA.md', 'dev/agent-architekt.md', 'dev/zadani/Z-001-x.md')
    Assert-True ($r.Kod -eq 0) "Běžný commit ARCH zablokován: $($r.Vystup)"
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
    $r = Invoke-Vlastnictvi $p @('-Cesty', 'AGENTS.md', 'tools/check-dev.ps1', 'dev/.rbad.json')
    Assert-True ($r.Kod -eq 0) "Přegenerování zablokováno: $($r.Vystup)"
    $r = Invoke-Vlastnictvi $p @('-Cesty', 'AGENTS.md', 'src/app.cs')
    Assert-True ($r.Kod -ne 0) 'Generovaný soubor smíchaný s kódem prošel.'
}

Test-Scenar '32 — výslovná role přes git -c chytí zápis DEV do statusu ARCH' {
    $p = New-ProjektObeRole 'h5'
    $null = & pwsh -NoProfile -File (Join-Path $p 'tools/install-hooks.ps1') 2>&1
    & git -C $p add -A
    & git -C $p -c user.email=t@t -c user.name=T commit -q --no-verify -m init 2>&1 | Out-Null

    [IO.File]::AppendAllText((Join-Path $p 'dev/agent-architekt.md'), "`nzmena`n")
    & git -C $p add dev/agent-architekt.md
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
