<#
.SYNOPSIS
Testy držení rolí (F04) a serializace procesních zápisů (A01).

.DESCRIPTION
Souběh se testuje skutečným paralelním během, ne náhodou: startuje se osm procesů naráz
a kontroluje se výsledný stav souboru. Proti verzi bez zámku tenhle scénář spolehlivě
ztrácel zápisy, takže není jen teoretický.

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

# --- F04 ------------------------------------------------------------------
Test-Scenar 'F04 — cizí session nemůže roli uvolnit bez identity' {
    $p = New-Projekt 'f04a'
    $c = Join-Path $p 'tools/claim-role.ps1'
    $status = Join-Path $p 'dev/agent-vyvojar.md'

    $r = Invoke-Nastroj $c @('-Role', 'dev', '-Session', 'A', '-SessionId', 'sess-A')
    Assert-True ($r.Kod -eq 0) "Obsazení role selhalo: $($r.Vystup)"

    $r = Invoke-Nastroj $c @('-Role', 'dev', '-Release')
    Assert-True ($r.Kod -ne 0) 'Uvolnění bez identity mělo být odmítnuto.'
    Assert-True ((Get-PoleStatusu $status 'Drží roli') -eq 'A') 'Role se přesto uvolnila.'
}

Test-Scenar 'F04 — držitel uvolní roli svým tokenem' {
    $p = New-Projekt 'f04b'
    $c = Join-Path $p 'tools/claim-role.ps1'
    $status = Join-Path $p 'dev/agent-vyvojar.md'

    $null = Invoke-Nastroj $c @('-Role', 'dev', '-Session', 'A', '-SessionId', 'sess-A')
    $token = Get-PoleStatusu $status 'Token'
    Assert-True ($token -match '^[a-z0-9]{12}$') "Token se nezapsal: '$token'"

    $r = Invoke-Nastroj $c @('-Role', 'dev', '-Release', '-Token', $token)
    Assert-True ($r.Kod -eq 0) "Uvolnění držitelem selhalo: $($r.Vystup)"
    Assert-True ((Get-PoleStatusu $status 'Drží roli') -match 'volné') 'Role nezůstala volná.'
    Assert-True ((Get-PoleStatusu $status 'Token') -eq '–') 'Token se nevyprázdnil.'
}

Test-Scenar 'F04 — vynucené převzetí vyrobí nový token a zapíše historii' {
    $p = New-Projekt 'f04c'
    $c = Join-Path $p 'tools/claim-role.ps1'
    $status = Join-Path $p 'dev/agent-vyvojar.md'

    $null = Invoke-Nastroj $c @('-Role', 'dev', '-Session', 'A', '-SessionId', 'sess-A')
    $tokenA = Get-PoleStatusu $status 'Token'

    $r = Invoke-Nastroj $c @('-Role', 'dev', '-Session', 'B', '-SessionId', 'sess-B', '-Force')
    Assert-True ($r.Kod -eq 0) "Vynucené převzetí selhalo: $($r.Vystup)"
    $tokenB = Get-PoleStatusu $status 'Token'
    Assert-True ($tokenB -ne $tokenA) 'Převzetí nevyrobilo nový token.'
    Assert-True ([IO.File]::ReadAllText($status) -match 'Historie držení') 'Chybí historie držení.'

    # Starý držitel už nesmí nic.
    $r = Invoke-Nastroj $c @('-Role', 'dev', '-Release', '-Token', $tokenA)
    Assert-True ($r.Kod -ne 0) 'Starý token po převzetí pořád platil.'
}

Test-Scenar 'F04 — dvě session se stejným jménem se rozliší podle SessionId' {
    $p = New-Projekt 'f04d'
    $c = Join-Path $p 'tools/claim-role.ps1'

    $null = Invoke-Nastroj $c @('-Role', 'dev', '-Session', 'Symbolon DEV', '-Model', 'Test', '-SessionId', 'sess-1')
    $r = Invoke-Nastroj $c @('-Role', 'dev', '-Session', 'Symbolon DEV', '-Model', 'Test', '-SessionId', 'sess-2')
    Assert-True ($r.Kod -ne 0) 'Druhá session se stejným jménem roli převzala bez -Force.'
}

Test-Scenar 'F04 — změna modelu téže session není nový držitel' {
    $p = New-Projekt 'f04e'
    $c = Join-Path $p 'tools/claim-role.ps1'
    $status = Join-Path $p 'dev/agent-vyvojar.md'

    $null = Invoke-Nastroj $c @('-Role', 'dev', '-Session', 'A', '-Model', 'Model 1', '-SessionId', 'sess-A')
    $token = Get-PoleStatusu $status 'Token'
    $r = Invoke-Nastroj $c @('-Role', 'dev', '-Session', 'A', '-Model', 'Model 2', '-SessionId', 'sess-A', '-Token', $token)
    Assert-True ($r.Kod -eq 0) "Oživení po změně modelu selhalo: $($r.Vystup)"
    Assert-True ((Get-PoleStatusu $status 'Token') -eq $token) 'Oživení zbytečně vyrobilo nový token.'
}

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

    $soubor = Join-Path $p 'koncept/citace-autora.md'
    $cisla = @([regex]::Matches([IO.File]::ReadAllText($soubor), '(?m)^(\d+)\. >') |
        ForEach-Object { [int] $_.Groups[1].Value })
    Assert-True ($cisla.Count -eq 8) "V souboru je $($cisla.Count) citací místo 8 — zápisy se ztratily."
    Assert-True (($cisla | Sort-Object -Unique).Count -eq 8) 'Čísla citací se opakují.'
}

Test-Scenar 'A01 — souběžné zakládání sprintů nerozbije index' {
    $p = New-Projekt 'a01b' -Git
    $skript = Join-Path $p 'tools/new-sprint.ps1'

    $joby = 1..4 | ForEach-Object {
        Start-Job -ScriptBlock {
            param($s, $i)
            & pwsh -NoProfile -File $s -Title "Soubezny $i" -Scope "BACKLOG $i" -Assignment 'test' 2>&1 | Out-String
        } -ArgumentList $skript, $_
    }
    $null = $joby | Wait-Job
    $null = $joby | Receive-Job
    $joby | Remove-Job

    # Pravidlo je jeden otevřený sprint, takže uspět smí právě jeden.
    $index = [IO.File]::ReadAllText((Join-Path $p 'dev/SPRINTY.md'))
    $radky = @([regex]::Matches($index, '(?m)^\|\s*(\d{3})\s*\|'))
    Assert-True ($radky.Count -le 1) "V indexu je $($radky.Count) sprintů; souběh prošel víckrát."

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
    $p = New-Projekt $Jmeno -Git
    $c = Join-Path $p 'tools/claim-role.ps1'
    $null = & pwsh -NoProfile -File $c -Role arch -Session A -SessionId a 2>&1
    $null = & pwsh -NoProfile -File $c -Role dev -Session D -SessionId d 2>&1
    return $p
}

Test-Scenar '32 — hook nepadá, když drží roli obě session' {
    $p = New-ProjektObeRole 'h1'
    $r = Invoke-Vlastnictvi $p @('-Cesty', 'src/app.cs')
    Assert-True ($r.Kod -eq 0) "Hook s oběma rolemi selhal: $($r.Vystup)"
    Assert-True ($r.Vystup -notmatch 'platná hodnota') 'Pořád padá na ValidateSet.'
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
        'dev/zadani/Z-001-x.md', 'dev/zadani/README.md', 'dev/zadani/FRONTA.md', 'dev/SPRINTY.md')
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
