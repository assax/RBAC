<#
.SYNOPSIS
Nainstaluje nebo aktualizuje procesní flow (RBAD) v cílovém projektu.

.DESCRIPTION
Režim install (výchozí) vytvoří v cílové složce generované procesní soubory a jednorázové
seed soubory. Režim -Update přegeneruje pouze procesní soubory podle aktuálního RBAD;
seed soubory, statusy, zadání ani záznamy sprintů se nedotkne.

Generované soubory nemá v projektu nikdo jako vlastníka – opravují se zde v RBAD
a do projektu se vrací přegenerováním.

.EXAMPLE
.\install.ps1 -Target C:\MyWork\_project\novy-projekt -Popis 'Jedna věta o projektu.' `
  -Stack 'C# / .NET 9' -Build 'dotnet build' -Test 'dotnet test'

.EXAMPLE
.\install.ps1 -Target C:\MyWork\_project\novy-projekt -Update
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string] $Target,

    [switch] $Update,

    [string] $Projekt,
    [string] $Popis,
    [string] $Stack,
    [string] $Build,
    [string] $Test,
    # Zdroj pravdy o obsahu: složka, nebo jediný soubor. Bezpečný název bez oddělovačů a bez '..'.
    [ValidatePattern('^[A-Za-z0-9](?:[A-Za-z0-9._-]*[A-Za-z0-9])?$')]
    [string] $Koncept,

    # Zdroj pravdy o architektuře: soubor, nebo složka. Stejné omezení.
    [ValidatePattern('^[A-Za-z0-9](?:[A-Za-z0-9._-]*[A-Za-z0-9])?$')]
    [string] $Architektura,

    # Evidence citací autora. Je to vlastní evidence RBAD, ne část konceptu, proto se
    # konfiguruje zvlášť: když je -Koncept jediný soubor, nedá se do něj nic vnořit.
    # Hodnota 'vypnuto' evidenci nezaloží a nástroj citací se nenainstaluje.
    [ValidatePattern('^(vypnuto|[A-Za-z0-9](?:[A-Za-z0-9._/-]*[A-Za-z0-9])?)$')]
    [string] $Citace,

    # Evidence otevřených otázek na autora. Stejná pravidla jako -Citace.
    [ValidatePattern('^(vypnuto|[A-Za-z0-9](?:[A-Za-z0-9._/-]*[A-Za-z0-9])?)$')]
    [string] $Otazky,
    [string] $VetevVyvoj,
    [string] $VetevVydani,

    [switch] $Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RBADVerze = '0.14.1'
# Skript žije v <repo>/vX.Y.Z/. Zdroje bere ze své složky, ale do projektu se propisuje kořen
# repozitáře – cesta uložená v projektu tak přežije vydání nové verze.
$RBADRoot = $PSScriptRoot
$RBADRepo = if ((Split-Path -Leaf $PSScriptRoot) -match '^v\d+\.\d+\.\d+$') {
    Split-Path -Parent $PSScriptRoot
}
else { $PSScriptRoot }
$Utf8 = [Text.UTF8Encoding]::new($false)
# Skripty se zapisují s BOM. Windows PowerShell 5.1 čte soubor bez BOM v systémové kódové
# stránce a diakritika mu rozbije parsování; pwsh 7 zvládne obojí. Markdown a JSON zůstávají
# bez BOM. Na otisky v manifestu to nemá vliv – hashuje se text, a ReadAllText BOM odstraní.
$Utf8Bom = [Text.UTF8Encoding]::new($true)

# Soubory, které RBAD vlastní a při -Update přepisuje.
$Generovane = @(
    'AGENTS.md',
    'dev/README.md',
    'dev/zadani/README.md',
    'tools/rbad-lib.ps1',
    'tools/new-sprint.ps1',
    'tools/close-sprint.ps1',
    'tools/check-dev.ps1',
    'tools/new-citace.ps1',
    'tools/claim-role.ps1',
    'tools/sync-zadani.ps1',
    'tools/check-vlastnictvi.ps1',
    'tools/install-hooks.ps1',
    'dev/revize/README.md'
)

# Značka, za kterou v generovaném souboru začíná projektový obsah; ten se při -Update zachová.
$Marker = '<!-- RBAD:PROJEKTOVA-CAST'

# Seed soubory, jejichž *procesní hlavička* patří RBAD, zatímco data pod značkou patří projektu.
# Bez tohohle seznamu se procesní pravidla uvnitř seedu nikdy neaktualizovala: -Update seed
# vůbec neprocházel, takže změna pravidla v RBAD nedorazila do založených projektů, přestože
# manifest hlásil novou verzi (nález F08).
$SeedRizeneHlavicky = @(
    'BACKLOG.md',
    'BUGS.md',
    'CHANGELOG.md',
    'dev/zadani/FRONTA.md'
)

function Get-TextHash {
    # Otisk se počítá z textu s normalizovanými konci řádků. Git na Windows s core.autocrlf
    # převádí při checkoutu LF na CRLF, takže čerstvý klon projektu měl jiný otisk u každého
    # generovaného souboru a -Update je všechny odmítl jako ručně změněné. Konec řádku není
    # obsahová změna.
    param([string] $Text)
    $bytes = $Utf8.GetBytes($Text.Replace("`r`n", "`n"))
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}

function Get-RBADHead {
    param([string] $Text)
    $index = $Text.IndexOf($Marker)
    if ($index -lt 0) { return $Text }
    return $Text.Substring(0, $index)
}

function Expand-Placeholders {
    param([string] $Text, [hashtable] $Values)
    foreach ($key in $Values.Keys) {
        $Text = $Text.Replace('{{' + $key + '}}', [string] $Values[$key])
    }
    if ($Text -match '\{\{([A-Z_]+)\}\}') {
        throw "Nevyplněný zástupný symbol {{$($Matches[1])}} – doplň ho do install.ps1."
    }
    return $Text
}

function Assert-InsideTarget {
    # Lexikální kontrola sama nestačí: '<cíl>/dev' může vypadat jako vnitřní cesta a přitom být
    # junction mířící jinam. Proto se navíc ověří, že žádná existující složka na cestě od hranice
    # dolů není reparse point. Cíl samotný odkaz být smí – tam uživatel ukázal vědomě.
    param([string] $Path)
    $full = [IO.Path]::GetFullPath($Path)
    $hranice = $script:targetRootFyzicky
    if (-not $hranice.EndsWith([IO.Path]::DirectorySeparatorChar)) {
        $hranice += [IO.Path]::DirectorySeparatorChar
    }
    if (-not $full.StartsWith($hranice, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Cesta míří mimo cílovou složku: $full"
    }

    $probe = Split-Path -Parent $full
    while ($probe -and $probe.Length -ge $hranice.Length) {
        $item = Get-Item -LiteralPath $probe -Force -ErrorAction SilentlyContinue
        if ($null -ne $item -and -not [string]::IsNullOrEmpty($item.LinkType)) {
            throw ("Cesta vede přes odkaz ($($item.LinkType)) a zapisovalo by se mimo cíl: $probe → " +
                "$($item.Target -join ', '). Odstraň odkaz, nebo instaluj přímo do skutečné složky.")
        }
        $probe = Split-Path -Parent $probe
    }
    return $full
}

function Write-TextFile {
    param([string] $Path, [string] $Text)
    $Path = Assert-InsideTarget $Path
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    $kodovani = if ([IO.Path]::GetExtension($Path) -eq '.ps1') { $Utf8Bom } else { $Utf8 }
    [IO.File]::WriteAllText($Path, $Text.Replace("`r`n", "`n"), $kodovani)
}

# --- transakční zápis -----------------------------------------------------
# Postupný WriteAllText přes víc souborů není transakce: když pozdější soubor selže, dřívější
# už mají novou podobu, manifest pořád starou, a další běh označí vlastní předchozí zápis za
# ruční změnu (nález F02). Proto: celý plán se připraví v paměti, žurnál se zapíše před prvním
# dotykem a každý soubor se nahradí atomicky se zálohou.

function Invoke-SOpakovanim {
    param([Parameter(Mandatory)] [scriptblock] $Telo, [int] $Pokusu = 12)
    for ($i = 1; $i -le $Pokusu; $i++) {
        try { return & $Telo }
        catch [IO.IOException] {
            if ($i -eq $Pokusu) { throw }
            Start-Sleep -Milliseconds (30 * $i)
        }
        catch [UnauthorizedAccessException] {
            if ($i -eq $Pokusu) { throw }
            Start-Sleep -Milliseconds (30 * $i)
        }
    }
}

function Set-FileAtomic {
    param([string] $Path, [string] $Text)
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    $kodovani = if ([IO.Path]::GetExtension($Path) -eq '.ps1') { $Utf8Bom } else { $Utf8 }
    $tmp = "$Path.rbad-tmp"
    [IO.File]::WriteAllText($tmp, $Text.Replace("`r`n", "`n"), $kodovani)
    # Na Windows drží soubor krátce i antivir nebo indexer; bez opakování z toho je
    # náhodné selhání, které vypadá jako kolize mezi session, ale žádná není.
    Invoke-SOpakovanim {
        if (Test-Path -LiteralPath $Path -PathType Leaf) {
            [IO.File]::Replace($tmp, $Path, "$Path.rbad-bak", $true)
        }
        else {
            [IO.File]::Move($tmp, $Path)
        }
    }
}

function Get-PolozkaPole {
    # Žurnál může přijít jako hashtable z tohoto běhu, nebo jako objekt načtený z JSON
    # staršího běhu, kterému dané pole úplně chybí. Obojí musí projít pod StrictMode.
    param($Polozka, [string] $Nazev)
    if ($Polozka -is [hashtable]) {
        if ($Polozka.ContainsKey($Nazev)) { return $Polozka[$Nazev] }
        return $null
    }
    if ($Polozka.PSObject.Properties.Name -contains $Nazev) { return $Polozka.$Nazev }
    return $null
}

function Restore-FromJournal {
    param([object[]] $Polozky, [string] $Duvod)
    $selhalo = [Collections.Generic.List[string]]::new()
    # Pozpátku: kdyby se někde vytvořila složka, ruší se v opačném pořadí než vznikala.
    for ($i = $Polozky.Count - 1; $i -ge 0; $i--) {
        $polozka = $Polozky[$i]
        $cesta = [string] (Get-PolozkaPole $polozka 'cesta')
        $presunutoZ = [string] (Get-PolozkaPole $polozka 'presunutoZ')
        $bak = "$cesta.rbad-bak"
        $tmp = "$cesta.rbad-tmp"
        try {
            if (Test-Path -LiteralPath $tmp -PathType Leaf) { Remove-Item -LiteralPath $tmp -Force }
            if (Get-PolozkaPole $polozka 'smazano') {
                # Smazání se dělalo přesunem do .rbad-bak, takže návrat je přesun zpátky.
                if (Test-Path -LiteralPath $bak -PathType Leaf) {
                    if (Test-Path -LiteralPath $cesta -PathType Leaf) { Remove-Item -LiteralPath $cesta -Force }
                    [IO.File]::Move($bak, $cesta)
                }
            }
            elseif (-not [string]::IsNullOrEmpty($presunutoZ)) {
                # Přejmenování se vrací přesunem zpátky, ne obnovou ze zálohy.
                if (Test-Path -LiteralPath $cesta -PathType Leaf) {
                    if (Test-Path -LiteralPath $presunutoZ -PathType Leaf) {
                        Remove-Item -LiteralPath $presunutoZ -Force
                    }
                    [IO.File]::Move($cesta, $presunutoZ)
                }
            }
            elseif (Get-PolozkaPole $polozka 'existoval') {
                if (Test-Path -LiteralPath $bak -PathType Leaf) {
                    # Ne Replace se zálohou $null – ta se ve Windows PowerShellu předá jako
                    # prázdný řetězec a volání selže. Smazat a přesunout projde v obou runtimes.
                    if (Test-Path -LiteralPath $cesta -PathType Leaf) {
                        Remove-Item -LiteralPath $cesta -Force
                    }
                    [IO.File]::Move($bak, $cesta)
                }
            }
            elseif (Test-Path -LiteralPath $cesta -PathType Leaf) {
                Remove-Item -LiteralPath $cesta -Force
            }
        }
        catch {
            $selhalo.Add("$cesta — $($_.Exception.Message)")
        }
    }
    if ($selhalo.Count -gt 0) {
        Write-Warning "Obnova po ${Duvod}: nepodařilo se vrátit $($selhalo.Count) souborů."
        $selhalo | ForEach-Object { Write-Warning "  ! $_" }
    }
    return $selhalo.Count -eq 0
}

function Remove-JournalArtifacts {
    param([object[]] $Polozky, [string] $ZurnalPath)
    foreach ($polozka in $Polozky) {
        foreach ($pripona in @('.rbad-bak', '.rbad-tmp')) {
            $x = [string] (Get-PolozkaPole $polozka 'cesta') + $pripona
            if (Test-Path -LiteralPath $x -PathType Leaf) {
                Remove-Item -LiteralPath $x -Force -ErrorAction SilentlyContinue
            }
        }
    }
    if (Test-Path -LiteralPath $ZurnalPath -PathType Leaf) {
        Remove-Item -LiteralPath $ZurnalPath -Force -ErrorAction SilentlyContinue
    }
}

$targetRoot = [IO.Path]::GetFullPath($Target)
if (-not (Test-Path -LiteralPath $targetRoot -PathType Container)) {
    if ($Update) { throw "Cílová složka neexistuje: $targetRoot" }
    if ($PSCmdlet.ShouldProcess($targetRoot, 'Vytvořit cílovou složku')) {
        New-Item -ItemType Directory -Path $targetRoot -Force | Out-Null
    }
}

# Hranicí je fyzická cesta cíle. Když je cíl sám odkaz, rozluskne se – uživatel na něj ukázal
# vědomě. Odkazy uvnitř cíle se pak odmítají proti téhle rozluštěné hranici.
$targetRootFyzicky = $targetRoot
$cilItem = Get-Item -LiteralPath $targetRoot -Force -ErrorAction SilentlyContinue
if ($null -ne $cilItem -and -not [string]::IsNullOrEmpty($cilItem.LinkType)) {
    $skutecny = @($cilItem.Target)[0]
    if (-not [string]::IsNullOrWhiteSpace($skutecny)) {
        $targetRootFyzicky = [IO.Path]::GetFullPath($skutecny)
        Write-Warning "Cíl je odkaz ($($cilItem.LinkType)); hranicí je $targetRootFyzicky."
    }
}
foreach ($vlastni in @($RBADRoot, $RBADRepo)) {
    if ([IO.Path]::GetFullPath($vlastni) -eq $targetRoot) {
        throw 'RBAD nelze instalovat sám do sebe.'
    }
}

$manifestPath = Join-Path $targetRoot 'dev/.rbad.json'
$zurnalPath = Join-Path $targetRoot 'dev/.rbad-journal.json'

# Přerušená operace se pozná podle žurnálu a vrátí se dřív, než se cokoli dalšího udělá.
# Bez toho by další běh viděl napůl zapsané soubory a označil je za ruční změnu.
if (Test-Path -LiteralPath $zurnalPath -PathType Leaf) {
    $stary = Get-Content -LiteralPath $zurnalPath -Raw | ConvertFrom-Json
    Write-Warning "Předchozí operace ($($stary.operace), v$($stary.verze), $($stary.zahajeno)) skončila přerušená."
    Write-Host 'Vracím projekt do stavu před ní…'
    $ok = Restore-FromJournal @($stary.polozky) 'přerušené operaci'
    if (-not $ok) {
        throw 'Obnovu přerušené operace se nepodařilo dokončit. Zálohy *.rbad-bak zůstaly; zkontroluj soubory výš a spusť znovu.'
    }
    Remove-JournalArtifacts @($stary.polozky) $zurnalPath
    Write-Host 'Hotovo, pokračuji.'
    Write-Host ''
}

$manifestExists = Test-Path -LiteralPath $manifestPath -PathType Leaf

if ($Update -and -not $manifestExists) {
    throw "V projektu není manifest $manifestPath – nejdřív spusť install bez -Update."
}
if (-not $Update -and $manifestExists -and -not $Force) {
    throw "Projekt už RBAD má (dev/.rbad.json). Použij -Update, nebo -Force pro čistou reinstalaci."
}

# Hodnoty: z manifestu (při -Update), přepsané tím, co bylo zadáno na příkazové řádce.
$values = @{}
# Co už projekt jednou dostal, se neodvozuje znovu: jinak by -Update přepsal uloženou
# konfiguraci odhadem z aktuálního stavu složek.
$zManifestu = [Collections.Generic.HashSet[string]]::new()
if ($manifestExists) {
    $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
    foreach ($property in $manifest.hodnoty.PSObject.Properties) {
        $values[$property.Name] = $property.Value
        $null = $zManifestu.Add($property.Name)
    }
}
else {
    $manifest = $null
}

$defaults = @{
    PROJEKT      = Split-Path -Leaf $targetRoot
    POPIS        = 'Doplň jednu až tři věty o tom, co projekt je.'
    STACK        = 'doplň technologie'
    BUILD        = 'doplň příkaz stavby'
    TEST         = 'doplň příkaz testů'
    KONCEPT      = 'koncept'
    ARCHITEKTURA = 'ARCHITEKTURA.md'
    CITACE       = 'koncept/citace-autora.md'
    OTAZKY       = 'koncept/otevrene-otazky.md'
    VETEV_VYVOJ  = 'dev'
    VETEV_VYDANI = 'main'
}
foreach ($key in $defaults.Keys) {
    if (-not $values.ContainsKey($key)) { $values[$key] = $defaults[$key] }
}

$overrides = @{
    PROJEKT      = $Projekt
    POPIS        = $Popis
    STACK        = $Stack
    BUILD        = $Build
    TEST         = $Test
    KONCEPT      = $Koncept
    ARCHITEKTURA = $Architektura
    CITACE       = $Citace
    OTAZKY       = $Otazky
    VETEV_VYVOJ  = $VetevVyvoj
    VETEV_VYDANI = $VetevVydani
}
foreach ($key in $overrides.Keys) {
    if (-not [string]::IsNullOrWhiteSpace($overrides[$key])) { $values[$key] = $overrides[$key].Trim() }
}

# Koncept může být jediný soubor; do souboru se nedá nic vnořit, takže evidence citací
# a otázek se v tom případě zakládá vedle něj v kořeni (nález F06). Výslovně zadané
# -Citace / -Otazky mají přednost.
$konceptCesta = Join-Path $targetRoot $values['KONCEPT']
$konceptObsazen = (Test-Path -LiteralPath $konceptCesta -PathType Leaf) -or
    ((Test-Path -LiteralPath $konceptCesta -PathType Container) -and
     @(Get-ChildItem -LiteralPath $konceptCesta -Force).Count -gt 0)
$konceptJeSoubor = [IO.Path]::HasExtension($values['KONCEPT'])
foreach ($dvojice in @(@('CITACE', 'citace-autora.md'), @('OTAZKY', 'otevrene-otazky.md'))) {
    $klic = $dvojice[0]
    $jmeno = $dvojice[1]
    $zadano = if ($klic -eq 'CITACE') { $Citace } else { $Otazky }
    if (-not [string]::IsNullOrWhiteSpace($zadano)) { continue }
    if ($zManifestu.Contains($klic)) { continue }
    # Existující evidence má přednost před odhadem. Projekt založený před 0.13.0 ji má
    # uvnitř svého konceptu a manifest o ní nic neví; kdyby se odvodila do kořene, nástroj
    # citací by po migraci hledal soubor, který neexistuje.
    $uvnitr = $values['KONCEPT'] + '/' + $jmeno
    if (-not $konceptJeSoubor -and (Test-Path -LiteralPath (Join-Path $targetRoot $uvnitr) -PathType Leaf)) {
        $values[$klic] = $uvnitr
    }
    # Do cizího konceptu se nesype: když si ho RBAD nezakládá (je to soubor, nebo už
    # v něm něco je), jdou nové registry do kořene projektu.
    elseif ($konceptJeSoubor -or $konceptObsazen) { $values[$klic] = $jmeno }
    elseif ($values[$klic] -like 'koncept/*') {
        $values[$klic] = $values['KONCEPT'] + $values[$klic].Substring('koncept'.Length)
    }
}
foreach ($klic in @('CITACE', 'OTAZKY')) {
    if ($values[$klic] -eq 'vypnuto') { continue }
    $null = Assert-InsideTarget (Join-Path $targetRoot $values[$klic])
    if ($konceptJeSoubor -and $values[$klic] -like ($values['KONCEPT'] + '/*')) {
        throw ("Koncept $($values['KONCEPT']) je soubor, ale -$klic míří dovnitř něj: " +
            "$($values[$klic]). Zadej cestu vedle konceptu, nebo 'vypnuto'.")
    }
}

$values['RBAD_VERZE'] = $RBADVerze
$values['RBAD_CESTA'] = $RBADRepo
$values['DATUM'] = (Get-Date).ToString('yyyy-MM-dd')

# --- verze projektu vs. verze této složky ---------------------------------
# Instalace si drží svoji verzi v manifestu; přechod na jinou je vědomá migrace,
# ne vedlejší efekt toho, ze které složky se skript náhodou spustil.
$migrace = $null
if ($null -ne $manifest -and $manifest.PSObject.Properties.Name -contains 'verze') {
    $vProjektu = [string] $manifest.verze
    if ($vProjektu -ne $RBADVerze) {
        $stara = $null
        $nova = $null
        $lzePorovnat = [version]::TryParse($vProjektu, [ref] $stara) -and
            [version]::TryParse($RBADVerze, [ref] $nova)
        if ($lzePorovnat -and $nova -lt $stara -and -not $Force) {
            throw ("Projekt má RBAD v$vProjektu, tahle složka je v$RBADVerze – to by byl downgrade. " +
                "Spusť install.ps1 z v$vProjektu nebo vyšší, nebo vynuť -Force.")
        }
        $migrace = "$vProjektu → $RBADVerze"
    }
}

$hlavicky = @{}
if ($null -ne $manifest -and $manifest.PSObject.Properties.Name -contains 'hlavicky') {
    foreach ($property in $manifest.hlavicky.PSObject.Properties) {
        $hlavicky[$property.Name] = $property.Value
    }
}

$hashes = @{}
if ($null -ne $manifest -and $manifest.PSObject.Properties.Name -contains 'generovane') {
    foreach ($property in $manifest.generovane.PSObject.Properties) {
        $hashes[$property.Name] = $property.Value
    }
}

$zapsano = [Collections.Generic.List[string]]::new()
$preskoceno = [Collections.Generic.List[string]]::new()
$zachovano = [Collections.Generic.List[string]]::new()
$zastarale = [Collections.Generic.List[string]]::new()

# --- generované soubory ---------------------------------------------------
# Nejdřív preflight nad všemi: jediný konflikt zastaví celou dávku ještě před
# prvním zápisem, aby manifest nehlásil verzi, kterou projekt ve skutečnosti nemá.
$plan = [Collections.Generic.List[hashtable]]::new()
$konflikty = [Collections.Generic.List[string]]::new()

if ($values['CITACE'] -eq 'vypnuto') {
    $Generovane = @($Generovane | Where-Object { $_ -ne 'tools/new-citace.ps1' })
}

foreach ($relative in $Generovane) {
    $source = Join-Path $RBADRoot (Join-Path 'generovane' $relative)
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { throw "Chybí zdroj RBAD: $source" }

    $rendered = Expand-Placeholders ([IO.File]::ReadAllText($source)) $values
    $destination = Assert-InsideTarget (Join-Path $targetRoot $relative)
    $existing = if (Test-Path -LiteralPath $destination -PathType Leaf) { [IO.File]::ReadAllText($destination) } else { $null }

    if ($null -ne $existing -and -not $Force) {
        $known = if ($hashes.ContainsKey($relative)) { $hashes[$relative] } else { $null }
        $current = Get-TextHash (Get-RBADHead $existing)
        if ($null -eq $known) {
            $konflikty.Add("$relative — soubor už existuje a RBAD ho neeviduje")
            continue
        }
        if ($current -ne $known) {
            $konflikty.Add("$relative — byl v projektu ručně změněn")
            continue
        }
    }

    # Projektový obsah za značkou se zachová.
    if ($null -ne $existing -and $rendered.Contains($Marker) -and $existing.Contains($Marker)) {
        $rendered = (Get-RBADHead $rendered) + $existing.Substring($existing.IndexOf($Marker))
    }
    elseif ($Force -and $null -ne $existing -and $rendered.Contains($Marker) -and
        -not $existing.Contains($Marker) -and -not $hashes.ContainsKey($relative)) {
        # Adopce cizího souboru: bez značky nevíme, co je čí, ale zahodit cizí text
        # jen proto, že uživatel napsal -Force, je ztráta dat. Zachová se celý pod značkou
        # a majitel si ho přebere (nález A05).
        $rendered = $rendered.TrimEnd() + "`n`n" +
            "<!-- Zachováno z původního $relative při adopci RBAD $($values['DATUM']). -->`n`n" +
            $existing.TrimEnd() + "`n"
        $zachovano.Add($relative)
    }

    $plan.Add(@{ Druh = 'generovany'; Relative = $relative; Destination = $destination; Rendered = $rendered })
}

if ($konflikty.Count -gt 0) {
    Write-Host ''
    Write-Host 'Nic se nezapsalo. Tyhle generované soubory se v projektu rozešly s RBAD:' -ForegroundColor Red
    $konflikty | ForEach-Object { Write-Host "  ~ $_" }
    Write-Host ''
    Write-Host 'Přenes změnu do RBAD a spusť znovu, nebo použij -Force (projektovou úpravu tím zahodíš).'
    exit 1
}

# Otisky se počítají z plánu, ne až ze zápisu – plán je to, co se zapíše.
foreach ($polozka in $plan) {
    $hashes[$polozka.Relative] = Get-TextHash (Get-RBADHead $polozka.Rendered)
}

# --- seed soubory (jen při instalaci, nikdy se nepřepisují) ---------------
if (-not $Update) {
    $seedRoot = Join-Path $RBADRoot 'seed'

    # Obsazenost konceptu se zjišťuje JEDNOU, před jakýmkoli zápisem (viz výš). Dokud byl
    # test uvnitř téhle smyčky, první zapsaný soubor složku zaplnil a všechny další se
    # vyhodnotily jako cizí obsah – čistá instalace pak vytvořila jen 01-cile.md (nález F01).

    foreach ($file in Get-ChildItem -LiteralPath $seedRoot -Recurse -File) {
        $relative = $file.FullName.Substring($seedRoot.Length).TrimStart('\', '/').Replace('\', '/')
        # Zdroje pravdy se nezakládají, když je projekt už má jinde (migrace zralého projektu).
        # Evidence citací a otázek jsou vlastní registry RBAD, ne část konceptu.
        # Zakládají se podle své konfigurace i tehdy, když projekt svůj koncept už má.
        if ($relative -eq 'koncept/citace-autora.md' -or $relative -eq 'koncept/otevrene-otazky.md') {
            $klic = if ($relative -like '*citace*') { 'CITACE' } else { 'OTAZKY' }
            if ($values[$klic] -eq 'vypnuto') {
                $preskoceno.Add("$relative — evidence je vypnutá (-$klic vypnuto)")
                continue
            }
            $relative = $values[$klic]
        }
        elseif ($relative -like 'koncept/*') {
            if ($konceptObsazen) {
                $preskoceno.Add("$relative — projekt má koncept v $($values['KONCEPT'])")
                continue
            }
            $relative = $values['KONCEPT'] + $relative.Substring('koncept'.Length)
        }
        if ($relative -eq 'ARCHITEKTURA.md') {
            $relative = $values['ARCHITEKTURA']
            if (Test-Path -LiteralPath (Join-Path $targetRoot $relative)) {
                $preskoceno.Add("$relative — projekt už architekturu má")
                continue
            }
        }
        $destination = Assert-InsideTarget (Join-Path $targetRoot $relative)
        if (Test-Path -LiteralPath $destination -PathType Leaf) {
            $preskoceno.Add("$relative — už v projektu je, seed se nepřepisuje")
            continue
        }
        $rendered = Expand-Placeholders ([IO.File]::ReadAllText($file.FullName)) $values
        if ($SeedRizeneHlavicky -contains $relative -and $rendered.Contains($Marker)) {
            $hlavicky[$relative] = Get-TextHash (Get-RBADHead $rendered)
        }
        $plan.Add(@{ Druh = 'seed'; Relative = $relative; Destination = $destination; Rendered = $rendered })
    }
}

# --- generované soubory, které už RBAD nevydává ---------------------------
# Nová verze může soubor přejmenovat nebo zrušit. Bez tohohle kroku by v projektu
# zůstal ležet a nikdo by nevěděl, že už neplatí (nález A05). Maže se jen to, co je
# beze změny proti manifestu; ručně upravený soubor se jen vypíše.
foreach ($stary in @($hashes.Keys)) {
    if ($Generovane -contains $stary) { continue }
    $cesta = Join-Path $targetRoot $stary
    if (-not (Test-Path -LiteralPath $cesta -PathType Leaf)) {
        $hashes.Remove($stary)
        continue
    }
    $soucasny = Get-TextHash (Get-RBADHead ([IO.File]::ReadAllText($cesta)))
    if ($soucasny -eq $hashes[$stary]) {
        $plan.Add(@{ Druh = 'smazat'; Relative = "$stary (zrušen)"; Destination = (Assert-InsideTarget $cesta); Rendered = $null })
        $hashes.Remove($stary)
    }
    else {
        $zastarale.Add("$stary — RBAD ho už nevydává, ale v projektu byl ručně změněn; smaž ho sám")
    }
}

# --- řízené hlavičky seedu (jen při -Update) ------------------------------
# Při instalaci se soubor založí celý ze seedu; při aktualizaci se přepíše jen hlavička
# a data pod značkou zůstanou. Kdo značku nemá, je z doby před 0.13.0 a jen se vypíše.
$bezZnacky = [Collections.Generic.List[string]]::new()
if ($Update) {
    $seedRoot2 = Join-Path $RBADRoot 'seed'
    foreach ($relative in $SeedRizeneHlavicky) {
        $source = Join-Path $seedRoot2 $relative
        if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { continue }
        $destination = Assert-InsideTarget (Join-Path $targetRoot $relative)
        if (-not (Test-Path -LiteralPath $destination -PathType Leaf)) { continue }

        $existing = [IO.File]::ReadAllText($destination)
        if (-not $existing.Contains($Marker)) {
            $bezZnacky.Add($relative)
            continue
        }

        $rendered = Expand-Placeholders ([IO.File]::ReadAllText($source)) $values
        if (-not $rendered.Contains($Marker)) { continue }

        $novaHlavicka = Get-RBADHead $rendered
        $staraHlavicka = Get-RBADHead $existing
        if ($novaHlavicka -eq $staraHlavicka) { continue }

        if (-not $Force) {
            $znamy = if ($hlavicky.ContainsKey($relative)) { $hlavicky[$relative] } else { $null }
            $soucasny = Get-TextHash $staraHlavicka
            if ($null -eq $znamy) {
                $bezZnacky.Add("$relative — hlavičku RBAD zatím neeviduje")
                continue
            }
            if ($soucasny -ne $znamy) {
                $konflikty.Add("$relative — procesní hlavička byla v projektu ručně změněna")
                continue
            }
        }

        $novy = $novaHlavicka + $existing.Substring($existing.IndexOf($Marker))
        $plan.Add(@{
                Druh        = 'hlavicka'
                Relative    = "$relative (hlavička)"
                Destination = $destination
                Rendered    = $novy
            })
        $hlavicky[$relative] = Get-TextHash $novaHlavicka
    }

    if ($konflikty.Count -gt 0) {
        Write-Host ''
        Write-Host 'Nic se nezapsalo. Procesní hlavičky se v projektu rozešly s RBAD:' -ForegroundColor Red
        $konflikty | ForEach-Object { Write-Host "  ~ $_" }
        Write-Host ''
        Write-Host 'Přenes změnu do RBAD a spusť znovu, nebo použij -Force.'
        exit 1
    }
}

# --- migrace na 0.12.0 ----------------------------------------------------
# Přejmenování souboru s projektovými daty je jediná věc, kterou -Update umí udělat
# se seedem: nesahá na obsah, jen na jméno. Běží ve stejné transakci jako zbytek,
# takže se při chybě vrátí spolu s ním.
$migracniKroky = [Collections.Generic.List[string]]::new()
if ($Update) {
    $stareChanges = Join-Path $targetRoot 'CHANGES.md'
    $noveBacklog = Join-Path $targetRoot 'BACKLOG.md'
    if ((Test-Path -LiteralPath $stareChanges -PathType Leaf) -and
        -not (Test-Path -LiteralPath $noveBacklog -PathType Leaf)) {
        $plan.Add(@{
                Druh        = 'presun'
                Relative    = 'CHANGES.md → BACKLOG.md'
                Zdroj       = Assert-InsideTarget $stareChanges
                Destination = Assert-InsideTarget $noveBacklog
                Rendered    = $null
            })
        $migracniKroky.Add('CHANGES.md přejmenován na BACKLOG.md; obsah zůstal beze změny.')
    }
}

# --- manifest -------------------------------------------------------------
# Pořadí klíčů musí být stabilní, jinak i -Update beze změn vyrobí jiný soubor
# a v gitu z toho je šum, který se nedá odlišit od skutečné změny.
$ulozene = [ordered]@{}
foreach ($key in @('PROJEKT', 'POPIS', 'STACK', 'BUILD', 'TEST', 'KONCEPT', 'ARCHITEKTURA', 'CITACE', 'OTAZKY', 'VETEV_VYVOJ', 'VETEV_VYDANI')) {
    $ulozene[$key] = $values[$key]
}
$serazeneHashe = [ordered]@{}
foreach ($key in @($hashes.Keys | Sort-Object)) { $serazeneHashe[$key] = $hashes[$key] }
$serazeneHlavicky = [ordered]@{}
foreach ($key in @($hlavicky.Keys | Sort-Object)) { $serazeneHlavicky[$key] = $hlavicky[$key] }
$novyManifest = [ordered]@{
    RBAD       = 'https://local/_dev'
    verze       = $RBADVerze
    instalovano = if ($null -ne $manifest -and $manifest.PSObject.Properties.Name -contains 'instalovano') { $manifest.instalovano } else { $values['DATUM'] }
    aktualizace = $values['DATUM']
    hodnoty     = $ulozene
    generovane  = $serazeneHashe
    hlavicky    = $serazeneHlavicky
}
$plan.Add(@{
    Druh        = 'manifest'
    Relative    = 'dev/.rbad.json'
    Destination = Assert-InsideTarget $manifestPath
    Rendered    = ($novyManifest | ConvertTo-Json -Depth 5) + "`n"
})

# --- provedení plánu v jedné transakci ------------------------------------
# Manifest je v plánu záměrně poslední: když cokoli selže, vrátí se všechno včetně něj,
# takže projekt nikdy nezůstane mezi starým manifestem a novými soubory.
if ($PSCmdlet.ShouldProcess($targetRoot, "Zapsat $($plan.Count) souborů RBAD")) {
    $zurnalPolozky = @($plan | ForEach-Object {
            @{
                cesta      = $_.Destination
                existoval  = Test-Path -LiteralPath $_.Destination -PathType Leaf
                presunutoZ = if ($_.Druh -eq 'presun') { $_.Zdroj } else { '' }
                smazano    = ($_.Druh -eq 'smazat')
            }
        })

    $zurnal = [ordered]@{
        operace  = if ($Update) { 'update' } else { 'install' }
        verze    = $RBADVerze
        zahajeno = (Get-Date).ToString('s')
        polozky  = $zurnalPolozky
    }
    Write-TextFile $zurnalPath (($zurnal | ConvertTo-Json -Depth 5) + "`n")

    try {
        foreach ($polozka in $plan) {
            if ($polozka.Druh -eq 'presun') {
                [IO.File]::Move($polozka.Zdroj, $polozka.Destination)
            }
            elseif ($polozka.Druh -eq 'smazat') {
                # Přesun do .rbad-bak, ne smazání: při chybě se soubor vrátí jako všechno ostatní.
                Invoke-SOpakovanim { [IO.File]::Move($polozka.Destination, "$($polozka.Destination).rbad-bak") }
            }
            else {
                Set-FileAtomic $polozka.Destination $polozka.Rendered
            }
            $zapsano.Add($polozka.Relative)
        }
    }
    catch {
        $chyba = $_
        Write-Host ''
        Write-Host "Zápis selhal na $($polozka.Relative): $($chyba.Exception.Message)" -ForegroundColor Red
        Write-Host 'Vracím projekt do stavu před spuštěním…'
        $ok = Restore-FromJournal $zurnalPolozky 'chybě zápisu'
        Write-Host ''
        if ($ok) {
            Remove-JournalArtifacts $zurnalPolozky $zurnalPath
            Write-Host 'Projekt je ve stavu před spuštěním. Odstraň příčinu a spusť znovu; -Force není potřeba.'
        }
        else {
            # Zálohy ani žurnál se nemažou: .rbad-bak je jediná kopie původního souboru
            # a žurnál řekne dalšímu běhu, že má obnovu dokončit.
            Write-Host 'Obnova nebyla úplná. Původní podoba zůstala v souborech *.rbad-bak;' -ForegroundColor Red
            Write-Host 'další spuštění install.ps1 se ji pokusí dokončit.' -ForegroundColor Red
        }
        exit 1
    }

    Remove-JournalArtifacts $zurnalPolozky $zurnalPath
}

# --- kontrola instrukčních souborů ---------------------------------------
# Projekt mohl mít CLAUDE.md dřív než RBAD. Seed ho nepřepisuje, takže když neobsahuje
# import AGENTS.md, Claude Code pravidla vůbec nenačte a nikdo se to nedozví (nález A05).
$instrukce = [Collections.Generic.List[string]]::new()
foreach ($jmeno in @('CLAUDE.md', '.github/copilot-instructions.md', '.cursorrules')) {
    $cesta = Join-Path $targetRoot $jmeno
    if (-not (Test-Path -LiteralPath $cesta -PathType Leaf)) { continue }
    $text = [IO.File]::ReadAllText($cesta)
    if ($text -notmatch 'AGENTS\.md') {
        $instrukce.Add("$jmeno — neodkazuje na AGENTS.md; nástroj tím pravidla nenačte")
    }
}

# --- shrnutí --------------------------------------------------------------
$rezim = if ($Update) { 'Aktualizace' } else { 'Instalace' }
Write-Host ''
Write-Host "$rezim RBAD v$RBADVerze → $targetRoot"
if ($migrace) { Write-Host "Migrace verze: $migrace" -ForegroundColor Yellow }
Write-Host ''
if ($zapsano.Count -gt 0) {
    Write-Host 'Zapsáno:'
    $zapsano | ForEach-Object { Write-Host "  + $_" }
}
if ($preskoceno.Count -gt 0) {
    Write-Host ''
    Write-Host 'Přeskočeno:'
    $preskoceno | ForEach-Object { Write-Warning "  ~ $_" }
}
if ($zachovano.Count -gt 0) {
    Write-Host ''
    Write-Warning 'Původní obsah těchto souborů byl zachován pod značkou projektové části.'
    Write-Warning 'Projdi je a nech si jen to, co pořád platí:'
    $zachovano | ForEach-Object { Write-Warning "  ~ $_" }
}
if ($zastarale.Count -gt 0) {
    Write-Host ''
    Write-Warning 'Zastaralé soubory:'
    $zastarale | ForEach-Object { Write-Warning "  ~ $_" }
}
if ($instrukce.Count -gt 0) {
    Write-Host ''
    Write-Warning 'Instrukční soubory nástrojů:'
    $instrukce | ForEach-Object { Write-Warning "  ~ $_" }
    Write-Warning '  Do CLAUDE.md patří jediný řádek: @AGENTS.md'
}
if ($bezZnacky.Count -gt 0) {
    Write-Host ''
    Write-Warning 'Tyhle soubory nemají značku projektové části, takže jejich procesní hlavičku'
    Write-Warning 'RBAD neaktualizuje. Vlož do nich řádek se značkou nad projektová data:'
    $bezZnacky | ForEach-Object { Write-Warning "  ~ $_" }
}
if ($migracniKroky.Count -gt 0) {
    Write-Host ''
    Write-Host 'Migrace:'
    $migracniKroky | ForEach-Object { Write-Host "  > $_" -ForegroundColor Yellow }

    # Odkazy na staré jméno v projektových souborech RBAD nepřepisuje – jsou to cizí data.
    # Umí je ale najít, aby po migraci nezůstaly mrtvé odkazy.
    $zbyle = [Collections.Generic.List[string]]::new()
    foreach ($soubor in Get-ChildItem -LiteralPath $targetRoot -Recurse -File -Filter '*.md' -ErrorAction SilentlyContinue) {
        if ($soubor.FullName -like '*\.git\*') { continue }
        if ([IO.File]::ReadAllText($soubor.FullName) -match 'CHANGES\.md') {
            $zbyle.Add($soubor.FullName.Substring($targetRoot.Length).TrimStart('\', '/').Replace('\', '/'))
        }
    }
    if ($zbyle.Count -gt 0) {
        Write-Host ''
        Write-Warning 'Tyhle projektové soubory ještě odkazují na CHANGES.md; uprav je ručně:'
        $zbyle | ForEach-Object { Write-Warning "  ~ $_" }
    }
}
if (-not $Update) {
    Write-Host ''
    Write-Host 'Dál doplň ručně:'
    Write-Host "  1. $($values['KONCEPT']) — cíle a kritéria, kterými se poměřuje každý nápad"
    Write-Host "  2. $($values['ARCHITEKTURA']) — strukturu řešení"
    Write-Host '  3. AGENTS.md § Zásady projektu — pokud pro tenhle projekt platí jiné'
    $gitDir = Join-Path $targetRoot '.git'
    if (-not (Test-Path -LiteralPath $gitDir)) {
        Write-Host ''
        Write-Warning 'Cíl není git repozitář; new-sprint.ps1 a close-sprint.ps1 to vyžadují.'
    }
}
Write-Host ''
Write-Host 'Skript nic necommitoval.'

# Výslovná nula: bez ní zůstane $LASTEXITCODE z předchozího běhu a volající
# nepozná úspěch od cizího selhání.
exit 0
