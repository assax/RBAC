<#
.SYNOPSIS
Testy konzistenčních kontrol check-dev.ps1 (nález F05).

.DESCRIPTION
Scénáře pochází z architektonické revize 0.10.1, kde všechny končily kódem 0 a hlášením
„dev/ je v pořádku“. Kontrola musí být obousměrná: ID ↔ právě jeden soubor ↔ právě jeden
řádek registru, a stavy se musí shodovat.

.EXAMPLE
pwsh -NoProfile -File .\tests\test-konzistence.ps1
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

$koren = Join-Path ([IO.Path]::GetTempPath()) ('rbad-kons-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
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
    param([string] $Jmeno)
    $p = Join-Path $koren $Jmeno
    New-Item -ItemType Directory -Path $p -Force | Out-Null
    # Identitu klonu (BACKLOG 60) založí instalátor: nástroje přidělí číslo s prefixem RL. Manifest
    # zůstává úplný, i s autori (R-005 N9).
    $null = & pwsh -NoProfile -File $installer -Target $p -Popis 'test' -Prefix RL 2>&1
    return $p
}

function Invoke-Check {
    param([string] $Projekt, [string[]] $Argumenty = @())
    $vystup = & pwsh -NoProfile -File (Join-Path $Projekt 'tools/check-dev.ps1') @Argumenty 2>&1 | Out-String
    return [pscustomobject]@{ Kod = $LASTEXITCODE; Vystup = $vystup }
}

function Initialize-Zdroj {
    # Zadání vzniká ze záznamu evidence; čekající zadání bez existujícího zdroje check-dev odmítne.
    param([string] $Projekt)
    $bug = @(Get-ChildItem -LiteralPath (Join-Path $Projekt 'dev/evidence/bug') -Recurse -Filter 'BUG-RL-00001-*.md' -File -ErrorAction SilentlyContinue)
    if ($bug.Count -eq 0) {
        $null = & pwsh -NoProfile -File (Join-Path $Projekt 'tools/new-zaznam.ps1') -Druh bug -Nazev 'zdroj zadani' 2>&1
    }
}

function New-Task {
    param([string] $Projekt, [string] $Soubor, [string] $Id, [string] $Stav, [string] $Vysledek = '–', [string] $Zdroj = 'BUG-RL-00001')
    if ($Zdroj -eq 'BUG-RL-00001') { Initialize-Zdroj $Projekt }
    $obsah = @"
# $Id — zkouška

| | |
|---|---|
| **Stav** | $Stav |
| **Zdroj** | $Zdroj |
| **Vazba** | – |
| **Výsledek** | $Vysledek |
"@
    [IO.File]::WriteAllText((Join-Path $Projekt "dev/zadani/$Soubor"), $obsah, [Text.UTF8Encoding]::new($false))
}

function Add-RadekRegistru {
    param([string] $Projekt, [string] $Id, [string] $Soubor, [string] $Stav)
    $p = Join-Path $Projekt 'dev/zadani/README.md'
    $text = [IO.File]::ReadAllText($p).TrimEnd()
    $cislo = $Id.Substring(2)
    $text += "`n| $cislo | [$Id]($Soubor) | zkouška | $Stav | – |`n"
    [IO.File]::WriteAllText($p, $text, [Text.UTF8Encoding]::new($false))
}

Write-Host "Konzistence evidence — $Verze"
Write-Host "Dočasný prostor: $koren"
Write-Host ''

Test-Scenar 'F05 — duplicitní ID zadání se odmítne' {
    $p = New-Projekt 'dup'
    New-Task $p 'Z-RL-001-a.md' 'Z-RL-001' 'hotovo' 'commit abc, hotovo'
    New-Task $p 'Z-RL-001-b.md' 'Z-RL-001' 'hotovo' 'commit abc, hotovo'
    Add-RadekRegistru $p 'Z-RL-001' 'Z-RL-001-a.md' 'hotovo'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0) 'Duplicitní ID prošlo.'
    Assert-True ($r.Vystup -match 'víc souborů') "Chybí konkrétní vysvětlení: $($r.Vystup)"
}

Test-Scenar 'F05 — rozpor mezi stavem v souboru a v registru se odmítne' {
    $p = New-Projekt 'rozpor'
    New-Task $p 'Z-RL-001-a.md' 'Z-RL-001' 'hotovo' 'commit abc, hotovo'
    Add-RadekRegistru $p 'Z-RL-001' 'Z-RL-001-a.md' 'čeká'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0) 'Rozporný stav prošel.'
    Assert-True ($r.Vystup -match 'v registru') "Chybí konkrétní vysvětlení: $($r.Vystup)"
}

Test-Scenar 'F05 — hotový task s prázdným Výsledkem se odmítne' {
    $p = New-Projekt 'bezvysledku'
    New-Task $p 'Z-RL-001-a.md' 'Z-RL-001' 'hotovo' '–'
    Add-RadekRegistru $p 'Z-RL-001' 'Z-RL-001-a.md' 'hotovo'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0) 'Hotový task bez výsledku prošel.'
    Assert-True ($r.Vystup -match 'Výsledek je prázdné') "Chybí konkrétní vysvětlení: $($r.Vystup)"
}

Test-Scenar 'F05 — registr odkazující na jiný soubor se odmítne' {
    $p = New-Projekt 'spatnyodkaz'
    New-Task $p 'Z-RL-001-skutecny.md' 'Z-RL-001' 'čeká'
    Add-RadekRegistru $p 'Z-RL-001' 'Z-RL-001-jiny.md' 'čeká'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0) 'Špatný odkaz prošel.'
}

Test-Scenar 'F05 — neplatný stav sprintu v indexu se odmítne' {
    $p = New-Projekt 'stavsprintu'
    $index = Join-Path $p 'dev/SPRINTY.md'
    $text = [IO.File]::ReadAllText($index).TrimEnd()
    $text += "`n| 001 | zkouška | 2026-01-01 | – | – | nesmysl | – | – | [sprint-001](sprinty/sprint-001.md) |`n"
    [IO.File]::WriteAllText($index, $text, [Text.UTF8Encoding]::new($false))
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0) 'Neplatný stav sprintu prošel.'
    Assert-True ($r.Vystup -match 'neznámý stav') "Chybí konkrétní vysvětlení: $($r.Vystup)"
}

Test-Scenar 'F05 — fronta odkazující na neexistující zadání se odmítne' {
    $p = New-Projekt 'fronta'
    $f = Join-Path $p 'dev/zadani/FRONTA-RL.md'
    $text = [IO.File]::ReadAllText($f).TrimEnd() + "`n- Z-RL-042 další na řadě`n"
    [IO.File]::WriteAllText($f, $text, [Text.UTF8Encoding]::new($false))
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0) 'Fronta na neexistující zadání prošla.'
}

Test-Scenar 'F05 — platný celý cyklus zůstane zelený' {
    $p = New-Projekt 'zeleny'
    New-Task $p 'Z-RL-001-prvni.md' 'Z-RL-001' 'hotovo' 'commit abc123, přidán modul'
    Add-RadekRegistru $p 'Z-RL-001' 'Z-RL-001-prvni.md' 'hotovo'
    New-Task $p 'Z-RL-002-druhy.md' 'Z-RL-002' 'čeká'
    Add-RadekRegistru $p 'Z-RL-002' 'Z-RL-002-druhy.md' 'čeká'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -eq 0) "Platný cyklus hlásí chyby: $($r.Vystup)"
}

Test-Scenar 'F05 — nové stavy blokováno a převzato jsou platné' {
    $p = New-Projekt 'novestavy'
    New-Task $p 'Z-RL-001-a.md' 'Z-RL-001' 'blokováno'
    Add-RadekRegistru $p 'Z-RL-001' 'Z-RL-001-a.md' 'blokováno'
    New-Task $p 'Z-RL-002-b.md' 'Z-RL-002' 'převzato' 'commit def456, ověřeno proti kritériím'
    Add-RadekRegistru $p 'Z-RL-002' 'Z-RL-002-b.md' 'převzato'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -eq 0) "Nové stavy hlásí chyby: $($r.Vystup)"
}

Test-Scenar '-Strict počítá upozornění jako chyby' {
    $p = New-Projekt 'strict'
    $status = Join-Path $p 'dev/agent-architekt-RL.md'
    $text = [IO.File]::ReadAllText($status) + ("`nřádek navíc" * 200)
    [IO.File]::WriteAllText($status, $text, [Text.UTF8Encoding]::new($false))

    $r = Invoke-Check $p
    Assert-True ($r.Kod -eq 0) 'Bez -Strict má upozornění vracet nulu.'
    $r = Invoke-Check $p @('-Strict')
    Assert-True ($r.Kod -ne 0) '-Strict upozornění neznamenalo chybu.'
}

Test-Scenar 'A04 — sync-zadani odvodí registr z hlaviček' {
    $p = New-Projekt 'sync'
    New-Task $p 'Z-RL-001-prvni.md' 'Z-RL-001' 'hotovo' 'commit abc123, přidán modul'
    New-Task $p 'Z-RL-002-druhy.md' 'Z-RL-002' 'čeká'

    # Registr je zatím prázdný, takže check-dev musí křičet.
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0) 'Chybějící řádky registru prošly.'

    $vystup = & pwsh -NoProfile -File (Join-Path $p 'tools/sync-zadani.ps1') 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "sync-zadani selhal: $vystup"

    $r = Invoke-Check $p
    Assert-True ($r.Kod -eq 0) "Po syncu hlásí check-dev chyby: $($r.Vystup)"

    $registr = [IO.File]::ReadAllText((Join-Path $p 'dev/zadani/README.md'))
    Assert-True ($registr -match '\| RL-001 \| \[Z-RL-001\]\(Z-RL-001-prvni\.md\)') 'Řádek Z-RL-001 nevznikl.'
    Assert-True ($registr -match 'Šablona' -or $registr -match 'Proč to existuje') `
        'Sync smazal hlavičku registru; měl přepsat jen seznam.'
}

Test-Scenar 'A04 — sync-zadani -Check pozná rozejití' {
    $p = New-Projekt 'synccheck'
    New-Task $p 'Z-RL-001-prvni.md' 'Z-RL-001' 'čeká'
    $null = & pwsh -NoProfile -File (Join-Path $p 'tools/sync-zadani.ps1') 2>&1

    $null = & pwsh -NoProfile -File (Join-Path $p 'tools/sync-zadani.ps1') -Check 2>&1
    Assert-True ($LASTEXITCODE -eq 0) '-Check hlásí rozejití u srovnaného registru.'

    # Stav v hlavičce se změní; registr zůstane starý.
    New-Task $p 'Z-RL-001-prvni.md' 'Z-RL-001' 'hotovo' 'commit abc, hotovo'
    $null = & pwsh -NoProfile -File (Join-Path $p 'tools/sync-zadani.ps1') -Check 2>&1
    Assert-True ($LASTEXITCODE -ne 0) '-Check nepoznal, že se registr rozešel s hlavičkou.'
}

function Invoke-Nastroj {
    param([string] $Projekt, [string] $Nastroj, [string[]] $Argumenty = @())
    $vystup = & pwsh -NoProfile -File (Join-Path $Projekt "tools/$Nastroj") @Argumenty 2>&1 | Out-String
    $kod = $LASTEXITCODE
    # Hlášení chyby pwsh zalamuje na šířku konzole a pokračování odsazuje „     | “; spojí se zpět,
    # ať jde hledat celé věty.
    $vystup = [regex]::Replace($vystup, '\r?\n[ \t]*\|[ \t]?', ' ')
    return [pscustomobject]@{ Kod = $kod; Vystup = $vystup }
}

Test-Scenar '17 — hotový sprint se zadáním ve stavu čeká se odmítne' {
    $p = New-Projekt 'sprintzadani'
    New-Task $p 'Z-RL-003-a.md' 'Z-RL-003' 'čeká'
    $null = Invoke-Nastroj $p 'sync-zadani.ps1'
    [IO.File]::WriteAllText((Join-Path $p 'dev/sprinty/sprint-001-zkouska.md'), "# Sprint 001`n", [Text.UTF8Encoding]::new($false))
    $index = Join-Path $p 'dev/SPRINTY.md'
    $it = [IO.File]::ReadAllText($index).TrimEnd() +
        "`n| 001 | zkouška | 2026-01-01 | 2026-01-02 | 1d | hotovo | – | Z-RL-003 | [sprint-001](sprinty/sprint-001-zkouska.md) |`n"
    [IO.File]::WriteAllText($index, $it, [Text.UTF8Encoding]::new($false))
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0) 'Hotový sprint s čekajícím zadáním prošel.'
    Assert-True ($r.Vystup -match 'pořád hlásí') "Chybí vysvětlení: $($r.Vystup)"
}

Test-Scenar '36.24 — otevřený sprint bez cíle se odmítne' {
    $p = New-Projekt 'bezcile'
    [IO.File]::WriteAllText((Join-Path $p 'dev/sprint-001-2026-01-01-x.md'), "# Sprint 001`n`n| | |`n|---|---|`n| **Stav** | běží |`n", [Text.UTF8Encoding]::new($false))
    $index = Join-Path $p 'dev/SPRINTY.md'
    $it = [IO.File]::ReadAllText($index).TrimEnd() +
        "`n| 001 | x | 2026-01-01 | – | – | běží | – | Z-RL-001 | [sprint-001](sprint-001-2026-01-01-x.md) |`n"
    [IO.File]::WriteAllText($index, $it, [Text.UTF8Encoding]::new($false))
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'nemá pole Cíl') "Sprint bez cíle prošel: $($r.Vystup)"
}

Test-Scenar '36.6 — sprint bez zadání Z-NNN nevznikne' {
    $p = New-Projekt 'bezzadani'
    & git -C $p init -q -b dev
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'x', '-Cil', 'y.', '-Scope', 'BACKLOG 3')
    Assert-True ($r.Kod -ne 0) 'Sprint s rozsahem BACKLOG prošel.'
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'x', '-Cil', 'y.', '-Scope', 'Z-RL-009')
    Assert-True ($r.Kod -ne 0) 'Sprint nad neexistujícím zadáním prošel.'
}

Test-Scenar '38 — záznam mimo složku stavu se odmítne' {
    $p = New-Projekt 'mimostav'
    [IO.File]::WriteAllText((Join-Path $p 'dev/evidence/req/REQ-RL-00001-x.md'), "# REQ-RL-00001 — x`n", [Text.UTF8Encoding]::new($false))
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'mimo složku stavu') "Záznam mimo stav prošel: $($r.Vystup)"
}

Test-Scenar '38 — stejné číslo ve dvou složkách se odmítne' {
    $p = New-Projekt 'dvojice'
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'req', '-Nazev', 'jedna')
    Copy-Item (Join-Path $p 'dev/evidence/req/rozpracovano/REQ-RL-00001-jedna.md') (Join-Path $p 'dev/evidence/req/zamitnuto/REQ-RL-00001-jedna.md')
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'REQ-RL-00001 je víckrát') "Duplicita prošla: $($r.Vystup)"
}

Test-Scenar '38 — odložení bez důvodu nástroj odmítne a ruční přesun chytí kontrola' {
    $p = New-Projekt 'bezduvodu'
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'pad')
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'BUG-RL-00001', '-Stav', 'odlozeno')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Duvod') "Odložení bez důvodu prošlo: $($r.Vystup)"
    $cil = Join-Path $p 'dev/evidence/bug/odlozeno/BUG-RL-00001-pad.md'
    Move-Item (Join-Path $p 'dev/evidence/bug/rozpracovano/BUG-RL-00001-pad.md') $cil
    [IO.File]::WriteAllText($cil, ([IO.File]::ReadAllText($cil) -replace '\| \*\*Stav\*\* \| nový \|', '| **Stav** | odloženo |'), [Text.UTF8Encoding]::new($false))
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'nemá pole Důvod') "Ruční přesun bez důvodu prošel: $($r.Vystup)"
}

Test-Scenar '38 — zastaralý přehled INDEX.md se odmítne' {
    $p = New-Projekt 'index'
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'req', '-Nazev', 'jedna')
    $r = Invoke-Check $p @('-Strict')
    Assert-True ($r.Kod -eq 0) "Po nástroji hlásí kontrola chybu: $($r.Vystup)"
    [IO.File]::WriteAllText((Join-Path $p 'dev/evidence/req/rozpracovano/REQ-RL-00002-rucne.md'), "# REQ-RL-00002 — ručně`n`n| | |`n|---|---|`n| **Stav** | nový |`n", [Text.UTF8Encoding]::new($false))
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'INDEX.md neodpovídá') "Zastaralý přehled prošel: $($r.Vystup)"
}

Test-Scenar '38.3 — do realizovano jde záznam jen s převzatým zadáním' {
    $p = New-Projekt 'realizace'
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'req', '-Nazev', 'jedna')
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'REQ-RL-00001', '-Stav', 'hotovo')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'převzat') "Realizace bez zadání prošla: $($r.Vystup)"
    New-Task $p 'Z-RL-001-a.md' 'Z-RL-001' 'hotovo' 'commit abc, hotovo' 'REQ-RL-00001'
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'REQ-RL-00001', '-Stav', 'hotovo', '-Zadani', 'Z-RL-001')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match "Z-RL-001 je 'hotovo'") "Realizace s nepřevzatým zadáním prošla: $($r.Vystup)"
    New-Task $p 'Z-RL-001-a.md' 'Z-RL-001' 'převzato' 'commit abc, převzato' 'REQ-RL-00001'
    $null = Invoke-Nastroj $p 'sync-zadani.ps1'
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'REQ-RL-00001', '-Stav', 'hotovo', '-Zadani', 'Z-RL-001')
    Assert-True ($r.Kod -eq 0) "Realizace s převzatým zadáním selhala: $($r.Vystup)"
    $soubor = Join-Path $p 'dev/evidence/req/realizovano/REQ-RL-00001-jedna.md'
    Assert-True (Test-Path -LiteralPath $soubor) 'Soubor se nepřesunul.'
    $text = [IO.File]::ReadAllText($soubor)
    Assert-True ($text -match '\| \*\*Stav\*\* \| hotovo \|' -and $text -match '\| \*\*Zadání\*\* \| Z-RL-001 \|') 'Pole Stav a Zadání se nezapsala.'
    $r = Invoke-Check $p @('-Strict')
    Assert-True ($r.Kod -eq 0) "Po realizaci hlásí kontrola: $($r.Vystup)"
}

Test-Scenar '38.4 — vydání složí úlomky i starou sekci Nevydáno podle kategorií' {
    $p = New-Projekt 'vydani'
    $cl = Join-Path $p 'CHANGELOG.md'
    [IO.File]::AppendAllText($cl, "`n### Opraveno`n`n- **Stará oprava.** z doby před úlomky`n")
    $dir = Join-Path $p 'dev/changelog/nevydano'
    [IO.File]::WriteAllText((Join-Path $dir 'sprint-001.md'), "<!-- x -->`n`n### Přidáno`n`n- **Nová věc.** proč`n", [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText((Join-Path $dir 'sprint-002.md'), "`n### Opraveno`n`n- **Nová oprava.** proč`n", [Text.UTF8Encoding]::new($false))
    $r = Invoke-Nastroj $p 'vydani.ps1' @('-Verze', '0.2.0', '-Datum', '2026-02-01')
    Assert-True ($r.Kod -eq 0) "Vydání selhalo: $($r.Vystup)"
    $t = [IO.File]::ReadAllText($cl)
    $iVerze = $t.IndexOf('## [0.2.0] – 2026-02-01')
    Assert-True ($iVerze -gt $t.IndexOf('## [Nevydáno]')) 'Nová verze není pod prázdným [Nevydáno].'
    $sekce = $t.Substring($iVerze)
    Assert-True ($sekce.IndexOf('### Přidáno') -lt $sekce.IndexOf('### Opraveno')) 'Kategorie nejsou v pevném pořadí.'
    Assert-True (@([regex]::Matches($sekce, '### Opraveno')).Count -eq 1) 'Kategorie Opraveno je víckrát.'
    Assert-True ($sekce -match 'Stará oprava' -and $sekce -match 'Nová oprava' -and $sekce -match 'Nová věc') 'Položka se ztratila.'
    Assert-True (@(Get-ChildItem -LiteralPath $dir -Filter '*.md').Count -eq 0) 'Úlomky po vydání zůstaly.'
    $r = Invoke-Nastroj $p 'vydani.ps1' @('-Verze', '0.3.0')
    Assert-True ($r.Kod -ne 0) 'Prázdné vydání prošlo.'
}

Test-Scenar '29 — sync-zadani zachová značku a -Update po něm projde' {
    $p = New-Projekt 'sync-update'
    New-Task $p 'Z-RL-001-prvni.md' 'Z-RL-001' 'čeká'
    $null = & pwsh -NoProfile -File (Join-Path $p 'tools/sync-zadani.ps1') 2>&1
    $registr = [IO.File]::ReadAllText((Join-Path $p 'dev/zadani/README.md'))
    Assert-True ($registr -match 'RBAD:PROJEKTOVA-CAST') 'Sync smazal značku projektové části.'

    $vystup = & pwsh -NoProfile -File $installer -Target $p -Update 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "-Update po syncu selhal: $vystup"
    $registr = [IO.File]::ReadAllText((Join-Path $p 'dev/zadani/README.md'))
    Assert-True ($registr -match 'Z-RL-001-prvni\.md') '-Update po syncu smazal seznam.'
}

Test-Scenar '29 — sync vrátí chybějící značku do poškozeného registru' {
    $p = New-Projekt 'sync-oprava'
    $r = Join-Path $p 'dev/zadani/README.md'
    $bez = (([IO.File]::ReadAllText($r)) -split "`n" | Where-Object { $_ -notmatch 'RBAD:PROJEKTOVA-CAST' }) -join "`n"
    [IO.File]::WriteAllText($r, $bez, [Text.UTF8Encoding]::new($false))
    New-Task $p 'Z-RL-001-prvni.md' 'Z-RL-001' 'čeká'
    $null = & pwsh -NoProfile -File (Join-Path $p 'tools/sync-zadani.ps1') 2>&1
    Assert-True ([IO.File]::ReadAllText($r) -match 'RBAD:PROJEKTOVA-CAST') 'Značka se nevrátila.'
    $vystup = & pwsh -NoProfile -File $installer -Target $p -Update 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "-Update po opravě selhal: $vystup"
}

Test-Scenar '30 — zámek po sobě nenechá soubor, ani starý' {
    $p = New-Projekt 'zamek'
    $lock = Join-Path $p 'dev/.rbad.lock'
    # Pozůstatek z verze před 0.14.2.
    [IO.File]::WriteAllText($lock, '', [Text.UTF8Encoding]::new($false))
    $null = & pwsh -NoProfile -File (Join-Path $p 'tools/new-citace.ps1') -Text 'x' 2>&1
    Assert-True ($LASTEXITCODE -eq 0) 'Citace se zámkem selhala.'
    Assert-True (-not (Test-Path -LiteralPath $lock)) 'Soubor zámku zůstal v projektu.'
}

# --- 41: sprint jako dávka zadání ------------------------------------------------------------

function New-Davka {
    # Projekt s gitem a zadáními Z-RL-001…Z-RL-00N ve stavu čeká, každé s polem Ověření.
    param([string] $Jmeno, [int] $Pocet, [string[]] $InstalacniArgumenty = @())
    $p = Join-Path $koren $Jmeno
    New-Item -ItemType Directory -Path $p -Force | Out-Null
    $null = & pwsh -NoProfile -File $installer -Target $p -Popis 'test' -Prefix RL @InstalacniArgumenty 2>&1
    & git -C $p init -q -b (Get-TestVetev $p)
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'zdroj davky')
    foreach ($i in 1..$Pocet) {
        $obsah = "# Z-RL-00$i — zadani $i`n`n| | |`n|---|---|`n| **Stav** | čeká |`n| **Revize** | 1 |`n| **Zdroj** | BUG-RL-00001 |`n" +
            "| **Ověření** | test -- `"cast $i`" |`n| **Vazba** | – |`n| **Výsledek** | – |`n"
        [IO.File]::WriteAllText((Join-Path $p "dev/zadani/Z-RL-00$i-zadani.md"), $obsah, [Text.UTF8Encoding]::new($false))
    }
    $null = Invoke-Nastroj $p 'sync-zadani.ps1'
    return $p
}

function Save-ZadaniCommit {
    # Commit kódu zadání se zprávou „Z-NNN: název“ (BACKLOG 57: set-zadani ji ověřuje); vrátí krátký hash.
    param([string] $Projekt, [string] $Id, [string] $Zprava = "${Id}: zadani")
    $rel = "src/$Id.txt"
    $cesta = Join-Path $Projekt $rel
    New-Item -ItemType Directory -Path (Split-Path -Parent $cesta) -Force | Out-Null
    [IO.File]::AppendAllText($cesta, "$Zprava`n")
    $null = & git -C $Projekt add -- $rel 2>&1
    $v = & git -C $Projekt -c user.email=t@t -c user.name=T commit -q -m $Zprava -- $rel 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0) { throw "Commit '$Zprava' selhal: $v" }
    return (& git -C $Projekt rev-parse --short=7 HEAD).Trim()
}

function Close-Sprint {
    # Odevzdání (DEV) a hned uzavření bez revize (ARCH). Revizi a uzavření s ní ověřuje test-revize.ps1;
    # tady jde o dávku zadání, takže sprint projde oběma fázemi najednou.
    param([string] $Projekt, [string[]] $Argumenty)
    $r = Invoke-Nastroj $Projekt 'close-sprint.ps1' (@('-Faze', 'odevzdani') + $Argumenty)
    if ($r.Kod -ne 0) { return $r }
    return (Invoke-Nastroj $Projekt 'close-sprint.ps1' @('-Faze', 'uzavreni', '-BezRevize', 'sada konzistence revizi neověřuje'))
}

function Get-StavZadani {
    param([string] $Projekt, [string] $Id)
    $f = @(Get-ChildItem -LiteralPath (Join-Path $Projekt 'dev/zadani') -Filter "$Id-*.md" -File)[0]
    return ([regex]::Match([IO.File]::ReadAllText($f.FullName), '(?m)^\|\s*\*\*Stav\*\*\s*\|\s*(.+?)\s*\|').Groups[1].Value)
}

Test-Scenar '41 — dávka zadání: po zadáních, plné ověření jednou na konci' {
    $p = New-Davka 'davka' 3
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Davka', '-Scope', 'Z-RL-001, Z-RL-002, Z-RL-003')
    Assert-True ($r.Kod -eq 0) "Sprint nad třemi zadáními nevznikl: $($r.Vystup)"
    $zaznam = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-*.md' -File)[0]
    $text = [IO.File]::ReadAllText($zaznam.FullName)
    Assert-True ($text -match '## Průběh zadání') 'Záznam nemá tabulku Průběh zadání.'
    Assert-True (@([regex]::Matches($text, '(?m)^\| Z-RL-00\d \| v práci \|')).Count -eq 3) 'Tabulka nemá tři zadání v práci.'
    Assert-True ($text -match 'dávka zadání: Z-RL-001, Z-RL-002, Z-RL-003') 'Pole Cíl bez tématu nenese seznam zadání.'

    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Vysledek', 'Prvni hotovo.')
    Assert-True ($r.Kod -ne 0) 'Hotovo bez commitu a dílčího ověření prošlo.'
    $h1 = Save-ZadaniCommit $p 'Z-RL-001'
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', $h1, '-Vysledek', 'Prvni hotovo.', '-Overeni', 'cast 1: 4 OK')
    Assert-True ($r.Kod -eq 0) "set-zadani hotovo selhal: $($r.Vystup)"
    Assert-True ($r.Vystup -match 'zbývá: Z-RL-002, Z-RL-003') "Chybí přehled zbylých zadání: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-002', '-Stav', 'blokováno', '-Vysledek', 'ESKALACE: chybi udaj.')
    Assert-True ($r.Kod -eq 0) "set-zadani blokováno selhal: $($r.Vystup)"
    Assert-True ((Get-StavZadani $p 'Z-RL-001') -eq 'hotovo' -and (Get-StavZadani $p 'Z-RL-002') -eq 'blokováno') 'Stavy zadání nesedí.'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -eq 0) "check-dev uprostřed dávky hlásí chybu: $($r.Vystup)"

    $r = Close-Sprint $p @('-Vysledek', 'Hotovo.', '-CommitOrVersion', 'ccc3333', '-PlneOvereni', 'plne: 10 OK')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match "Z-RL-003") "Sprint se zadáním v práci šel uzavřít: $($r.Vystup)"

    $h3 = Save-ZadaniCommit $p 'Z-RL-003'
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-003', '-Stav', 'hotovo', '-Commit', $h3, '-Vysledek', 'Treti hotovo.', '-Overeni', 'cast 3: 2 OK')
    Assert-True ($r.Kod -eq 0) "set-zadani Z-RL-003 selhal: $($r.Vystup)"
    $r = Close-Sprint $p @('-Vysledek', 'Hotovo.', '-CommitOrVersion', 'ccc3333')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'PlneOvereni') "Hotový sprint bez plného ověření šel uzavřít: $($r.Vystup)"
    $r = Close-Sprint $p @('-Vysledek', 'Hotovo.', '-CommitOrVersion', 'ccc3333', '-PlneOvereni', 'plne: 10 OK / 0 FAIL')
    Assert-True ($r.Kod -eq 0) "Uzavření dávky selhalo: $($r.Vystup)"

    $archiv = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev/sprinty') -Filter 'sprint-RL-001-*.md' -File)
    Assert-True ($archiv.Count -eq 1) 'Záznam není v archivu.'
    $text = [IO.File]::ReadAllText($archiv[0].FullName)
    Assert-True ($text -match '\| \*\*Plné ověření\*\* \| plne: 10 OK / 0 FAIL \|') 'Záznam nenese výsledek plného ověření.'
    Assert-True ($text -match '\| \*\*Běhy plného ověření\*\* \| 1 \|') 'Záznam nenese počet běhů plného ověření.'
    Assert-True ($text -match "\| Z-RL-001 \| hotovo \| $h1 \| cast 1: 4 OK \|")'Průběh zadání nenese commit a dílčí ověření.'
    Assert-True ($text -match '\| Z-RL-002 \| blokováno \|') 'Průběh zadání nenese blokované zadání.'
    Assert-True ((Get-StavZadani $p 'Z-RL-002') -eq 'blokováno') 'Uzavření přepsalo blokované zadání.'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -eq 0) "check-dev po uzavření dávky hlásí chybu: $($r.Vystup)"
}

Test-Scenar '41 — sprint nad jediným zadáním jen s -Jedine' {
    $p = New-Davka 'jedine' 2
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Jedno', '-Scope', 'Z-RL-001')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match '-Jedine') "Sprint nad jedním zadáním prošel bez -Jedine: $($r.Vystup)"
    Assert-True ($r.Vystup -match 'Z-RL-002') "Chybí nápověda, co ještě čeká: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Dve', '-Scope', 'Z-RL-001, Z-RL-002', '-Jedine')
    Assert-True ($r.Kod -ne 0) '-Jedine prošlo se dvěma zadáními.'
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Jedno', '-Scope', 'Z-RL-001', '-Jedine', '-Cil', 'Jedna veta.')
    Assert-True ($r.Kod -eq 0) "Sprint s -Jedine nevznikl: $($r.Vystup)"
    # Zkratka: jediné zadání uzavře rovnou close-sprint; commit zadání mít musí i tak.
    $null = Save-ZadaniCommit $p 'Z-RL-001'
    $r = Close-Sprint $p @('-Vysledek', 'Hotovo.', '-CommitOrVersion', 'abc1234', '-PlneOvereni', 'plne: 3 OK')
    Assert-True ($r.Kod -eq 0) "Uzavření sprintu s jediným zadáním selhalo: $($r.Vystup)"
    Assert-True ((Get-StavZadani $p 'Z-RL-001') -eq 'hotovo') 'Jediné zadání nezůstalo hotové.'
    Assert-True ((Get-StavZadani $p 'Z-RL-002') -eq 'čeká') 'Zadání mimo sprint změnilo stav.'
}

Test-Scenar '41 — zadání bez pole Ověření do sprintu nejde' {
    $p = New-Davka 'bezovereni' 2
    $f = Join-Path $p 'dev/zadani/Z-RL-002-zadani.md'
    $t = [IO.File]::ReadAllText($f) -replace '(?m)^\| \*\*Ověření\*\* \|.*\r?\n', ''
    [IO.File]::WriteAllText($f, $t, [Text.UTF8Encoding]::new($false))
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'x', '-Scope', 'Z-RL-001, Z-RL-002')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Ověření') "Zadání bez Ověření prošlo: $($r.Vystup)"
    Assert-True ((Get-StavZadani $p 'Z-RL-001') -eq 'čeká') 'Odmítnutý sprint přepnul zadání.'
    $t = [IO.File]::ReadAllText((Join-Path $p 'dev/zadani/Z-RL-001-zadani.md')) -replace '(?m)^(\| \*\*Ověření\*\* \|).*$', '$1 – |'
    [IO.File]::WriteAllText((Join-Path $p 'dev/zadani/Z-RL-001-zadani.md'), $t, [Text.UTF8Encoding]::new($false))
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'x', '-Scope', 'Z-RL-001', '-Jedine')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Ověření') "Prázdné Ověření (pomlčka) prošlo: $($r.Vystup)"
}

Test-Scenar '41 — strop počtu zadání je nastavení projektu' {
    $p = New-Davka 'strop' 4 @('-SprintMax', '3', '-KolOprav', '2')
    $manifest = [IO.File]::ReadAllText((Join-Path $p 'dev/.rbad.json')) | ConvertFrom-Json
    Assert-True ($manifest.hodnoty.SPRINT_MAX -eq '3' -and $manifest.hodnoty.KOL_OPRAV -eq '2') 'Manifest nenese strop sprintu a kol oprav.'
    Assert-True ($manifest.hodnoty.TEST_PLNY -eq $manifest.hodnoty.TEST) 'Plné ověření bez nastavení nepřevzalo příkaz testů.'
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'x', '-Scope', 'Z-RL-001, Z-RL-002, Z-RL-003, Z-RL-004')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'strop je 3') "Sprint nad stropem prošel: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'x', '-Scope', 'Z-RL-001, Z-RL-002, Z-RL-003, Z-RL-004', '-Max', '4')
    Assert-True ($r.Kod -eq 0) "Výslovné zvýšení stropu neprošlo: $($r.Vystup)"
    $agents = [IO.File]::ReadAllText((Join-Path $p 'AGENTS.md'))
    Assert-True ($agents -match 'nejvýš \*\*3\*\*' -and $agents -match 'Po \*\*2\*\* neúspěšných') 'AGENTS.md nenese nastavené stropy.'
}

Test-Scenar '41 — regrese: oprava připíše commit, plné ověření se počítá' {
    $p = New-Davka 'regrese' 2
    $null = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Regrese', '-Scope', 'Z-RL-001, Z-RL-002')
    $h1 = Save-ZadaniCommit $p 'Z-RL-001'
    $h2 = Save-ZadaniCommit $p 'Z-RL-002'
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', $h1, '-Vysledek', 'Prvni.', '-Overeni', 'cast 1: 4 OK')
    Assert-True ($r.Kod -eq 0) "set-zadani Z-RL-001 selhal: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-002', '-Stav', 'hotovo', '-Commit', $h2, '-Vysledek', 'Druhe.', '-Overeni', 'cast 2: 3 OK')
    Assert-True ($r.Kod -eq 0) "set-zadani Z-RL-002 selhal: $($r.Vystup)"
    # Plné ověření selhalo na části 1 → oprava vlastním commitem, dílčí ověření znovu, zápis nad tímž zadáním.
    $h4 = Save-ZadaniCommit $p 'Z-RL-001' 'Z-RL-001: oprava regrese z plného ověření'
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-001', '-Stav', 'hotovo', '-Commit', $h4, '-Vysledek', 'Prvni po oprave regrese.', '-Overeni', 'cast 1: 5 OK')
    Assert-True ($r.Kod -eq 0) "Zápis opravy nad hotovým zadáním selhal: $($r.Vystup)"
    $zaznam = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-*.md' -File)[0]
    Assert-True ([IO.File]::ReadAllText($zaznam.FullName) -match "\| Z-RL-001 \| hotovo \| $h1, $h4 \| cast 1: 5 OK \|") 'Commit opravy se nepřipsal.'
    $r = Close-Sprint $p @('-Vysledek', 'Po regresi hotovo.', '-CommitOrVersion', $h4, '-PlneOvereni', 'plne: 9 OK', '-BehuPlneho', '2')
    Assert-True ($r.Kod -eq 0) "Uzavření po regresi selhalo: $($r.Vystup)"
    $archiv = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev/sprinty') -Filter 'sprint-RL-001-*.md' -File)[0]
    Assert-True ([IO.File]::ReadAllText($archiv.FullName) -match '\| \*\*Běhy plného ověření\*\* \| 2 \|') 'Počet běhů plného ověření se nezapsal.'
}

Test-Scenar '41 — zadání mimo otevřený sprint a stav čeká uvnitř sprintu' {
    $p = New-Davka 'hranice' 3
    $null = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Hranice', '-Scope', 'Z-RL-001, Z-RL-002')
    $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', 'Z-RL-003', '-Stav', 'hotovo', '-Commit', 'aaa1111', '-Vysledek', 'Mimo.', '-Overeni', 'x: 1 OK')
    Assert-True ($r.Kod -ne 0) 'set-zadani zapsal zadání, které ve sprintu není.'
    Assert-True ((Get-StavZadani $p 'Z-RL-003') -eq 'čeká') 'Zadání mimo sprint změnilo stav.'
    $f = Join-Path $p 'dev/zadani/Z-RL-002-zadani.md'
    [IO.File]::WriteAllText($f, ([IO.File]::ReadAllText($f) -replace '\| \*\*Stav\*\* \| v práci \|', '| **Stav** | čeká |'), [Text.UTF8Encoding]::new($false))
    $null = Invoke-Nastroj $p 'sync-zadani.ps1'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match "Z-RL-002 je v rozsahu otevřeného sprintu") "Zadání 'čeká' v otevřeném sprintu prošlo: $($r.Vystup)"
}

# --- 55/56: evidence čtyř druhů, stavy a schvalování (SPEC evidence a revize, kap. 8) -------

function Set-Text {
    # Nahradí v souboru záznamu text (prostý, ne regulární výraz) a ověří, že se něco změnilo.
    param([string] $Soubor, [string] $Co, [string] $Cim)
    $t = [IO.File]::ReadAllText($Soubor)
    if (-not $t.Contains($Co)) { throw "V $Soubor chybí '$Co'." }
    [IO.File]::WriteAllText($Soubor, $t.Replace($Co, $Cim), [Text.UTF8Encoding]::new($false))
}

function Get-Zaznam {
    param([string] $Projekt, [string] $Id)
    $druh = ($Id -replace '-.*$', '').ToLowerInvariant()
    return @(Get-ChildItem -LiteralPath (Join-Path $Projekt "dev/evidence/$druh") -Recurse -Filter "$Id-*.md" -File)[0].FullName
}

Test-Scenar '55 — přechody stavů: povolené projdou, nepovolené selžou s důvodem' {
    $p = New-Projekt 'prechody'
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'pad')
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'gap', '-Nazev', 'rozhodnout')
    $kroky = @(
        @{ A = @('-Id', 'BUG-RL-00001', '-Stav', 'potvrzeny'); Ok = $true }
        @{ A = @('-Id', 'BUG-RL-00001', '-Stav', 'resi-se'); Ok = $false; Duvod = 'new-sprint' }
        @{ A = @('-Id', 'BUG-RL-00001', '-Stav', 'nesmysl'); Ok = $false; Duvod = 'neexistuje' }
        @{ A = @('-Id', 'BUG-RL-00001', '-Stav', 'zamitnuto', '-Duvod', 'není chyba'); Ok = $true }
        @{ A = @('-Id', 'BUG-RL-00001', '-Stav', 'potvrzeny'); Ok = $false; Duvod = 'počátečního stavu' }
        @{ A = @('-Id', 'BUG-RL-00001', '-Stav', 'novy'); Ok = $true }
        @{ A = @('-Id', 'BUG-RL-00001', '-Stav', 'opraveno'); Ok = $false; Duvod = 'převzat' }
        @{ A = @('-Id', 'GAP-RL-00001', '-Stav', 'vyreseno'); Ok = $false; Duvod = 'Rozhodnutí' }
        @{ A = @('-Id', 'GAP-RL-00001', '-Stav', 'vyřešeno'); Ok = $true; Pred = { Set-Text (Get-Zaznam $p 'GAP-RL-00001') "## Rozhodnutí`n`n- zatím žádné" "## Rozhodnutí`n`n- autor 2026-12-01, cit. C-RL-001: necháme Svelte." } }
        @{ A = @('-Id', 'GAP-RL-00001', '-Stav', 'otevreno'); Ok = $false; Duvod = 'ukončený' }
        @{ A = @('-Id', 'BUG-RL-00001', '-Stav', 'potvrzeny', '-Citace', 'C-RL-001'); Ok = $false; Duvod = 'jen ke schválení' }
    )
    foreach ($k in $kroky) {
        if ($k.ContainsKey('Pred')) { & $k.Pred }
        $r = Invoke-Nastroj $p 'set-stav.ps1' $k.A
        if ($k.Ok) { Assert-True ($r.Kod -eq 0) "Povolený přechod $($k.A -join ' ') selhal: $($r.Vystup)" }
        else {
            Assert-True ($r.Kod -ne 0) "Nepovolený přechod $($k.A -join ' ') prošel."
            Assert-True ($r.Vystup -match [regex]::Escape($k.Duvod)) "Přechod $($k.A -join ' ') selhal bez důvodu '$($k.Duvod)': $($r.Vystup)"
        }
    }
    Assert-True ((Get-Zaznam $p 'GAP-RL-00001') -match '[\\/]realizovano[\\/]') 'GAP se nepřesunul do realizovano/.'
    Assert-True ((Get-Zaznam $p 'BUG-RL-00001') -match '[\\/]rozpracovano[\\/]') 'Znovu otevřený BUG není v rozpracovano/.'
    $r = Invoke-Check $p @('-Strict')
    Assert-True ($r.Kod -eq 0) "Po přechodech hlásí kontrola: $($r.Vystup)"
}

Test-Scenar '55 — schválení: bez citace, s otázkou, s návrhem AI a SPEC bez revize selžou, s citací projde' {
    $p = New-Projekt 'schvaleni'
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'req', '-Nazev', 'export')
    $null = Invoke-Nastroj $p 'new-citace.ps1' @('-Text', 'ano, schvaluji export')
    $req = Get-Zaznam $p 'REQ-RL-00001'
    Set-Text $req "## Požadavek`n`nnevyplňuje se" "## Požadavek`n`n- **FR-1:** Dokument jde uložit jako PDF.`n  - **Q1:** Platí to i pro tisk?"

    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'REQ-RL-00001', '-Stav', 'schvaleny')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'citaci autora') "Schválení bez citace prošlo: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'REQ-RL-00001', '-Stav', 'schvaleny', '-Citace', 'C-RL-001')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Q1 \(bez odpovědi\)') "Schválení s otevřenou otázkou prošlo: $($r.Vystup)"
    Set-Text $req '  - **Q1:** Platí to i pro tisk?' "  - **Q1:** Platí to i pro tisk?`n    - **A:** (návrh, AI) Ano, tisk používá stejný náhled."
    $r = Invoke-Nastroj $p 'get-otazky.ps1'
    Assert-True ($r.Vystup -match 'REQ-RL-00001\s+Q1\s+\[návrh AI\] Platí to i pro tisk\?') "get-otazky nevypsal otázku s návrhem: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'REQ-RL-00001', '-Stav', 'schvaleny', '-Citace', 'C-RL-001')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'jen návrh AI') "Schválení s odpovědí jen navrženou AI prošlo: $($r.Vystup)"
    Set-Text $req '(návrh, AI) Ano' 'Ano, cit. C-RL-001.'
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'REQ-RL-00001', '-Stav', 'schvaleny', '-Citace', 'C-009')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'neexistuje') "Schválení s neexistující citací prošlo: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'REQ-RL-00001', '-Stav', 'schvaleny', '-Citace', 'C-RL-001')
    Assert-True ($r.Kod -eq 0) "Schválení s citací a zodpovězenou otázkou selhalo: $($r.Vystup)"
    Assert-True ([IO.File]::ReadAllText($req) -match '\| \*\*Schválil\*\* \| C-RL-001 \(') 'Pole Schválil nenese citaci.'
    $r = Invoke-Nastroj $p 'get-otazky.ps1'
    Assert-True ($r.Vystup -match 'Otevřených otázek: 0') "Zodpovězená otázka se pořád hlásí: $($r.Vystup)"

    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'spec', '-Nazev', 'navrh')
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'SPEC-RL-00001', '-Stav', 'schvalena', '-Citace', 'C-RL-001')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'revizi návrhu') "SPEC bez revize návrhu prošla: $($r.Vystup)"
    $r = Invoke-Check $p @('-Strict')
    Assert-True ($r.Kod -eq 0) "Po schválení hlásí kontrola: $($r.Vystup)"
}

Test-Scenar 'R-003 N6 — prázdné A je otevřená otázka: schválení selže, get-otazky ji vypíše' {
    $p = New-Projekt 'r003-n6'
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'req', '-Nazev', 'export')
    $null = Invoke-Nastroj $p 'new-citace.ps1' @('-Text', 'ano, schvaluji export')
    $req = Get-Zaznam $p 'REQ-RL-00001'
    Set-Text $req "## Požadavek`n`nnevyplňuje se" "## Požadavek`n`n- **FR-1:** Dokument jde uložit jako PDF.`n`n**Q1:** Platí to i pro tisk?\`n**A:**`n"
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'REQ-RL-00001', '-Stav', 'schvaleny', '-Citace', 'C-RL-001')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Q1 \(bez odpovědi\)') "Schválení s prázdnou odpovědí prošlo: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'get-otazky.ps1'
    Assert-True ($r.Vystup -match 'REQ-RL-00001\s+Q1') "get-otazky nevypsal otázku s prázdnou odpovědí: $($r.Vystup)"
    # Odpověď jen se značkou návrhu bez textu je pořád návrh; s textem autora otázku uzavře.
    Set-Text $req '**A:**' '**A:** Ano, cit. C-RL-001.'
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'REQ-RL-00001', '-Stav', 'schvaleny', '-Citace', 'C-RL-001')
    Assert-True ($r.Kod -eq 0) "Schválení s vyplněnou odpovědí selhalo: $($r.Vystup)"
}

Test-Scenar 'R-003 N5 — zdroj jen v závorce: new-sprint i check-dev chtějí hlavní zdroj' {
    $p = New-Projekt 'r003-n5'
    & git -C $p init -q -b dev
    & git -C $p add -A
    & git -C $p -c user.email=t@t -c user.name=T commit -q -m init 2>&1 | Out-Null
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'spec', '-Nazev', 'navrh')
    $obsah = "# Z-RL-001 — zadani`n`n| | |`n|---|---|`n| **Stav** | čeká |`n| **Zdroj** | (SPEC-RL-00001) |`n| **Ověření** | test 1 |`n| **Vazba** | – |`n| **Výsledek** | – |`n"
    [IO.File]::WriteAllText((Join-Path $p 'dev/zadani/Z-RL-001-zadani.md'), $obsah, [Text.UTF8Encoding]::new($false))
    $null = Invoke-Nastroj $p 'sync-zadani.ps1'
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Zkouska', '-Scope', 'Z-RL-001', '-Jedine')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-RL-001: .*mimo závorky') "Sprint se zdrojem jen v závorce vznikl: $($r.Vystup)"
    Assert-True ([IO.File]::ReadAllText((Get-Zaznam $p 'SPEC-RL-00001')) -match '\| \*\*Stav\*\* \| koncept \|') 'Neschválená SPEC se přepnula.'
    Assert-True (@(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-*.md' -File).Count -eq 0) 'Odmítnutý sprint po sobě nechal záznam.'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-RL-001 .*mimo závorky') "check-dev nepoznal zadání bez hlavního zdroje: $($r.Vystup)"
}

# Schválení SPEC s revizí návrhu (otisk těla, změna po revizi, platnost záznamu) ověřuje
# test-revize.ps1: platnou revizi potvrzuje jen new-revize.ps1 -Zaver, ručně psaný záznam nestačí.

Test-Scenar 'get-otazky: otevřený GAP bez Qn se vypíše, rozhodnutý ne' {
    $p = New-Projekt 'otazkygap'
    # GAP z migrace souboru otázek otázku Qn nemá; otázkou na autora je záznam sám.
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'gap', '-Nazev', 'framework pro UI')
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'req', '-Nazev', 'export')
    Set-Text (Get-Zaznam $p 'REQ-RL-00001') "## Rozbor`n" "## Rozbor`n`n**Q1:** Platí to i pro tisk?`n"
    $r = Invoke-Nastroj $p 'get-otazky.ps1'
    Assert-True ($r.Vystup -match 'GAP-RL-00001\s+GAP\s+\[otevřeno\] framework pro UI') "get-otazky nevypsal otevřený GAP: $($r.Vystup)"
    Assert-True ($r.Vystup -match 'REQ-RL-00001\s+Q1\s+\[bez návrhu\]') "get-otazky nevypsal otázku Qn: $($r.Vystup)"
    Assert-True ($r.Vystup -match 'Otevřených otázek: 1\. Otevřených rozhodnutí GAP: 1\.') "Souhrn nesedí: $($r.Vystup)"
    Set-Text (Get-Zaznam $p 'GAP-RL-00001') "## Rozhodnutí`n`n- zatím žádné" "## Rozhodnutí`n`n- autor 2026-12-01: Svelte."
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'GAP-RL-00001', '-Stav', 'vyreseno')
    Assert-True ($r.Kod -eq 0) "GAP nešel rozhodnout: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'get-otazky.ps1'
    Assert-True ($r.Vystup -notmatch 'GAP-RL-00001' -and $r.Vystup -match 'rozhodnutí GAP: 0\.') "Rozhodnutý GAP se pořád vypisuje: $($r.Vystup)"
}

Test-Scenar '55 — vypnuté citace: -Vyrok projde, -Citace selže s nápovědou' {
    $p = Join-Path $koren 'bezcitaci'
    New-Item -ItemType Directory -Path $p -Force | Out-Null
    $null = & pwsh -NoProfile -File $installer -Target $p -Popis 'test' -Prefix RL -Citace vypnuto 2>&1
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'req', '-Nazev', 'export')
    Set-Text (Get-Zaznam $p 'REQ-RL-00001') "## Požadavek`n`nnevyplňuje se" "## Požadavek`n`n- **FR-1:** PDF."
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'REQ-RL-00001', '-Stav', 'schvaleny', '-Citace', 'C-RL-001')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match '-Vyrok') "-Citace při vypnutých citacích prošla bez nápovědy: $($r.Vystup)"
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'REQ-RL-00001', '-Stav', 'schvaleny', '-Vyrok', 'ano, tak to udělej')
    Assert-True ($r.Kod -eq 0) "Schválení výrokem selhalo: $($r.Vystup)"
    Assert-True ([IO.File]::ReadAllText((Get-Zaznam $p 'REQ-RL-00001')) -match 'ano, tak to udělej') 'Výrok se nezapsal do pole Schválil.'
    $r = Invoke-Check $p @('-Strict')
    Assert-True ($r.Kod -eq 0) "Po schválení výrokem hlásí kontrola: $($r.Vystup)"
}

Test-Scenar '55 — původní číslo: set-stav -Id P-083 najde REQ-00083, nejednoznačné selže' {
    $p = New-Projekt 'puvodni'
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'req', '-Nazev', 'migrovany')
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'migrovana')
    Set-Text (Get-Zaznam $p 'REQ-RL-00001') '| **Souvislosti** | žádné |' "| **Souvislosti** | žádné |`n| **Původní ID** | P-083 |"
    Set-Text (Get-Zaznam $p 'BUG-RL-00001') '| **Souvislosti** | žádné |' "| **Souvislosti** | žádné |`n| **Původní ID** | B-124 |"
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'P-83', '-Stav', 'upresnuje-se')
    Assert-True ($r.Kod -eq 0 -and $r.Vystup -match 'REQ-RL-00001 \(P-83\)') "Původní číslo se nepřeložilo: $($r.Vystup)"
    Set-Text (Get-Zaznam $p 'BUG-RL-00001') '| **Původní ID** | B-124 |' '| **Původní ID** | P-083 |'
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'P-083', '-Stav', 'odlozeno', '-Duvod', 'x')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'REQ-RL-00001' -and $r.Vystup -match 'BUG-RL-00001') "Nejednoznačné číslo prošlo, nebo nevypsalo oba: $($r.Vystup)"
}

Test-Scenar '55 — new-sprint: zdroj zadání podle tabulky (SPEC, REQ s FR, REQ bez FR, BUG, GAP)' {
    $p = New-Projekt 'zdrojsprintu'
    & git -C $p init -q -b dev
    & git -C $p add -A
    & git -C $p -c user.email=t@t -c user.name=T commit -q -m init 2>&1 | Out-Null
    $null = Invoke-Nastroj $p 'new-citace.ps1' @('-Text', 'schvaluji')
    foreach ($z in @(@('spec', 'navrh'), @('req', 'velky'), @('req', 'maly'), @('bug', 'chyba'), @('gap', 'dluh'))) {
        $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', $z[0], '-Nazev', $z[1])
    }
    Set-Text (Get-Zaznam $p 'REQ-RL-00001') "## Požadavek`n`nnevyplňuje se" "## Požadavek`n`n- **FR-1:** Něco."
    $zdroje = @('SPEC-RL-00001 (REQ-RL-00001 FR-1)', 'REQ-RL-00001', 'REQ-RL-00002', 'BUG-RL-00001, BUG-RL-00001', 'GAP-RL-00001')
    for ($i = 1; $i -le 5; $i++) {
        $obsah = "# Z-RL-00$i — zadani $i`n`n| | |`n|---|---|`n| **Stav** | čeká |`n| **Zdroj** | $($zdroje[$i - 1]) |`n| **Ověření** | test $i |`n| **Vazba** | – |`n| **Výsledek** | – |`n"
        [IO.File]::WriteAllText((Join-Path $p "dev/zadani/Z-RL-00$i-zadani.md"), $obsah, [Text.UTF8Encoding]::new($false))
    }
    $null = Invoke-Nastroj $p 'sync-zadani.ps1'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -eq 0) "Zadání se zdroji v evidenci hlásí chybu: $($r.Vystup)"

    # Pomlčka '—' z výstupu podprocesu přežije jen v konzoli UTF-8; v kódové stránce 852 (běh bez konzole)
    # z ní je '-', proto ji vzor bere obě.
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Zdroje', '-Scope', 'Z-RL-001, Z-RL-002, Z-RL-003, Z-RL-004, Z-RL-005', '-Max', '9')
    Assert-True ($r.Kod -ne 0) 'Sprint s neschválenými zdroji vznikl.'
    Assert-True ($r.Vystup -match "Z-RL-001: zdroj SPEC-RL-00001 [—-] SPEC musí být 'schválená'") "Chybí důvod u SPEC: $($r.Vystup)"
    Assert-True ($r.Vystup -match "Z-RL-002: zdroj REQ-RL-00001 [—-] REQ s FR-n musí být 'schválený'") "Chybí důvod u REQ s FR: $($r.Vystup)"
    Assert-True ($r.Vystup -match 'Z-RL-005: zdroj GAP-RL-00001 [—-] GAP nemá vyplněný oddíl Rozhodnutí') "Chybí důvod u GAP: $($r.Vystup)"
    Assert-True ($r.Vystup -notmatch 'Z-RL-003:' -and $r.Vystup -notmatch 'Z-RL-004:') "Malý REQ nebo BUG neprošel: $($r.Vystup)"
    Assert-True (@(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-*.md' -File).Count -eq 0) 'Odmítnutý sprint po sobě nechal záznam.'

    # Neexistující zdroj.
    Set-Text (Join-Path $p 'dev/zadani/Z-RL-003-zadani.md') '| **Zdroj** | REQ-RL-00002 |' '| **Zdroj** | chat |'
    # Pomlčka '—' z výstupu podprocesu přežije jen v konzoli UTF-8; v kódové stránce 852 (běh bez konzole)
    # z ní je '-', proto ji vzor bere obě.
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Zdroje', '-Scope', 'Z-RL-003, Z-RL-004')
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-RL-003: pole Zdroj') "Zadání bez zdroje prošlo: $($r.Vystup)"
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'Z-RL-003 čeká, ale pole Zdroj') "check-dev nepoznal zadání bez zdroje: $($r.Vystup)"
    Set-Text (Join-Path $p 'dev/zadani/Z-RL-003-zadani.md') '| **Zdroj** | chat |' '| **Zdroj** | REQ-RL-00002 |'

    # Splnit podmínky: REQ schválit, GAP rozhodnout, SPEC ve stavu schválená (schválení s revizí ověřuje scénář 56.4).
    $null = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'REQ-RL-00001', '-Stav', 'schvaleny', '-Citace', 'C-RL-001')
    Set-Text (Get-Zaznam $p 'GAP-RL-00001') "## Rozhodnutí`n`n- zatím žádné" "## Rozhodnutí`n`n- autor, cit. C-RL-001: splatit."
    Set-Text (Get-Zaznam $p 'SPEC-RL-00001') '| **Stav** | koncept |' '| **Stav** | schválená |'
    Set-Text (Get-Zaznam $p 'SPEC-RL-00001') '| **Schválil** | – |' '| **Schválil** | C-RL-001 (2026-12-01) |'
    # Pomlčka '—' z výstupu podprocesu přežije jen v konzoli UTF-8; v kódové stránce 852 (běh bez konzole)
    # z ní je '-', proto ji vzor bere obě.
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Zdroje', '-Scope', 'Z-RL-001, Z-RL-002, Z-RL-003, Z-RL-004, Z-RL-005', '-Max', '9')
    Assert-True ($r.Kod -eq 0) "Sprint se splněnými podmínkami nevznikl: $($r.Vystup)"
    $ocekavane = @{ 'SPEC-RL-00001' = 'realizuje se'; 'REQ-RL-00001' = 'realizuje se'; 'REQ-RL-00002' = 'realizuje se'; 'BUG-RL-00001' = 'řeší se'; 'GAP-RL-00001' = 'řeší se' }
    foreach ($id in $ocekavane.Keys) {
        $t = [IO.File]::ReadAllText((Get-Zaznam $p $id))
        Assert-True ($t -match "\| \*\*Stav\*\* \| $($ocekavane[$id]) \|") "$id se nepřepnul na '$($ocekavane[$id])'."
    }
    $zaznam = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-*.md' -File)[0]
    $head = (& git -C $p rev-parse HEAD).Trim()
    Assert-True ([IO.File]::ReadAllText($zaznam.FullName) -match "\| \*\*Výchozí commit\*\* \| $head \|") 'Záznam sprintu nenese Výchozí commit.'
    $r = Invoke-Check $p @('-Strict')
    Assert-True ($r.Kod -eq 0) "Po založení sprintu hlásí kontrola: $($r.Vystup)"
}

Test-Scenar '55 — check-dev: Stav proti složce, duplicitní Qn, schválení bez citace' {
    $p = New-Projekt 'invarianty'
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'pad')
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'req', '-Nazev', 'export')
    Set-Text (Get-Zaznam $p 'BUG-RL-00001') '| **Stav** | nový |' '| **Stav** | opraveno |'
    Set-Text (Get-Zaznam $p 'REQ-RL-00001') '| **Stav** | nový |' '| **Stav** | schválený |'
    Set-Text (Get-Zaznam $p 'REQ-RL-00001') "## Rozbor`n" "## Rozbor`n`n**Q1:** první?\`n**Q1:** znovu?`n"
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0) 'Rozbité invarianty prošly.'
    Assert-True ($r.Vystup -match "BUG-RL-00001 má Stav 'opraveno', ale leží ve složce rozpracovano/") "Rozpor složky a Stavu prošel: $($r.Vystup)"
    Assert-True ($r.Vystup -match 'REQ-RL-00001 má otázku Q1 víckrát') "Duplicitní Qn prošlo: $($r.Vystup)"
    Assert-True ($r.Vystup -match "REQ-RL-00001 je 'schválený', ale pole Schválil") "Schválení bez citace prošlo: $($r.Vystup)"
    Assert-True ($r.Vystup -match "REQ-RL-00001 je 'schválený', ale má otevřené otázky") "Schválení s otázkou prošlo: $($r.Vystup)"
}

Test-Scenar 'Q3 — zadání Z-RL-1000 a sprint 1000 projdou celým cyklem' {
    $p = New-Projekt 'tisic'
    & git -C $p init -q -b dev
    $null = Invoke-Nastroj $p 'new-zaznam.ps1' @('-Druh', 'bug', '-Nazev', 'zdroj')
    # Autor RL už má za sebou 999 sprintů (stačí poslední) a zadání do Z-RL-999.
    [IO.File]::WriteAllText((Join-Path $p 'dev/sprinty/sprint-RL-999-2026-01-01-x.md'), "# Sprint RL-999`n", [Text.UTF8Encoding]::new($false))
    $index = Join-Path $p 'dev/SPRINTY.md'
    [IO.File]::WriteAllText($index, ([IO.File]::ReadAllText($index).TrimEnd() +
            "`n| RL-999 | x | 2026-01-01 | 2026-01-01 | 1 min | hotovo | abc | Z-RL-998 | [sprint-RL-999](sprinty/sprint-RL-999-2026-01-01-x.md) |`n"), [Text.UTF8Encoding]::new($false))
    foreach ($c in @(998, 999, 1000)) {
        $stav = if ($c -eq 998) { 'převzato' } else { 'čeká' }
        $obsah = "# Z-RL-$c — zadani $c`n`n| | |`n|---|---|`n| **Stav** | $stav |`n| **Zdroj** | BUG-RL-00001 |`n| **Ověření** | test $c |`n| **Vazba** | – |`n| **Výsledek** | commit abc, převzato |`n"
        [IO.File]::WriteAllText((Join-Path $p "dev/zadani/Z-RL-$c-zadani.md"), $obsah, [Text.UTF8Encoding]::new($false))
    }
    $null = Invoke-Nastroj $p 'sync-zadani.ps1'
    $registr = [IO.File]::ReadAllText((Join-Path $p 'dev/zadani/README.md'))
    Assert-True ($registr.IndexOf('[Z-RL-999]') -lt $registr.IndexOf('[Z-RL-1000]') -and $registr -match '\| RL-1000 \| \[Z-RL-1000\]') 'Registr neřadí Z-RL-1000 za Z-RL-999 podle hodnoty.'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -eq 0) "Projekt se Z-RL-1000 hlásí chybu: $($r.Vystup)"

    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'Tisic', '-Scope', 'Z-RL-1000, Z-RL-999')
    Assert-True ($r.Kod -eq 0) "Sprint nad Z-RL-1000 nevznikl: $($r.Vystup)"
    $zaznam = @(Get-ChildItem -LiteralPath (Join-Path $p 'dev') -Filter 'sprint-RL-1000-*.md' -File)
    Assert-True ($zaznam.Count -eq 1) 'Nevznikl sprint RL-1000.'
    Assert-True ((Get-StavZadani $p 'Z-RL-1000') -eq 'v práci' -and (Get-StavZadani $p 'Z-RL-999') -eq 'v práci') 'Z-RL-1000 nebo Z-RL-999 se nepřeply na v práci.'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -eq 0) "Běžící sprint 1000 hlásí chybu: $($r.Vystup)"
    foreach ($id in @('Z-RL-1000', 'Z-RL-999')) {
        $h = Save-ZadaniCommit $p $id
        $r = Invoke-Nastroj $p 'set-zadani.ps1' @('-Id', $id, '-Stav', 'hotovo', '-Commit', $h,'-Vysledek', 'Hotovo.', '-Overeni', 'x: 1 OK')
        Assert-True ($r.Kod -eq 0) "set-zadani $id selhal: $($r.Vystup)"
    }
    $r = Invoke-Nastroj $p 'set-mereni.ps1' @('-Sprint', 'RL-1000', '-Tokeny', '10', '-Volani', '1', '-DobaMs', '1000')
    Assert-True ($r.Kod -eq 0) "set-mereni sprintu 1000 selhal: $($r.Vystup)"
    $r = Close-Sprint $p @('-Vysledek', 'Hotovo.', '-CommitOrVersion', 'bbb2222', '-PlneOvereni', 'plne: 2 OK')
    Assert-True ($r.Kod -eq 0) "Uzavření sprintu 1000 selhalo: $($r.Vystup)"
    Assert-True (@(Get-ChildItem -LiteralPath (Join-Path $p 'dev/sprinty') -Filter 'sprint-RL-1000-*.md' -File).Count -eq 1) 'Sprint RL-1000 není v archivu.'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -eq 0) "Po uzavření sprintu 1000 hlásí kontrola: $($r.Vystup)"
}

Remove-Item -LiteralPath $koren -Recurse -Force -ErrorAction SilentlyContinue

$selhalo = @($vysledky | Where-Object { -not $_.Ok })
Write-Host ''
if ($selhalo.Count -eq 0) {
    Write-Host "Konzistence: $($vysledky.Count) scénářů, všechny prošly." -ForegroundColor Green
    exit 0
}
Write-Host "Selhalo $($selhalo.Count) z $($vysledky.Count) scénářů." -ForegroundColor Red
exit 1
