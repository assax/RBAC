# RBAD v{{RBAD_VERZE}} — procesní knihovna. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Společné funkce procesních skriptů: krátký zámek, bezpečný zápis a evidence malých souborů.

.DESCRIPTION
Nad jedním pracovním stromem zapisuje současně ARCH a subagent. Přečíst soubor těsně před
zápisem z dvojice operací atomickou operaci neudělá: oba mohou přečíst stejný původní obsah,
přidělit stejné číslo a jeden pak druhého přepíše (nález A01). Proto se procesní mutace obalují
krátkým zámkem a čte se **až pod ním**. Pod zámkem se dělá jen to nutné; co jde připravit
předem (šablona, název souboru, zahřátí přehledu), dělá nástroj před ním.

Zámek je soubor `dev/.rbad.lock` držený s výhradním sdílením. Padne-li proces, operační systém
handle zavře sám, takže nezůstávají zapomenuté zámky.

Evidence projektu má čtyři druhy záznamů — `REQ`, `BUG`, `GAP`, `SPEC` — v `dev/evidence/<druh>/<složka>/`.
Složka říká, kde záznam v životě je (`rozpracovano`, `realizovano`, `odlozeno`, `zamitnuto`), pole
**Stav** přesněji, co se s ním děje. Číslo má pět číslic a vlastní řadu pro každý prefix. Přehled
je jediný generovaný `dev/evidence/INDEX.md`, který se ručně nepíše.

.EXAMPLE
. "$PSScriptRoot/rbad-lib.ps1"
Invoke-Serialized -Root $repoRoot -Telo { ... }
#>

$script:RbadStavySlozek = @('rozpracovano', 'realizovano', 'odlozeno', 'zamitnuto')
$script:RbadDruhy = @('req', 'bug', 'gap', 'spec')
$script:RbadEvidence = 'dev/evidence'

function Invoke-Serialized {
    <#
    .SYNOPSIS
    Spustí blok pod výhradním zámkem repozitáře.
    .DESCRIPTION
    Zámek není reentrantní: skript, který ho drží, nesmí uvnitř volat jiný procesní skript,
    který si ho bere taky. Takové volání patří až za blok.

    Na čekání je dost času (120 s): osm procesů, které startují naráz, drží zámek po sobě
    a na zatíženém stroji je každý z nich pod zámkem i několik sekund (nález A01 v 1.0.0).
    #>
    param(
        [Parameter(Mandatory)] [string] $Root,
        [Parameter(Mandatory)] [scriptblock] $Telo,
        [int] $TimeoutMs = 120000
    )

    $devDir = Join-Path $Root 'dev'
    if (-not (Test-Path -LiteralPath $devDir -PathType Container)) {
        New-Item -ItemType Directory -Path $devDir -Force | Out-Null
    }
    $lockPath = Join-Path $devDir '.rbad.lock'

    $konec = [datetime]::UtcNow.AddMilliseconds($TimeoutMs)
    $stream = $null
    while ($null -eq $stream) {
        try {
            # DeleteOnClose: soubor zámku zmizí se zavřením handle, i když proces spadne.
            $stream = [IO.FileStream]::new($lockPath, [IO.FileMode]::OpenOrCreate,
                [IO.FileAccess]::ReadWrite, [IO.FileShare]::None, 4096, [IO.FileOptions]::DeleteOnClose)
        }
        catch [UnauthorizedAccessException] {
            if ([datetime]::UtcNow -gt $konec) {
                throw ("Zámek $lockPath se nepodařilo získat do $([int]($TimeoutMs / 1000)) s. " +
                    'Počkej, až doběhne, a spusť znovu.')
            }
            Start-Sleep -Milliseconds (30 + (Get-Random -Minimum 0 -Maximum 70))
        }
        catch [IO.IOException] {
            if ([datetime]::UtcNow -gt $konec) {
                throw ("Zámek $lockPath drží jiný proces déle než $([int]($TimeoutMs / 1000)) s. " +
                    'Počkej, až doběhne, a spusť znovu.')
            }
            Start-Sleep -Milliseconds (30 + (Get-Random -Minimum 0 -Maximum 70))
        }
    }

    try { & $Telo }
    finally { $stream.Dispose() }
}

function Invoke-SOpakovanim {
    <#
    .SYNOPSIS
    Zopakuje souborovou operaci, kterou zadržel jiný proces.
    .DESCRIPTION
    Na Windows drží soubor krátce i antivir nebo indexer, takže nahrazení souboru může
    selhat, aniž by šlo o kolizi mezi zapisovateli.
    #>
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

function Set-TextAtomic {
    <#
    .SYNOPSIS
    Nahradí soubor novým obsahem atomicky, se zálohou po dobu výměny.
    #>
    param(
        [Parameter(Mandatory)] [string] $Path,
        [Parameter(Mandatory)] [AllowEmptyString()] [string] $Text
    )
    $kodovani = if ([IO.Path]::GetExtension($Path) -eq '.ps1') {
        [Text.UTF8Encoding]::new($true)
    }
    else { [Text.UTF8Encoding]::new($false) }

    $dir = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    $tmp = "$Path.rbad-tmp"
    [IO.File]::WriteAllText($tmp, $Text.Replace("`r`n", "`n"), $kodovani)
    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        $bak = "$Path.rbad-bak"
        Invoke-SOpakovanim { [IO.File]::Replace($tmp, $Path, $bak, $true) }
        if (Test-Path -LiteralPath $bak -PathType Leaf) {
            Remove-Item -LiteralPath $bak -Force -ErrorAction SilentlyContinue
        }
    }
    else {
        Invoke-SOpakovanim { [IO.File]::Move($tmp, $Path) }
    }
}

function New-TextFileExclusive {
    <#
    .SYNOPSIS
    Vytvoří nový soubor; když už existuje, selže. Chrání přidělené číslo před souběhem.
    #>
    param([Parameter(Mandatory)] [string] $Path, [Parameter(Mandatory)] [string] $Text)
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    $stream = [IO.File]::Open($Path, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
    try {
        $writer = [IO.StreamWriter]::new($stream, [Text.UTF8Encoding]::new($false))
        try { $writer.Write($Text.Replace("`r`n", "`n")) } finally { $writer.Dispose() }
    }
    finally { $stream.Dispose() }
}

function ConvertTo-RbadSlug {
    <#
    .SYNOPSIS
    Z názvu udělá bezpečnou část jména souboru: bez diakritiky, malá písmena, pomlčky.
    #>
    param([Parameter(Mandatory)] [AllowEmptyString()] [string] $Text, [int] $MaxDelka = 60)
    $normalized = $Text.Normalize([Text.NormalizationForm]::FormD)
    $znaky = foreach ($char in $normalized.ToCharArray()) {
        if ([Globalization.CharUnicodeInfo]::GetUnicodeCategory($char) -ne [Globalization.UnicodeCategory]::NonSpacingMark) {
            $char
        }
    }
    $slug = (-join $znaky).ToLowerInvariant() -replace '[^a-z0-9]+', '-'
    $slug = $slug.Trim('-')
    if ($slug.Length -gt $MaxDelka) { $slug = $slug.Substring(0, $MaxDelka).TrimEnd('-') }
    if ([string]::IsNullOrWhiteSpace($slug)) { $slug = 'bez-nazvu' }
    return $slug
}

function Get-RbadPole {
    <#
    .SYNOPSIS
    Vrátí hodnotu pole z hlavičkové tabulky `| **Název** | hodnota |`, nebo $null.
    #>
    param([string] $Text, [string] $Nazev)
    $m = [regex]::Match($Text, "(?m)^\|\s*\*\*$([regex]::Escape($Nazev))\*\*\s*\|\s*(.*?)\s*\|\s*$")
    if (-not $m.Success) { return $null }
    return $m.Groups[1].Value.Trim()
}

function Set-RbadPole {
    <#
    .SYNOPSIS
    Nastaví pole hlavičkové tabulky. Chybí-li, přidá ho za poslední řádek hlavičky.
    #>
    param([string] $Text, [string] $Nazev, [string] $Hodnota)
    $hodnota = ($Hodnota -replace '\r?\n', ' ') -replace '\|', '\|'
    $vzor = "(?m)^\|\s*\*\*$([regex]::Escape($Nazev))\*\*\s*\|.*$"
    $shody = [regex]::Matches($Text, $vzor)
    if ($shody.Count -gt 1) { throw "Hlavička má pole '$Nazev' víckrát." }
    $radek = "| **$Nazev** | $hodnota |"
    if ($shody.Count -eq 1) {
        $m = $shody[0]
        return $Text.Substring(0, $m.Index) + $radek + $Text.Substring($m.Index + $m.Length)
    }
    $pole = [regex]::Matches($Text, '(?m)^\|\s*\*\*[^*]+\*\*\s*\|.*$')
    if ($pole.Count -eq 0) { throw "Soubor nemá hlavičkovou tabulku, kam přidat pole '$Nazev'." }
    $posledni = $pole[$pole.Count - 1]
    $za = $posledni.Index + $posledni.Length
    return $Text.Substring(0, $za) + "`n" + $radek + $Text.Substring($za)
}

function Set-RbadPoleHlavicky {
    <#
    .SYNOPSIS
    Jako Set-RbadPole, ale jen v první tabulce souboru (hlavičce). Tabulky v těle se nedotkne,
    ani když mají tučnou první buňku.
    #>
    param([string] $Text, [string] $Nazev, [string] $Hodnota)
    $t = $Text.Replace("`r`n", "`n")
    $m = [regex]::Match($t, '(?m)(^\|.*(\n|$))+')
    if (-not $m.Success) { throw "Soubor nemá hlavičkovou tabulku, kam zapsat pole '$Nazev'." }
    $hlava = $m.Value.TrimEnd("`n")
    $nova = Set-RbadPole $hlava $Nazev $Hodnota
    return $t.Substring(0, $m.Index) + $nova + $t.Substring($m.Index + $hlava.Length)
}

function Test-RbadPrazdne {
    <#
    .SYNOPSIS
    Hodnota pole, která nic neříká: prázdná, pomlčka, „neuvedeno“.
    #>
    param([AllowNull()] [string] $Hodnota)
    if ([string]::IsNullOrWhiteSpace($Hodnota)) { return $true }
    $h = $Hodnota.Trim()
    return ($h -replace '[—–-]', '').Trim().Length -eq 0 -or $h -match '^(neuvedeno|neuvedena|žádné|zadne)$'
}

# --- druhy a stavy ------------------------------------------------------------

function Get-RbadDruh {
    <#
    .SYNOPSIS
    Popis druhu evidence: složka, prefix, stavy a podmínky.
    .DESCRIPTION
    Přijme jméno druhu (`req`), nebo prefix (`REQ`), bez ohledu na velikost písmen.
    `Rozpracovano` jsou stavy ve složce `rozpracovano/` v pořadí života, `Konec` je jediný stav
    složky `realizovano/`. `Automaticky` nastavuje `new-sprint.ps1`, ne ARCH ručně. `Schvaleny`
    je stav, který chce schválení autora; druh bez něj se neschvaluje.
    #>
    param([Parameter(Mandatory)] [string] $Druh)
    switch ($Druh.Trim().ToLowerInvariant()) {
        'req' {
            return @{ Druh = 'req'; Prefix = 'REQ'; Slozka = 'dev/evidence/req'; Nazev = 'Požadavky'
                Rozpracovano = @('nový', 'upřesňuje se', 'schválený', 'realizuje se'); Konec = 'hotovo'
                Automaticky = 'realizuje se'; Schvaleny = 'schválený'; Pocatek = 'nový'
            }
        }
        'bug' {
            return @{ Druh = 'bug'; Prefix = 'BUG'; Slozka = 'dev/evidence/bug'; Nazev = 'Chyby'
                Rozpracovano = @('nový', 'potvrzený', 'řeší se'); Konec = 'opraveno'
                Automaticky = 'řeší se'; Schvaleny = $null; Pocatek = 'nový'
            }
        }
        'gap' {
            return @{ Druh = 'gap'; Prefix = 'GAP'; Slozka = 'dev/evidence/gap'; Nazev = 'Otevřená rozhodnutí a dluh'
                Rozpracovano = @('otevřeno', 'řeší se'); Konec = 'vyřešeno'
                Automaticky = 'řeší se'; Schvaleny = $null; Pocatek = 'otevřeno'
            }
        }
        'spec' {
            return @{ Druh = 'spec'; Prefix = 'SPEC'; Slozka = 'dev/evidence/spec'; Nazev = 'Specifikace'
                Rozpracovano = @('koncept', 'k připomínkám', 'schválená', 'realizuje se'); Konec = 'realizováno'
                Automaticky = 'realizuje se'; Schvaleny = 'schválená'; Pocatek = 'koncept'
            }
        }
    }
    throw "Neznámý druh evidence '$Druh'; povolené: req, bug, gap, spec."
}

function Get-RbadStavy {
    <#
    .SYNOPSIS
    Všechny platné hodnoty pole Stav druhu, každý s jeho složkou.
    #>
    param([Parameter(Mandatory)] [hashtable] $D)
    $mapa = [ordered]@{}
    foreach ($s in $D.Rozpracovano) { $mapa[$s] = 'rozpracovano' }
    $mapa[$D.Konec] = 'realizovano'
    $mapa['odloženo'] = 'odlozeno'
    $mapa['zamítnuto'] = 'zamitnuto'
    return $mapa
}

function Resolve-RbadStav {
    <#
    .SYNOPSIS
    Přeloží zadaný stav (s diakritikou i bez, s mezerou i pomlčkou) na kanonický stav druhu.
    #>
    param([Parameter(Mandatory)] [hashtable] $D, [Parameter(Mandatory)] [string] $Stav)
    $klic = ConvertTo-RbadSlug $Stav
    foreach ($s in (Get-RbadStavy $D).Keys) {
        if ((ConvertTo-RbadSlug $s) -eq $klic) { return $s }
    }
    throw ("Stav '$Stav' u druhu $($D.Prefix) neexistuje; povolené: " +
        ((@((Get-RbadStavy $D).Keys) | ForEach-Object { ConvertTo-RbadSlug $_ }) -join ', ') + '.')
}

function Format-RbadId {
    param([Parameter(Mandatory)] [string] $Prefix, [Parameter(Mandatory)] [long] $Cislo)
    return '{0}-{1}' -f $Prefix.ToUpperInvariant(), $Cislo.ToString('00000')
}

function ConvertTo-RbadIdKlic {
    <#
    .SYNOPSIS
    Klíč pro porovnání původních čísel: `P-083`, `p83` i `P 083` dají totéž; `otázka 4` → `otazka4`.
    #>
    param([AllowEmptyString()] [string] $Text)
    $s = (ConvertTo-RbadSlug $Text 200) -replace '-', ''
    return [regex]::Replace($s, '(?<![0-9])0+(?=[0-9])', '')
}

# --- text záznamu -------------------------------------------------------------

function Remove-RbadKod {
    <#
    .SYNOPSIS
    Odstraní z markdownu bloky kódu, vložený kód a komentáře HTML. Ukázky v nich se nepočítají
    jako otázky, položky FR-n ani obsah oddílu.
    #>
    param([AllowEmptyString()] [string] $Text, [switch] $PonechatVlozeny)
    $t = $Text.Replace("`r`n", "`n")
    $t = [regex]::Replace($t, '(?ms)^[ \t]*(```|~~~).*?^[ \t]*\1[^\n]*$', '')
    $t = [regex]::Replace($t, '(?s)<!--.*?-->', '')
    # Vložený kód je u místa nálezu (`soubor:řádek`) právě ten obsah, který se hledá.
    if (-not $PonechatVlozeny) { $t = [regex]::Replace($t, '`[^`\n]*`', '') }
    return $t
}

function Get-RbadOddil {
    <#
    .SYNOPSIS
    Text oddílu `## Název` (i číslovaného `## 5. Název`) až po další nadpis druhé úrovně, nebo $null.
    #>
    param([AllowEmptyString()] [string] $Text, [Parameter(Mandatory)] [string] $Nazev)
    $t = $Text.Replace("`r`n", "`n")
    $m = [regex]::Match($t, "(?m)^##[ \t]+(?:\d+\.[ \t]*)?$([regex]::Escape($Nazev))[ \t]*$")
    if (-not $m.Success) { return $null }
    $zbytek = $t.Substring($m.Index + $m.Length)
    $dalsi = [regex]::Match($zbytek, '(?m)^#{1,2}[ \t]')
    if ($dalsi.Success) { $zbytek = $zbytek.Substring(0, $dalsi.Index) }
    return $zbytek
}

function Test-RbadOddilVyplneny {
    <#
    .SYNOPSIS
    Má oddíl skutečný obsah? Zástupné věty šablony („zatím žádné“, „nevyplňuje se“) se nepočítají.
    #>
    param([AllowEmptyString()] [string] $Text, [Parameter(Mandatory)] [string] $Nazev)
    $oddil = Get-RbadOddil (Remove-RbadKod $Text) $Nazev
    if ($null -eq $oddil) { return $false }
    foreach ($radek in ($oddil -split "`n")) {
        $r = $radek.Trim()
        if ($r -eq '') { continue }
        if ($r -match '^[-*]?\s*(zatím žádné.*|nevyplňuje se\.?|neuvedeno\.?|žádné\.?|–|-)$') { continue }
        return $true
    }
    return $false
}

function Test-RbadMaFR {
    <#
    .SYNOPSIS
    Má oddíl *Požadavek* aspoň jedno `FR-n`? Bez něj je to malý požadavek, který se neschvaluje.
    #>
    param([AllowEmptyString()] [string] $Text)
    $oddil = Get-RbadOddil (Remove-RbadKod $Text) 'Požadavek'
    if ($null -eq $oddil) { return $false }
    return [regex]::IsMatch($oddil, '(?m)^\s*[-*]\s*\*\*FR-\d+:?\*\*')
}

function Get-RbadOtazky {
    <#
    .SYNOPSIS
    Otázky `**Qn:**` v záznamu: číslo, první řádek a stav odpovědi (`zadna`, `navrh`, `ano`).
    .DESCRIPTION
    Odpověď je první `**A:**` mezi otázkou a další otázkou nebo nadpisem. Odpověď se značkou
    `(návrh, AI)` je jen návrh ARCH a otázku neuzavírá. Prázdné `**A:**` (bez textu, nebo jen
    s pomlčkou) není odpověď: otázka zůstává otevřená (R-003 N6).
    #>
    param([AllowEmptyString()] [string] $Text)
    $t = Remove-RbadKod $Text
    $shody = [regex]::Matches($t, '\*\*Q(\d+):\*\*[ \t]*([^\n\\]*)')
    $vysledek = [Collections.Generic.List[object]]::new()
    for ($i = 0; $i -lt $shody.Count; $i++) {
        $m = $shody[$i]
        $od = $m.Index + $m.Length
        $do = if ($i + 1 -lt $shody.Count) { $shody[$i + 1].Index } else { $t.Length }
        $oblast = $t.Substring($od, $do - $od)
        $nadpis = [regex]::Match($oblast, '(?m)^#')
        if ($nadpis.Success) { $oblast = $oblast.Substring(0, $nadpis.Index) }
        $a = [regex]::Match($oblast, '\*\*A:\*\*([^\n]*)')
        # Text odpovědi bez zalomení '\' na konci řádku a bez pomlček, které nic neříkají.
        $textA = if ($a.Success) { ($a.Groups[1].Value.Trim().TrimEnd('\').Trim() -replace '^[—–-]+$', '') } else { '' }
        $odpoved = if (-not $a.Success -or $textA -eq '') { 'zadna' }
        elseif ($textA -match '\(\s*návrh\s*,\s*AI\s*\)') { 'navrh' }
        else { 'ano' }
        $vysledek.Add([pscustomobject]@{
                Cislo   = [int] $m.Groups[1].Value
                Text    = $m.Groups[2].Value.Trim()
                Odpoved = $odpoved
                Otevrena = $odpoved -ne 'ano'
            })
    }
    return , $vysledek.ToArray()
}

function Get-RbadTelo {
    <#
    .SYNOPSIS
    Tělo záznamu: text pod hlavičkovou tabulkou. Změna pole v hlavičce (stav, schválil) ho nemění.
    #>
    param([AllowEmptyString()] [string] $Text)
    $radky = @($Text.Replace("`r`n", "`n") -split "`n")
    $i = 0
    while ($i -lt $radky.Count -and $radky[$i] -notmatch '^\|') { $i++ }
    while ($i -lt $radky.Count -and $radky[$i] -match '^\|') { $i++ }
    if ($i -ge $radky.Count) { return '' }
    return (($radky[$i..($radky.Count - 1)]) -join "`n").Trim()
}

function Get-RbadOtiskTela {
    <#
    .SYNOPSIS
    SHA-256 těla záznamu (malá šestnáctková písmena). Podle něj schválení `SPEC` pozná, který
    text prošel revizí návrhu.
    #>
    param([AllowEmptyString()] [string] $Text)
    $bytes = [Text.UTF8Encoding]::new($false).GetBytes((Get-RbadTelo $Text))
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}

function Get-RbadIdZeZdroje {
    <#
    .SYNOPSIS
    Rozebere pole Zdroj zadání: hlavní záznamy, záznamy v závorce a původní čísla.
    .DESCRIPTION
    `SPEC-00003 (REQ-00083 FR-2, FR-3)` → hlavní `SPEC-00003`, v závorce `REQ-00083`.
    Hlavní zdroj určuje podmínku zařazení do sprintu a přepíná se na `realizuje se`; záznam
    v závorce jen musí existovat. Původní čísla (`P-083`, `B-124`) se překládají přes Původní ID.
    #>
    param([AllowEmptyString()] [string] $Zdroj)
    $vzorNovy = '\b(REQ|BUG|GAP|SPEC)-\d{3,}\b'
    $vzorPuvodni = '\b[PB]-?\d{2,}\b'
    $mimo = [regex]::Replace([string] $Zdroj, '\([^)]*\)', ' ')
    $hlavni = @([regex]::Matches($mimo, $vzorNovy) | ForEach-Object Value)
    $vsechny = @([regex]::Matches([string] $Zdroj, $vzorNovy) | ForEach-Object Value)
    $hlavniPuv = @([regex]::Matches($mimo, $vzorPuvodni) | ForEach-Object Value)
    $vsechnyPuv = @([regex]::Matches([string] $Zdroj, $vzorPuvodni) | ForEach-Object Value)
    return [pscustomobject]@{
        Hlavni          = @($hlavni | Select-Object -Unique)
        Vedlejsi        = @($vsechny | Where-Object { $hlavni -notcontains $_ } | Select-Object -Unique)
        HlavniPuvodni   = @($hlavniPuv | Select-Object -Unique)
        VedlejsiPuvodni = @($vsechnyPuv | Where-Object { $hlavniPuv -notcontains $_ } | Select-Object -Unique)
    }
}

# --- evidence -------------------------------------------------------------------

function Get-RbadDalsiCislo {
    <#
    .SYNOPSIS
    Další volné číslo druhu. Čte jen jména souborů a složek příloh, ne obsah, aby byl zámek krátký.
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [hashtable] $D)
    $koren = Join-Path $Root $D.Slozka
    $max = 0
    $vzor = [regex] "^$($D.Prefix)-(\d+)(-|$)"
    foreach ($stav in $script:RbadStavySlozek) {
        $slozka = Join-Path $koren $stav
        if (-not [IO.Directory]::Exists($slozka)) { continue }
        foreach ($cesta in [IO.Directory]::GetFileSystemEntries($slozka)) {
            $m = $vzor.Match([IO.Path]::GetFileName($cesta))
            if ($m.Success) {
                $c = [long] $m.Groups[1].Value
                if ($c -gt $max) { $max = $c }
            }
        }
    }
    return $max + 1
}

function Get-RbadZaznamy {
    <#
    .SYNOPSIS
    Vypíše záznamy evidence (jednoho druhu, nebo všech) ze všech složek stavu, s poli hlavičky.
    #>
    param([Parameter(Mandatory)] [string] $Root, [string] $Druh)
    $druhy = if ($Druh) { @((Get-RbadDruh $Druh).Druh) } else { $script:RbadDruhy }
    $vysledek = [Collections.Generic.List[object]]::new()
    foreach ($klic in $druhy) {
        $d = Get-RbadDruh $klic
        $koren = Join-Path $Root $d.Slozka
        foreach ($stav in $script:RbadStavySlozek) {
            $slozka = Join-Path $koren $stav
            if (-not [IO.Directory]::Exists($slozka)) { continue }
            foreach ($cesta in [IO.Directory]::GetFiles($slozka, '*.md')) {
                $jmeno = [IO.Path]::GetFileName($cesta)
                $m = [regex]::Match($jmeno, "^($($d.Prefix)-(\d{5,}))-.+\.md$")
                if (-not $m.Success) { continue }
                $id = $m.Groups[1].Value
                $text = [IO.File]::ReadAllText($cesta)
                $nazev = [regex]::Match($text, "(?m)^#\s*$([regex]::Escape($id))\s*[—–-]\s*(.+?)\s*$")
                $priorita = if ($d.Druh -eq 'bug') { Get-RbadPole $text 'Závažnost' } else { Get-RbadPole $text 'Priorita' }
                $otazky = Get-RbadOtazky $text
                $vysledek.Add([pscustomobject]@{
                        Druh      = $d.Druh
                        Prefix    = $d.Prefix
                        Id        = $id
                        Cislo     = [long] $m.Groups[2].Value
                        Slozka    = $stav
                        Stav      = [string] (Get-RbadPole $text 'Stav')
                        Soubor    = [IO.FileInfo]::new($cesta)
                        Nazev     = if ($nazev.Success) { $nazev.Groups[1].Value } else { '(bez názvu)' }
                        Zadani    = [string] (Get-RbadPole $text 'Zadání')
                        Duvod     = [string] (Get-RbadPole $text 'Důvod')
                        Priorita  = [string] $priorita
                        Schvalil  = [string] (Get-RbadPole $text 'Schválil')
                        PuvodniId = [string] (Get-RbadPole $text 'Původní ID')
                        Otazky    = $otazky
                        Otevrene  = @($otazky | Where-Object Otevrena).Count
                        Text      = $text
                    })
            }
        }
    }
    $poradi = @{}
    for ($i = 0; $i -lt $script:RbadDruhy.Count; $i++) { $poradi[$script:RbadDruhy[$i]] = $i }
    return @($vysledek | Sort-Object { $poradi[$_.Druh] }, Cislo)
}

function Find-RbadZaznam {
    <#
    .SYNOPSIS
    Najde záznam podle nového čísla (`REQ-00083`, i `REQ-83`), nebo podle Původního ID (`P-083`).
    Když číslo odpovídá víc záznamům, nebo žádnému, selže a řekne proč.
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $Id, [object[]] $Zaznamy)
    if ($null -eq $Zaznamy) { $Zaznamy = @(Get-RbadZaznamy -Root $Root) }
    $m = [regex]::Match($Id.Trim(), '^(?i)(REQ|BUG|GAP|SPEC)-?(\d+)$')
    if ($m.Success) {
        $prefix = $m.Groups[1].Value.ToUpperInvariant()
        $cislo = [long] $m.Groups[2].Value
        $nalez = @($Zaznamy | Where-Object { $_.Prefix -eq $prefix -and $_.Cislo -eq $cislo })
        $popis = Format-RbadId $prefix $cislo
    }
    else {
        $klic = ConvertTo-RbadIdKlic $Id
        $nalez = @($Zaznamy | Where-Object {
                $puv = $_.PuvodniId
                -not (Test-RbadPrazdne $puv) -and
                @($puv -split '[,;]' | Where-Object { (ConvertTo-RbadIdKlic $_) -eq $klic }).Count -gt 0
            })
        $popis = "s Původním ID '$Id'"
    }
    if ($nalez.Count -eq 0) { throw "Záznam $popis v evidenci neexistuje." }
    if ($nalez.Count -gt 1) {
        throw ("Číslu $Id odpovídá víc záznamů: " +
            (($nalez | ForEach-Object { "$($_.Id) ($($_.Slozka)/$($_.Soubor.Name))" }) -join ', ') +
            '. Použij nové číslo.')
    }
    return $nalez[0]
}

function New-RbadIndexText {
    <#
    .SYNOPSIS
    Sestaví text dev/evidence/INDEX.md pro všechny čtyři druhy. Je čistě odvozený ze souborů.
    #>
    param([Parameter(Mandatory)] [string] $Root, [object[]] $Zaznamy)
    if ($null -eq $Zaznamy) { $Zaznamy = @(Get-RbadZaznamy -Root $Root) }
    $evidence = Join-Path $Root $script:RbadEvidence
    $r = [Collections.Generic.List[string]]::new()
    $r.Add('<!-- Generují nástroje (new-zaznam.ps1, set-stav.ps1, new-sprint.ps1). Ručně se needituje. -->')
    $r.Add('')
    $r.Add('# Evidence — přehled')
    $r.Add('')
    $r.Add('| Druh | ' + ($script:RbadStavySlozek -join ' | ') + ' |')
    $r.Add('|---|' + (($script:RbadStavySlozek | ForEach-Object { '---' }) -join '|') + '|')
    foreach ($klic in $script:RbadDruhy) {
        $d = Get-RbadDruh $klic
        $pocty = foreach ($stav in $script:RbadStavySlozek) {
            @($Zaznamy | Where-Object { $_.Druh -eq $klic -and $_.Slozka -eq $stav }).Count
        }
        $r.Add("| $($d.Prefix) | " + ($pocty -join ' | ') + ' |')
    }
    $obecne = @(foreach ($klic in $script:RbadDruhy) {
            if ([IO.File]::Exists((Join-Path (Join-Path $evidence $klic) 'obecne.md'))) { "[$klic/obecne.md]($klic/obecne.md)" }
        })
    if ($obecne.Count -gt 0) {
        $r.Add('')
        $r.Add("Obecné poznámky, které nepatří k jednomu záznamu: $($obecne -join ', ').")
    }
    $r.Add('')
    $r.Add('| Druh | Číslo | Název | Stav | Priorita | Zadání | Otevřené otázky |')
    $r.Add('|---|---|---|---|---|---|---|')
    foreach ($z in $Zaznamy) {
        $nazev = $z.Nazev -replace '\|', '\|'
        $stav = if (Test-RbadPrazdne $z.Stav) { "? ($($z.Slozka))" } else { $z.Stav -replace '\|', '\|' }
        $priorita = if (Test-RbadPrazdne $z.Priorita) { '–' } else { $z.Priorita -replace '\|', '\|' }
        $zadani = if (Test-RbadPrazdne $z.Zadani) { '–' } else { $z.Zadani -replace '\|', '\|' }
        $r.Add("| $($z.Prefix) | [$($z.Id)]($($z.Druh)/$($z.Slozka)/$($z.Soubor.Name)) | $nazev | $stav | $priorita | $zadani | $($z.Otevrene) |")
    }
    return ($r -join "`n") + "`n"
}

function Update-RbadIndex {
    <#
    .SYNOPSIS
    Přegeneruje dev/evidence/INDEX.md. Vrátí $true, když se změnil. S -Check jen porovná.
    #>
    param([Parameter(Mandatory)] [string] $Root, [switch] $Check, [object[]] $Zaznamy)
    $evidence = Join-Path $Root $script:RbadEvidence
    if (-not [IO.Directory]::Exists($evidence)) {
        if ($Check) { return $false }
        throw "Chybí evidence $($script:RbadEvidence)/."
    }
    $cesta = Join-Path $evidence 'INDEX.md'
    $novy = New-RbadIndexText -Root $Root -Zaznamy $Zaznamy
    $stary = if ([IO.File]::Exists($cesta)) { [IO.File]::ReadAllText($cesta).Replace("`r`n", "`n") } else { $null }
    if ($stary -eq $novy) { return $false }
    if (-not $Check) { Set-TextAtomic -Path $cesta -Text $novy }
    return $true
}

function Move-RbadSoubor {
    <#
    .SYNOPSIS
    Přesune soubor nebo složku; sledované gitem přes `git mv`, aby historie zůstala čitelná jako přejmenování.
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $Z, [Parameter(Mandatory)] [string] $Do)
    $dir = Split-Path -Parent $Do
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    $null = & git -C $Root ls-files --error-unmatch -- $Z 2>$null
    if ($LASTEXITCODE -eq 0) {
        & git -C $Root mv -- $Z $Do
        if ($LASTEXITCODE -ne 0) { throw "git mv selhal: $Z → $Do" }
        return
    }
    if ([IO.Directory]::Exists($Z)) { Invoke-SOpakovanim { [IO.Directory]::Move($Z, $Do) } }
    else { Invoke-SOpakovanim { [IO.File]::Move($Z, $Do) } }
}

# --- zadání ---------------------------------------------------------------------

function Get-RbadZadaniSoubor {
    <#
    .SYNOPSIS
    Soubor zadání Z-NNN (tři a víc číslic), nebo $null. Víc souborů téhož čísla je chyba.
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $Id)
    $slozka = Join-Path $Root 'dev/zadani'
    if (-not [IO.Directory]::Exists($slozka)) { return $null }
    $soubory = @([IO.Directory]::GetFiles($slozka, "$Id-*.md"))
    if ($soubory.Count -gt 1) { throw "Zadání $Id má víc souborů: $(($soubory | ForEach-Object { [IO.Path]::GetFileName($_) }) -join ', ')." }
    if ($soubory.Count -eq 0) { return $null }
    return [IO.FileInfo]::new($soubory[0])
}

function Get-RbadCisloZ {
    <#
    .SYNOPSIS
    Číselná hodnota `Z-031` nebo `sprint-1000-…` pro řazení podle hodnoty, ne podle textu.
    #>
    param([AllowEmptyString()] [string] $Text)
    $m = [regex]::Match($Text, '\d+')
    if (-not $m.Success) { return [long]::MaxValue }
    return [long] $m.Value
}

# --- manifest, procesy a git ------------------------------------------------------

function Get-RbadHodnoty {
    <#
    .SYNOPSIS
    Hodnoty projektu z manifestu dev/.rbad.json jako hashtable (prázdná, když manifest chybí).
    .DESCRIPTION
    Volné texty (příkazy stavby a testů) se čtou odsud, ne ze zástupných symbolů ve skriptu:
    apostrof v příkazu by rozbil řetězec, do kterého by instalátor hodnotu vložil.
    #>
    param([Parameter(Mandatory)] [string] $Root)
    $vysledek = @{}
    $cesta = Join-Path $Root 'dev/.rbad.json'
    if (-not [IO.File]::Exists($cesta)) { return $vysledek }
    $m = [IO.File]::ReadAllText($cesta, [Text.Encoding]::UTF8) | ConvertFrom-Json
    if ($m.PSObject.Properties.Name -contains 'hodnoty') {
        foreach ($p in $m.hodnoty.PSObject.Properties) { $vysledek[$p.Name] = [string] $p.Value }
    }
    return $vysledek
}

function ConvertTo-RbadArgument {
    <#
    .SYNOPSIS
    Jeden argument příkazové řádky pro ProcessStartInfo.Arguments (pravidla Windows pro uvozovky).
    #>
    param([AllowEmptyString()] [string] $Text)
    if ($Text.Length -gt 0 -and $Text -notmatch '[\s"]') { return $Text }
    $s = [regex]::Replace($Text, '(\\*)"', { param($m) ($m.Groups[1].Value * 2) + '\"' })
    $s = [regex]::Replace($s, '(\\+)$', { param($m) $m.Groups[1].Value * 2 })
    return '"' + $s + '"'
}

function Invoke-RbadProces {
    <#
    .SYNOPSIS
    Spustí program, předá mu text na standardní vstup (UTF-8) a vrátí kód, výstup a chybový výstup.
    .DESCRIPTION
    Přes Process, ne přes rouru PowerShellu: Windows PowerShell 5.1 by češtinu na vstupu kódoval
    jako ASCII a chybový výstup nativního programu by při ErrorActionPreference Stop shodil skript.
    #>
    param(
        [Parameter(Mandatory)] [string] $Soubor,
        [string[]] $Argumenty = @(),
        [AllowNull()] [string] $Vstup,
        [string] $Slozka,
        [int] $TimeoutS = 0
    )
    $utf8 = [Text.UTF8Encoding]::new($false)
    $psi = [Diagnostics.ProcessStartInfo]::new()
    $psi.FileName = $Soubor
    $psi.Arguments = (@($Argumenty | ForEach-Object { ConvertTo-RbadArgument $_ }) -join ' ')
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = $utf8
    $psi.StandardErrorEncoding = $utf8
    if ($Slozka) { $psi.WorkingDirectory = $Slozka }
    $proces = [Diagnostics.Process]::Start($psi)
    try {
        $out = $proces.StandardOutput.ReadToEndAsync()
        $err = $proces.StandardError.ReadToEndAsync()
        try {
            if (-not [string]::IsNullOrEmpty($Vstup)) {
                $bytes = $utf8.GetBytes($Vstup)
                $proces.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
                $proces.StandardInput.BaseStream.Flush()
            }
            $proces.StandardInput.Close()
        }
        catch [IO.IOException] { }
        $limit = if ($TimeoutS -gt 0) { $TimeoutS * 1000 } else { -1 }
        if (-not $proces.WaitForExit($limit)) {
            try { $proces.Kill() } catch { }
            throw "Program $Soubor neskončil do $TimeoutS s; ukončen."
        }
        $proces.WaitForExit()
        return [pscustomobject]@{ Kod = $proces.ExitCode; Vystup = [string] $out.Result; Chyby = [string] $err.Result }
    }
    finally { $proces.Dispose() }
}

function Invoke-RbadGit {
    <#
    .SYNOPSIS
    Spustí git nad repozitářem a vrátí výsledek. Bez -Tichy při nenulovém kódu selže.
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string[]] $Argumenty, [switch] $Tichy)
    if ($null -eq $script:RbadGitExe) {
        $prikaz = @(Get-Command git -CommandType Application -ErrorAction SilentlyContinue)
        if ($prikaz.Count -eq 0) { throw 'Git není v PATH.' }
        $script:RbadGitExe = $prikaz[0].Source
    }
    $r = Invoke-RbadProces -Soubor $script:RbadGitExe -Argumenty (@('-C', $Root, '-c', 'core.quotepath=false') + $Argumenty)
    if ($r.Kod -ne 0 -and -not $Tichy) { throw "git $($Argumenty -join ' ') selhal: $($r.Chyby.Trim())" }
    return $r
}
$script:RbadGitExe = $null

function Get-RbadHead {
    <#
    .SYNOPSIS
    Plný hash HEAD, nebo $null u repozitáře bez commitu.
    #>
    param([Parameter(Mandatory)] [string] $Root)
    $r = Invoke-RbadGit -Root $Root -Argumenty @('rev-parse', '--verify', '-q', 'HEAD') -Tichy
    if ($r.Kod -ne 0) { return $null }
    return $r.Vystup.Trim()
}

function Get-RbadCommit {
    <#
    .SYNOPSIS
    Plný hash a první řádek zprávy commitu, nebo $null, když commit v repozitáři není.
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $Ref)
    if ($Ref.Trim() -notmatch '^[0-9a-fA-F]{4,40}$') { return $null }
    $r = Invoke-RbadGit -Root $Root -Argumenty @('rev-parse', '--verify', '-q', "$($Ref.Trim())^{commit}") -Tichy
    if ($r.Kod -ne 0) { return $null }
    $hash = $r.Vystup.Trim()
    $z = Invoke-RbadGit -Root $Root -Argumenty @('log', '-1', '--format=%s', $hash) -Tichy
    return [pscustomobject]@{ Hash = $hash; Zprava = $z.Vystup.Trim() }
}

function Get-RbadCommitZadani {
    <#
    .SYNOPSIS
    Rozebere první řádek zprávy commitu podle pravidla „jeden commit za zadání“ (BACKLOG 57).
    .DESCRIPTION
    Commit zadání je `Z-NNN: název`, oprava `Z-NNN: oprava …` nebo `Z-031, Z-032: oprava …`.
    Vrátí seznam zadání a příznak opravy; zpráva, která zadání neoznačuje (ARCH: evidence,
    záznam revize, uzávěrka), vrátí $null.
    #>
    param([AllowEmptyString()] [string] $Zprava)
    $prvni = ([string] (($Zprava -split "`r?`n", 2)[0])).Trim()
    $m = [regex]::Match($prvni, '^(Z-\d{3,}(?:\s*,\s*Z-\d{3,})*):\s+(.*)$')
    if (-not $m.Success) { return $null }
    $zadani = @($m.Groups[1].Value -split '\s*,\s*' | ForEach-Object { $_.Trim() })
    $oprava = $m.Groups[2].Value -match '^oprava(\s|$)'
    return [pscustomobject]@{
        Zadani    = $zadani
        Oprava    = $oprava
        # Commit zadání: jediné zadání a bez slova oprava.
        CommitZad = ($zadani.Count -eq 1 -and -not $oprava)
    }
}

function ConvertTo-RbadPsLiteral {
    <#
    .SYNOPSIS
    Text jako řetězec PowerShellu v jednoduchých uvozovkách (apostrof zdvojený) pro vypisované příkazy.
    .DESCRIPTION
    Název větve smí obsahovat `$` a další znaky, které by PowerShell ve zkopírovaném příkazu rozvinul
    (R-004 N6). Jednoduché uvozovky nerozvíjí nic v pwsh 7 ani ve Windows PowerShellu 5.1.
    #>
    param([AllowEmptyString()] [string] $Text)
    return "'" + $Text.Replace("'", "''") + "'"
}

function Get-RbadVetevVyvoj {
    <#
    .SYNOPSIS
    Vývojová větev projektu z manifestu (hodnoty.VETEV_VYVOJ), nebo $null, když ji manifest nemá.
    .DESCRIPTION
    Z manifestu, ne ze zástupného symbolu v řetězci skriptu: apostrof v názvu by rozbil řetězec.
    #>
    param([Parameter(Mandatory)] [string] $Root)
    $v = [string] (Get-RbadHodnoty -Root $Root)['VETEV_VYVOJ']
    if ([string]::IsNullOrWhiteSpace($v)) { return $null }
    return $v.Trim()
}

function Get-RbadSha256 {
    param([AllowEmptyString()] [string] $Text)
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash([Text.UTF8Encoding]::new($false).GetBytes($Text))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}

# --- sprint ---------------------------------------------------------------------

function Get-RbadOtevrenySprint {
    <#
    .SYNOPSIS
    Otevřený sprint: záznam v kořeni dev/, jeho číslo, Stav a řádek v SPRINTY.md, nebo $null.
    .DESCRIPTION
    Otevřený je sprint ve stavu `běží` i `odevzdáno`: odevzdaný čeká na revizi a uzavření ARCH.
    Víc otevřených záznamů je chyba.
    #>
    param([Parameter(Mandatory)] [string] $Root)
    $devDir = Join-Path $Root 'dev'
    $aktivni = @(if ([IO.Directory]::Exists($devDir)) { [IO.Directory]::GetFiles($devDir, 'sprint-*.md') })
    if ($aktivni.Count -eq 0) { return $null }
    if ($aktivni.Count -gt 1) { throw "V kořeni dev/ je víc otevřených sprintů: $(($aktivni | ForEach-Object { [IO.Path]::GetFileName($_) }) -join ', ')." }
    $soubor = [IO.FileInfo]::new($aktivni[0])
    if ($soubor.Name -notmatch '^sprint-(\d{3,})-') { throw "Neplatný název otevřeného sprintu: $($soubor.Name)" }
    $cislo = $Matches[1]
    $text = [IO.File]::ReadAllText($soubor.FullName)
    return [pscustomobject]@{
        Soubor = $soubor
        Cislo  = $cislo
        Text   = $text
        Stav   = [string] (Get-RbadPole $text 'Stav')
    }
}

function Get-RbadOdevzdani {
    <#
    .SYNOPSIS
    Řádky tabulky *Odevzdání* záznamu sprintu: pořadí, čas, commit (HEAD při odevzdání), plné ověření.
    Volej jako @(Get-RbadOdevzdani …); prázdná tabulka nevrátí nic.
    #>
    param([AllowEmptyString()] [string] $Text)
    $oddil = Get-RbadOddil $Text 'Odevzdání'
    $vysledek = [Collections.Generic.List[object]]::new()
    if ($null -eq $oddil) { return $vysledek.ToArray() }
    foreach ($radek in ($oddil -split "`n")) {
        $m = [regex]::Match($radek, '^\|\s*(\d+)\s*\|\s*(.*?)\s*\|\s*(.*?)\s*\|\s*(.*?)\s*\|\s*$')
        if (-not $m.Success) { continue }
        $vysledek.Add([pscustomobject]@{
                Poradi  = [int] $m.Groups[1].Value
                Cas     = $m.Groups[2].Value
                Commit  = $m.Groups[3].Value
                Overeni = $m.Groups[4].Value
            })
    }
    return $vysledek.ToArray()
}

# --- revize ---------------------------------------------------------------------

function Format-RbadRevize {
    param([Parameter(Mandatory)] [long] $Cislo)
    return 'R-' + $Cislo.ToString('000')
}

function Get-RbadRevizeSoubor {
    <#
    .SYNOPSIS
    Soubor záznamu revize R-NNN v dev/revize/, nebo $null. Víc souborů téhož čísla je chyba.
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [long] $Cislo)
    $slozka = Join-Path $Root 'dev/revize'
    if (-not [IO.Directory]::Exists($slozka)) { return $null }
    $soubory = @([IO.Directory]::GetFiles($slozka, 'R-*.md') | Where-Object {
            [IO.Path]::GetFileName($_) -match '^R-(\d+)-' -and [long] $Matches[1] -eq $Cislo })
    if ($soubory.Count -gt 1) {
        throw "Revize $(Format-RbadRevize $Cislo) má víc souborů: $(($soubory | ForEach-Object { [IO.Path]::GetFileName($_) }) -join ', ')."
    }
    if ($soubory.Count -eq 0) { return $null }
    return [IO.FileInfo]::new($soubory[0])
}

function Get-RbadNalezy {
    <#
    .SYNOPSIS
    Nálezy v oddílu *Nálezy* záznamu revize: číslo, priorita, místo, reprodukce; a nadpisy bez tvaru.
    .DESCRIPTION
    Nález je nadpis `### [P1] N1 — název`. Nadpis třetí úrovně jiného tvaru je nález bez priority
    nebo čísla a vrací se v seznamu `Vadne`. Místo, reprodukce a nepotvrzení platí, jen když za
    značkou je text (R-003 N11); `Zadne` říká, že oddíl bez nálezů výslovně píše „žádné“.
    #>
    param([AllowEmptyString()] [string] $Text)
    $nalezy = [Collections.Generic.List[object]]::new()
    $vadne = [Collections.Generic.List[string]]::new()
    $zadne = $false
    $oddil = Get-RbadOddil (Remove-RbadKod $Text -PonechatVlozeny) 'Nálezy'
    # Text za značkou až po další značku '**…:**' na začátku řádku, nebo konec nálezu.
    $hodnota = {
        param([string] $Telo, [string] $Znacka)
        $mz = [regex]::Match($Telo, "(?s)\*\*$([regex]::Escape($Znacka)):\*\*(.*?)(?=\n[ \t]*\*\*[^*\n]+:\*\*|\z)")
        if (-not $mz.Success) { return '' }
        return $mz.Groups[1].Value.Trim()
    }
    if ($null -ne $oddil) {
        $prvniNadpis = [regex]::Match($oddil, '(?m)^###[ \t]')
        $pred = if ($prvniNadpis.Success) { $oddil.Substring(0, $prvniNadpis.Index) } else { $oddil }
        $zadne = [regex]::IsMatch($pred, '(?mi)^[ \t]*[-*]?[ \t]*žádné\.?[ \t]*$')
        $nadpisy = [regex]::Matches($oddil, '(?m)^###[ \t]+(.*?)[ \t]*$')
        for ($i = 0; $i -lt $nadpisy.Count; $i++) {
            $od = $nadpisy[$i].Index + $nadpisy[$i].Length
            $do = if ($i + 1 -lt $nadpisy.Count) { $nadpisy[$i + 1].Index } else { $oddil.Length }
            $telo = $oddil.Substring($od, $do - $od)
            $nadpis = $nadpisy[$i].Groups[1].Value
            $m = [regex]::Match($nadpis, '^\[(P[1-3])\]\s*(N\d+)\b\s*[—–-]?\s*(.*)$')
            if (-not $m.Success) { $vadne.Add($nadpis); continue }
            $nalezy.Add([pscustomobject]@{
                    Cislo        = $m.Groups[2].Value
                    Priorita     = $m.Groups[1].Value
                    Nazev        = $m.Groups[3].Value.Trim()
                    MaMisto      = -not (Test-RbadPrazdne (& $hodnota $telo 'Místo'))
                    MaReprodukci = -not (Test-RbadPrazdne (& $hodnota $telo 'Reprodukce'))
                    Nepotvrzeno  = -not (Test-RbadPrazdne (& $hodnota $telo 'Nepotvrzeno'))
                })
        }
    }
    return [pscustomobject]@{ Nalezy = $nalezy.ToArray(); Vadne = $vadne.ToArray(); Zadne = $zadne }
}

function Get-RbadZarazeni {
    <#
    .SYNOPSIS
    Tabulka *Zařazení* záznamu revize: číslo nálezu → rozhodnutí, záznam, stav a celý řádek.
    #>
    param([AllowEmptyString()] [string] $Text)
    $vysledek = @{}
    $oddil = Get-RbadOddil $Text 'Zařazení'
    if ($null -eq $oddil) { return $vysledek }
    foreach ($radek in ($oddil -split "`n")) {
        if ($radek -notmatch '^\|' -or $radek -match '^\|\s*:?-{3,}') { continue }
        $bunky = @($radek.Trim().Trim('|').Split('|') | ForEach-Object { $_.Trim() })
        if ($bunky.Count -lt 2) { continue }
        $mN = [regex]::Match($bunky[0], '\bN\d+\b')
        if (-not $mN.Success) { continue }
        $vysledek[$mN.Value] = [pscustomobject]@{
            Rozhodnuti = $bunky[1]
            Zaznam     = if ($bunky.Count -gt 2) { $bunky[2] } else { '' }
            Stav       = if ($bunky.Count -gt 3) { $bunky[3] } else { '' }
            Radek      = $radek
        }
    }
    return $vysledek
}

function Get-RbadOtiskRevize {
    <#
    .SYNOPSIS
    Otisk záznamu revize: pole Sprint, Rozsah, Předmět a tělo bez tabulky Zařazení.
    .DESCRIPTION
    Tabulku Zařazení po revizi vyplňuje ARCH, ta otisk nemění. Jakákoli jiná změna záznamu po
    potvrzení (new-revize.ps1 -Zaver) ano: smazaný nález, nebo podvržený předmět revize.
    #>
    param([AllowEmptyString()] [string] $Text)
    $telo = (Get-RbadTelo $Text).Replace("`r`n", "`n")
    $m = [regex]::Match($telo, '(?ms)^##[ \t]+Zařazení[ \t]*$.*?(?=^##[ \t]|\z)')
    if ($m.Success) { $telo = $telo.Remove($m.Index, $m.Length) }
    $hlava = foreach ($pole in @('Sprint', 'Rozsah', 'Předmět')) { "$pole=" + [string] (Get-RbadPole $Text $pole) }
    return Get-RbadSha256 (($hlava -join "`n") + "`n" + $telo.Trim())
}

function Get-RbadRevize {
    <#
    .SYNOPSIS
    Načte záznam revize a řekne, jestli je platný: potvrdil ho úspěšný `new-revize.ps1 -Zaver`
    a od té doby se nezměnil mimo tabulku Zařazení.
    .DESCRIPTION
    Značka je pole **Ověřeno** ve tvaru `new-revize.ps1 -Zaver <čas>; commit <hash>; otisk <sha256>`.
    Revidovaný commit je HEAD v kroku -Priprav (u repozitáře bez commitu `žádný`).
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $Id)
    $cislo = [long] ($Id.Trim() -replace '^(?i)R-?', '')
    $popis = Format-RbadRevize $cislo
    $f = Get-RbadRevizeSoubor -Root $Root -Cislo $cislo
    $v = [ordered]@{ Id = $popis; Cislo = $cislo; Soubor = $f; Text = $null; Platna = $false; Duvod = $null
        Commit = $null; Sprint = $null; Rozsah = $null; Predmet = $null }
    if ($null -eq $f) {
        $v.Duvod = "Revize $popis v dev/revize/ neexistuje."
        return [pscustomobject] $v
    }
    $text = [IO.File]::ReadAllText($f.FullName)
    $v.Text = $text
    $v.Sprint = [string] (Get-RbadPole $text 'Sprint')
    $v.Rozsah = [string] (Get-RbadPole $text 'Rozsah')
    $v.Predmet = [string] (Get-RbadPole $text 'Předmět')
    $overeno = [string] (Get-RbadPole $text 'Ověřeno')
    $m = [regex]::Match($overeno, '^new-revize\.ps1 -Zaver [^;]+; commit (\S+); otisk ([0-9a-f]{64})\s*$')
    if (-not $m.Success) {
        $stav = if (Test-RbadPrazdne $overeno) { 'pole Ověřeno chybí' } else { "pole Ověřeno je '$overeno'" }
        $v.Duvod = "Revize $popis není platná: záznam nepotvrdil úspěšný new-revize.ps1 -Zaver ($stav)."
    }
    elseif ($m.Groups[2].Value -ne (Get-RbadOtiskRevize $text)) {
        $v.Duvod = "Záznam revize $popis se po potvrzení změnil mimo tabulku Zařazení (otisk nesedí); revize neplatí, pusť ji znovu."
    }
    else {
        $v.Platna = $true
        $v.Commit = $m.Groups[1].Value
    }
    return [pscustomobject] $v
}

function Test-RbadNalezyZarazene {
    <#
    .SYNOPSIS
    Čísla nálezů revize, které nemají v tabulce Zařazení řádek s rozhodnutím.
    #>
    param([AllowEmptyString()] [string] $Text)
    $nalezy = (Get-RbadNalezy $Text).Nalezy
    $zarazeni = Get-RbadZarazeni $Text
    return @($nalezy | Where-Object { -not $zarazeni.ContainsKey($_.Cislo) -or (Test-RbadPrazdne $zarazeni[$_.Cislo].Rozhodnuti) } |
            ForEach-Object Cislo | Select-Object -Unique)
}

function Test-RbadVazbaNalezu {
    <#
    .SYNOPSIS
    Ověří vazbu opravy na nález (`R-004 N1, N3`): revize je platná, patří k sprintu a jmenované nálezy
    v ní jsou. Vrátí prázdný řetězec, nebo důvod, proč vazba neplatí (R-003 N8).
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $Sprint, [AllowEmptyString()] [string] $Vazba)
    $m = [regex]::Match([string] $Vazba, '^\s*(R-\d+)\s+(N\d+(?:\s*,\s*N\d+)*)\s*$')
    if (-not $m.Success) { return "vazba '$Vazba' nemá tvar 'R-NNN N1[, N2]'." }
    $rev = Get-RbadRevize -Root $Root -Id $m.Groups[1].Value
    if (-not $rev.Platna) { return $rev.Duvod }
    if ($rev.Sprint -ne $Sprint) { return "revize $($rev.Id) je k sprintu '$($rev.Sprint)', ne k sprintu $Sprint." }
    $existujici = @((Get-RbadNalezy $rev.Text).Nalezy | ForEach-Object Cislo)
    $chybi = @([regex]::Matches($m.Groups[2].Value, 'N\d+') | ForEach-Object Value | Where-Object { $existujici -notcontains $_ })
    if ($chybi.Count) {
        $ma = if ($existujici.Count) { "má jen $($existujici -join ', ')" } else { 'je bez nálezů' }
        return "revize $($rev.Id) nemá nález $($chybi -join ', ') ($ma)."
    }
    return ''
}

# --- citace ---------------------------------------------------------------------

function Get-RbadCitace {
    <#
    .SYNOPSIS
    Seznam citací C-NNN.md ve složce, seřazený podle čísla.
    #>
    param([Parameter(Mandatory)] [string] $Slozka)
    return @(Get-ChildItem -LiteralPath $Slozka -Filter 'C-*.md' -File |
            Where-Object Name -match '^C-(\d{3,})\.md$' |
            ForEach-Object { [pscustomobject]@{ Cislo = [int] ($_.Name -replace '^C-(\d+)\.md$', '$1'); Soubor = $_ } } |
            Sort-Object Cislo)
}

function New-RbadCitaceIndexText {
    <#
    .SYNOPSIS
    Sestaví INDEX.md složky citací: číslo, datum a začátek výroku.
    #>
    param([Parameter(Mandatory)] [string] $Slozka)
    $r = [Collections.Generic.List[string]]::new()
    $r.Add('<!-- Generuje tools/new-citace.ps1. Ručně se needituje. -->')
    $r.Add('')
    $r.Add('# Citace autora — přehled')
    $r.Add('')
    $r.Add('Doslovné výroky autora, jeden soubor na citaci. Odkazuje se na ně jako `cit. N`.')
    $r.Add('Nepřepisují se, nepřečíslovávají ani nemažou. Zapisují se jen nástrojem:')
    $r.Add('`.\tools\new-citace.ps1 -Text ''doslovný text autora''`.')
    $r.Add('')
    $r.Add('| # | Zapsáno | Začátek |')
    $r.Add('|---|---|---|')
    foreach ($c in Get-RbadCitace $Slozka) {
        $obsah = [IO.File]::ReadAllText($c.Soubor.FullName)
        $zapsano = [string] (Get-RbadPole $obsah 'Zapsáno')
        $prvni = [regex]::Match($obsah, '(?m)^>\s?(.*)$')
        $zacatek = if ($prvni.Success) { $prvni.Groups[1].Value.Trim() } else { '' }
        if ($zacatek.Length -gt 70) { $zacatek = $zacatek.Substring(0, 70).TrimEnd() + '…' }
        $zacatek = $zacatek -replace '\|', '\|'
        $r.Add("| $($c.Cislo) | $zapsano | [$zacatek]($($c.Soubor.Name)) |")
    }
    return ($r -join "`n") + "`n"
}
