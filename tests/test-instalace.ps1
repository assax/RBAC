<#
.SYNOPSIS
Regresní sada instalátoru RBAD: scénáře z vlny 1 (nálezy F01-F03).

.DESCRIPTION
Běží v dočasných projektech mimo repozitář a ověřuje výsledný stav souborů, ne jen
návratový kód. Zdrojové skripty frameworku se neupravují.

.EXAMPLE
pwsh -NoProfile -File .\tests\test-instalace.ps1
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
if (-not (Test-Path -LiteralPath $installer -PathType Leaf)) { throw "Chybí instalátor: $installer" }

$koren = Join-Path ([IO.Path]::GetTempPath()) ('rbad-test-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $koren -Force | Out-Null

$vysledky = [Collections.Generic.List[hashtable]]::new()

function Test-Scenar {
    param([string] $Nazev, [scriptblock] $Telo)
    try {
        & $Telo
        $vysledky.Add(@{ Nazev = $Nazev; Ok = $true; Zprava = '' })
        Write-Host ('  [ok]    {0}' -f $Nazev) -ForegroundColor Green
    }
    catch {
        $vysledky.Add(@{ Nazev = $Nazev; Ok = $false; Zprava = $_.Exception.Message })
        Write-Host ('  [CHYBA] {0}' -f $Nazev) -ForegroundColor Red
        Write-Host ('          {0}' -f $_.Exception.Message)
    }
}

function Assert-True {
    param([bool] $Podminka, [string] $Zprava)
    if (-not $Podminka) { throw $Zprava }
}

function New-Projekt {
    param([string] $Jmeno)
    $p = Join-Path $koren $Jmeno
    New-Item -ItemType Directory -Path $p -Force | Out-Null
    return $p
}

function Invoke-Instalator {
    # Spouští se v podprocesu, aby exit uvnitř instalátoru neshodil testovací běh.
    param([string[]] $Argumenty)
    $vystup = & pwsh -NoProfile -File $installer @Argumenty 2>&1 | Out-String
    return [pscustomobject]@{ Kod = $LASTEXITCODE; Vystup = $vystup }
}

function Get-Otisky {
    param([string] $Cesta)
    $mapa = @{}
    foreach ($f in Get-ChildItem -LiteralPath $Cesta -Recurse -File -Force) {
        $mapa[$f.FullName] = (Get-FileHash -LiteralPath $f.FullName).Hash
    }
    return $mapa
}

function Assert-BezZbytku {
    param([string] $Cesta)
    $zbytky = @(Get-ChildItem -LiteralPath $Cesta -Recurse -File -Force |
        Where-Object { $_.Name -match '\.rbad-(tmp|bak)$' -or $_.Name -eq '.rbad-journal.json' })
    if ($zbytky.Count -gt 0) {
        throw "Zůstaly zbytky transakce: $(($zbytky | Select-Object -ExpandProperty Name) -join ', ')"
    }
}

function Initialize-Git {
    param([string] $Cesta)
    & git -C $Cesta init -q
    & git -C $Cesta add -A
    & git -C $Cesta -c user.email=t@t -c user.name=T commit -q -m init 2>&1 | Out-Null
}

Write-Host "Regresní sada instalátoru — $Verze"
Write-Host "Dočasný prostor: $koren"
Write-Host ''

# --- F01 ------------------------------------------------------------------
Test-Scenar 'F01 — čistá instalace založí všechny soubory konceptu' {
    $p = New-Projekt 'f01'
    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    Assert-True ($r.Kod -eq 0) "Instalace skončila kódem $($r.Kod)."
    $ocekavane = @('01-cile.md', 'README.md', 'otevrene-otazky.md')
    $skutecne = @(Get-ChildItem -LiteralPath (Join-Path $p 'koncept') -File | Select-Object -Expand Name | Sort-Object)
    Assert-True ((($ocekavane | Sort-Object) -join ',') -eq ($skutecne -join ',')) `
        "Koncept má '$($skutecne -join ', ')', čekalo se '$(($ocekavane | Sort-Object) -join ', ')'."
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'koncept/citace/INDEX.md') -PathType Leaf) 'Chybí složka citací.'
    foreach ($druh in @('pozadavky', 'chyby')) {
        foreach ($st in @('rozpracovano', 'realizovano', 'odlozeno', 'zamitnuto')) {
            Assert-True (Test-Path -LiteralPath (Join-Path $p "dev/$druh/$st") -PathType Container) "Chybí dev/$druh/$st/."
        }
        Assert-True (Test-Path -LiteralPath (Join-Path $p "dev/$druh/INDEX.md") -PathType Leaf) "Chybí dev/$druh/INDEX.md."
    }
    foreach ($f in @('.claude/agents/rbad-dev.md', '.claude/agents/rbad-rev.md')) {
        $t = [IO.File]::ReadAllText((Join-Path $p $f))
        Assert-True ($t -match '(?m)^model: \S+' -and $t -notmatch '\{\{') "$f nemá model, nebo má nevyplněný symbol."
    }
    $r2 = & pwsh -NoProfile -File (Join-Path $p 'tools/check-dev.ps1') -Strict 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "check-dev -Strict po čisté instalaci: $r2"
    Assert-BezZbytku $p
}

Test-Scenar 'F01 — neprázdný koncept se nerozšíří o šablonu' {
    $p = New-Projekt 'f01b'
    New-Item -ItemType Directory -Path (Join-Path $p 'koncept') -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $p 'koncept/vlastni.md') -Value 'moje' -NoNewline
    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    Assert-True ($r.Kod -eq 0) "Instalace skončila kódem $($r.Kod)."
    $skutecne = @(Get-ChildItem -LiteralPath (Join-Path $p 'koncept') -File | Select-Object -Expand Name)
    Assert-True ($skutecne.Count -eq 1 -and $skutecne[0] -eq 'vlastni.md') `
        "Do neprázdného konceptu se zapsalo: $($skutecne -join ', ')."
}

Test-Scenar 'F01 — nástroj citací po čisté instalaci funguje' {
    $p = New-Projekt 'f01c'
    $null = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    $vystup = & pwsh -NoProfile -File (Join-Path $p 'tools/new-citace.ps1') -Text 'zkouska' 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "new-citace.ps1 skončil kódem ${LASTEXITCODE}: $vystup"
}

# --- F03 ------------------------------------------------------------------
Test-Scenar 'F03 — junction uvnitř cíle se odmítne před zápisem' {
    $p = New-Projekt 'f03'
    $venku = New-Projekt 'f03-outside'
    New-Item -ItemType Junction -Path (Join-Path $p 'dev') -Target $venku | Out-Null
    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    Assert-True ($r.Kod -ne 0) 'Instalace přes junction měla selhat.'
    Assert-True (@(Get-ChildItem -LiteralPath $venku -Recurse -Force).Count -eq 0) `
        'Mimo cíl se něco zapsalo.'
    Assert-True (@(Get-ChildItem -LiteralPath $p -Force | Where-Object Name -ne 'dev').Count -eq 0) `
        'V cíli se něco zapsalo, přestože měl běh skončit před zápisem.'
}

Test-Scenar 'F03 — koncept mimo cíl se odmítne' {
    $p = New-Projekt 'f03b'
    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'test', '-Koncept', '..\escaped')
    Assert-True ($r.Kod -ne 0) 'Koncept mimo cíl měl být odmítnut.'
}

# --- F02 ------------------------------------------------------------------
Test-Scenar 'F02 — selhání zápisu vrátí projekt do původního stavu' {
    $p = New-Projekt 'f02'
    $null = Invoke-Instalator @('-Target', $p, '-Popis', 'puvodni')
    $pred = Get-Otisky $p

    $zamek = [IO.File]::Open((Join-Path $p 'tools/check-dev.ps1'), 'Open', 'Read', 'Read')
    try { $r = Invoke-Instalator @('-Target', $p, '-Update', '-Popis', 'ZMENENO PADLYM UPDATEM') }
    finally { $zamek.Dispose() }

    Assert-True ($r.Kod -ne 0) 'Update s uzamčeným souborem měl selhat.'
    $po = Get-Otisky $p
    $zmenene = @($pred.Keys | Where-Object { $po[$_] -ne $pred[$_] })
    $nove = @($po.Keys | Where-Object { -not $pred.ContainsKey($_) })
    Assert-True ($zmenene.Count -eq 0) "Po obnově se liší: $(($zmenene | Split-Path -Leaf) -join ', ')."
    Assert-True ($nove.Count -eq 0) "Po obnově přibylo: $(($nove | Split-Path -Leaf) -join ', ')."
    Assert-BezZbytku $p
}

Test-Scenar 'F02 — opakování po selhání nepotřebuje -Force' {
    $p = New-Projekt 'f02b'
    $null = Invoke-Instalator @('-Target', $p, '-Popis', 'puvodni')
    $zamek = [IO.File]::Open((Join-Path $p 'tools/check-dev.ps1'), 'Open', 'Read', 'Read')
    try { $null = Invoke-Instalator @('-Target', $p, '-Update', '-Popis', 'padlo') }
    finally { $zamek.Dispose() }

    $r = Invoke-Instalator @('-Target', $p, '-Update', '-Popis', 'druhy pokus')
    Assert-True ($r.Kod -eq 0) "Opakovaný update skončil kódem $($r.Kod): $($r.Vystup)"
    Assert-True ($r.Vystup -notmatch 'rozešly') 'Opakování označilo vlastní zápis za ruční změnu.'
    $agents = Get-Content -LiteralPath (Join-Path $p 'AGENTS.md') -Raw
    Assert-True ($agents -match 'druhy pokus') 'Nová hodnota se nezapsala.'
    Assert-BezZbytku $p
}

Test-Scenar 'F02 — přerušená operace se dokončí obnovou při dalším běhu' {
    $p = New-Projekt 'f02c'
    $null = Invoke-Instalator @('-Target', $p, '-Popis', 'puvodni')
    $pred = Get-Otisky $p

    # Simulace pádu uprostřed: soubor má novou podobu, původní leží v .rbad-bak
    # a žurnál o tom ví. Přesně stav, který zanechá zabitý proces.
    $cil = Join-Path $p 'AGENTS.md'
    Copy-Item -LiteralPath $cil -Destination "$cil.rbad-bak"
    Set-Content -LiteralPath $cil -Value 'ROZBITY MEZISTAV' -NoNewline
    $zurnal = @{
        operace  = 'update'
        verze    = '0.0.0'
        zahajeno = (Get-Date).ToString('s')
        polozky  = @(@{ cesta = $cil; existoval = $true })
    }
    Set-Content -LiteralPath (Join-Path $p 'dev/.rbad-journal.json') -Value ($zurnal | ConvertTo-Json -Depth 5)

    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Běh po přerušení skončil kódem $($r.Kod): $($r.Vystup)"
    Assert-True ($r.Vystup -match 'přerušen') 'Běh neohlásil, že našel přerušenou operaci.'
    $po = Get-Otisky $p
    $zmenene = @($pred.Keys | Where-Object { $po[$_] -ne $pred[$_] })
    Assert-True ($zmenene.Count -eq 0) "Po obnově se liší: $(($zmenene | Split-Path -Leaf) -join ', ')."
    Assert-BezZbytku $p
}

# --- F06: konfigurace cest ------------------------------------------------
Test-Scenar 'F06 — koncept jako jediný soubor: evidence vznikne vedle něj' {
    $p = New-Projekt 'f06a'
    [IO.File]::WriteAllText((Join-Path $p 'SPEC.md'), "# Spec`n", [Text.UTF8Encoding]::new($false))
    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'test', '-Koncept', 'SPEC.md')
    Assert-True ($r.Kod -eq 0) "Instalace s konceptem v souboru selhala: $($r.Vystup)"
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'citace') -PathType Container) `
        'Evidence citací nevznikla vedle konceptu.'
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'otevrene-otazky.md') -PathType Leaf) `
        'Evidence otázek nevznikla vedle konceptu.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $p 'SPEC.md/citace'))) `
        'Něco se pokusilo vnořit do souboru.'

    $vystup = & pwsh -NoProfile -File (Join-Path $p 'tools/new-citace.ps1') -Text 'zkouska' 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "new-citace s konceptem v souboru selhal: $vystup"
}

Test-Scenar 'F06 — vlastní architektura se propíše do všech odkazů' {
    $p = New-Projekt 'f06b'
    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'test', '-Architektura', 'architecture')
    Assert-True ($r.Kod -eq 0) "Instalace selhala: $($r.Vystup)"
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'architecture')) 'Zdroj architektury nevznikl.'
    foreach ($f in @('dev/README.md', 'koncept/README.md')) {
        $cesta = Join-Path $p $f
        if (-not (Test-Path -LiteralPath $cesta -PathType Leaf)) { continue }
        $text = [IO.File]::ReadAllText($cesta)
        Assert-True ($text -notmatch 'ARCHITEKTURA\.md') "$f pořád odkazuje na ARCHITEKTURA.md."
    }
}

Test-Scenar 'F06 — vypnutá evidence citací nenainstaluje ani nástroj' {
    $p = New-Projekt 'f06c'
    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'test', '-Citace', 'vypnuto')
    Assert-True ($r.Kod -eq 0) "Instalace s vypnutými citacemi selhala: $($r.Vystup)"
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $p 'tools/new-citace.ps1'))) `
        'Nástroj citací se nainstaloval, přestože evidence je vypnutá.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $p 'koncept/citace'))) `
        'Evidence citací vznikla, přestože je vypnutá.'
}

Test-Scenar 'F06 — evidence uvnitř konceptu-souboru se odmítne' {
    $p = New-Projekt 'f06d'
    [IO.File]::WriteAllText((Join-Path $p 'SPEC.md'), "# Spec`n", [Text.UTF8Encoding]::new($false))
    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'test', '-Koncept', 'SPEC.md', '-Citace', 'SPEC.md/citace.md')
    Assert-True ($r.Kod -ne 0) 'Cesta dovnitř souboru prošla.'
}

# --- F08: procesní hlavičky seedu -----------------------------------------
# Řízenou hlavičku má od 1.0.0 CHANGELOG.md (a FRONTA.md); BACKLOG.md a BUGS.md zanikly.
Test-Scenar 'F08 — změna procesního pravidla dorazí do založeného projektu' {
    $p = New-Projekt 'f08a'
    $null = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    $cl = Join-Path $p 'CHANGELOG.md'
    [IO.File]::AppendAllText($cl, "- moje polozka`n")

    $seed = Join-Path $repo "$Verze/seed/CHANGELOG.md"
    $puvodni = [IO.File]::ReadAllText($seed)
    try {
        [IO.File]::WriteAllText($seed, $puvodni.Replace('Česky.', 'Česky. ZKOUŠKA F08.'), [Text.UTF8Encoding]::new($false))
        $r = Invoke-Instalator @('-Target', $p, '-Update')
        Assert-True ($r.Kod -eq 0) "Update selhal: $($r.Vystup)"
    }
    finally {
        [IO.File]::WriteAllText($seed, $puvodni, [Text.UTF8Encoding]::new($false))
    }

    $text = [IO.File]::ReadAllText($cl)
    Assert-True ($text -match 'ZKOUŠKA F08') 'Nové pravidlo do projektu nedorazilo.'
    Assert-True ($text -match 'moje polozka') 'Update smazal projektová data.'
}

Test-Scenar 'F08 — ručně změněná hlavička zastaví update místo přepsání' {
    $p = New-Projekt 'f08b'
    $null = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    $cl = Join-Path $p 'CHANGELOG.md'
    $text = [IO.File]::ReadAllText($cl)
    [IO.File]::WriteAllText($cl, $text.Replace('Česky.', 'Anglicky.'), [Text.UTF8Encoding]::new($false))

    $seed = Join-Path $repo "$Verze/seed/CHANGELOG.md"
    $puvodni = [IO.File]::ReadAllText($seed)
    try {
        [IO.File]::WriteAllText($seed, $puvodni.Replace('Česky.', 'Česky. ZKOUŠKA F08B.'), [Text.UTF8Encoding]::new($false))
        $r = Invoke-Instalator @('-Target', $p, '-Update')
        Assert-True ($r.Kod -ne 0) 'Ručně změněná hlavička se přepsala bez varování.'
        Assert-True ($r.Vystup -match 'ručně změněna') "Chybí vysvětlení: $($r.Vystup)"
    }
    finally {
        [IO.File]::WriteAllText($seed, $puvodni, [Text.UTF8Encoding]::new($false))
    }
    Assert-True ([IO.File]::ReadAllText($cl) -match 'Anglicky\.') 'Projektová úprava se přesto přepsala.'
}

Test-Scenar 'F08 — soubor bez značky se jen vypíše, nepřepisuje se' {
    $p = New-Projekt 'f08c'
    $null = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    $cl = Join-Path $p 'CHANGELOG.md'
    $text = [IO.File]::ReadAllText($cl)
    $bezZnacky = ($text -split "`n" | Where-Object { $_ -notmatch 'RBAD:PROJEKTOVA-CAST' }) -join "`n"
    [IO.File]::WriteAllText($cl, $bezZnacky, [Text.UTF8Encoding]::new($false))

    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Update selhal: $($r.Vystup)"
    Assert-True ($r.Vystup -match 'značku projektové části') "Chybí upozornění: $($r.Vystup)"
    Assert-True ([IO.File]::ReadAllText($cl) -eq $bezZnacky) 'Soubor bez značky se přepsal.'
}

# --- A05: adopce existujícího projektu ------------------------------------
Test-Scenar 'A05 — -Force zachová původní AGENTS.md místo zahození' {
    $p = New-Projekt 'a05a'
    $puvodni = "# Pokyny projektu`n`nTohle si napsal projekt sam a nechce o to prijit.`n"
    [IO.File]::WriteAllText((Join-Path $p 'AGENTS.md'), $puvodni, [Text.UTF8Encoding]::new($false))

    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'test', '-Force')
    Assert-True ($r.Kod -eq 0) "Adopce selhala: $($r.Vystup)"
    $text = [IO.File]::ReadAllText((Join-Path $p 'AGENTS.md'))
    Assert-True ($text -match 'nechce o to prijit') 'Původní obsah AGENTS.md se ztratil.'
    Assert-True ($text -match 'Zachováno z původního') 'Chybí vysvětlující poznámka.'
    Assert-True ($r.Vystup -match 'zachován') "Uživatel se to nedozvěděl: $($r.Vystup)"
}

Test-Scenar 'A05 — CLAUDE.md bez odkazu na AGENTS.md se vypíše' {
    $p = New-Projekt 'a05b'
    [IO.File]::WriteAllText((Join-Path $p 'CLAUDE.md'), "# Vlastni pokyny`n", [Text.UTF8Encoding]::new($false))
    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    Assert-True ($r.Kod -eq 0) "Instalace selhala: $($r.Vystup)"
    Assert-True ($r.Vystup -match 'neodkazuje na AGENTS.md') "Chybí upozornění: $($r.Vystup)"
    Assert-True ([IO.File]::ReadAllText((Join-Path $p 'CLAUDE.md')) -notmatch 'AGENTS') `
        'Seed přepsal cizí CLAUDE.md.'
}

Test-Scenar 'A05 — zrušený generovaný soubor se odstraní, změněný se jen vypíše' {
    $p = New-Projekt 'a05c'
    $null = Invoke-Instalator @('-Target', $p, '-Popis', 'test')

    # Manifest tvrdí, že RBAD vydával i soubor, který dnes už v seznamu není.
    $mPath = Join-Path $p 'dev/.rbad.json'
    $m = Get-Content -LiteralPath $mPath -Raw | ConvertFrom-Json
    $zruseny = Join-Path $p 'tools/zruseny.ps1'
    $obsah = "# zruseny nastroj`n"
    [IO.File]::WriteAllText($zruseny, $obsah, [Text.UTF8Encoding]::new($true))
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $otisk = [BitConverter]::ToString($sha.ComputeHash([Text.UTF8Encoding]::new($false).GetBytes($obsah))).Replace('-', '').ToLowerInvariant()
    }
    finally { $sha.Dispose() }
    $m.generovane | Add-Member -NotePropertyName 'tools/zruseny.ps1' -NotePropertyValue $otisk
    Set-Content -LiteralPath $mPath -Value ($m | ConvertTo-Json -Depth 5)

    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Update selhal: $($r.Vystup)"
    Assert-True (-not (Test-Path -LiteralPath $zruseny)) 'Zrušený soubor zůstal v projektu.'
    Assert-BezZbytku $p
}

# --- nálezy ze zkušební migrace symbolonu (0.14.1) -----------------------
Test-Scenar 'Migrace — CRLF z gitu na Windows není ruční změna' {
    $p = New-Projekt 'crlf'
    $null = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    # Přesně to udělá git s core.autocrlf=true při čerstvém klonu.
    foreach ($f in Get-ChildItem -LiteralPath (Join-Path $p 'tools') -File -Filter '*.ps1') {
        $b = [IO.File]::ReadAllBytes($f.FullName)
        $t = [Text.Encoding]::UTF8.GetString($b, 3, $b.Length - 3).Replace("`n", "`r`n")
        [IO.File]::WriteAllText($f.FullName, $t, [Text.UTF8Encoding]::new($true))
    }
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Update po CRLF checkoutu selhal: $($r.Vystup)"
    Assert-True ($r.Vystup -notmatch 'ručně změněn') 'Konce řádků se vyhodnotily jako ruční změna.'
}

Test-Scenar 'Migrace z 0.10.1 — citace v obsazeném konceptu se rozdělí vedle sebe' {
    $p = New-Projekt 'stary-koncept'
    $stary = Join-Path $repo 'v0.10.1/install.ps1'
    $null = & pwsh -NoProfile -File $stary -Target $p -Popis 'test' -Koncept 'concept' 2>&1
    # Projekt si koncept mezitím naplnil a citace dopsal ručně (0.10.1 zakládala jen 01-cile.md).
    [IO.File]::WriteAllText((Join-Path $p 'concept/02-vlastni.md'), "# vlastni`n", [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText((Join-Path $p 'concept/citace-autora.md'), "# Citace`n`n---`n1. > prvni`n   > pokracovani`n", [Text.UTF8Encoding]::new($false))
    Initialize-Git $p

    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Migrace selhala: $($r.Vystup)"
    $m = Get-Content -LiteralPath (Join-Path $p 'dev/.rbad.json') -Raw | ConvertFrom-Json
    Assert-True ($m.hodnoty.CITACE -eq 'concept/citace') "CITACE se odvodila na '$($m.hodnoty.CITACE)'."
    $c1 = [IO.File]::ReadAllText((Join-Path $p 'concept/citace/C-001.md'))
    Assert-True ($c1 -match '(?m)^> prvni$' -and $c1 -match '(?m)^> pokracovani$') "Citace 1 se rozdělila špatně: $c1"
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $p 'concept/citace-autora.md'))) 'Starý soubor citací zůstal.'

    $vystup = & pwsh -NoProfile -File (Join-Path $p 'tools/new-citace.ps1') -Text 'druha' 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "Nástroj citací po migraci nefunguje: $vystup"
    Assert-True ($vystup -match 'citace 2') "Čísluje špatně: $vystup"
}

Test-Scenar 'new-citace -WhatIf nehlásí, že něco přidal' {
    $p = New-Projekt 'whatif-citace'
    $null = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    $vystup = & pwsh -NoProfile -File (Join-Path $p 'tools/new-citace.ps1') -Text 'x' -WhatIf 2>&1 | Out-String
    Assert-True ($vystup -notmatch 'Přidána citace') "WhatIf tvrdí, že citaci přidal: $vystup"
}

# --- ostatní --------------------------------------------------------------
Test-Scenar 'WhatIf nevytvoří nic' {
    $p = Join-Path $koren 'whatif'
    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'test', '-WhatIf')
    Assert-True ($r.Kod -eq 0) "WhatIf skončil kódem $($r.Kod)."
    Assert-True (-not (Test-Path -LiteralPath $p)) 'WhatIf vytvořil cílovou složku.'
}

Test-Scenar 'Migrace verze se ohlásí, downgrade se odmítne' {
    $p = New-Projekt 'verze'
    $null = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    $mPath = Join-Path $p 'dev/.rbad.json'
    $m = Get-Content -LiteralPath $mPath -Raw | ConvertFrom-Json
    $m.verze = '99.0.0'
    Set-Content -LiteralPath $mPath -Value ($m | ConvertTo-Json -Depth 5)

    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -ne 0) 'Downgrade měl být odmítnut.'
    $r = Invoke-Instalator @('-Target', $p, '-Update', '-Force')
    Assert-True ($r.Kod -eq 0) "Vynucený downgrade skončil kódem $($r.Kod)."
    Assert-True ($r.Vystup -match 'Migrace verze') 'Migrace se neohlásila.'
}

# --- migrace 0.x -> 1.0.0 -------------------------------------------------
function New-Projekt0143 {
    # Projekt na poslední verzi 0.x s daty v obou tvarech, které se v praxi vyvinuly.
    param([string] $Jmeno)
    $p = New-Projekt $Jmeno
    $null = & pwsh -NoProfile -File (Join-Path $repo 'v0.14.3/install.ps1') -Target $p -Popis 'test' 2>&1
    $utf8 = [Text.UTF8Encoding]::new($false)
    # Řádky patří pod hlavičku tabulky ze seedu, tak jak je projekty skutečně vedou.
    $bl = Join-Path $p 'BACKLOG.md'
    $blText = [IO.File]::ReadAllText($bl).Replace("|---|---|---|---|`n", (@(
                '|---|---|---|---|',
                '| 3 | 2026-01-03 | Hotová změna | hotovo — CHANGELOG 0.2.0 |',
                '| 5 | 2026-01-05 | Jen řádek bez oddílu | čeká |',
                '| 7 | 2026-01-07 | Odložená změna | odloženo — až po vydání |'
            ) -join "`n") + "`n")
    [IO.File]::WriteAllText($bl, $blText, $utf8)
    [IO.File]::AppendAllText($bl, (@(
                '',
                '## 3 — Hotová změna',
                '',
                '**Zadáno:** 2026-01-03. **Stav:** hotovo.',
                '',
                'Rozbor hotové změny.',
                '',
                '## 12) Oddíl ve tvaru symbolonu',
                '',
                '*Zadáno 2026-02-12 (autor)* · Stav: **čeká**',
                '',
                '> text autora',
                '',
                '## Podklady',
                '',
                'obecná poznámka mimo položky'
            ) -join "`n") + "`n", $utf8)
    $bg = Join-Path $p 'BUGS.md'
    $bgText = [IO.File]::ReadAllText($bg).Replace("|---|---|---|---|`n", (@(
                '|---|---|---|---|',
                '| B002 | 2026-01-02 | Opravená chyba | opraveno (0.2.0) |',
                '| B004 | 2026-01-04 | Otevřená chyba | nová |'
            ) -join "`n") + "`n")
    [IO.File]::WriteAllText($bg, $bgText, $utf8)
    [IO.File]::AppendAllText($bg, (@(
                '## B004) Otevřená chyba',
                '',
                '### Kroky',
                '',
                '1. klik'
            ) -join "`n") + "`n", $utf8)
    [IO.File]::AppendAllText((Join-Path $p 'koncept/citace-autora.md'), "1. > prvni citace`n2. > druha citace`n   > druhy radek`n", $utf8)
    Initialize-Git $p
    return $p
}

Test-Scenar 'Migrace 1.0.0 — BACKLOG, BUGS a citace se rozdělí se zachovanými čísly' {
    $p = New-Projekt0143 'mig10'
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Migrace skončila kódem $($r.Kod): $($r.Vystup)"
    foreach ($ocekavany in @(
            'dev/pozadavky/realizovano/P-003-hotova-zmena.md',
            'dev/pozadavky/rozpracovano/P-005-jen-radek-bez-oddilu.md',
            'dev/pozadavky/odlozeno/P-007-odlozena-zmena.md',
            'dev/pozadavky/rozpracovano/P-012-oddil-ve-tvaru-symbolonu.md',
            'dev/pozadavky/obecne.md',
            'dev/chyby/realizovano/B-002-opravena-chyba.md',
            'dev/chyby/rozpracovano/B-004-otevrena-chyba.md',
            'koncept/citace/C-001.md',
            'koncept/citace/C-002.md')) {
        Assert-True (Test-Path -LiteralPath (Join-Path $p $ocekavany) -PathType Leaf) "Chybí $ocekavany."
    }
    foreach ($zmizely in @('BACKLOG.md', 'BUGS.md', 'koncept/citace-autora.md')) {
        Assert-True (-not (Test-Path -LiteralPath (Join-Path $p $zmizely))) "$zmizely po migraci zůstal."
    }
    $p3 = [IO.File]::ReadAllText((Join-Path $p 'dev/pozadavky/realizovano/P-003-hotova-zmena.md'))
    Assert-True ($p3 -match 'Rozbor hotové změny') 'Tělo oddílu se nepřeneslo.'
    Assert-True ($p3 -match '\| \*\*Zapsáno\*\* \| 2026-01-03 \|') 'Datum z tabulky se nepřeneslo.'
    $p12 = [IO.File]::ReadAllText((Join-Path $p 'dev/pozadavky/rozpracovano/P-012-oddil-ve-tvaru-symbolonu.md'))
    Assert-True ($p12 -match '\| \*\*Zapsáno\*\* \| 2026-02-12 \|') 'Datum z textu oddílu se nevytáhlo.'
    Assert-True ([IO.File]::ReadAllText((Join-Path $p 'dev/pozadavky/obecne.md')) -match 'obecná poznámka') 'Obecný text se ztratil.'
    $c2 = [IO.File]::ReadAllText((Join-Path $p 'koncept/citace/C-002.md'))
    Assert-True ($c2 -match '(?m)^> druhy radek$') 'Víceřádková citace se rozdělila špatně.'
    $m = Get-Content -LiteralPath (Join-Path $p 'dev/.rbad.json') -Raw | ConvertFrom-Json
    Assert-True (-not ($m.hlavicky.PSObject.Properties.Name -contains 'BACKLOG.md')) 'Manifest pořád řídí hlavičku BACKLOG.md.'
    Assert-True ($r.Vystup -match 'naposledy v commitu') 'Migrace neřekla, kde je původní soubor v gitu.'
    $kontrola = & pwsh -NoProfile -File (Join-Path $p 'tools/check-dev.ps1') -Strict 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "check-dev -Strict po migraci: $kontrola"
    Assert-BezZbytku $p
}

Test-Scenar 'Migrace 1.0.0 — opakovaný -Update už nic nerozděluje' {
    $p = New-Projekt0143 'mig10-idem'
    $null = Invoke-Instalator @('-Target', $p, '-Update')
    $pred = Get-Otisky (Join-Path $p 'dev/pozadavky')
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Druhý -Update skončil kódem $($r.Kod)."
    Assert-True ($r.Vystup -notmatch 'rozdělen') 'Rozdělení se zopakovalo.'
    $po = Get-Otisky (Join-Path $p 'dev/pozadavky')
    Assert-True (@($pred.Keys | Where-Object { $po[$_] -ne $pred[$_] }).Count -eq 0) 'Druhý běh změnil evidenci.'
}

Test-Scenar 'Migrace 1.0.0 — necommitnuté změny ji zastaví' {
    $p = New-Projekt0143 'mig10-dirty'
    [IO.File]::AppendAllText((Join-Path $p 'BACKLOG.md'), "necommitnuto`n")
    $pred = Get-Otisky $p
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -ne 0) 'Migrace nad necommitnutou změnou měla být odmítnuta.'
    Assert-True ($r.Vystup -match 'necommitnuté') "Chybí vysvětlení: $($r.Vystup)"
    $po = Get-Otisky $p
    Assert-True (@($pred.Keys | Where-Object { $po[$_] -ne $pred[$_] }).Count -eq 0) 'Odmítnutá migrace přesto něco změnila.'
}

Test-Scenar 'Migrace 1.0.0 — bez gitu jen s -Force' {
    $p = New-Projekt 'mig10-nogit'
    $null = & pwsh -NoProfile -File (Join-Path $repo 'v0.14.3/install.ps1') -Target $p -Popis 'test' 2>&1
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -ne 0) 'Migrace bez gitu a bez -Force měla být odmítnuta.'
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'BACKLOG.md') -PathType Leaf) 'BACKLOG.md zmizel i bez migrace.'
}

Test-Scenar 'Migrace 1.0.0 — selhání vrátí i rozdělení' {
    $p = New-Projekt0143 'mig10-rollback'
    $pred = Get-Otisky $p
    $zamek = [IO.File]::Open((Join-Path $p 'tools/check-dev.ps1'), 'Open', 'Read', 'Read')
    try { $r = Invoke-Instalator @('-Target', $p, '-Update') }
    finally { $zamek.Dispose() }

    Assert-True ($r.Kod -ne 0) 'Migrace s uzamčeným souborem měla selhat.'
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'BACKLOG.md') -PathType Leaf) 'BACKLOG.md se po neúspěšné migraci nevrátil.'
    $po = Get-Otisky $p
    $zmenene = @($pred.Keys | Where-Object { $po[$_] -ne $pred[$_] })
    $nove = @($po.Keys | Where-Object { -not $pred.ContainsKey($_) } | Where-Object { $_ -notmatch '[\\/]\.git[\\/]' })
    Assert-True ($zmenene.Count -eq 0) "Po obnově se liší: $(($zmenene | Split-Path -Leaf) -join ', ')."
    Assert-True ($nove.Count -eq 0) "Po obnově přibylo: $(($nove | Split-Path -Leaf) -join ', ')."
    Assert-BezZbytku $p
}

# --- shrnutí --------------------------------------------------------------
Remove-Item -LiteralPath $koren -Recurse -Force -ErrorAction SilentlyContinue

$selhalo = @($vysledky | Where-Object { -not $_.Ok })
Write-Host ''
if ($selhalo.Count -eq 0) {
    Write-Host "Instalátor: $($vysledky.Count) scénářů, všechny prošly." -ForegroundColor Green
    exit 0
}
Write-Host "Selhalo $($selhalo.Count) z $($vysledky.Count) scénářů." -ForegroundColor Red
exit 1
