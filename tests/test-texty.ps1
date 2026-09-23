<#
.SYNOPSIS
Lint textů RBAD: řídicí znaky, rozpadlé cesty a mrtvé odkazy v dokumentaci.

.DESCRIPTION
Cesty jako `.\tools\new-citace.ps1` si generátory textu opakovaně rozžvýkaly na tabulátor
a zalomení řádku (nález F09, třikrát za sebou). Tenhle lint to chytí dřív než uživatel,
který si příkaz zkusí zkopírovat.

.EXAMPLE
pwsh -NoProfile -File .\tests\test-texty.ps1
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

# Vydané složky se nekontrolují: jsou zmrazené a opravovat se v nich nesmí.
$slozky = @(
    (Join-Path $repo $Verze),
    (Join-Path $repo 'tests')
)
$soubory = [Collections.Generic.List[IO.FileInfo]]::new()
foreach ($s in $slozky) {
    Get-ChildItem -LiteralPath $s -Recurse -File |
        Where-Object { $_.Extension -in @('.md', '.ps1') } |
        ForEach-Object { $soubory.Add($_) }
}
foreach ($n in @('AGENTS.md', 'BACKLOG.md', 'CHANGELOG.md', 'README.md', 'REQUESTS.md', 'MERENI.md')) {
    $c = Join-Path $repo $n
    if (Test-Path -LiteralPath $c -PathType Leaf) { $soubory.Add((Get-Item -LiteralPath $c)) }
}
$docsDir = Join-Path $repo 'docs'
if (Test-Path -LiteralPath $docsDir -PathType Container) {
    Get-ChildItem -LiteralPath $docsDir -Recurse -File |
        Where-Object { $_.Extension -in @('.md', '.puml') } |
        ForEach-Object { $soubory.Add($_) }
}

$chyby = [Collections.Generic.List[string]]::new()

Write-Host "Lint textů — $Verze a kořen repa, $($soubory.Count) souborů"
Write-Host ''

foreach ($f in $soubory) {
    $text = [IO.File]::ReadAllText($f.FullName)
    $rel = $f.FullName.Substring($repo.Length).TrimStart('\', '/')
    $radky = $text -split "`n"

    # 1) řídicí znaky mimo LF
    for ($i = 0; $i -lt $radky.Count; $i++) {
        foreach ($znak in $radky[$i].ToCharArray()) {
            if ([int] $znak -lt 32) {
                $chyby.Add("${rel}:$($i + 1) — řídicí znak 0x$('{0:x2}' -f [int] $znak) v textu; nejspíš rozžraná cesta.")
                break
            }
        }
    }

    # 1b) azbuka a řečtina ve skriptu: vypadají jako latinka, ale PowerShell je bere jako jiné
    # znaky, takže proměnná s azbukovým „o“ je jiná proměnná než '$ulomky' (stalo se při stavbě 1.0.0).
    if ($f.Extension -eq '.ps1') {
        for ($i = 0; $i -lt $radky.Count; $i++) {
            if ($radky[$i] -match '[\u0370-\u03FF\u0400-\u04FF]') {
                $chyby.Add("${rel}:$($i + 1) — znak z azbuky nebo řečtiny ve skriptu; nejspíš podvržené písmeno.")
            }
        }
    }

    # 2) řádek, který začíná zbytkem rozpadlé cesty
    for ($i = 0; $i -lt $radky.Count; $i++) {
        if ($radky[$i] -match '^(ools|ew-|ests|emp)\b') {
            $chyby.Add("${rel}:$($i + 1) — řádek začíná '$($Matches[1])'; cesta se rozpadla na předchozím řádku.")
        }
    }

    # 2b) Markdown bez BOM (skripty naopak s BOM hlídá test-parser.ps1)
    if ($f.Extension -eq '.md') {
        $prvni = [IO.File]::ReadAllBytes($f.FullName)
        if ($prvni.Length -ge 3 -and $prvni[0] -eq 0xEF -and $prvni[1] -eq 0xBB -and $prvni[2] -eq 0xBF) {
            $chyby.Add("$rel — Markdown s BOM; .md se píše bez něj.")
        }
    }

    # 3) CRLF
    if ($text.Contains("`r")) {
        $chyby.Add("$rel — obsahuje CR; konce řádků mají být LF.")
    }
}

# 4) docs/ nesmí zastarat potichu
# Prózu synchronizovat automaticky nejde, ale strukturu ano: kdo přidá nástroj nebo vydá
# verzi a zapomene na dokumentaci, se to dozví tady, ne od čtenáře za půl roku.
$doc = Join-Path $repo 'docs/jak-to-funguje.md'
if (Test-Path -LiteralPath $doc -PathType Leaf) {
    $textDoc = [IO.File]::ReadAllText($doc)

    if ($textDoc -notmatch [regex]::Escape($Verze)) {
        $chyby.Add("docs/jak-to-funguje.md — nezmiňuje aktuální verzi $Verze; projdi ho a aktualizuj.")
    }

    $nastroje = @(Get-ChildItem -LiteralPath (Join-Path $repo "$Verze/generovane/tools") -File -Filter '*.ps1')
    foreach ($n in $nastroje) {
        if ($textDoc -notmatch [regex]::Escape($n.Name)) {
            $chyby.Add("docs/jak-to-funguje.md — nezmiňuje nástroj $($n.Name); buď ho doplň, nebo napiš proč tam nepatří.")
        }
    }
    foreach ($m in [regex]::Matches($textDoc, '`?(?<n>[a-z][a-z-]*\.ps1)`?')) {
        $jmeno = $m.Groups['n'].Value
        if ($jmeno -eq 'install.ps1') { continue }
        if ($nastroje.Name -notcontains $jmeno) {
            $chyby.Add("docs/jak-to-funguje.md — zmiňuje $jmeno, který ve verzi $Verze neexistuje.")
        }
    }
}

# 5) kořenová dokumentace nesmí posílat na starou složku verze
# Příkazy v README se kopírují a spouští; když míří na vydanou starší verzi, nainstaluje se
# stará verze a nikdo si toho nevšimne. Stalo se to při vydání 0.14.0 (README zůstal na 0.13.0).
foreach ($n in @('README.md', 'AGENTS.md', 'docs/jak-to-funguje.md', 'docs/prubeh-vyvoje.puml')) {
    $c = Join-Path $repo $n
    if (-not (Test-Path -LiteralPath $c -PathType Leaf)) { continue }
    $radkyN = [IO.File]::ReadAllText($c) -split "`n"
    for ($i = 0; $i -lt $radkyN.Count; $i++) {
        foreach ($m in [regex]::Matches($radkyN[$i], '\b(v\d+\.\d+\.\d+)[\\/]')) {
            if ($m.Groups[1].Value -ne $Verze) {
                $chyby.Add("${n}:$($i + 1) — cesta míří na $($m.Groups[1].Value), aktuální je $Verze.")
            }
        }
    }
}

# 6) mrtvé relativní odkazy v kořenové dokumentaci
$proOdkazy = @(@('AGENTS.md', $repo), @('BACKLOG.md', $repo), @('CHANGELOG.md', $repo),
    @('README.md', $repo), @('REQUESTS.md', $repo), @('MERENI.md', $repo),
    @('docs/jak-to-funguje.md', (Join-Path $repo 'docs')))
foreach ($par in $proOdkazy) {
    $n = $par[0]
    $zaklad = $par[1]
    $c = Join-Path $repo $n
    if (-not (Test-Path -LiteralPath $c -PathType Leaf)) { continue }
    $text = [IO.File]::ReadAllText($c)
    foreach ($m in [regex]::Matches($text, '\[[^\]]*\]\(([^)#:]+?)(?:#[^)]*)?\)')) {
        $cil = $m.Groups[1].Value.Trim()
        if ($cil -match '^(https?|mailto):') { continue }
        $plna = Join-Path $zaklad $cil
        if (-not (Test-Path -LiteralPath $plna)) {
            $chyby.Add("$n — mrtvý odkaz na '$cil'.")
        }
    }
}

if ($chyby.Count -eq 0) {
    Write-Host 'Texty: žádné řídicí znaky, rozpadlé cesty ani mrtvé odkazy.' -ForegroundColor Green
    exit 0
}
foreach ($ch in $chyby) { Write-Host "CHYBA: $ch" -ForegroundColor Red }
Write-Host ''
Write-Host "Nalezeno chyb: $($chyby.Count)"
exit 1
