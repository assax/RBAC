<#
.SYNOPSIS
Regresní sada instalátoru RBAD: instalace, aktualizace a migrace na 1.0.0.

.DESCRIPTION
Běží v dočasných projektech mimo repozitář a ověřuje výsledný stav souborů, ne jen
návratový kód. Zdrojové skripty frameworku se neupravují.

.EXAMPLE
pwsh -NoProfile -File .\tests\test-instalace.ps1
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
if (-not (Test-Path -LiteralPath $installer -PathType Leaf)) { throw "Chybí instalátor: $installer" }

$koren = Join-Path ([IO.Path]::GetTempPath()) ('rbad-test-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $koren -Force | Out-Null

$vysledky = [Collections.Generic.List[hashtable]]::new()

function Test-Scenar {
    param([string] $Nazev, [scriptblock] $Telo)
    if ($Jen -and $Nazev -notmatch $Jen) { return }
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
    # Spouští se v podprocesu, aby exit uvnitř instalátoru neshodil testovací běh. Bez výslovného
    # -Prefix dostane prefix autora RL (BACKLOG 60): klon bez identity ho potřebuje a s identitou RL
    # ho instalátor jen ověří. Odmítnutí bez prefixu ověřuje test-autori.ps1.
    param([string[]] $Argumenty)
    if ($Argumenty -notcontains '-Prefix') { $Argumenty = @($Argumenty) + @('-Prefix', 'RL') }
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
    & git -C $Cesta init -q -b dev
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
    # Soubor otázek v 1.0.0 nevzniká; nahradily ho záznamy GAP (spec 5.10).
    $ocekavane = @('01-cile.md', 'README.md')
    $skutecne = @(Get-ChildItem -LiteralPath (Join-Path $p 'koncept') -File | Select-Object -Expand Name | Sort-Object)
    Assert-True ((($ocekavane | Sort-Object) -join ',') -eq ($skutecne -join ',')) `
        "Koncept má '$($skutecne -join ', ')', čekalo se '$(($ocekavane | Sort-Object) -join ', ')'."
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'koncept/citace/INDEX.md') -PathType Leaf) 'Chybí složka citací.'
    foreach ($druh in @('req', 'bug', 'gap', 'spec')) {
        foreach ($st in @('rozpracovano', 'realizovano', 'odlozeno', 'zamitnuto')) {
            Assert-True (Test-Path -LiteralPath (Join-Path $p "dev/evidence/$druh/$st") -PathType Container) "Chybí dev/evidence/$druh/$st/."
        }
        Assert-True (Test-Path -LiteralPath (Join-Path $p "dev/evidence/sablony/$druh.md") -PathType Leaf) "Chybí šablona dev/evidence/sablony/$druh.md."
    }
    foreach ($f in @('dev/evidence/README.md', 'dev/evidence/INDEX.md', 'tools/new-zaznam.ps1', 'tools/get-otazky.ps1')) {
        Assert-True (Test-Path -LiteralPath (Join-Path $p $f) -PathType Leaf) "Chybí $f."
    }
    foreach ($f in @('dev/pozadavky', 'dev/chyby', 'tools/new-polozka.ps1')) {
        Assert-True (-not (Test-Path -LiteralPath (Join-Path $p $f))) "$f v 1.0.0 zaniká, ale instalace ho založila."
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
    # Identitu klonu (prefix RL) založí instalátor (BACKLOG 60).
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
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $p 'otevrene-otazky.md'))) `
        'Soubor otázek v 1.0.0 zaniká, ale vznikl vedle konceptu.'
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

    # Nová citace nese prefix autora z -Update -Prefix RL a jeho řada začíná od 1; převedená C-001
    # zůstává starým tvarem (60.B).
    $vystup = & pwsh -NoProfile -File (Join-Path $p 'tools/new-citace.ps1') -Text 'druha' 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "Nástroj citací po migraci nefunguje: $vystup"
    Assert-True ($vystup -match 'citace C-RL-001\b') "Čísluje špatně: $vystup"
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'concept/citace/C-001.md')) 'Převedená citace C-001 zmizela.'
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
    # Projekt na poslední verzi 0.x s daty v obou tvarech, které se v praxi vyvinuly. -SouborOtazek
    # nahradí soubor otázek jiným obsahem (číslovaný seznam, neznámý tvar).
    param([string] $Jmeno, [string] $SouborOtazek)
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
    # Soubor otázek ve tvaru tabulky ze seedu: jedna otázka zodpovězená, jedna otevřená (R-002 N4).
    $ot = Join-Path $p 'koncept/otevrene-otazky.md'
    if ($SouborOtazek) { [IO.File]::WriteAllText($ot, $SouborOtazek, $utf8) }
    else {
        [IO.File]::AppendAllText($ot, (@(
                    '| 1 | 2026-01-10 | Platí to i pro tisk? | Ano, tisk používá stejný náhled. | Ano, platí i pro tisk. |',
                    '| 2 | 2026-01-11 | Kdo to potvrzuje? | Autor. | |'
                ) -join "`n") + "`n", $utf8)
    }
    Initialize-Git $p
    return $p
}

function Get-OtiskyProjektu {
    # Otisky souborů projektu bez .git: na tom, co je v gitu, migrace nic nemění.
    param([string] $Cesta)
    $mapa = @{}
    foreach ($f in Get-ChildItem -LiteralPath $Cesta -Recurse -File -Force) {
        if ($f.FullName -match '[\\/]\.git([\\/]|$)') { continue }
        $mapa[$f.FullName] = (Get-FileHash -LiteralPath $f.FullName).Hash
    }
    return $mapa
}

function Assert-StejneOtisky {
    param([hashtable] $Pred, [hashtable] $Po, [string] $Co)
    $zmenene = @($Pred.Keys | Where-Object { $Po[$_] -ne $Pred[$_] })
    $nove = @($Po.Keys | Where-Object { -not $Pred.ContainsKey($_) })
    Assert-True ($zmenene.Count -eq 0) "$Co — liší se: $(($zmenene | Split-Path -Leaf) -join ', ')."
    Assert-True ($nove.Count -eq 0) "$Co — přibylo: $(($nove | Split-Path -Leaf) -join ', ')."
}

function Invoke-CheckDev {
    # Po migraci: převedené záznamy si nesou staré číslo bez prefixu (60.B) a check-dev je za staré
    # bere, až je zná git. Proto se před kontrolou přidají do indexu (jak radí instalátor) a index se
    # pak vrátí, ať další kontroly vidí, že migrace sama index nemění.
    param([string] $Projekt)
    & git -C $Projekt add -A 2>&1 | Out-Null
    $vystup = & pwsh -NoProfile -File (Join-Path $Projekt 'tools/check-dev.ps1') -Strict 2>&1 | Out-String
    $kod = $LASTEXITCODE
    & git -C $Projekt reset -q 2>&1 | Out-Null
    return [pscustomobject]@{ Kod = $kod; Vystup = $vystup }
}

Test-Scenar 'Migrace 1.0.0 — z 0.14.x rovnou do dev/evidence/ se zachovanými čísly' {
    $p = New-Projekt0143 'mig10'
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Migrace skončila kódem $($r.Kod): $($r.Vystup)"
    foreach ($ocekavany in @(
            'dev/evidence/req/realizovano/REQ-00003-hotova-zmena.md',
            'dev/evidence/req/rozpracovano/REQ-00005-jen-radek-bez-oddilu.md',
            'dev/evidence/req/odlozeno/REQ-00007-odlozena-zmena.md',
            'dev/evidence/req/rozpracovano/REQ-00012-oddil-ve-tvaru-symbolonu.md',
            'dev/evidence/req/obecne.md',
            'dev/evidence/bug/realizovano/BUG-00002-opravena-chyba.md',
            'dev/evidence/bug/rozpracovano/BUG-00004-otevrena-chyba.md',
            'dev/evidence/gap/realizovano/GAP-00001-plati-to-i-pro-tisk.md',
            'dev/evidence/gap/rozpracovano/GAP-00002-kdo-to-potvrzuje.md',
            'koncept/citace/C-001.md',
            'koncept/citace/C-002.md')) {
        Assert-True (Test-Path -LiteralPath (Join-Path $p $ocekavany) -PathType Leaf) "Chybí $ocekavany."
    }
    foreach ($zmizely in @('BACKLOG.md', 'BUGS.md', 'koncept/citace-autora.md', 'koncept/otevrene-otazky.md', 'dev/pozadavky', 'dev/chyby')) {
        Assert-True (-not (Test-Path -LiteralPath (Join-Path $p $zmizely))) "$zmizely po migraci zůstal."
    }
    $r3 = [IO.File]::ReadAllText((Join-Path $p 'dev/evidence/req/realizovano/REQ-00003-hotova-zmena.md'))
    Assert-True ($r3 -match '(?m)^# REQ-00003 — Hotová změna$') "REQ-00003 nemá nadpis s novým číslem: $r3"
    Assert-True ($r3 -match 'Rozbor hotové změny') 'Tělo oddílu se nepřeneslo.'
    Assert-True ($r3 -match '\| \*\*Zapsáno\*\* \| 2026-01-03 \|') 'Datum z tabulky se nepřeneslo.'
    Assert-True ($r3 -match '\| \*\*Stav\*\* \| hotovo \|' -and $r3 -match '\| \*\*Původní ID\*\* \| BACKLOG 3 \|') "REQ-00003 nemá Stav nebo Původní ID: $r3"
    $r7 = [IO.File]::ReadAllText((Join-Path $p 'dev/evidence/req/odlozeno/REQ-00007-odlozena-zmena.md'))
    Assert-True ($r7 -match '\| \*\*Stav\*\* \| odloženo \|' -and $r7 -match '\| \*\*Důvod\*\* \|') "Odložený záznam nemá stav nebo důvod: $r7"
    $r12 = [IO.File]::ReadAllText((Join-Path $p 'dev/evidence/req/rozpracovano/REQ-00012-oddil-ve-tvaru-symbolonu.md'))
    Assert-True ($r12 -match '\| \*\*Zapsáno\*\* \| 2026-02-12 \|' -and $r12 -match '\| \*\*Stav\*\* \| nový \|') 'Datum z textu oddílu nebo stav nový chybí.'
    $b4 = [IO.File]::ReadAllText((Join-Path $p 'dev/evidence/bug/rozpracovano/BUG-00004-otevrena-chyba.md'))
    Assert-True ($b4 -match '\| \*\*Původní ID\*\* \| B-004 \|' -and $b4 -match '\| \*\*Stav\*\* \| nový \|') "BUG-00004 nemá Původní ID nebo Stav: $b4"
    Assert-True ([IO.File]::ReadAllText((Join-Path $p 'dev/evidence/req/obecne.md')) -match 'obecná poznámka') 'Obecný text se ztratil.'
    $c2 = [IO.File]::ReadAllText((Join-Path $p 'koncept/citace/C-002.md'))
    Assert-True ($c2 -match '(?m)^> druhy radek$') 'Víceřádková citace se rozdělila špatně.'

    # Tabulka otázek: všech pět sloupců má své místo (R-002 N4).
    $g1 = [IO.File]::ReadAllText((Join-Path $p 'dev/evidence/gap/realizovano/GAP-00001-plati-to-i-pro-tisk.md'))
    Assert-True ($g1 -match '\| \*\*Původní ID\*\* \| otázka 1 \|' -and $g1 -match '\| \*\*Zapsáno\*\* \| 2026-01-10 \|') "GAP-00001 nemá # nebo Zapsáno: $g1"
    Assert-True ($g1 -match '\| \*\*Stav\*\* \| vyřešeno \|') "Zodpovězená otázka není vyřešená: $g1"
    Assert-True ($g1 -match '(?s)## Popis\s+Platí to i pro tisk\?') "Otázka není v Popisu: $g1"
    Assert-True ($g1 -match '(?s)## Co je potřeba\s+- Návrh ARCH[^\n]*Ano, tisk používá stejný náhled\.') "Návrh agenta není v Co je potřeba: $g1"
    Assert-True ($g1 -match '(?s)## Rozhodnutí\s+- Ano, platí i pro tisk\.') "Odpověď není v Rozhodnutí: $g1"
    $g2 = [IO.File]::ReadAllText((Join-Path $p 'dev/evidence/gap/rozpracovano/GAP-00002-kdo-to-potvrzuje.md'))
    Assert-True ($g2 -match '\| \*\*Stav\*\* \| otevřeno \|' -and $g2 -match '(?s)## Rozhodnutí\s+- zatím žádné') "Otevřená otázka: $g2"

    $m = Get-Content -LiteralPath (Join-Path $p 'dev/.rbad.json') -Raw | ConvertFrom-Json
    Assert-True (-not ($m.hlavicky.PSObject.Properties.Name -contains 'BACKLOG.md')) 'Manifest pořád řídí hlavičku BACKLOG.md.'
    Assert-True (-not ($m.hodnoty.PSObject.Properties.Name -contains 'OTAZKY')) 'Manifest pořád nese OTAZKY, přestože se soubor převedl.'
    Assert-True (-not ($m.hodnoty.PSObject.Properties.Name -contains 'OTAZKY_NEPREVEDENO')) 'Převedený soubor otázek zůstal v manifestu jako nepřevedený.'
    Assert-True ($r.Vystup -match 'naposledy v commitu') 'Migrace neřekla, kde je původní soubor v gitu.'
    Assert-True ($r.Vystup -match 'REQ 4 \(rozpracovano 2, realizovano 1, odlozeno 1, zamitnuto 0\)') "Migrace nevypsala počty podle druhu a stavu: $($r.Vystup)"
    $index = [IO.File]::ReadAllText((Join-Path $p 'dev/evidence/INDEX.md'))
    Assert-True ($index.Contains('[REQ-00012](req/rozpracovano/REQ-00012-oddil-ve-tvaru-symbolonu.md)') -and $index.Contains('req/obecne.md')) "INDEX.md neodkazuje na záznamy a obecne.md: $index"
    $kontrola = Invoke-CheckDev $p
    Assert-True ($kontrola.Kod -eq 0) "check-dev -Strict po migraci: $($kontrola.Vystup)"
    $najdi = & pwsh -NoProfile -File (Join-Path $p 'tools/get-otazky.ps1') -Id 'BACKLOG 12' 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "Původní číslo 'BACKLOG 12' nejde dohledat: $najdi"
    Assert-BezZbytku $p
}

Test-Scenar 'Migrace 1.0.0 — opakovaný -Update už nic nepřevádí' {
    $p = New-Projekt0143 'mig10-idem'
    $null = Invoke-Instalator @('-Target', $p, '-Update')
    $pred = Get-OtiskyProjektu $p
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Druhý -Update skončil kódem $($r.Kod): $($r.Vystup)"
    Assert-True ($r.Vystup -notmatch 'Migrace na 1.0.0') 'Převod se zopakoval.'
    Assert-StejneOtisky $pred (Get-OtiskyProjektu $p) 'Druhý běh'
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

Test-Scenar 'Migrace 1.0.0 — soubor otázek jako číslovaný seznam (symbolon)' {
    $seznam = "# Otevřené otázky`n`n1. ~~Framework~~ → **Svelte** ✔`n2. Jak velké má být okno?`n   Zatím 800 × 600.`n"
    $p = New-Projekt0143 'mig10-seznam' $seznam
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Migrace skončila kódem $($r.Kod): $($r.Vystup)"
    $g1 = Join-Path $p 'dev/evidence/gap/realizovano/GAP-00001-framework.md'
    $g2 = Join-Path $p 'dev/evidence/gap/rozpracovano/GAP-00002-jak-velke-ma-byt-okno.md'
    Assert-True ((Test-Path -LiteralPath $g1) -and (Test-Path -LiteralPath $g2)) "Body seznamu se nepřevedly: $($r.Vystup)"
    $t1 = [IO.File]::ReadAllText($g1)
    Assert-True ($t1 -match '\| \*\*Stav\*\* \| vyřešeno \|' -and $t1 -match '(?s)## Rozhodnutí\s+- \*\*Svelte\*\*') "Vyřešený bod nemá text za šipkou v Rozhodnutí: $t1"
    Assert-True ([IO.File]::ReadAllText($g2) -match 'Zatím 800 × 600\.') 'Pokračování bodu se ztratilo.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $p 'koncept/otevrene-otazky.md'))) 'Převedený soubor otázek zůstal.'
    $kontrola = Invoke-CheckDev $p
    Assert-True ($kontrola.Kod -eq 0) "check-dev -Strict po migraci: $($kontrola.Vystup)"
}

Test-Scenar 'Migrace 1.0.0 — nepřevedený soubor otázek zůstane pod OTAZKY_NEPREVEDENO' {
    $p = New-Projekt0143 'mig10-neprevedeno' "# Otázky`n`nVolný text bez tabulky a bez číslovaného seznamu.`n"
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Migrace skončila kódem $($r.Kod): $($r.Vystup)"
    $ot = Join-Path $p 'koncept/otevrene-otazky.md'
    Assert-True (Test-Path -LiteralPath $ot -PathType Leaf) 'Soubor otázek v neznámém tvaru zmizel.'
    Assert-True ($r.Vystup -match 'K ručnímu dořešení' -and $r.Vystup -match 'otevrene-otazky\.md') "Instalátor soubor neohlásil: $($r.Vystup)"
    $m = Get-Content -LiteralPath (Join-Path $p 'dev/.rbad.json') -Raw | ConvertFrom-Json
    Assert-True ($m.hodnoty.OTAZKY_NEPREVEDENO -eq 'koncept/otevrene-otazky.md') "Manifest nemá OTAZKY_NEPREVEDENO: $($m.hodnoty | ConvertTo-Json)"
    Assert-True (-not ($m.hodnoty.PSObject.Properties.Name -contains 'OTAZKY')) 'Manifest pořád nese OTAZKY.'
    $kontrola = Invoke-CheckDev $p
    Assert-True ($kontrola.Kod -ne 0 -and $kontrola.Vystup -match 'nepřevedla') "check-dev nevaruje před nepřevedeným souborem: $($kontrola.Vystup)"
    $vypis = & pwsh -NoProfile -File (Join-Path $p 'tools/get-otazky.ps1') 2>&1 | Out-String
    Assert-True ($vypis -match 'Nepřevedený soubor otázek: koncept/otevrene-otazky\.md') "get-otazky soubor nevypsal: $vypis"

    # Až soubor zmizí, další -Update klíč odstraní.
    Remove-Item -LiteralPath $ot -Force
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Druhý -Update skončil kódem $($r.Kod): $($r.Vystup)"
    $m = Get-Content -LiteralPath (Join-Path $p 'dev/.rbad.json') -Raw | ConvertFrom-Json
    Assert-True (-not ($m.hodnoty.PSObject.Properties.Name -contains 'OTAZKY_NEPREVEDENO')) 'Klíč OTAZKY_NEPREVEDENO zůstal, i když soubor neexistuje.'
}

Test-Scenar 'Migrace 1.0.0 — projekt s vypnutými citacemi a otázkami' {
    $p = New-Projekt 'mig10-vypnuto'
    $null = & pwsh -NoProfile -File (Join-Path $repo 'v0.14.3/install.ps1') -Target $p -Popis 'test' -Citace vypnuto -Otazky vypnuto 2>&1
    $bl = Join-Path $p 'BACKLOG.md'
    [IO.File]::WriteAllText($bl, [IO.File]::ReadAllText($bl).Replace("|---|---|---|---|`n", "|---|---|---|---|`n| 1 | 2026-01-01 | Jediná změna | čeká |`n"), [Text.UTF8Encoding]::new($false))
    Initialize-Git $p
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Migrace skončila kódem $($r.Kod): $($r.Vystup)"
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'dev/evidence/req/rozpracovano/REQ-00001-jedina-zmena.md')) 'Záznam se nepřevedl.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $p 'tools/new-citace.ps1'))) 'Nástroj citací se nainstaloval.'
    Assert-True (@(Get-ChildItem -LiteralPath (Join-Path $p 'dev/evidence/gap') -Recurse -Filter 'GAP-*').Count -eq 0) 'Vznikl GAP, přestože otázky byly vypnuté.'
    $m = Get-Content -LiteralPath (Join-Path $p 'dev/.rbad.json') -Raw | ConvertFrom-Json
    Assert-True ($m.hodnoty.CITACE -eq 'vypnuto' -and -not ($m.hodnoty.PSObject.Properties.Name -contains 'OTAZKY')) "Manifest: $($m.hodnoty | ConvertTo-Json)"
    $kontrola = Invoke-CheckDev $p
    Assert-True ($kontrola.Kod -eq 0) "check-dev -Strict po migraci: $($kontrola.Vystup)"
}

# --- migrace z rozpracované 1.0.0 (dev/pozadavky/, dev/chyby/) ------------
function New-ProjektRozpracovany {
    # Projekt na rozpracované 1.0.0 před evidencí čtyř druhů: P-NNN a B-NNN ve všech čtyřech
    # složkách stavu, přehled INDEX.md, obecne.md, příloha, generované README a dvě zadání.
    param([string] $Jmeno)
    $p = New-Projekt $Jmeno
    $null = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    $utf8 = [Text.UTF8Encoding]::new($false)
    $mPath = Join-Path $p 'dev/.rbad.json'
    $m = Get-Content -LiteralPath $mPath -Raw | ConvertFrom-Json
    $sha = [Security.Cryptography.SHA256]::Create()
    foreach ($par in @(@('pozadavky', 'P', 'Požadavky'), @('chyby', 'B', 'Chyby'))) {
        $koren = Join-Path $p "dev/$($par[0])"
        $stavy = @('rozpracovano', 'realizovano', 'odlozeno', 'zamitnuto')
        for ($i = 0; $i -lt 4; $i++) {
            $st = $stavy[$i]
            New-Item -ItemType Directory -Path (Join-Path $koren $st) -Force | Out-Null
            [IO.File]::WriteAllText((Join-Path $koren "$st/.gitkeep"), '', $utf8)
            $id = '{0}-{1:000}' -f $par[1], ($i + 1)
            $pole = @('| **Zapsáno** | 2026-11-0' + ($i + 1) + ' |', '| **Zdroj** | chat |',
                $(if ($st -eq 'realizovano') { '| **Zadání** | Z-002 |' } else { '| **Zadání** | – |' }))
            if ($st -in @('odlozeno', 'zamitnuto')) { $pole += '| **Důvod** | 2026-11-20 — důvod autora |' }
            $text = (@("# $id — Položka $st", '', '| | |', '|---|---|') + $pole + @('', '## Popis', '', "> text položky $id", '',
                    '## Otázky', '', "- **$($i + 1).1** stará otázka → bez odpovědi", '')) -join "`n"
            [IO.File]::WriteAllText((Join-Path $koren "$st/$id-polozka-$st.md"), $text, $utf8)
        }
        New-Item -ItemType Directory -Path (Join-Path $koren "rozpracovano/$($par[1])-001") -Force | Out-Null
        [IO.File]::WriteAllText((Join-Path $koren "rozpracovano/$($par[1])-001/snimek.txt"), "příloha $($par[1])-001`n", $utf8)
        [IO.File]::WriteAllText((Join-Path $koren 'INDEX.md'), "# $($par[2]) — přehled`n", $utf8)
        [IO.File]::WriteAllText((Join-Path $koren 'obecne.md'), "# Obecné poznámky`n`nText $($par[0]), který se nesmí změnit.`n", $utf8)
        # README.md generovala rozpracovaná 1.0.0; manifest ho eviduje, takže ho -Update smaže.
        $readme = "# README $($par[0])`n"
        [IO.File]::WriteAllText((Join-Path $koren 'README.md'), $readme, $utf8)
        $otisk = [BitConverter]::ToString($sha.ComputeHash($utf8.GetBytes($readme))).Replace('-', '').ToLowerInvariant()
        $m.generovane | Add-Member -NotePropertyName "dev/$($par[0])/README.md" -NotePropertyValue $otisk
    }
    $sha.Dispose()
    Set-Content -LiteralPath $mPath -Value ($m | ConvertTo-Json -Depth 5)
    $zadani = @(
        @('Z-001-ceka.md', 'Z-001', 'čeká', 'P-001 (B-001)', '–'),
        @('Z-002-hotovo.md', 'Z-002', 'hotovo', 'P-002', 'commit abc1234, hotovo')
    )
    foreach ($z in $zadani) {
        $text = "# $($z[1]) — zadání`n`n| | |`n|---|---|`n| **Stav** | $($z[2]) |`n| **Zdroj** | $($z[3]) |`n| **Výsledek** | $($z[4]) |`n`n## Cíl`n`nNěco.`n"
        [IO.File]::WriteAllText((Join-Path $p "dev/zadani/$($z[0])"), $text, $utf8)
    }
    $null = & pwsh -NoProfile -File (Join-Path $p 'tools/sync-zadani.ps1') 2>&1
    Initialize-Git $p
    return $p
}

Test-Scenar 'Migrace z rozpracované 1.0.0 — P-NNN a B-NNN do dev/evidence/, zdroj zadání přepsán' {
    $p = New-ProjektRozpracovany 'mig100'
    $obecneP = (Get-FileHash -LiteralPath (Join-Path $p 'dev/pozadavky/obecne.md')).Hash
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Migrace skončila kódem $($r.Kod): $($r.Vystup)"
    $stavy = @{ rozpracovano = @('nový', 'nový'); realizovano = @('hotovo', 'opraveno'); odlozeno = @('odloženo', 'odloženo'); zamitnuto = @('zamítnuto', 'zamítnuto') }
    $poradi = @('rozpracovano', 'realizovano', 'odlozeno', 'zamitnuto')
    for ($i = 0; $i -lt 4; $i++) {
        $st = $poradi[$i]
        foreach ($par in @(@('req', 'REQ', 'P', 0), @('bug', 'BUG', 'B', 1))) {
            $id = '{0}-{1:00000}' -f $par[1], ($i + 1)
            $stareId = '{0}-{1:000}' -f $par[2], ($i + 1)
            $cesta = Join-Path $p "dev/evidence/$($par[0])/$st/$id-polozka-$st.md"
            Assert-True (Test-Path -LiteralPath $cesta -PathType Leaf) "Chybí $($par[0])/$st/$id-polozka-$st.md."
            $t = [IO.File]::ReadAllText($cesta)
            Assert-True ($t -match "(?m)^# $id — Položka $st$") "$id nemá nadpis s novým číslem."
            Assert-True ($t -match "\| \*\*Stav\*\* \| $($stavy[$st][$par[3]]) \|") "$id nemá Stav '$($stavy[$st][$par[3]])': $t"
            Assert-True ($t -match "\| \*\*Původní ID\*\* \| $stareId \|") "$id nemá Původní ID $stareId."
            Assert-True ($t.Contains("> text položky $stareId") -and $t.Contains("- **$($i + 1).1** stará otázka → bez odpovědi")) "$id změnil text záznamu, otázka N.M má zůstat."
        }
    }
    Assert-True ([IO.File]::ReadAllText((Join-Path $p 'dev/evidence/req/odlozeno/REQ-00003-polozka-odlozeno.md')) -match '\| \*\*Důvod\*\* \| 2026-11-20 — důvod autora \|') 'Důvod se nezachoval.'
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'dev/evidence/req/rozpracovano/REQ-00001/snimek.txt')) 'Příloha se nepřesunula se záznamem.'
    Assert-True ((Get-FileHash -LiteralPath (Join-Path $p 'dev/evidence/req/obecne.md')).Hash -eq $obecneP) 'obecne.md se změnil (R-002 N3).'
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'dev/evidence/bug/obecne.md')) 'dev/chyby/obecne.md se nepřevedl.'
    foreach ($zmizely in @('dev/pozadavky', 'dev/chyby')) {
        Assert-True (-not (Test-Path -LiteralPath (Join-Path $p $zmizely))) "$zmizely po migraci zůstal."
    }
    $z1 = [IO.File]::ReadAllText((Join-Path $p 'dev/zadani/Z-001-ceka.md'))
    Assert-True ($z1 -match '\| \*\*Zdroj\*\* \| REQ-00001 \(BUG-00001\) \|') "Zdroj čekajícího zadání se nepřepsal: $z1"
    $z2 = [IO.File]::ReadAllText((Join-Path $p 'dev/zadani/Z-002-hotovo.md'))
    Assert-True ($z2 -match '\| \*\*Zdroj\*\* \| P-002 \|') "Zdroj hotového zadání se přepsal: $z2"
    $index = [IO.File]::ReadAllText((Join-Path $p 'dev/evidence/INDEX.md'))
    Assert-True ($index -match '\| REQ \| 1 \| 1 \| 1 \| 1 \|' -and $index -match '\| BUG \| 1 \| 1 \| 1 \| 1 \|') "INDEX.md nesedí: $index"
    $kontrola = Invoke-CheckDev $p
    Assert-True ($kontrola.Kod -eq 0) "check-dev -Strict po migraci: $($kontrola.Vystup)"
    # Migrace nesahá na index: nic není staged.
    $staged = @(& git -C $p diff --cached --name-only)
    Assert-True ($staged.Count -eq 0) "Migrace změnila git index: $($staged -join ', ')"
    Assert-BezZbytku $p

    $pred = Get-OtiskyProjektu $p
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0 -and $r.Vystup -notmatch 'Migrace na 1.0.0') "Opakovaný -Update: $($r.Vystup)"
    Assert-StejneOtisky $pred (Get-OtiskyProjektu $p) 'Opakovaný -Update'
}

Test-Scenar 'Migrace 1.0.0 — otevřený sprint ji zastaví, převedený projekt už ne' {
    $p = New-ProjektRozpracovany 'mig100-sprint'
    $sprint = Join-Path $p 'dev/sprint-001-bezi.md'
    [IO.File]::WriteAllText($sprint, "# Sprint 001`n", [Text.UTF8Encoding]::new($false))
    $pred = Get-OtiskyProjektu $p
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -ne 0) 'Migrace nad otevřeným sprintem měla být odmítnuta.'
    Assert-True ($r.Vystup -match 'otevřeným sprintem') "Chybí vysvětlení: $($r.Vystup)"
    Assert-StejneOtisky $pred (Get-OtiskyProjektu $p) 'Odmítnutá migrace'

    Remove-Item -LiteralPath $sprint -Force
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Migrace bez sprintu selhala: $($r.Vystup)"
    # Otevřený sprint s daty nástrojů 1.0.0 (Výchozí commit, Průběh zadání) -Update nezastaví;
    # bez nich ano (R-005 N8).
    [IO.File]::WriteAllText($sprint, "# Sprint 001`n", [Text.UTF8Encoding]::new($false))
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Výchozí commit') "-Update nad sprintem bez dat nástrojů 1.0.0 neodmítl: $($r.Vystup)"
    [IO.File]::WriteAllText($sprint, "# Sprint 001`n`n| | |`n|---|---|`n| **Výchozí commit** | abc1234 |`n`n## Průběh zadání`n`n| Zadání | Stav | Commit | Ověření |`n|---|---|---|---|`n", [Text.UTF8Encoding]::new($false))
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "-Update převedeného projektu s otevřeným sprintem selhal: $($r.Vystup)"
}

Test-Scenar 'Migrace 1.0.0 — selhání po přesunu vrátí strom i index, staged změny zůstanou' {
    $p = New-ProjektRozpracovany 'mig100-rollback'
    # Cizí rozpracovaná práce ve stage, mimo soubory, kterých se migrace týká.
    [IO.File]::AppendAllText((Join-Path $p 'README.md'), "staged zmena`n")
    & git -C $p add -- README.md
    $stagePred = (& git -C $p ls-files --stage) -join "`n"
    $cachedPred = (& git -C $p diff --cached --name-status) -join "`n"
    $pred = Get-OtiskyProjektu $p
    # Manifest je v plánu poslední: zamčený selže až po všech přesunech a převodech.
    $zamek = [IO.File]::Open((Join-Path $p 'dev/.rbad.json'), 'Open', 'Read', 'Read')
    try { $r = Invoke-Instalator @('-Target', $p, '-Update') }
    finally { $zamek.Dispose() }

    Assert-True ($r.Kod -ne 0) 'Migrace se zamčeným manifestem měla selhat.'
    Assert-True ($r.Vystup -match 'Zápis selhal na dev/\.rbad\.json') "Migrace selhala dřív než na manifestu, tedy před převodem: $($r.Vystup)"
    Assert-StejneOtisky $pred (Get-OtiskyProjektu $p) 'Po obnově'
    Assert-True (((& git -C $p ls-files --stage) -join "`n") -eq $stagePred) 'Git index se po obnově liší.'
    Assert-True (((& git -C $p diff --cached --name-status) -join "`n") -eq $cachedPred -and $cachedPred -match 'README\.md') 'Staged změna se ztratila.'
    Assert-BezZbytku $p
}

Test-Scenar 'R-003 N1 — přerušení po smazání záloh: dokončená migrace se jen uklidí, evidence zůstane' {
    $p = New-Projekt0143 'r003-n1'
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Migrace skončila kódem $($r.Kod): $($r.Vystup)"
    $req = Join-Path $p 'dev/evidence/req/realizovano/REQ-00003-hotova-zmena.md'
    Assert-True (Test-Path -LiteralPath $req -PathType Leaf) 'Migrace nevytvořila REQ-00003.'
    $pred = Get-OtiskyProjektu $p
    # Stav po přerušení mezi smazáním záloh a smazáním žurnálu: soubory mají novou podobu, zálohy
    # .rbad-bak už nejsou a žurnál, který instalátor před mazáním záloh označil za dokončený, zůstal.
    $zurnal = [ordered]@{
        operace  = 'update'
        verze    = '1.0.0'
        zahajeno = (Get-Date).ToString('s')
        stav     = 'dokonceno'
        polozky  = @(
            @{ cesta = (Join-Path $p 'BACKLOG.md'); existoval = $true; presunutoZ = ''; smazano = $true },
            @{ cesta = $req; existoval = $false; presunutoZ = ''; smazano = $false },
            @{ cesta = (Join-Path $p 'dev/.rbad.json'); existoval = $true; presunutoZ = ''; smazano = $false }
        )
    }
    [IO.File]::WriteAllText((Join-Path $p 'dev/.rbad-journal.json'), ($zurnal | ConvertTo-Json -Depth 5), [Text.UTF8Encoding]::new($false))

    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Běh po přerušení skončil kódem $($r.Kod): $($r.Vystup)"
    Assert-True (Test-Path -LiteralPath $req -PathType Leaf) 'Obnova smazala převedený záznam REQ-00003, i když migrace doběhla.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $p 'BACKLOG.md'))) 'Po dokončené migraci se vrátil BACKLOG.md.'
    Assert-True ($r.Vystup -match 'dokončen') "Běh neohlásil, že předchozí operace byla dokončená: $($r.Vystup)"
    Assert-StejneOtisky $pred (Get-OtiskyProjektu $p) 'Úklid dokončené transakce'
    Assert-BezZbytku $p
}

Test-Scenar 'R-003 N2, N3 — tabulka uvnitř položky zůstane v těle, escapovaná svislice buňku nedělí' {
    $p = New-Projekt0143 'r003-n2n3'
    $utf8 = [Text.UTF8Encoding]::new($false)
    $bl = Join-Path $p 'BACKLOG.md'
    $t = [IO.File]::ReadAllText($bl).Replace("| 7 | 2026-01-07 | Odložená změna | odloženo — až po vydání |`n",
        "| 7 | 2026-01-07 | Odložená změna | odloženo — až po vydání |`n| 20 | 2026-01-20 | A \| B | hotovo |`n")
    $t += (@('', '## 14 — Export', '', 'Tabulka příkladů:', '', '| # | Vstup | Očekávané |', '|---|---|---|',
            '| 1 | dokument | PDF |', '', 'Za tabulkou.') -join "`n") + "`n"
    [IO.File]::WriteAllText($bl, $t, $utf8)
    & git -C $p -c user.email=t@t -c user.name=T commit -q -am 'polozky' 2>&1 | Out-Null

    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Migrace skončila kódem $($r.Kod): $($r.Vystup)"
    $vsechny = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev/evidence/req') -Recurse -Filter 'REQ-*.md' -File)
    Assert-True (@($vsechny | Where-Object Name -like 'REQ-00001-*').Count -eq 0) "Řádek tabulky uvnitř položky se stal záznamem: $($vsechny.Name -join ', ')"
    $r14 = @($vsechny | Where-Object Name -like 'REQ-00014-*')
    Assert-True ($r14.Count -eq 1) "REQ-00014 nevznikl právě jednou: $($vsechny.Name -join ', ')"
    $t14 = [IO.File]::ReadAllText($r14[0].FullName)
    Assert-True ($t14 -match '(?m)^\| # \| Vstup \| Očekávané \|$' -and $t14 -match '(?m)^\| 1 \| dokument \| PDF \|$' -and $t14 -match 'Za tabulkou\.') "Tabulka z těla položky se ztratila: $t14"
    $r20 = @($vsechny | Where-Object Name -like 'REQ-00020-*')
    Assert-True ($r20.Count -eq 1 -and $r20[0].FullName -match '[\\/]realizovano[\\/]') "Položka s escapovanou svislicí není hotová v realizovano/: $($vsechny.Name -join ', ')"
    $t20 = [IO.File]::ReadAllText($r20[0].FullName)
    Assert-True ($t20 -match '(?m)^# REQ-00020 — A \| B$') "Název se zkrátil nebo zůstal escapovaný: $t20"
    Assert-True ($t20 -match '\| \*\*Původní stav\*\* \| hotovo \|' -and $t20 -match '\| \*\*Stav\*\* \| hotovo \|') "Stav se posunul do jiného sloupce: $t20"
    $kontrola = Invoke-CheckDev $p
    Assert-True ($kontrola.Kod -eq 0) "check-dev -Strict po migraci: $($kontrola.Vystup)"
}

Test-Scenar 'R-003 N10 — Windows PowerShell 5.1 čte manifest a žurnál jako UTF-8' {
    $ps51 = Get-Command powershell.exe -ErrorAction SilentlyContinue
    if ($null -eq $ps51) { Write-Host '          (Windows PowerShell 5.1 není k dispozici; scénář přeskočen)'; return }
    $p = New-Projekt 'r003-n10-čeština'
    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'Český projekt', '-TestPlny', 'pwsh -File .\skripty\ověření.ps1')
    Assert-True ($r.Kod -eq 0) "Instalace selhala: $($r.Vystup)"
    $v = & $ps51.Source -NoProfile -ExecutionPolicy Bypass -File $installer -Target $p -Update 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "-Update ve Windows PowerShellu 5.1 selhal: $v"
    $m = [IO.File]::ReadAllText((Join-Path $p 'dev/.rbad.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
    Assert-True ($m.hodnoty.POPIS -eq 'Český projekt') "PS 5.1 poškodil POPIS v manifestu: '$($m.hodnoty.POPIS)'"
    Assert-True ($m.hodnoty.TEST_PLNY -eq 'pwsh -File .\skripty\ověření.ps1') "PS 5.1 poškodil TEST_PLNY v manifestu: '$($m.hodnoty.TEST_PLNY)'"
    Assert-True ([IO.File]::ReadAllText((Join-Path $p 'AGENTS.md')) -match 'Český projekt') 'AGENTS.md po -Update v PS 5.1 nenese původní popis.'

    # Žurnál s cestou s diakritikou: obnova v PS 5.1 musí najít soubor i zálohu.
    $pred = Get-Otisky $p
    $cil = Join-Path $p 'AGENTS.md'
    Copy-Item -LiteralPath $cil -Destination "$cil.rbad-bak"
    [IO.File]::WriteAllText($cil, 'ROZBITY MEZISTAV', [Text.UTF8Encoding]::new($false))
    $zurnal = @{ operace = 'update'; verze = '1.0.0'; zahajeno = (Get-Date).ToString('s'); polozky = @(@{ cesta = $cil; existoval = $true }) }
    [IO.File]::WriteAllText((Join-Path $p 'dev/.rbad-journal.json'), ($zurnal | ConvertTo-Json -Depth 5), [Text.UTF8Encoding]::new($false))
    $v = & $ps51.Source -NoProfile -ExecutionPolicy Bypass -File $installer -Target $p -Update 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "Obnova ve Windows PowerShellu 5.1 selhala: $v"
    $po = Get-Otisky $p
    $zmenene = @($pred.Keys | Where-Object { $po[$_] -ne $pred[$_] })
    Assert-True ($zmenene.Count -eq 0) "Po obnově v PS 5.1 se liší: $(($zmenene | Split-Path -Leaf) -join ', ')."
    Assert-BezZbytku $p
}

Test-Scenar '-Otazky se přijme, ohlásí, že zaniklo, a nic nezaloží' {
    $p = New-Projekt 'otazky-param'
    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'test', '-Otazky', 'dev/otazky.md')
    Assert-True ($r.Kod -eq 0) "Instalace s -Otazky selhala: $($r.Vystup)"
    Assert-True ($r.Vystup -match '-Otazky v RBAD 1\.0\.0 zanikl') "Instalátor neohlásil zánik -Otazky: $($r.Vystup)"
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $p 'dev/otazky.md'))) 'Soubor otázek přesto vznikl.'
    $m = Get-Content -LiteralPath (Join-Path $p 'dev/.rbad.json') -Raw | ConvertFrom-Json
    Assert-True (-not ($m.hodnoty.PSObject.Properties.Name -contains 'OTAZKY')) 'Manifest nese OTAZKY.'
}

# --- 55: evidence čtyř druhů po čisté instalaci ---------------------------
Test-Scenar '55 — čtyři druhy záznamů: čísla, složky, šablony a INDEX.md' {
    $p = New-Projekt 'ctyridruhy'
    $null = Invoke-Instalator @('-Target', $p, '-Popis', 'test')
    $nastroj = Join-Path $p 'tools/new-zaznam.ps1'
    $ocekavane = @(
        @{ Druh = 'req'; Nazev = 'Export do PDF'; Soubor = 'dev/evidence/req/rozpracovano/REQ-RL-00001-export-do-pdf.md'; Stav = 'nový'; Oddil = '## Požadavek' }
        @{ Druh = 'bug'; Nazev = 'Náhled se nevyčistí'; Soubor = 'dev/evidence/bug/rozpracovano/BUG-RL-00001-nahled-se-nevycisti.md'; Stav = 'nový'; Oddil = '## Kroky' }
        @{ Druh = 'gap'; Nazev = 'Rozhodnout framework'; Soubor = 'dev/evidence/gap/rozpracovano/GAP-RL-00001-rozhodnout-framework.md'; Stav = 'otevřeno'; Oddil = '## Co je potřeba' }
        @{ Druh = 'spec'; Nazev = 'Návrh exportu'; Soubor = 'dev/evidence/spec/rozpracovano/SPEC-RL-00001-navrh-exportu.md'; Stav = 'koncept'; Oddil = '## 12. Historie změn' }
        @{ Druh = 'req'; Nazev = 'Druhý požadavek'; Soubor = 'dev/evidence/req/rozpracovano/REQ-RL-00002-druhy-pozadavek.md'; Stav = 'nový'; Oddil = '## Rozhodnutí' }
    )
    foreach ($o in $ocekavane) {
        $vystup = & pwsh -NoProfile -File $nastroj -Druh $o.Druh -Nazev $o.Nazev -Zdroj 'cit. C-001' 2>&1 | Out-String
        Assert-True ($LASTEXITCODE -eq 0) "new-zaznam -Druh $($o.Druh) selhal: $vystup"
        $cesta = Join-Path $p $o.Soubor
        Assert-True (Test-Path -LiteralPath $cesta -PathType Leaf) "Nevznikl $($o.Soubor): $vystup"
        $text = [IO.File]::ReadAllText($cesta)
        $id = [regex]::Match($o.Soubor, '(REQ|BUG|GAP|SPEC)-RL-\d{5}').Value
        Assert-True ($text -match "(?m)^# $id — $([regex]::Escape($o.Nazev))$") "$id nemá nadpis s názvem."
        Assert-True ($text -match "\| \*\*Stav\*\* \| $($o.Stav) \|" -and $text -match '\| \*\*Zdroj\*\* \| cit\. C-001 \|') "$id nemá Stav '$($o.Stav)' nebo Zdroj."
        Assert-True ($text.Contains($o.Oddil) -and $text -notmatch '\[\[|\{\{' -and $text -notmatch '^<!--') "$id nemá osnovu šablony, nebo v něm zůstal zástupný symbol."
    }
    $index = [IO.File]::ReadAllText((Join-Path $p 'dev/evidence/INDEX.md'))
    foreach ($o in $ocekavane) {
        $id = [regex]::Match($o.Soubor, '(REQ|BUG|GAP|SPEC)-RL-\d{5}').Value
        $rel = $o.Soubor.Substring('dev/evidence/'.Length)
        Assert-True ($index.Contains("[$id]($rel)")) "INDEX.md nemá řádek s odkazem na $id."
    }
    Assert-True ($index -match '\| REQ \| 2 \| 0 \| 0 \| 0 \|') 'INDEX.md nemá počty podle druhu a složky.'
    $kontrola = & pwsh -NoProfile -File (Join-Path $p 'tools/check-dev.ps1') -Strict 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "check-dev -Strict po založení čtyř druhů: $kontrola"
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0 -and $r.Vystup -notmatch 'ručně změněn') "-Update nad novou evidencí selhal: $($r.Vystup)"
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $p 'dev/pozadavky'))) '-Update založil starou evidenci dev/pozadavky/.'
}

# --- 43: koncept jen s podsložkou podkladů ---------------------------------
Test-Scenar '43 — koncept jen s podklady/ se založí celý, evidence uvnitř' {
    $p = New-Projekt 'podklady'
    New-Item -ItemType Directory -Path (Join-Path $p 'koncept/podklady') -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $p 'koncept/podklady/puvodni.md'), "# původní`n", [Text.UTF8Encoding]::new($false))
    $r = Invoke-Instalator @('-Target', $p)
    Assert-True ($r.Kod -eq 0) "Instalace selhala: $($r.Vystup)"
    foreach ($soubor in @('koncept/README.md', 'koncept/01-cile.md', 'koncept/citace/INDEX.md')) {
        Assert-True (Test-Path -LiteralPath (Join-Path $p $soubor)) "Chybí $soubor."
    }
    foreach ($soubor in @('citace', 'otevrene-otazky.md')) {
        Assert-True (-not (Test-Path -LiteralPath (Join-Path $p $soubor))) "Evidence $soubor skončila v kořeni repa."
    }
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'koncept/podklady/puvodni.md')) 'Podklady zmizely.'
}

Test-Scenar '43 — koncept se soubory zůstává cizí (beze změny chování)' {
    $p = New-Projekt 'cizikoncept'
    New-Item -ItemType Directory -Path (Join-Path $p 'koncept') -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $p 'koncept/vize.md'), "# vize`n", [Text.UTF8Encoding]::new($false))
    $r = Invoke-Instalator @('-Target', $p)
    Assert-True ($r.Kod -eq 0) "Instalace selhala: $($r.Vystup)"
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $p 'koncept/01-cile.md'))) 'Do cizího konceptu se založily cíle.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $p 'otevrene-otazky.md'))) 'Soubor otázek v 1.0.0 zaniká, ale vznikl v kořeni.'
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'citace') -PathType Container) 'Citace u cizího konceptu nejsou v kořeni.'
}

# --- 31: zastaralá podoba z dřívější verze není ruční úprava ----------------
Test-Scenar '31 — soubor obnovený na dřívější vygenerovanou podobu se přepíše bez -Force' {
    $p = New-Projekt 'predchozi'
    $r = Invoke-Instalator @('-Target', $p, '-Popis', 'Prvni popis.')
    Assert-True ($r.Kod -eq 0) "Instalace selhala: $($r.Vystup)"
    $agents = Join-Path $p 'AGENTS.md'
    $puvodni = [IO.File]::ReadAllText($agents)

    # Nová „verze“: jiný popis přegeneruje hlavičku AGENTS.md a starý otisk jde do historie.
    $r = Invoke-Instalator @('-Target', $p, '-Update', '-Popis', 'Druhy popis.')
    Assert-True ($r.Kod -eq 0) "Aktualizace selhala: $($r.Vystup)"
    $manifest = [IO.File]::ReadAllText((Join-Path $p 'dev/.rbad.json')) | ConvertFrom-Json
    Assert-True (@($manifest.predchozi.generovane.'AGENTS.md').Count -ge 1) 'Manifest si nezapamatoval dřívější otisk.'

    # Někdo soubor vrátí na starou podobu (např. z gitu). Dřív to končilo „ručně změněn“ a -Force.
    [IO.File]::WriteAllText($agents, $puvodni, [Text.UTF8Encoding]::new($false))
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -eq 0) "Zastaralá podoba se brala jako ruční úprava: $($r.Vystup)"
    Assert-True ($r.Vystup -match 'dřívější verze RBAD') "Výstup neříká, že šlo o zastaralou podobu: $($r.Vystup)"
    Assert-True ([IO.File]::ReadAllText($agents) -match 'Druhy popis\.') 'AGENTS.md se nepřepsal na aktuální podobu.'

    # Skutečná ruční úprava se dál odmítne.
    [IO.File]::WriteAllText($agents, ([IO.File]::ReadAllText($agents) -replace '# Pokyny pro agenty', '# Pokyny pro agenty (rucne)'), [Text.UTF8Encoding]::new($false))
    $r = Invoke-Instalator @('-Target', $p, '-Update')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'ručně změněn') "Ruční úprava prošla: $($r.Vystup)"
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
