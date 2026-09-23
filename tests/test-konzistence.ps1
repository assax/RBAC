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

$koren = Join-Path ([IO.Path]::GetTempPath()) ('rbad-kons-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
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
    param([string] $Jmeno)
    $p = Join-Path $koren $Jmeno
    New-Item -ItemType Directory -Path $p -Force | Out-Null
    $null = & pwsh -NoProfile -File $installer -Target $p -Popis 'test' 2>&1
    return $p
}

function Invoke-Check {
    param([string] $Projekt, [string[]] $Argumenty = @())
    $vystup = & pwsh -NoProfile -File (Join-Path $Projekt 'tools/check-dev.ps1') @Argumenty 2>&1 | Out-String
    return [pscustomobject]@{ Kod = $LASTEXITCODE; Vystup = $vystup }
}

function New-Task {
    param([string] $Projekt, [string] $Soubor, [string] $Id, [string] $Stav, [string] $Vysledek = '–')
    $obsah = @"
# $Id — zkouška

| | |
|---|---|
| **Stav** | $Stav |
| **Vazba** | P-001 |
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
    New-Task $p 'Z-001-a.md' 'Z-001' 'hotovo' 'commit abc, hotovo'
    New-Task $p 'Z-001-b.md' 'Z-001' 'hotovo' 'commit abc, hotovo'
    Add-RadekRegistru $p 'Z-001' 'Z-001-a.md' 'hotovo'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0) 'Duplicitní ID prošlo.'
    Assert-True ($r.Vystup -match 'víc souborů') "Chybí konkrétní vysvětlení: $($r.Vystup)"
}

Test-Scenar 'F05 — rozpor mezi stavem v souboru a v registru se odmítne' {
    $p = New-Projekt 'rozpor'
    New-Task $p 'Z-001-a.md' 'Z-001' 'hotovo' 'commit abc, hotovo'
    Add-RadekRegistru $p 'Z-001' 'Z-001-a.md' 'čeká'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0) 'Rozporný stav prošel.'
    Assert-True ($r.Vystup -match 'v registru') "Chybí konkrétní vysvětlení: $($r.Vystup)"
}

Test-Scenar 'F05 — hotový task s prázdným Výsledkem se odmítne' {
    $p = New-Projekt 'bezvysledku'
    New-Task $p 'Z-001-a.md' 'Z-001' 'hotovo' '–'
    Add-RadekRegistru $p 'Z-001' 'Z-001-a.md' 'hotovo'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0) 'Hotový task bez výsledku prošel.'
    Assert-True ($r.Vystup -match 'Výsledek je prázdné') "Chybí konkrétní vysvětlení: $($r.Vystup)"
}

Test-Scenar 'F05 — registr odkazující na jiný soubor se odmítne' {
    $p = New-Projekt 'spatnyodkaz'
    New-Task $p 'Z-001-skutecny.md' 'Z-001' 'čeká'
    Add-RadekRegistru $p 'Z-001' 'Z-001-jiny.md' 'čeká'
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
    $f = Join-Path $p 'dev/zadani/FRONTA.md'
    $text = [IO.File]::ReadAllText($f).TrimEnd() + "`n- Z-042 další na řadě`n"
    [IO.File]::WriteAllText($f, $text, [Text.UTF8Encoding]::new($false))
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0) 'Fronta na neexistující zadání prošla.'
}

Test-Scenar 'F05 — platný celý cyklus zůstane zelený' {
    $p = New-Projekt 'zeleny'
    New-Task $p 'Z-001-prvni.md' 'Z-001' 'hotovo' 'commit abc123, přidán modul'
    Add-RadekRegistru $p 'Z-001' 'Z-001-prvni.md' 'hotovo'
    New-Task $p 'Z-002-druhy.md' 'Z-002' 'čeká'
    Add-RadekRegistru $p 'Z-002' 'Z-002-druhy.md' 'čeká'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -eq 0) "Platný cyklus hlásí chyby: $($r.Vystup)"
}

Test-Scenar 'F05 — nové stavy blokováno a převzato jsou platné' {
    $p = New-Projekt 'novestavy'
    New-Task $p 'Z-001-a.md' 'Z-001' 'blokováno'
    Add-RadekRegistru $p 'Z-001' 'Z-001-a.md' 'blokováno'
    New-Task $p 'Z-002-b.md' 'Z-002' 'převzato' 'commit def456, ověřeno proti kritériím'
    Add-RadekRegistru $p 'Z-002' 'Z-002-b.md' 'převzato'
    $r = Invoke-Check $p
    Assert-True ($r.Kod -eq 0) "Nové stavy hlásí chyby: $($r.Vystup)"
}

Test-Scenar '-Strict počítá upozornění jako chyby' {
    $p = New-Projekt 'strict'
    $status = Join-Path $p 'dev/agent-architekt.md'
    $text = [IO.File]::ReadAllText($status) + ("`nřádek navíc" * 200)
    [IO.File]::WriteAllText($status, $text, [Text.UTF8Encoding]::new($false))

    $r = Invoke-Check $p
    Assert-True ($r.Kod -eq 0) 'Bez -Strict má upozornění vracet nulu.'
    $r = Invoke-Check $p @('-Strict')
    Assert-True ($r.Kod -ne 0) '-Strict upozornění neznamenalo chybu.'
}

Test-Scenar 'A04 — sync-zadani odvodí registr z hlaviček' {
    $p = New-Projekt 'sync'
    New-Task $p 'Z-001-prvni.md' 'Z-001' 'hotovo' 'commit abc123, přidán modul'
    New-Task $p 'Z-002-druhy.md' 'Z-002' 'čeká'

    # Registr je zatím prázdný, takže check-dev musí křičet.
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0) 'Chybějící řádky registru prošly.'

    $vystup = & pwsh -NoProfile -File (Join-Path $p 'tools/sync-zadani.ps1') 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "sync-zadani selhal: $vystup"

    $r = Invoke-Check $p
    Assert-True ($r.Kod -eq 0) "Po syncu hlásí check-dev chyby: $($r.Vystup)"

    $registr = [IO.File]::ReadAllText((Join-Path $p 'dev/zadani/README.md'))
    Assert-True ($registr -match '\| 001 \| \[Z-001\]\(Z-001-prvni\.md\)') 'Řádek Z-001 nevznikl.'
    Assert-True ($registr -match 'Šablona' -or $registr -match 'Proč to existuje') `
        'Sync smazal hlavičku registru; měl přepsat jen seznam.'
}

Test-Scenar 'A04 — sync-zadani -Check pozná rozejití' {
    $p = New-Projekt 'synccheck'
    New-Task $p 'Z-001-prvni.md' 'Z-001' 'čeká'
    $null = & pwsh -NoProfile -File (Join-Path $p 'tools/sync-zadani.ps1') 2>&1

    $null = & pwsh -NoProfile -File (Join-Path $p 'tools/sync-zadani.ps1') -Check 2>&1
    Assert-True ($LASTEXITCODE -eq 0) '-Check hlásí rozejití u srovnaného registru.'

    # Stav v hlavičce se změní; registr zůstane starý.
    New-Task $p 'Z-001-prvni.md' 'Z-001' 'hotovo' 'commit abc, hotovo'
    $null = & pwsh -NoProfile -File (Join-Path $p 'tools/sync-zadani.ps1') -Check 2>&1
    Assert-True ($LASTEXITCODE -ne 0) '-Check nepoznal, že se registr rozešel s hlavičkou.'
}

function Invoke-Nastroj {
    param([string] $Projekt, [string] $Nastroj, [string[]] $Argumenty = @())
    $vystup = & pwsh -NoProfile -File (Join-Path $Projekt "tools/$Nastroj") @Argumenty 2>&1 | Out-String
    return [pscustomobject]@{ Kod = $LASTEXITCODE; Vystup = $vystup }
}

Test-Scenar '17 — hotový sprint se zadáním ve stavu čeká se odmítne' {
    $p = New-Projekt 'sprintzadani'
    New-Task $p 'Z-003-a.md' 'Z-003' 'čeká'
    $null = Invoke-Nastroj $p 'sync-zadani.ps1'
    [IO.File]::WriteAllText((Join-Path $p 'dev/sprinty/sprint-001-zkouska.md'), "# Sprint 001`n", [Text.UTF8Encoding]::new($false))
    $index = Join-Path $p 'dev/SPRINTY.md'
    $it = [IO.File]::ReadAllText($index).TrimEnd() +
        "`n| 001 | zkouška | 2026-01-01 | 2026-01-02 | 1d | hotovo | – | Z-003 | [sprint-001](sprinty/sprint-001-zkouska.md) |`n"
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
        "`n| 001 | x | 2026-01-01 | – | – | běží | – | Z-001 | [sprint-001](sprint-001-2026-01-01-x.md) |`n"
    [IO.File]::WriteAllText($index, $it, [Text.UTF8Encoding]::new($false))
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'nemá pole Cíl') "Sprint bez cíle prošel: $($r.Vystup)"
}

Test-Scenar '36.6 — sprint bez zadání Z-NNN nevznikne' {
    $p = New-Projekt 'bezzadani'
    & git -C $p init -q
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'x', '-Cil', 'y.', '-Scope', 'BACKLOG 3')
    Assert-True ($r.Kod -ne 0) 'Sprint s rozsahem BACKLOG prošel.'
    $r = Invoke-Nastroj $p 'new-sprint.ps1' @('-Title', 'x', '-Cil', 'y.', '-Scope', 'Z-009')
    Assert-True ($r.Kod -ne 0) 'Sprint nad neexistujícím zadáním prošel.'
}

Test-Scenar '38 — položka mimo složku stavu se odmítne' {
    $p = New-Projekt 'mimostav'
    [IO.File]::WriteAllText((Join-Path $p 'dev/pozadavky/P-001-x.md'), "# P-001 — x`n", [Text.UTF8Encoding]::new($false))
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'mimo složku stavu') "Položka mimo stav prošla: $($r.Vystup)"
}

Test-Scenar '38 — stejné číslo ve dvou složkách se odmítne' {
    $p = New-Projekt 'dvojice'
    $null = Invoke-Nastroj $p 'new-polozka.ps1' @('-Druh', 'pozadavek', '-Nazev', 'jedna')
    Copy-Item (Join-Path $p 'dev/pozadavky/rozpracovano/P-001-jedna.md') (Join-Path $p 'dev/pozadavky/zamitnuto/P-001-jedna.md')
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'P-001 je víckrát') "Duplicita prošla: $($r.Vystup)"
}

Test-Scenar '38 — odložení bez důvodu nástroj odmítne a ruční přesun chytí kontrola' {
    $p = New-Projekt 'bezduvodu'
    $null = Invoke-Nastroj $p 'new-polozka.ps1' @('-Druh', 'chyba', '-Nazev', 'pad')
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'B-001', '-Stav', 'odlozeno')
    Assert-True ($r.Kod -ne 0) 'Odložení bez důvodu prošlo.'
    Move-Item (Join-Path $p 'dev/chyby/rozpracovano/B-001-pad.md') (Join-Path $p 'dev/chyby/odlozeno/B-001-pad.md')
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'nemá pole Důvod') "Ruční přesun bez důvodu prošel: $($r.Vystup)"
}

Test-Scenar '38 — zastaralý přehled INDEX.md se odmítne' {
    $p = New-Projekt 'index'
    $null = Invoke-Nastroj $p 'new-polozka.ps1' @('-Druh', 'pozadavek', '-Nazev', 'jedna')
    $r = Invoke-Check $p
    Assert-True ($r.Kod -eq 0) "Po nástroji hlásí kontrola chybu: $($r.Vystup)"
    [IO.File]::WriteAllText((Join-Path $p 'dev/pozadavky/rozpracovano/P-002-rucne.md'), "# P-002 — ručně`n", [Text.UTF8Encoding]::new($false))
    $r = Invoke-Check $p
    Assert-True ($r.Kod -ne 0 -and $r.Vystup -match 'INDEX.md neodpovídá') "Zastaralý přehled prošel: $($r.Vystup)"
}

Test-Scenar '38.3 — do realizovano jde položka jen se zadáním' {
    $p = New-Projekt 'realizace'
    $null = Invoke-Nastroj $p 'new-polozka.ps1' @('-Druh', 'pozadavek', '-Nazev', 'jedna')
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'P-001', '-Stav', 'realizovano')
    Assert-True ($r.Kod -ne 0) 'Realizace bez zadání prošla.'
    $r = Invoke-Nastroj $p 'set-stav.ps1' @('-Id', 'P-001', '-Stav', 'realizovano', '-Zadani', 'Z-001')
    Assert-True ($r.Kod -eq 0) "Realizace se zadáním selhala: $($r.Vystup)"
    Assert-True (Test-Path -LiteralPath (Join-Path $p 'dev/pozadavky/realizovano/P-001-jedna.md')) 'Soubor se nepřesunul.'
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
    New-Task $p 'Z-001-prvni.md' 'Z-001' 'čeká'
    $null = & pwsh -NoProfile -File (Join-Path $p 'tools/sync-zadani.ps1') 2>&1
    $registr = [IO.File]::ReadAllText((Join-Path $p 'dev/zadani/README.md'))
    Assert-True ($registr -match 'RBAD:PROJEKTOVA-CAST') 'Sync smazal značku projektové části.'

    $vystup = & pwsh -NoProfile -File $installer -Target $p -Update 2>&1 | Out-String
    Assert-True ($LASTEXITCODE -eq 0) "-Update po syncu selhal: $vystup"
    $registr = [IO.File]::ReadAllText((Join-Path $p 'dev/zadani/README.md'))
    Assert-True ($registr -match 'Z-001-prvni\.md') '-Update po syncu smazal seznam.'
}

Test-Scenar '29 — sync vrátí chybějící značku do poškozeného registru' {
    $p = New-Projekt 'sync-oprava'
    $r = Join-Path $p 'dev/zadani/README.md'
    $bez = (([IO.File]::ReadAllText($r)) -split "`n" | Where-Object { $_ -notmatch 'RBAD:PROJEKTOVA-CAST' }) -join "`n"
    [IO.File]::WriteAllText($r, $bez, [Text.UTF8Encoding]::new($false))
    New-Task $p 'Z-001-prvni.md' 'Z-001' 'čeká'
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

Remove-Item -LiteralPath $koren -Recurse -Force -ErrorAction SilentlyContinue

$selhalo = @($vysledky | Where-Object { -not $_.Ok })
Write-Host ''
if ($selhalo.Count -eq 0) {
    Write-Host "Konzistence: $($vysledky.Count) scénářů, všechny prošly." -ForegroundColor Green
    exit 0
}
Write-Host "Selhalo $($selhalo.Count) z $($vysledky.Count) scénářů." -ForegroundColor Red
exit 1
