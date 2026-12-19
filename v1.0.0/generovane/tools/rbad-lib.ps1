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
**Stav** přesněji, co se s ním děje. Číslo má pět číslic a vlastní řadu pro každý druh. Přehled
je jediný generovaný `dev/evidence/INDEX.md`, který se ručně nepíše.

Projekt může mít víc autorů, každý se svým klonem a svým ARCH (BACKLOG 60). Každé nové číslo proto
nese **prefix autora** (`Z-RL-001`, `REQ-RL-00001`, `C-RL-001`, `R-RL-001`, sprint `RL-001`) a každý
autor čísluje svou řadu od 1. Staré záznamy bez prefixu (`Z-062`, `REQ-00041`) se čtou dál, nové bez
prefixu nevznikne. Tvary čísel jsou jen tady (oddíl *čísla a autoři*); nástroje si vzory nepíšou samy.

.EXAMPLE
. "$PSScriptRoot/rbad-lib.ps1"
Invoke-Serialized -Root $repoRoot -Telo { ... }
#>

$script:RbadStavySlozek = @('rozpracovano', 'realizovano', 'odlozeno', 'zamitnuto')
$script:RbadDruhy = @('req', 'bug', 'gap', 'spec')
$script:RbadEvidence = 'dev/evidence'
$script:RbadIdentita = 'dev/.rbad.local.json'
# Druhy čísel: předpona před prefixem autora a počet číslic nového čísla.
$script:RbadDruhyCisel = @{
    Z      = @{ Predpona = 'Z'; Cislic = 3 }
    C      = @{ Predpona = 'C'; Cislic = 3 }
    R      = @{ Predpona = 'R'; Cislic = 3 }
    REQ    = @{ Predpona = 'REQ'; Cislic = 5 }
    BUG    = @{ Predpona = 'BUG'; Cislic = 5 }
    GAP    = @{ Predpona = 'GAP'; Cislic = 5 }
    SPEC   = @{ Predpona = 'SPEC'; Cislic = 5 }
    Sprint = @{ Predpona = ''; Cislic = 3 }
}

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

# --- čísla a autoři -----------------------------------------------------------

function Get-RbadDruhCisla {
    <#
    .SYNOPSIS
    Popis druhu čísla (Z, C, R, REQ, BUG, GAP, SPEC, Sprint): předpona a počet číslic.
    #>
    param([Parameter(Mandatory)] [string] $Druh)
    $d = $script:RbadDruhyCisel[$Druh]
    if ($null -eq $d) { throw "Neznámý druh čísla '$Druh'; povolené: $(@($script:RbadDruhyCisel.Keys | Sort-Object) -join ', ')." }
    return $d
}

function Get-RbadVzorCisla {
    <#
    .SYNOPSIS
    Regulární výraz čísla druhu pro čtení: s prefixem autora (`Z-RL-001`) i bez něj (`Z-062`).
    .DESCRIPTION
    Vzor nemá kotvy ani hranice slova; ty si přidá volající. S -Skupiny nese pojmenované skupiny
    `autor` a `cislo`, jinak jen nezachytávající. Prefix autora jsou vždy velká písmena, i když
    okolní výraz běží s (?i). -MinCislic přebije počet číslic druhu (pole Zdroj bere i `REQ-083`).
    #>
    param([Parameter(Mandatory)] [string] $Druh, [switch] $Skupiny, [int] $MinCislic = 0)
    $d = Get-RbadDruhCisla $Druh
    $n = if ($MinCislic -gt 0) { $MinCislic } else { $d.Cislic }
    $pred = if ($d.Predpona) { [regex]::Escape($d.Predpona) + '-' } else { '' }
    if ($Skupiny) { return $pred + '(?:(?<autor>(?-i:[A-Z]{2,4}))-)?(?<cislo>\d{' + $n + ',})' }
    return $pred + '(?:(?-i:[A-Z]{2,4})-)?\d{' + $n + ',}'
}

function Format-RbadCislo {
    <#
    .SYNOPSIS
    Číslo druhu v kanonickém tvaru: `Z-RL-001`, `REQ-RL-00001`, sprint `RL-001`; bez autora starý tvar.
    #>
    param([Parameter(Mandatory)] [string] $Druh, [AllowEmptyString()] [AllowNull()] [string] $Autor, [Parameter(Mandatory)] [long] $Cislo)
    $d = Get-RbadDruhCisla $Druh
    $casti = [Collections.Generic.List[string]]::new()
    if ($d.Predpona) { $casti.Add($d.Predpona) }
    if (-not [string]::IsNullOrEmpty($Autor)) { $casti.Add($Autor.ToUpperInvariant()) }
    $casti.Add($Cislo.ToString('0' * $d.Cislic))
    return $casti -join '-'
}

function ConvertFrom-RbadCislo {
    <#
    .SYNOPSIS
    Rozebere číslo druhu: autor (prázdný u starého tvaru), hodnota, kanonický tvar a text, jak stál.
    Když text číslo druhu nenese, vrátí $null.
    .DESCRIPTION
    Bez -Volne musí být text celý jen číslo a snese volnější zápis z příkazové řádky (`R-4`, `REQ83`,
    malé písmeno druhu). S -Volne se čte číslo na začátku textu, třeba ze jména souboru
    `Z-RL-001-export.md`.
    #>
    param([Parameter(Mandatory)] [string] $Druh, [AllowEmptyString()] [AllowNull()] [string] $Text, [switch] $Volne)
    if ([string]::IsNullOrWhiteSpace($Text)) { return $null }
    $d = Get-RbadDruhCisla $Druh
    if ($Volne) {
        $m = [regex]::Match($Text, '^' + (Get-RbadVzorCisla $Druh -Skupiny) + '(?![0-9])')
    }
    else {
        $pred = if ($d.Predpona) { '(?i:' + [regex]::Escape($d.Predpona) + ')-?' } else { '' }
        $m = [regex]::Match($Text.Trim(), '^' + $pred + '(?:(?<autor>[A-Z]{2,4})-)?(?<cislo>\d+)$')
    }
    if (-not $m.Success) { return $null }
    $autor = $m.Groups['autor'].Value
    $cislo = [long] $m.Groups['cislo'].Value
    return [pscustomobject]@{ Druh = $Druh; Autor = $autor; Cislo = $cislo; Id = (Format-RbadCislo $Druh $autor $cislo); Text = $m.Value }
}

function Get-RbadVzorId {
    <#
    .SYNOPSIS
    Regulární výraz jednoho konkrétního čísla (z ConvertFrom-RbadCislo) s libovolným počtem úvodních
    nul: `R-RL-0*1`. Nechytí číslo jiného autora ani delší číslo.
    #>
    param([Parameter(Mandatory)] $Cislo)
    $d = Get-RbadDruhCisla $Cislo.Druh
    $pred = if ($d.Predpona) { [regex]::Escape($d.Predpona) + '-' } else { '' }
    $autor = if ($Cislo.Autor) { $Cislo.Autor + '-' } else { '' }
    return '(?<![A-Za-z0-9-])' + $pred + $autor + '0*' + $Cislo.Cislo + '(?![0-9])'
}

function Get-RbadRazeni {
    <#
    .SYNOPSIS
    Klíč pro řazení podle autora a hodnoty čísla, ne podle textu: starý tvar bez prefixu první, pak
    prefixy abecedně a uvnitř prefixu podle hodnoty (`Z-RL-1000` za `Z-RL-999`). Text, který na
    začátku číslo druhu nenese, jde na konec. Klíč se porovnává ordinálně (Get-RbadSerazene): podle
    kultury by v cs-CZ prefix CH stál za HA (R-005 N13).
    #>
    param([Parameter(Mandatory)] [string] $Druh, [AllowEmptyString()] [AllowNull()] [string] $Text)
    $c = ConvertFrom-RbadCislo $Druh $Text -Volne
    if ($null -eq $c) { return '2' }
    if (-not $c.Autor) { return '00000' + $c.Cislo.ToString('D19') }
    return '1' + $c.Autor.PadRight(4, '0') + $c.Cislo.ToString('D19')
}

function Get-RbadSerazene {
    <#
    .SYNOPSIS
    Seřadí položky podle textového klíče ordinálně, nezávisle na kultuře. Volej jako @(Get-RbadSerazene …).
    .DESCRIPTION
    Sort-Object porovnává podle kultury: v cs-CZ je „CH“ jedno písmeno za H, takže dva autoři v různých
    kulturách by pořadí stejných záznamů v přehledech střídavě přepisovali (R-005 N13). Klíč vrací
    -Klic (scriptblock s jedním parametrem, položkou); shodné klíče zachovají původní pořadí.
    #>
    param([AllowNull()] [AllowEmptyCollection()] [object[]] $Polozky, [Parameter(Mandatory)] [scriptblock] $Klic)
    if ($null -eq $Polozky -or $Polozky.Count -eq 0) { return }
    # Řadí se jen pole klíčů s pořadím položky na konci; Array.Sort(klíče, položky) PowerShell volá
    # s kopií pole položek, takže by se položky nepřeskládaly.
    $rbadKlice = [string[]]::new($Polozky.Count)
    for ($rbadI = 0; $rbadI -lt $Polozky.Count; $rbadI++) {
        $rbadKlice[$rbadI] = [string] (& $Klic $Polozky[$rbadI]) + [char] 0 + $rbadI.ToString('D10', [Globalization.CultureInfo]::InvariantCulture)
    }
    [Array]::Sort($rbadKlice, [StringComparer]::Ordinal)
    foreach ($rbadK in $rbadKlice) { , $Polozky[[int] $rbadK.Substring($rbadK.Length - 10)] }
}

function Format-RbadCas {
    <#
    .SYNOPSIS
    Čas pro záznamy a jména souborů ve formátu -Format, vždy gregoriánský a nezávislý na kultuře.
    .DESCRIPTION
    ToString bez kultury bere kalendář aktuální kultury: v th-TH vypíše rok 2569 a uzávěrka, která čte
    časy invariantně, pak vidí konec před začátkem (R-005 N13).
    #>
    param([string] $Format = 'yyyy-MM-dd HH:mm', [AllowNull()] $Cas)
    $c = if ($null -eq $Cas) { Get-Date } else { [datetime] $Cas }
    return $c.ToString($Format, [Globalization.CultureInfo]::InvariantCulture)
}

function Get-RbadDalsiCisloAutora {
    <#
    .SYNOPSIS
    Další volné číslo autora mezi jmény (souborů, složek, řádků): nejvyšší se stejným prefixem + 1.
    Čísla jiných autorů ani starý tvar bez prefixu řadu autora neovlivní.
    #>
    param([Parameter(Mandatory)] [string] $Druh, [Parameter(Mandatory)] [string] $Autor, [AllowEmptyCollection()] [AllowNull()] [string[]] $Jmena)
    $max = [long] 0
    foreach ($j in @($Jmena)) {
        $c = ConvertFrom-RbadCislo $Druh $j -Volne
        if ($null -ne $c -and $c.Autor -ceq $Autor -and $c.Cislo -gt $max) { $max = $c.Cislo }
    }
    return $max + 1
}

function Get-RbadIdentita {
    <#
    .SYNOPSIS
    Identita autora v tomhle klonu z necommitovaného dev/.rbad.local.json: prefix a pracovní větev.
    .DESCRIPTION
    Bez souboru vrátí $null; s -Povinna selže s návodem, protože nástroj, který vytváří číslo, ho bez
    prefixu autora nepřidělí (nové číslo bez prefixu nevznikne nikdy). Neplatný soubor nebo prefix
    je chyba vždy. Pracovní větev bez hodnoty je vývojová větev z manifestu (VETEV_VYVOJ).
    #>
    param([Parameter(Mandatory)] [string] $Root, [switch] $Povinna)
    $navod = 'install.ps1 -Target . -Autor -Prefix XX -Vetev <větev>'
    $cesta = Join-Path $Root $script:RbadIdentita
    if (-not [IO.File]::Exists($cesta)) {
        if (-not $Povinna) { return $null }
        throw ("Chybí identita autora v tomhle klonu ($($script:RbadIdentita)). Nové číslo nese prefix autora " +
            "a bez něj ho nástroj nepřidělí. Založ ji instalátorem RBAD: $navod")
    }
    try { $j = [IO.File]::ReadAllText($cesta, [Text.Encoding]::UTF8) | ConvertFrom-Json }
    catch { throw "Identita autora $($script:RbadIdentita) není platný JSON ($($_.Exception.Message)). Založ ji znovu: $navod" }
    $prefix = if ($null -ne $j -and $j.PSObject.Properties.Name -contains 'prefix') { [string] $j.prefix } else { '' }
    if ($prefix -cnotmatch '^[A-Z]{2,4}$') {
        throw ("Identita autora $($script:RbadIdentita) má neplatný prefix '$prefix'; prefix jsou 2–4 velká " +
            "písmena A-Z (například RL). Oprav ji: $navod")
    }
    $vetev = if ($j.PSObject.Properties.Name -contains 'vetev') { ([string] $j.vetev).Trim() } else { '' }
    if (-not $vetev) { $vetev = Get-RbadVetevVyvoj -Root $Root }
    return [pscustomobject]@{ Prefix = $prefix; Vetev = $vetev; Cesta = $cesta }
}

function Get-RbadPrefix {
    <#
    .SYNOPSIS
    Prefix autora pro nové číslo. Bez identity klonu selže s návodem.
    #>
    param([Parameter(Mandatory)] [string] $Root)
    return (Get-RbadIdentita -Root $Root -Povinna).Prefix
}

function Get-RbadAutori {
    <#
    .SYNOPSIS
    Autoři projektu z pole `autori` sdíleného manifestu dev/.rbad.json (prefix a příznak vlastníka),
    nebo $null, když ho manifest nemá.
    #>
    param([Parameter(Mandatory)] [string] $Root)
    $cesta = Join-Path $Root 'dev/.rbad.json'
    if (-not [IO.File]::Exists($cesta)) { return $null }
    $m = [IO.File]::ReadAllText($cesta, [Text.Encoding]::UTF8) | ConvertFrom-Json
    if ($m.PSObject.Properties.Name -notcontains 'autori' -or $null -eq $m.autori) { return $null }
    $vysledek = [Collections.Generic.List[object]]::new()
    foreach ($a in @($m.autori)) {
        $vysledek.Add([pscustomobject]@{ Prefix = [string] $a.prefix; Vlastnik = ($a.vlastnik -eq $true) })
    }
    return , $vysledek.ToArray()
}

function Get-RbadVlastnik {
    <#
    .SYNOPSIS
    Prefix vlastníka projektu z manifestu, nebo $null (manifest bez autorů, nebo vlastník není právě jeden).
    #>
    param([Parameter(Mandatory)] [string] $Root)
    $autori = Get-RbadAutori -Root $Root
    if ($null -eq $autori) { return $null }
    $vlastnici = @($autori | Where-Object Vlastnik)
    if ($vlastnici.Count -ne 1) { return $null }
    return $vlastnici[0].Prefix
}

function Test-RbadPatriAutorovi {
    <#
    .SYNOPSIS
    Patří číslo s autorem (prázdný = starý tvar bez prefixu) autorovi s prefixem? Starý tvar patří
    vlastníkovi projektu; bez známého vlastníka každému.
    #>
    param([AllowEmptyString()] [AllowNull()] [string] $Autor, [Parameter(Mandatory)] [string] $Prefix, [AllowEmptyString()] [AllowNull()] [string] $Vlastnik)
    if (-not [string]::IsNullOrEmpty($Autor)) { return $Autor -ceq $Prefix }
    return [string]::IsNullOrEmpty($Vlastnik) -or $Vlastnik -ceq $Prefix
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
    <#
    .SYNOPSIS
    Číslo záznamu evidence: `REQ-RL-00083`; bez -Autor starý tvar `REQ-00083` (jen migrace starých záznamů).
    #>
    param([Parameter(Mandatory)] [string] $Prefix, [Parameter(Mandatory)] [long] $Cislo, [string] $Autor = '')
    return Format-RbadCislo $Prefix.ToUpperInvariant() $Autor $Cislo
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
    `SPEC-RL-00003 (REQ-00083 FR-2, FR-3)` → hlavní `SPEC-RL-00003`, v závorce `REQ-00083`.
    Hlavní zdroj určuje podmínku zařazení do sprintu a přepíná se na `realizuje se`; záznam
    v závorce jen musí existovat. Původní čísla (`P-083`, `B-124`) se překládají přes Původní ID.
    #>
    param([AllowEmptyString()] [string] $Zdroj)
    $vzorNovy = '\b(?:' + ((@($script:RbadDruhy) | ForEach-Object { Get-RbadVzorCisla (Get-RbadDruh $_).Prefix -MinCislic 3 }) -join '|') + ')\b'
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
    Další volné číslo druhu v řadě autora (-Autor je prefix z identity klonu). Čte jen jména souborů
    a složek příloh, ne obsah, aby byl zámek krátký.
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [hashtable] $D, [Parameter(Mandatory)] [string] $Autor)
    $koren = Join-Path $Root $D.Slozka
    $jmena = [Collections.Generic.List[string]]::new()
    foreach ($stav in $script:RbadStavySlozek) {
        $slozka = Join-Path $koren $stav
        if (-not [IO.Directory]::Exists($slozka)) { continue }
        foreach ($cesta in [IO.Directory]::GetFileSystemEntries($slozka)) { $jmena.Add([IO.Path]::GetFileName($cesta)) }
    }
    return Get-RbadDalsiCisloAutora -Druh $D.Prefix -Autor $Autor -Jmena $jmena.ToArray()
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
        $vzorJmena = [regex] ('^(?<id>' + (Get-RbadVzorCisla $d.Prefix -Skupiny) + ')-.+\.md$')
        foreach ($stav in $script:RbadStavySlozek) {
            $slozka = Join-Path $koren $stav
            if (-not [IO.Directory]::Exists($slozka)) { continue }
            foreach ($cesta in [IO.Directory]::GetFiles($slozka, '*.md')) {
                $jmeno = [IO.Path]::GetFileName($cesta)
                $m = $vzorJmena.Match($jmeno)
                if (-not $m.Success) { continue }
                $id = $m.Groups['id'].Value
                $text = [IO.File]::ReadAllText($cesta)
                $nazev = [regex]::Match($text, "(?m)^#\s*$([regex]::Escape($id))\s*[—–-]\s*(.+?)\s*$")
                $priorita = if ($d.Druh -eq 'bug') { Get-RbadPole $text 'Závažnost' } else { Get-RbadPole $text 'Priorita' }
                $otazky = Get-RbadOtazky $text
                $vysledek.Add([pscustomobject]@{
                        Druh      = $d.Druh
                        Prefix    = $d.Prefix
                        Id        = $id
                        Autor     = $m.Groups['autor'].Value
                        Cislo     = [long] $m.Groups['cislo'].Value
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
    return @(Get-RbadSerazene $vysledek.ToArray() { param($z) "$($poradi[$z.Druh])|" + (Get-RbadRazeni $z.Prefix $z.Id) })
}

function Find-RbadZaznam {
    <#
    .SYNOPSIS
    Najde záznam podle čísla (`REQ-RL-00083`, starého `REQ-00083`, i `REQ-83`), nebo podle Původního
    ID (`P-083`). Když číslo odpovídá víc záznamům, nebo žádnému, selže a řekne proč.
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $Id, [object[]] $Zaznamy)
    if ($null -eq $Zaznamy) { $Zaznamy = @(Get-RbadZaznamy -Root $Root) }
    $c = $null
    foreach ($klic in $script:RbadDruhy) {
        $c = ConvertFrom-RbadCislo (Get-RbadDruh $klic).Prefix $Id
        if ($null -ne $c) { break }
    }
    if ($null -ne $c) {
        $nalez = @($Zaznamy | Where-Object { $_.Prefix -eq $c.Druh -and $_.Autor -ceq $c.Autor -and $_.Cislo -eq $c.Cislo })
        $popis = $c.Id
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
    Soubor zadání `Z-RL-001` (i starého `Z-062`), nebo $null. Víc souborů téhož čísla je chyba.
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $Id)
    $slozka = Join-Path $Root 'dev/zadani'
    if (-not [IO.Directory]::Exists($slozka)) { return $null }
    $soubory = @([IO.Directory]::GetFiles($slozka, "$Id-*.md"))
    if ($soubory.Count -gt 1) { throw "Zadání $Id má víc souborů: $(($soubory | ForEach-Object { [IO.Path]::GetFileName($_) }) -join ', ')." }
    if ($soubory.Count -eq 0) { return $null }
    return [IO.FileInfo]::new($soubory[0])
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
    $r = Invoke-RbadProces -Soubor (Get-RbadGitExe) -Argumenty (@('-C', $Root, '-c', 'core.quotepath=false') + $Argumenty)
    if ($r.Kod -ne 0 -and -not $Tichy) { throw "git $($Argumenty -join ' ') selhal: $($r.Chyby.Trim())" }
    return $r
}
$script:RbadGitExe = $null

function Get-RbadGitExe {
    # Cesta ke gitu z PATH; bez gitu selže.
    if ($null -eq $script:RbadGitExe) {
        $prikaz = @(Get-Command git -CommandType Application -ErrorAction SilentlyContinue)
        if ($prikaz.Count -eq 0) { throw 'Git není v PATH.' }
        $script:RbadGitExe = $prikaz[0].Source
    }
    return $script:RbadGitExe
}

function Test-RbadJmenoVetve {
    <#
    .SYNOPSIS
    Je text platné jméno větve podle gitu (`git check-ref-format --branch`)? Neběží v repozitáři, aby
    se `@{-1}` a podobné zkratky nerozvinuly na jinou větev.
    #>
    param([AllowEmptyString()] [string] $Jmeno)
    if ([string]::IsNullOrWhiteSpace($Jmeno) -or $Jmeno -ne $Jmeno.Trim()) { return $false }
    $r = Invoke-RbadProces -Soubor (Get-RbadGitExe) -Argumenty @('check-ref-format', '--branch', $Jmeno) -Slozka ([IO.Path]::GetTempPath())
    return $r.Kod -eq 0 -and $r.Vystup.Trim() -ceq $Jmeno
}

function Get-RbadChybaVetve {
    <#
    .SYNOPSIS
    Ověří, že je vybraná pracovní větev autora z identity klonu (R-005 N6). Vrátí prázdný text, nebo
    popis chyby s návodem. Bez identity, bez pracovní větve nebo mimo git repozitář nic neověřuje.
    .DESCRIPTION
    Sprint si pamatuje výchozí commit z HEAD, uzávěrka vzniká na vybrané větvi a nástroj vypisuje push
    pracovní větve: na jiné větvi by push uspěl, aniž by odeslal uzavřený sprint. Porovnává se
    ordinálně, `Feature/KK` není `feature/kk`.
    #>
    param([Parameter(Mandatory)] [string] $Root, [string] $Akce = 'Nástroj')
    $identita = Get-RbadIdentita -Root $Root
    if ($null -eq $identita -or [string]::IsNullOrEmpty($identita.Vetev)) { return '' }
    if ((Invoke-RbadGit -Root $Root -Argumenty @('rev-parse', '--git-dir') -Tichy).Kod -ne 0) { return '' }
    $r = Invoke-RbadGit -Root $Root -Argumenty @('symbolic-ref', '--short', '-q', 'HEAD') -Tichy
    $aktualni = if ($r.Kod -eq 0) { $r.Vystup.Trim() } else { '' }
    if ($aktualni -ceq $identita.Vetev) { return '' }
    $vetev = ConvertTo-RbadPsLiteral $identita.Vetev
    $popis = if ($aktualni) { "větev $(ConvertTo-RbadPsLiteral $aktualni)" } else { 'odpojený HEAD bez větve' }
    return ("$Akce patří na pracovní větev autora $($identita.Prefix) $vetev (dev/.rbad.local.json), ale vybraná je $popis. " +
        "Sprint, uzávěrka i push jdou na pracovní větev; přepni se: git switch $vetev")
}

function Get-RbadZmenyKodu {
    <#
    .SYNOPSIS
    Soubory změněné mezi dvěma commity mimo procesní soubory (dev/, koncept, architektura, citace).
    Bez -Od od začátku historie.
    #>
    param([Parameter(Mandatory)] [string] $Root, [AllowEmptyString()] [AllowNull()] [string] $Od, [Parameter(Mandatory)] [string] $Do)
    $hodnoty = Get-RbadHodnoty -Root $Root
    $vynechat = @('^dev/')
    foreach ($klic in @('KONCEPT', 'ARCHITEKTURA', 'CITACE')) {
        $h = ([string] $hodnoty[$klic]) -replace '\\', '/'
        if (-not [string]::IsNullOrWhiteSpace($h) -and $h -ne 'vypnuto') { $vynechat += '^' + [regex]::Escape($h.TrimEnd('/')) + '(/|$)' }
    }
    # Bez výchozího commitu se porovnává s prázdným stromem (jeho hash git spočítá podle formátu repozitáře).
    $zacatek = if ([string]::IsNullOrWhiteSpace($Od)) { (Invoke-RbadGit -Root $Root -Argumenty @('hash-object', '-t', 'tree', '--stdin')).Vystup.Trim() } else { $Od }
    $zmenene = (Invoke-RbadGit -Root $Root -Argumenty @('diff', '--name-only', $zacatek, $Do)).Vystup
    return @($zmenene -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ } | Select-Object -Unique |
            Where-Object { $c = $_; @($vynechat | Where-Object { $c -match "(?i)$_" }).Count -eq 0 })
}

$script:RbadHookZnacka = '# RBAD pre-commit'

function Get-RbadHookObsah {
    <#
    .SYNOPSIS
    Text pre-commit hooku RBAD (instaluje ho tools/install-hooks.ps1 a instalátor u nového autora).
    Hook je sh, protože git ho tak spouští i na Windows (Git Bash).
    #>
    return (@(
            '#!/bin/sh',
            "$($script:RbadHookZnacka) — kontrola vlastnictví souborů podle AGENTS.md.",
            "# Nainstalováno tools/install-hooks.ps1. Obejít lze přes 'git commit --no-verify'.",
            'koren="$(git rev-parse --show-toplevel)"',
            'pwsh -NoProfile -File "$koren/tools/check-vlastnictvi.ps1" -Staged || exit 1'
        ) -join "`n")
}

function Get-RbadHookCesta {
    # Absolutní cesta k pre-commit hooku repozitáře (git rev-parse --git-path hooks); mimo git $null.
    param([Parameter(Mandatory)] [string] $Root)
    $r = Invoke-RbadGit -Root $Root -Argumenty @('rev-parse', '--git-path', 'hooks') -Tichy
    if ($r.Kod -ne 0 -or [string]::IsNullOrWhiteSpace($r.Vystup)) { return $null }
    $slozka = $r.Vystup.Trim()
    if (-not [IO.Path]::IsPathRooted($slozka)) { $slozka = Join-Path $Root $slozka }
    return [IO.Path]::GetFullPath((Join-Path $slozka 'pre-commit'))
}

function Test-RbadUnix {
    # Unixový systém (hook potřebuje chmod +x). Bez $IsLinux: ve Windows PowerShellu 5.1 pod StrictMode
    # proměnná neexistuje (R-005 N4).
    return [Environment]::OSVersion.Platform -in @([PlatformID]::Unix, [PlatformID]::MacOSX)
}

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
    Commit zadání je `Z-RL-001: název`, oprava `Z-RL-001: oprava …` nebo `Z-RL-001, Z-RL-002: oprava …`;
    starý tvar bez prefixu (`Z-062: …`) platí dál. Rozliší tři případy (R-005 N11):

    - platný odkaz na zadání: seznam zadání, příznak opravy, `Chybny` = $false;
    - chybný pokus: zpráva začíná `Z-` nebo `z-`, ale tvar neplatí (malý prefix `Z-rl-001`, chybí
      mezera za dvojtečkou `Z-RL-001:oprava`, …): prázdný seznam zadání a `Chybny` = $true;
    - neutrální zpráva, která zadání neoznačuje (ARCH: evidence, záznam revize, uzávěrka, merge): $null.
    #>
    param([AllowEmptyString()] [string] $Zprava)
    $prvni = ([string] (($Zprava -split "`r?`n", 2)[0])).Trim()
    $z = Get-RbadVzorCisla Z
    $m = [regex]::Match($prvni, "^($z(?:\s*,\s*$z)*):\s+(.*)$")
    if (-not $m.Success) {
        if ($prvni -cmatch '^[Zz]-') {
            return [pscustomobject]@{ Zadani = @(); Oprava = $false; CommitZad = $false; Chybny = $true }
        }
        return $null
    }
    $zadani = @($m.Groups[1].Value -split '\s*,\s*' | ForEach-Object { $_.Trim() })
    $oprava = $m.Groups[2].Value -match '^oprava(\s|$)'
    return [pscustomobject]@{
        Zadani    = $zadani
        Oprava    = $oprava
        # Commit zadání: jediné zadání a bez slova oprava.
        CommitZad = ($zadani.Count -eq 1 -and -not $oprava)
        Chybny    = $false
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

function ConvertTo-RbadCas {
    <#
    .SYNOPSIS
    Čas z JSON nebo textu nezávisle na kultuře: hodnota, která už je DateTime, se vrátí, jak je.
    .DESCRIPTION
    Pwsh 7 načte ISO čas z JSON rovnou jako DateTime a Windows PowerShell 5.1 jako text. Převod
    DateTime na text a zpět přes [datetime]::Parse závisí na kultuře: '12/18/2026 18:56:46' česká
    kultura od 13. dne v měsíci nepřečte. Text se proto čte s InvariantCulture a RoundtripKind.
    #>
    param([Parameter(Mandatory)] [AllowNull()] $Hodnota)
    if ($Hodnota -is [datetime]) { return $Hodnota }
    if ($Hodnota -is [DateTimeOffset]) { return $Hodnota.DateTime }
    return [datetime]::Parse([string] $Hodnota, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind)
}

function Get-RbadSha256 {
    param([AllowEmptyString()] [string] $Text)
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash([Text.UTF8Encoding]::new($false).GetBytes($Text))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}

# --- sprint ---------------------------------------------------------------------

function ConvertFrom-RbadSprintSoubor {
    <#
    .SYNOPSIS
    Číslo sprintu ze jména záznamu `sprint-RL-001-….md` (i starého `sprint-010-….md`), nebo $null.
    Pole Text je číslo, jak stojí ve jménu a v řádku dev/SPRINTY.md.
    #>
    param([AllowEmptyString()] [AllowNull()] [string] $Jmeno)
    if ([string]::IsNullOrEmpty($Jmeno) -or -not $Jmeno.StartsWith('sprint-')) { return $null }
    $zbytek = $Jmeno.Substring('sprint-'.Length)
    $c = ConvertFrom-RbadCislo Sprint $zbytek -Volne
    if ($null -eq $c -or $zbytek.Length -le $c.Text.Length -or ([string] $zbytek[$c.Text.Length]) -notin @('-', '.')) { return $null }
    return $c
}

function Get-RbadOtevreneSprinty {
    <#
    .SYNOPSIS
    Všechny otevřené sprinty (záznamy v kořeni dev/): soubor, číslo, autor, text a Stav.
    #>
    param([Parameter(Mandatory)] [string] $Root)
    $devDir = Join-Path $Root 'dev'
    $vysledek = [Collections.Generic.List[object]]::new()
    # Vrací prvky jednotlivě (ne pole jako jeden objekt): volající ho filtruje rourou.
    if (-not [IO.Directory]::Exists($devDir)) { return }
    foreach ($cesta in [IO.Directory]::GetFiles($devDir, 'sprint-*.md')) {
        $soubor = [IO.FileInfo]::new($cesta)
        $c = ConvertFrom-RbadSprintSoubor $soubor.Name
        if ($null -eq $c) { throw "Neplatný název otevřeného sprintu: $($soubor.Name)" }
        $text = [IO.File]::ReadAllText($soubor.FullName)
        $vysledek.Add([pscustomobject]@{
                Soubor = $soubor
                Cislo  = $c.Text
                Autor  = $c.Autor
                Text   = $text
                Stav   = [string] (Get-RbadPole $text 'Stav')
            })
    }
    return $vysledek.ToArray()
}

function Get-RbadOtevrenySprint {
    <#
    .SYNOPSIS
    Otevřený sprint autora: záznam v kořeni dev/, jeho číslo, Stav a text, nebo $null.
    .DESCRIPTION
    Otevřený je sprint ve stavu `běží` i `odevzdáno`: odevzdaný čeká na revizi a uzavření ARCH.
    Každý autor má nejvýš jeden; sprint bez prefixu (starý tvar) patří vlastníkovi projektu.
    Bez -Prefix platí prefix z identity klonu; klon bez identity vidí všechny otevřené sprinty.
    Víc otevřených záznamů téhož autora je chyba.
    #>
    param([Parameter(Mandatory)] [string] $Root, [string] $Prefix)
    $vsechny = @(Get-RbadOtevreneSprinty -Root $Root)
    if (-not $Prefix) {
        $identita = Get-RbadIdentita -Root $Root
        if ($null -ne $identita) { $Prefix = $identita.Prefix }
    }
    $popis = ''
    if ($Prefix) {
        $vlastnik = Get-RbadVlastnik -Root $Root
        $vsechny = @($vsechny | Where-Object { Test-RbadPatriAutorovi $_.Autor $Prefix $vlastnik })
        $popis = " autora $Prefix"
    }
    if ($vsechny.Count -eq 0) { return $null }
    if ($vsechny.Count -gt 1) {
        throw "V kořeni dev/ je víc otevřených sprintů$($popis): $(($vsechny | ForEach-Object { $_.Soubor.Name }) -join ', ')."
    }
    return $vsechny[0]
}

function Get-RbadRadekSprintu {
    <#
    .SYNOPSIS
    Buňky řádku dev/SPRINTY.md odvozené ze záznamu sprintu (číslo, název, začátek, konec, délka,
    stav, verze, rozsah, odkaz), nebo $null u záznamu bez současné osnovy (Začátek, Stav, Výchozí
    commit a oddíl Zadání s odkazy na zadání).
    .DESCRIPTION
    Tvar je týž, jaký zapisují new-sprint.ps1 a close-sprint.ps1: verze `nevydáno` je v přehledu
    pomlčka, rozsah jsou zadání z oddílu Zadání v pořadí práce a odkaz míří do archivu, když v něm
    záznam leží.
    #>
    param([Parameter(Mandatory)] [IO.FileInfo] $Soubor, [Parameter(Mandatory)] [string] $Cislo, [switch] $Archiv)
    $text = [IO.File]::ReadAllText($Soubor.FullName).Replace("`r`n", "`n")
    $zacatek = [string] (Get-RbadPole $text 'Začátek')
    $stav = [string] (Get-RbadPole $text 'Stav')
    if ((Test-RbadPrazdne $zacatek) -or (Test-RbadPrazdne $stav)) { return $null }
    # Záznam bez současné osnovy (sprint ze 0.14.x: bez Výchozího commitu a bez odkazů na zadání)
    # nenese rozsah, který stojí jen v přehledu (`BACKLOG 12`); jeho řádek se nepřepisuje (R-005 N12).
    if (Test-RbadPrazdne ([string] (Get-RbadPole $text 'Výchozí commit'))) { return $null }
    $nazev = [regex]::Match($text, "(?m)^#[ \t]+Sprint[ \t]+$([regex]::Escape($Cislo))[ \t]*[–—-][ \t]*(.+?)[ \t]*$")
    if (-not $nazev.Success) { return $null }
    $hodnota = {
        param([string] $Pole)
        $h = [string] (Get-RbadPole $text $Pole)
        if (Test-RbadPrazdne $h) { return '–' }
        return $h
    }
    $verze = & $hodnota 'Verze / commit'
    if ($verze -eq 'nevydáno') { $verze = '–' }
    $zadani = @([regex]::Matches([string] (Get-RbadOddil $text 'Zadání'), '\[(' + (Get-RbadVzorCisla Z) + ')\]') |
            ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
    if ($zadani.Count -eq 0) { return $null }
    $odkaz = if ($Archiv) { "[sprint-$Cislo](sprinty/$($Soubor.Name))" } else { "[sprint-$Cislo]($($Soubor.Name))" }
    return , @($Cislo, $nazev.Groups[1].Value, $zacatek, (& $hodnota 'Konec'), (& $hodnota 'Délka'), $stav, $verze,
        ($zadani -join ', '), $odkaz)
}

function New-RbadSprintyText {
    <#
    .SYNOPSIS
    Text dev/SPRINTY.md přegenerovaný ze záznamů sprintů (otevřené v kořeni dev/, archiv dev/sprinty/).
    .DESCRIPTION
    Řádek sprintu se odvozuje ze záznamu (Get-RbadRadekSprintu). Řádek, jehož záznam nemá současnou
    osnovu (historický sprint ze 0.14.x), nebo žádný záznam nemá, zůstává, jak je; ze zdvojených řádků po sloučení (`merge=union`) zůstane
    jeden. Řádky jdou podle začátku, autora a čísla; text nad tabulkou a pod ní se nemění.
    #>
    param([Parameter(Mandatory)] [string] $Root)
    $devDir = Join-Path $Root 'dev'
    $cesta = Join-Path $devDir 'SPRINTY.md'
    if (-not [IO.File]::Exists($cesta)) { throw "Chybí přehled sprintů: $cesta" }
    $radky = @([IO.File]::ReadAllText($cesta).Replace("`r`n", "`n") -split "`n")
    $iHlavicky = -1
    for ($i = 0; $i -lt $radky.Count; $i++) { if ($radky[$i] -match '^\|\s*#\s*\|') { $iHlavicky = $i; break } }
    if ($iHlavicky -lt 0 -or $iHlavicky + 1 -ge $radky.Count -or $radky[$iHlavicky + 1] -notmatch '^\|\s*:?-{3,}') {
        throw 'dev/SPRINTY.md nemá tabulku s hlavičkou | # | …; přehled nejde přegenerovat.'
    }
    $vzorRadku = [regex] ('^\|\s*(' + (Get-RbadVzorCisla Sprint) + ')\s*\|')
    $stare = @{}
    $j = $iHlavicky + 2
    while ($j -lt $radky.Count -and $radky[$j] -match '^\|') {
        $m = $vzorRadku.Match($radky[$j])
        $klic = if ($m.Success) { $m.Groups[1].Value } else { "?$j" }
        if (-not $stare.ContainsKey($klic)) { $stare[$klic] = [Collections.Generic.List[string]]::new() }
        if (-not $stare[$klic].Contains($radky[$j])) { $stare[$klic].Add($radky[$j]) }
        $j++
    }

    $zaznamy = [ordered]@{}
    foreach ($par in @(@($devDir, $false), @((Join-Path $devDir 'sprinty'), $true))) {
        if (-not [IO.Directory]::Exists($par[0])) { continue }
        foreach ($f in [IO.Directory]::GetFiles($par[0], 'sprint-*.md')) {
            $soubor = [IO.FileInfo]::new($f)
            $c = ConvertFrom-RbadSprintSoubor $soubor.Name
            if ($null -eq $c -or $zaznamy.Contains($c.Text)) { continue }
            $zaznamy[$c.Text] = [pscustomobject]@{ Soubor = $soubor; Archiv = $par[1]; Cislo = $c }
        }
    }

    $vystup = [Collections.Generic.List[object]]::new()
    $pridej = {
        param([string] $Radek, [string] $Cislo)
        $bunky = @($Radek.Split('|') | ForEach-Object { $_.Trim() })
        $zacatek = if ($bunky.Count -gt 3) { $bunky[3] } else { '' }
        $vystup.Add([pscustomobject]@{ Radek = $Radek; Klic = $zacatek + '|' + (Get-RbadRazeni Sprint $Cislo) + '|' + $Cislo })
    }
    foreach ($cislo in $zaznamy.Keys) {
        $z = $zaznamy[$cislo]
        $bunky = Get-RbadRadekSprintu -Soubor $z.Soubor -Cislo $cislo -Archiv:$z.Archiv
        if ($null -ne $bunky) { & $pridej ('| ' + ($bunky -join ' | ') + ' |') $cislo }
        elseif ($stare.ContainsKey($cislo)) { & $pridej $stare[$cislo][0] $cislo }
    }
    foreach ($klic in $stare.Keys) {
        if (-not $zaznamy.Contains($klic)) { & $pridej $stare[$klic][0] $klic }
    }
    $vystup.Sort([Comparison[object]] { param($a, $b) [string]::CompareOrdinal($a.Klic, $b.Klic) })

    $text = [Collections.Generic.List[string]]::new()
    foreach ($r in $radky[0..($iHlavicky + 1)]) { $text.Add($r) }
    foreach ($v in $vystup) { $text.Add($v.Radek) }
    if ($j -lt $radky.Count) { foreach ($r in $radky[$j..($radky.Count - 1)]) { $text.Add($r) } }
    else { $text.Add('') }
    return ($text -join "`n")
}

function Update-RbadSprinty {
    <#
    .SYNOPSIS
    Přegeneruje dev/SPRINTY.md ze záznamů sprintů. Vrátí $true, když se změnil. S -Check jen porovná.
    #>
    param([Parameter(Mandatory)] [string] $Root, [switch] $Check)
    $cesta = Join-Path $Root 'dev/SPRINTY.md'
    $novy = New-RbadSprintyText -Root $Root
    $stary = [IO.File]::ReadAllText($cesta).Replace("`r`n", "`n")
    if ($stary -eq $novy) { return $false }
    if (-not $Check) { Set-TextAtomic -Path $cesta -Text $novy }
    return $true
}

function ConvertFrom-RbadCestaCisla {
    <#
    .SYNOPSIS
    Číslo, které soubor projektu nese podle své cesty (zadání, záznam evidence, citace, revize,
    sprint), nebo $null. Cesta je relativní ke kořeni projektu; -Citace je složka citací z manifestu.
    #>
    param([Parameter(Mandatory)] [string] $Cesta, [AllowEmptyString()] [AllowNull()] [string] $Citace)
    $c = $Cesta -replace '\\', '/'
    $jmeno = [IO.Path]::GetFileName($c)
    $druh = $null
    if ($c -match '^dev/zadani/[^/]+\.md$') { $druh = 'Z' }
    elseif ($c -match '^dev/evidence/(req|bug|gap|spec)/[^/]+/[^/]+\.md$') { $druh = $Matches[1].ToUpperInvariant() }
    elseif ($c -match '^dev/revize/[^/]+\.md$') { $druh = 'R' }
    elseif ($c -match '^dev/(sprinty/)?sprint-[^/]+\.md$') { return ConvertFrom-RbadSprintSoubor $jmeno }
    elseif (-not [string]::IsNullOrWhiteSpace($Citace) -and $Citace -ne 'vypnuto') {
        $slozka = ($Citace -replace '\\', '/').Trim().TrimEnd('/') + '/'
        if ($c.StartsWith($slozka, [StringComparison]::OrdinalIgnoreCase) -and $c.Substring($slozka.Length) -notmatch '/') { $druh = 'C' }
    }
    if ($null -eq $druh) { return $null }
    $x = ConvertFrom-RbadCislo $druh $jmeno -Volne
    if ($null -eq $x -or $jmeno.Substring($x.Text.Length) -notmatch '^[-.]') { return $null }
    return $x
}

function Get-RbadCislaProjektu {
    <#
    .SYNOPSIS
    Všechna čísla v pracovním stromu (zadání, evidence, citace, revize, sprinty i archiv): cesta a číslo.
    #>
    param([Parameter(Mandatory)] [string] $Root, [AllowEmptyString()] [AllowNull()] [string] $Citace)
    $slozky = [Collections.Generic.List[string]]::new()
    foreach ($s in @('dev/zadani', 'dev/revize', 'dev', 'dev/sprinty')) { $slozky.Add($s) }
    foreach ($klic in $script:RbadDruhy) {
        foreach ($stav in $script:RbadStavySlozek) { $slozky.Add("$($script:RbadEvidence)/$klic/$stav") }
    }
    if (-not [string]::IsNullOrWhiteSpace($Citace) -and $Citace -ne 'vypnuto') { $slozky.Add(($Citace -replace '\\', '/').TrimEnd('/')) }
    $vysledek = [Collections.Generic.List[object]]::new()
    foreach ($s in $slozky) {
        $plna = Join-Path $Root $s
        if (-not [IO.Directory]::Exists($plna)) { continue }
        foreach ($f in [IO.Directory]::GetFiles($plna, '*.md')) {
            $rel = "$s/$([IO.Path]::GetFileName($f))"
            $x = ConvertFrom-RbadCestaCisla $rel $Citace
            if ($null -ne $x) { $vysledek.Add([pscustomobject]@{ Cesta = $rel; Cislo = $x }) }
        }
    }
    return $vysledek.ToArray()
}

function Get-RbadCislaVGitu {
    <#
    .SYNOPSIS
    Starší čísla, která smí být bez prefixu, jako množina `Druh|Id`; $null, když projekt není git
    repozitář. Podle ní se pozná starý záznam bez prefixu od nově vzniklého čísla bez prefixu.
    .DESCRIPTION
    Starý je jen záznam, který zná HEAD (commit), nebo který při migraci převedl instalátor (pole
    `prevedena` v manifestu). Git index nestačí: `git add` by z nového čísla bez prefixu udělal
    staré (R-005 N3).
    #>
    param([Parameter(Mandatory)] [string] $Root, [AllowEmptyString()] [AllowNull()] [string] $Citace)
    if ((Invoke-RbadGit -Root $Root -Argumenty @('rev-parse', '--git-dir') -Tichy).Kod -ne 0) { return $null }
    $mnozina = [Collections.Generic.HashSet[string]]::new()
    $head = Invoke-RbadGit -Root $Root -Argumenty @('ls-tree', '-r', '--name-only', '-z', 'HEAD') -Tichy
    if ($head.Kod -eq 0) {
        foreach ($c in $head.Vystup.Split([char] 0)) {
            if (-not $c) { continue }
            $x = ConvertFrom-RbadCestaCisla $c $Citace
            if ($null -ne $x) { $null = $mnozina.Add("$($x.Druh)|$($x.Id)") }
        }
    }
    foreach ($id in Get-RbadPrevedena -Root $Root) {
        $x = ConvertFrom-RbadIdLibovolne $id
        if ($null -ne $x) { $null = $mnozina.Add("$($x.Druh)|$($x.Id)") }
    }
    return , $mnozina
}

function Get-RbadPrevedena {
    <#
    .SYNOPSIS
    Čísla bez prefixu, která převedla migrace na 1.0.0 (pole `prevedena` v manifestu dev/.rbad.json).
    #>
    param([Parameter(Mandatory)] [string] $Root)
    $cesta = Join-Path $Root 'dev/.rbad.json'
    if (-not [IO.File]::Exists($cesta)) { return @() }
    $m = [IO.File]::ReadAllText($cesta, [Text.Encoding]::UTF8) | ConvertFrom-Json
    if ($m.PSObject.Properties.Name -notcontains 'prevedena' -or $null -eq $m.prevedena) { return @() }
    return @($m.prevedena | ForEach-Object { [string] $_ } | Where-Object { $_ })
}

function ConvertFrom-RbadIdLibovolne {
    <#
    .SYNOPSIS
    Rozebere číslo libovolného druhu podle jeho tvaru (`REQ-00001`, `C-001`, `Z-RL-001`, `R-016`), nebo $null.
    Druhy evidence se zkoušejí dřív než R, aby `REQ-00001` nebylo revize autora EQ.
    #>
    param([AllowEmptyString()] [AllowNull()] [string] $Id)
    foreach ($druh in @('REQ', 'BUG', 'GAP', 'SPEC', 'Z', 'C', 'R')) {
        if ($Id -cnotmatch ('^' + (Get-RbadVzorCisla $druh -MinCislic 1) + '$')) { continue }
        $x = ConvertFrom-RbadCislo $druh $Id
        if ($null -ne $x) { return $x }
    }
    return $null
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

function ConvertFrom-RbadRevize {
    <#
    .SYNOPSIS
    Rozebere číslo revize z příkazové řádky (`R-RL-001`, starší `R-016`, `R4`); neplatné selže.
    #>
    param([Parameter(Mandatory)] [string] $Id)
    $c = ConvertFrom-RbadCislo R $Id
    if ($null -eq $c) { throw "Neplatné číslo revize '$Id'; tvar je R-RL-001 (starší revize R-016)." }
    return $c
}

function Get-RbadRevizeSoubor {
    <#
    .SYNOPSIS
    Soubor záznamu revize (`R-RL-001`, starší `R-016`) v dev/revize/, nebo $null. Víc souborů téhož
    čísla je chyba.
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $Id)
    $c = ConvertFrom-RbadRevize $Id
    $slozka = Join-Path $Root 'dev/revize'
    if (-not [IO.Directory]::Exists($slozka)) { return $null }
    $soubory = @([IO.Directory]::GetFiles($slozka, 'R-*.md') | Where-Object {
            $x = ConvertFrom-RbadCislo R ([IO.Path]::GetFileName($_)) -Volne
            $null -ne $x -and $x.Autor -ceq $c.Autor -and $x.Cislo -eq $c.Cislo })
    if ($soubory.Count -gt 1) {
        throw "Revize $($c.Id) má víc souborů: $(($soubory | ForEach-Object { [IO.Path]::GetFileName($_) }) -join ', ')."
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
    $c = ConvertFrom-RbadRevize $Id
    $popis = $c.Id
    $f = Get-RbadRevizeSoubor -Root $Root -Id $popis
    $v = [ordered]@{ Id = $popis; Druh = 'R'; Cislo = $c.Cislo; Autor = $c.Autor; Soubor = $f; Text = $null; Platna = $false; Duvod = $null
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
    Ověří vazbu opravy na nález (`R-RL-004 N1, N3`, starší `R-004 N1`): revize je platná, patří k sprintu
    a jmenované nálezy v ní jsou. Vrátí prázdný řetězec, nebo důvod, proč vazba neplatí (R-003 N8).
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $Sprint, [AllowEmptyString()] [string] $Vazba)
    $m = [regex]::Match([string] $Vazba, '^\s*(' + (Get-RbadVzorCisla R -MinCislic 1) + ')\s+(N\d+(?:\s*,\s*N\d+)*)\s*$')
    if (-not $m.Success) { return "vazba '$Vazba' nemá tvar 'R-RL-001 N1[, N2]'." }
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
    Seznam citací `C-RL-001.md` (i starších `C-042.md`) ve složce: číslo, autor, hodnota a soubor,
    seřazený podle autora a hodnoty čísla.
    #>
    param([Parameter(Mandatory)] [string] $Slozka)
    $vzor = [regex] ('^(?<id>' + (Get-RbadVzorCisla C -Skupiny) + ')\.md$')
    $citace = @(Get-ChildItem -LiteralPath $Slozka -Filter 'C-*.md' -File | ForEach-Object {
            $m = $vzor.Match($_.Name)
            if ($m.Success) {
                [pscustomobject]@{ Id = $m.Groups['id'].Value; Autor = $m.Groups['autor'].Value; Cislo = [long] $m.Groups['cislo'].Value; Soubor = $_ }
            }
        })
    return @(Get-RbadSerazene $citace { param($c) Get-RbadRazeni C $c.Id })
}

function Find-RbadCitace {
    <#
    .SYNOPSIS
    Citace podle čísla (`C-RL-001`, starší `C-042` i `42`) ve složce citací, nebo $null.
    #>
    param([Parameter(Mandatory)] [string] $Slozka, [Parameter(Mandatory)] [string] $Id)
    $text = $Id.Trim()
    if ($text -notmatch '^(?i)C') { $text = 'C-' + $text }
    $c = ConvertFrom-RbadCislo C $text
    if ($null -eq $c -or -not [IO.Directory]::Exists($Slozka)) { return $null }
    $nalez = @(Get-RbadCitace $Slozka | Where-Object { $_.Autor -ceq $c.Autor -and $_.Cislo -eq $c.Cislo })
    if ($nalez.Count -ne 1) { return $null }
    return $nalez[0]
}

function New-RbadCitaceIndexText {
    <#
    .SYNOPSIS
    Sestaví INDEX.md složky citací: číslo, datum a začátek výroku.
    #>
    param([Parameter(Mandatory)] [string] $Slozka)
    $r = [Collections.Generic.List[string]]::new()
    $r.Add('<!-- Generují tools/new-citace.ps1 a tools/sync-prehledy.ps1. Ručně se needituje. -->')
    $r.Add('')
    $r.Add('# Citace autora — přehled')
    $r.Add('')
    $r.Add('Doslovné výroky autora, jeden soubor na citaci. Odkazuje se na ně číslem (`C-RL-001`).')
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
        $r.Add("| $($c.Id) | $zapsano | [$zacatek]($($c.Soubor.Name)) |")
    }
    return ($r -join "`n") + "`n"
}

function Update-RbadCitaceIndex {
    <#
    .SYNOPSIS
    Přegeneruje INDEX.md složky citací. Vrátí $true, když se změnil. S -Check jen porovná.
    #>
    param([Parameter(Mandatory)] [string] $Slozka, [switch] $Check)
    $cesta = Join-Path $Slozka 'INDEX.md'
    $novy = New-RbadCitaceIndexText $Slozka
    $stary = if ([IO.File]::Exists($cesta)) { [IO.File]::ReadAllText($cesta).Replace("`r`n", "`n") } else { $null }
    if ($stary -eq $novy) { return $false }
    if (-not $Check) { Set-TextAtomic -Path $cesta -Text $novy }
    return $true
}
