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

Write-Host "Regresní sada instalátoru — $Verze"
Write-Host "Dočasný prostor: $koren"
Write-Host ''

# --- F01 ------------------------------------------------------------------
Test-Scenar 'F01 — čistá instalace založí všechny soubory konceptu' {
    $p = New-Projekt 'f01'
    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    Assert-True ($r.Kod -eq 0) "Instalace skončila kódem $($r.Kod)."
    $ocekavane = @('01-cile.md', 'README.md', 'citace-autora.md', 'otevrene-otazky.md')
    $skutecne = @(Get-ChildItem -LiteralPath (Join-Path $p 'koncept') -File | Select-Object -Expand Name | Sort-Object)
    Assert-True ((($ocekavane | Sort-Object) -join ',') -eq ($skutecne -join ',')) `
        "Koncept má '$($skutecne -join ', ')', čekalo se '$(($ocekavane | Sort-Object) -join ', ')'."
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
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'citace-autora.md') -PathType Leaf) `
        'Evidence citací nevznikla vedle konceptu.'
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'otevrene-otazky.md') -PathType Leaf) `
        'Evidence otázek nevznikla vedle konceptu.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $p 'SPEC.md/citace-autora.md'))) `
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
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $p 'koncept/citace-autora.md'))) `
        'Evidence citací vznikla, přestože je vypnutá.'
}

Test-Scenar 'F06 — evidence uvnitř konceptu-souboru se odmítne' {
    $p = New-Projekt 'f06d'
    [IO.File]::WriteAllText((Join-Path $p 'SPEC.md'), "# Spec`n", [Text.UTF8Encoding]::new($false))
    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'test', '-Koncept', 'SPEC.md', '-Citace', 'SPEC.md/citace.md')
    Assert-True ($r.Kod -ne 0) 'Cesta dovnitř souboru prošla.'
}

# --- F08: procesní hlavičky seedu -----------------------------------------
Test-Scenar 'F08 — změna procesního pravidla dorazí do založeného projektu' {
    $p = New-Projekt 'f08a'
    $null = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    $backlog = Join-Path $p 'BACKLOG.md'
    [IO.File]::AppendAllText($backlog, "| 1 | 2026-01-01 | moje polozka | čeká |`n")

    # Dočasná změna pravidla v seedu RBAD; po testu se vrátí.
    $seed = Join-Path $repo "$Verze/seed/BACKLOG.md"
    $puvodni = [IO.File]::ReadAllText($seed)
    try {
        [IO.File]::WriteAllText($seed, $puvodni.Replace('Vlastní **vývojář**.', 'Vlastní **vývojář**. ZKOUŠKA F08.'),
            [Text.UTF8Encoding]::new($false))
        $r = Invoke-Instalator @('-Target', $p, '-Update')
        Assert-True ($r.Kod -eq 0) "Update selhal: $($r.Vystup)"
    }
    finally {
        [IO.File]::WriteAllText($seed, $puvodni, [Text.UTF8Encoding]::new($false))
    }

    $text = [IO.File]::ReadAllText($backlog)
    Assert-True ($text -match 'ZKOUŠKA F08') 'Nové pravidlo do projektu nedorazilo.'
    Assert-True ($text -match 'moje polozka') 'Update smazal projektová data.'
}

Test-Scenar 'F08 — ručně změněná hlavička zastaví update místo přepsání' {
    $p = New-Projekt 'f08b'
    $null = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    $backlog = Join-Path $p 'BACKLOG.md'
    $text = [IO.File]::ReadAllText($backlog)
    [IO.File]::WriteAllText($backlog, $text.Replace('Vlastní **vývojář**.', 'Vlastní **architekt**.'),
        [Text.UTF8Encoding]::new($false))

    $seed = Join-Path $repo "$Verze/seed/BACKLOG.md"
    $puvodni = [IO.File]::ReadAllText($seed)
    try {
        [IO.File]::WriteAllText($seed, $puvodni.Replace('Vlastní **vývojář**.', 'Vlastní **vývojář**. ZKOUŠKA F08B.'),
            [Text.UTF8Encoding]::new($false))
        $r = Invoke-Instalator @('-Target', $p, '-Update')
        Assert-True ($r.Kod -ne 0) 'Ručně změněná hlavička se přepsala bez varování.'
        Assert-True ($r.Vystup -match 'ručně změněna') "Chybí vysvětlení: $($r.Vystup)"
    }
    finally {
        [IO.File]::WriteAllText($seed, $puvodni, [Text.UTF8Encoding]::new($false))
    }

    $po = [IO.File]::ReadAllText($backlog)
    Assert-True ($po -match 'Vlastní \*\*architekt\*\*') 'Projektová úprava se přesto přepsala.'
}

Test-Scenar 'F08 — soubor bez značky se jen vypíše, nepřepisuje se' {
    $p = New-Projekt 'f08c'
    $null = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    $backlog = Join-Path $p 'BACKLOG.md'
    $text = [IO.File]::ReadAllText($backlog)
    $bezZnacky = ($text -split "`n" | Where-Object { $_ -notmatch 'RBAD:PROJEKTOVA-CAST' }) -join "`n"
    [IO.File]::WriteAllText($backlog, $bezZnacky, [Text.UTF8Encoding]::new($false))

    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Update selhal: $($r.Vystup)"
    Assert-True ($r.Vystup -match 'značku projektové části') "Chybí upozornění: $($r.Vystup)"
    Assert-True ([IO.File]::ReadAllText($backlog) -eq $bezZnacky) 'Soubor bez značky se přepsal.'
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

Test-Scenar 'Migrace z 0.10.1 — citace v obsazeném konceptu zůstanou, kde jsou' {
    $p = New-Projekt 'stary-koncept'
    $stary = Join-Path $repo 'v0.10.1/install.ps1'
    $null = & pwsh -NoProfile -File $stary -Target $p -Popis 'test' -Koncept 'concept' 2>&1
    # Projekt si koncept mezitím naplnil a citace dopsal ručně (0.10.1 zakládala jen 01-cile.md).
    [IO.File]::WriteAllText((Join-Path $p 'concept/02-vlastni.md'), "# vlastni`n", [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText((Join-Path $p 'concept/citace-autora.md'), "# Citace`n`n1. > prvni`n", [Text.UTF8Encoding]::new($false))

    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Migrace selhala: $($r.Vystup)"
    $m = Get-Content -LiteralPath (Join-Path $p 'dev/.rbad.json') -Raw | ConvertFrom-Json
    Assert-True ($m.hodnoty.CITACE -eq 'concept/citace-autora.md') "CITACE se odvodila na '$($m.hodnoty.CITACE)'."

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

# --- migrace 0.11.0 -> 0.12.0 ---------------------------------------------
Test-Scenar 'Migrace 0.12.0 — CHANGES.md se přejmenuje na BACKLOG.md a obsah zůstane' {
    $p = New-Projekt 'migrace'
    $stary = Join-Path $repo 'v0.11.0/install.ps1'
    if (-not (Test-Path -LiteralPath $stary -PathType Leaf)) { throw 'Chybí v0.11.0 pro výchozí instalaci.' }
    $null = & pwsh -NoProfile -File $stary -Target $p -Popis 'test' 2>&1 | Out-String

    $changes = Join-Path $p 'CHANGES.md'
    Assert-True (Test-Path -LiteralPath $changes -PathType Leaf) '0.11.0 nezaložila CHANGES.md.'
    Add-Content -LiteralPath $changes -Value '| 1 | 2026-01-01 | projektová data | čeká |'
    $obsahPred = [IO.File]::ReadAllText($changes)

    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Migrace skončila kódem $($r.Kod): $($r.Vystup)"
    Assert-True (-not (Test-Path -LiteralPath $changes -PathType Leaf)) 'CHANGES.md zůstal na místě.'
    $backlog = Join-Path $p 'BACKLOG.md'
    Assert-True (Test-Path -LiteralPath $backlog -PathType Leaf) 'BACKLOG.md nevznikl.'
    Assert-True ([IO.File]::ReadAllText($backlog) -eq $obsahPred) 'Obsah se při přejmenování změnil.'
    Assert-True ($r.Vystup -match 'Migrace') 'Migrace se neohlásila.'
    Assert-BezZbytku $p
}

Test-Scenar 'Migrace 0.12.0 — opakovaný -Update už nic nepřejmenovává' {
    $p = New-Projekt 'migrace-idem'
    $stary = Join-Path $repo 'v0.11.0/install.ps1'
    $null = & pwsh -NoProfile -File $stary -Target $p -Popis 'test' 2>&1 | Out-String
    $null = Invoke-Instalator @('-Target', $p, '-Update')
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Druhý -Update skončil kódem $($r.Kod)."
    Assert-True ($r.Vystup -notmatch 'CHANGES.md → BACKLOG.md') 'Přejmenování se zopakovalo.'
    Assert-BezZbytku $p
}

Test-Scenar 'Migrace 0.12.0 — selhání vrátí i přejmenování' {
    $p = New-Projekt 'migrace-rollback'
    $stary = Join-Path $repo 'v0.11.0/install.ps1'
    $null = & pwsh -NoProfile -File $stary -Target $p -Popis 'test' 2>&1 | Out-String
    $pred = Get-Otisky $p

    $zamek = [IO.File]::Open((Join-Path $p 'tools/check-dev.ps1'), 'Open', 'Read', 'Read')
    try { $r = Invoke-Instalator @('-Target', $p, '-Update') }
    finally { $zamek.Dispose() }

    Assert-True ($r.Kod -ne 0) 'Migrace s uzamčeným souborem měla selhat.'
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'CHANGES.md') -PathType Leaf) `
        'CHANGES.md se po neúspěšné migraci nevrátil.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $p 'BACKLOG.md') -PathType Leaf)) `
        'BACKLOG.md zůstal po neúspěšné migraci.'
    $po = Get-Otisky $p
    $zmenene = @($pred.Keys | Where-Object { $po[$_] -ne $pred[$_] })
    Assert-True ($zmenene.Count -eq 0) "Po obnově se liší: $(($zmenene | Split-Path -Leaf) -join ', ')."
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
