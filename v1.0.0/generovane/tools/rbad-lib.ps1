# RBAD v{{RBAD_VERZE}} — procesní knihovna. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Společné funkce procesních skriptů: krátký zámek, bezpečný zápis a evidence malých souborů.

.DESCRIPTION
Nad jedním pracovním stromem zapisuje současně ARCH a subagent. Přečíst soubor těsně před
zápisem z dvojice operací atomickou operaci neudělá: oba mohou přečíst stejný původní obsah,
přidělit stejné číslo a jeden pak druhého přepíše (nález A01). Proto se procesní mutace obalují
krátkým zámkem a čte se **až pod ním**.

Zámek je soubor `dev/.rbad.lock` držený s výhradním sdílením. Padne-li proces, operační systém
handle zavře sám, takže nezůstávají zapomenuté zámky.

Požadavky, chyby a citace jsou **složky malých souborů**, ne jeden rostoucí soubor: agent čte
jen položku, na které pracuje. Stav požadavku a chyby je **podsložka**; přehled je generovaný
`INDEX.md`, který se ručně nepíše.

.EXAMPLE
. "$PSScriptRoot/rbad-lib.ps1"
Invoke-Serialized -Root $repoRoot -Telo { ... }
#>

$script:RbadStavyPolozek = @('rozpracovano', 'realizovano', 'odlozeno', 'zamitnuto')

function Invoke-Serialized {
    <#
    .SYNOPSIS
    Spustí blok pod výhradním zámkem repozitáře.
    .DESCRIPTION
    Zámek není reentrantní: skript, který ho drží, nesmí uvnitř volat jiný procesní skript,
    který si ho bere taky. Takové volání patří až za blok.
    #>
    param(
        [Parameter(Mandatory)] [string] $Root,
        [Parameter(Mandatory)] [scriptblock] $Telo,
        [int] $TimeoutMs = 30000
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
            Start-Sleep -Milliseconds (50 + (Get-Random -Minimum 0 -Maximum 120))
        }
        catch [IO.IOException] {
            if ([datetime]::UtcNow -gt $konec) {
                throw ("Zámek $lockPath drží jiný proces déle než $([int]($TimeoutMs / 1000)) s. " +
                    'Počkej, až doběhne, a spusť znovu.')
            }
            Start-Sleep -Milliseconds (50 + (Get-Random -Minimum 0 -Maximum 120))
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
    param([Parameter(Mandatory)] [string] $Text, [int] $MaxDelka = 60)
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

function Get-RbadDruh {
    <#
    .SYNOPSIS
    Popis druhu evidence: složka, prefix čísla a jméno pro člověka.
    #>
    param([Parameter(Mandatory)] [ValidateSet('pozadavky', 'chyby')] [string] $Druh)
    if ($Druh -eq 'pozadavky') {
        return @{ Druh = 'pozadavky'; Slozka = 'dev/pozadavky'; Prefix = 'P'; Nazev = 'Požadavky' }
    }
    return @{ Druh = 'chyby'; Slozka = 'dev/chyby'; Prefix = 'B'; Nazev = 'Chyby' }
}

function Get-RbadPolozky {
    <#
    .SYNOPSIS
    Vypíše položky evidence (požadavky, nebo chyby) ze všech složek stavu. Obsah nečte,
    kromě hlavičky kvůli názvu a vazbě na zadání.
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $Druh)
    $d = Get-RbadDruh $Druh
    $koren = Join-Path $Root $d.Slozka
    $vysledek = [Collections.Generic.List[object]]::new()
    foreach ($stav in $script:RbadStavyPolozek) {
        $slozka = Join-Path $koren $stav
        if (-not (Test-Path -LiteralPath $slozka -PathType Container)) { continue }
        foreach ($f in Get-ChildItem -LiteralPath $slozka -Filter '*.md' -File) {
            if ($f.Name -notmatch "^($($d.Prefix)-(\d{3,}))-") { continue }
            $text = [IO.File]::ReadAllText($f.FullName)
            $nazev = [regex]::Match($text, "(?m)^#\s*$([regex]::Escape($Matches[1]))\s*[—–-]\s*(.+?)\s*$")
            $vysledek.Add([pscustomobject]@{
                    Id     = $Matches[1]
                    Cislo  = [int] $Matches[2]
                    Stav   = $stav
                    Soubor = $f
                    Nazev  = if ($nazev.Success) { $nazev.Groups[1].Value } else { '(bez názvu)' }
                    Zadani = [string] (Get-RbadPole $text 'Zadání')
                    Duvod  = [string] (Get-RbadPole $text 'Důvod')
                })
        }
    }
    return @($vysledek | Sort-Object Cislo)
}

function New-RbadIndexText {
    <#
    .SYNOPSIS
    Sestaví text INDEX.md pro požadavky, nebo chyby. Je čistě odvozený ze souborů.
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $Druh)
    $d = Get-RbadDruh $Druh
    $polozky = @(Get-RbadPolozky -Root $Root -Druh $Druh)
    $r = [Collections.Generic.List[string]]::new()
    $r.Add("<!-- Generuje nástroj (new-polozka.ps1, set-stav.ps1). Ručně se needituje; stav je složka, ve které soubor leží. -->")
    $r.Add('')
    $r.Add("# $($d.Nazev) — přehled")
    $r.Add('')
    foreach ($stav in $script:RbadStavyPolozek) {
        $n = @($polozky | Where-Object Stav -eq $stav).Count
        $r.Add("- ``$stav/`` — $n")
    }
    if (Test-Path -LiteralPath (Join-Path (Join-Path $Root $d.Slozka) 'obecne.md') -PathType Leaf) {
        $r.Add('')
        $r.Add('Obecné poznámky, které nepatří k jedné položce: [obecne.md](obecne.md).')
    }
    $r.Add('')
    $r.Add('| # | Položka | Název | Stav | Zadání |')
    $r.Add('|---|---|---|---|---|')
    foreach ($p in $polozky) {
        $nazev = $p.Nazev -replace '\|', '\|'
        $zadani = if ([string]::IsNullOrWhiteSpace($p.Zadani)) { '–' } else { $p.Zadani -replace '\|', '\|' }
        $r.Add("| $($p.Cislo) | [$($p.Id)]($($p.Stav)/$($p.Soubor.Name)) | $nazev | $($p.Stav) | $zadani |")
    }
    return ($r -join "`n") + "`n"
}

function Update-RbadIndex {
    <#
    .SYNOPSIS
    Přegeneruje INDEX.md evidence. Vrátí $true, když se změnil. S -Check jen porovná.
    #>
    param([Parameter(Mandatory)] [string] $Root, [Parameter(Mandatory)] [string] $Druh, [switch] $Check)
    $d = Get-RbadDruh $Druh
    $cesta = Join-Path (Join-Path $Root $d.Slozka) 'INDEX.md'
    $novy = New-RbadIndexText -Root $Root -Druh $Druh
    $stary = if (Test-Path -LiteralPath $cesta -PathType Leaf) { [IO.File]::ReadAllText($cesta).Replace("`r`n", "`n") } else { $null }
    if ($stary -eq $novy) { return $false }
    if (-not $Check) { Set-TextAtomic -Path $cesta -Text $novy }
    return $true
}

function Move-RbadSoubor {
    <#
    .SYNOPSIS
    Přesune soubor; sledovaný gitem přes `git mv`, aby historie zůstala čitelná jako přejmenování.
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
    Invoke-SOpakovanim { [IO.File]::Move($Z, $Do) }
}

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
