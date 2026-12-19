# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Změní stav záznamu evidence (REQ, BUG, GAP, SPEC): pole Stav a podle něj složku.

.DESCRIPTION
Složka říká, kde záznam v životě je (`rozpracovano`, `realizovano`, `odlozeno`, `zamitnuto`),
pole **Stav** přesněji, co se s ním děje. Skript zapíše obojí, soubor (i se složkou příloh)
přesune přes `git mv` a přegeneruje `dev/evidence/INDEX.md`. Pravidla jsou v
`dev/evidence/README.md`; tady se jen vynucují:

- `-Id` bere číslo s prefixem autora (`REQ-RL-00083`), starší bez prefixu (`REQ-00083`) i původní
  (`P-083`, přes pole Původní ID),
- `-Stav` bere stav druhu s diakritikou i bez (`schvaleny`, `k-pripominkam`, `řeší se`),
- `odlozeno` a `zamitnuto` chtějí `-Duvod`; ukončený záznam se znovu neotevírá,
- `realizuje se` a `řeší se` nastavuje `new-sprint.ps1`, ne tenhle nástroj,
- konec (`hotovo`, `opraveno`, `realizováno`) jen s převzatým zadáním; `GAP` (`vyřešeno`)
  i s vyplněným oddílem Rozhodnutí,
- schválení (`schválený`, `schválená`) jen s citací autora (`-Citace`, při vypnutých citacích
  `-Vyrok`), bez otevřené otázky, u `REQ` s aspoň jedním `FR-n` a u `SPEC` s revizí návrhu (`-Revize`).

Používá ARCH. Nic necommituje.

.EXAMPLE
.\tools\set-stav.ps1 -Id REQ-RL-00083 -Stav schvaleny -Citace C-RL-057

.EXAMPLE
.\tools\set-stav.ps1 -Id SPEC-RL-00003 -Stav schvalena -Citace C-RL-060 -Revize R-RL-012

.EXAMPLE
.\tools\set-stav.ps1 -Id P-083 -Stav odlozeno -Duvod 'Až po vydání 1.0; závisí na REQ-RL-00090.'

.EXAMPLE
.\tools\set-stav.ps1 -Id BUG-RL-00012 -Stav opraveno -Zadani Z-RL-031
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    # Číslo (REQ-RL-00083, starší REQ-00083), nebo původní (P-083) z pole Původní ID.
    [Parameter(Mandatory)]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Id,

    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string] $Stav,

    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Duvod,

    # Zadání, které záznam realizuje (Z-RL-031, starší Z-031, i víc oddělených čárkou). Připíše se do pole Zadání.
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Zadani,

    # Citace autora, kterou schválení dokládá (C-RL-057, starší C-057).
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Citace,

    # Doslovný výrok autora; jen v projektu s vypnutými citacemi.
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Vyrok,

    # Revize návrhu (R-RL-012, starší R-012), bez které nejde schválit SPEC.
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Revize
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"
$vzorZ = Get-RbadVzorCisla Z
if ($Zadani -and $Zadani -cnotmatch "^\s*($vzorZ(\s*,\s*$vzorZ)*)?\s*$") {
    throw "-Zadani '$Zadani' nemá tvar 'Z-RL-031' (i víc oddělených čárkou; starší Z-031)."
}
if ($Citace) {
    $c = if ($Citace.Trim() -match '^(?i)C') { $Citace.Trim() } else { 'C-' + $Citace.Trim() }
    if ($null -eq (ConvertFrom-RbadCislo C $c)) { throw "-Citace '$Citace' nemá tvar 'C-RL-057' (starší C-057)." }
}
if ($Revize) { $null = ConvertFrom-RbadRevize $Revize }
$citaceNastaveni = '{{CITACE}}'
$datum = Format-RbadCas 'yyyy-MM-dd'

function Get-StavZadani {
    param([string] $IdZ)
    $f = Get-RbadZadaniSoubor -Root $repoRoot -Id $IdZ
    if ($null -eq $f) { return $null }
    return [string] (Get-RbadPole ([IO.File]::ReadAllText($f.FullName)) 'Stav')
}

function Test-ZadaniPrevzata {
    # Prázdný řetězec = v pořádku; jinak popis, co chybí.
    param([string[]] $Ids)
    if ($Ids.Count -eq 0) { return 'záznam nemá v poli Zadání žádné Z-NNN; doplň -Zadani Z-NNN' }
    $problemy = [Collections.Generic.List[string]]::new()
    $prevzato = 0
    foreach ($idZ in $Ids) {
        $stavZ = Get-StavZadani $idZ
        if ($null -eq $stavZ) { $problemy.Add("$idZ neexistuje"); continue }
        if ($stavZ -eq 'převzato') { $prevzato++; continue }
        if ($stavZ -eq 'zrušeno') { continue }
        $problemy.Add("$idZ je '$stavZ'")
    }
    if ($problemy.Count) { return "zadání nejsou převzatá: $($problemy -join ', ')" }
    if ($prevzato -eq 0) { return 'žádné ze zadání není převzaté (všechna zrušená)' }
    return ''
}

function Assert-RevizeNavrhu {
    # Revize návrhu musí být k téže specifikaci, k dnešnímu textu (nebo se změnami zapsanými
    # k jejím nálezům) a každý její nález musí mít rozhodnutí (5.7, 5.16).
    param($Zaznam, [string] $IdRevize)
    $revize = Get-RbadRevize -Root $repoRoot -Id $IdRevize
    $cislo = $revize.Cislo
    $popis = $revize.Id
    if ($null -eq $revize.Soubor) { throw "Revize $popis v dev/revize/ neexistuje. Pusť revizi návrhu (new-revize.ps1 -Priprav -Rozsah navrh -Spec $($Zaznam.Id))." }
    # Jen revize, kterou potvrdil úspěšný new-revize.ps1 -Zaver (R-002 N7, N8).
    if (-not $revize.Platna) { throw "$($revize.Duvod) Schválení SPEC chce platnou revizi návrhu (new-revize.ps1 -Priprav -Rozsah navrh -Spec $($Zaznam.Id), pak -Zaver)." }
    $text = $revize.Text
    $dnes = Get-RbadOtiskTela $Zaznam.Text

    $rozsah = Get-RbadPole $text 'Rozsah'
    if ($null -ne $rozsah -and $rozsah -notmatch 'návrh') {
        throw "Revize $popis není revize návrhu (pole Rozsah: '$rozsah'). Schválení SPEC chce revizi v rozsahu návrh."
    }
    $predmet = Get-RbadPole $text 'Předmět'
    if (Test-RbadPrazdne $predmet) {
        throw ("Revize $popis nemá pole Předmět (číslo specifikace a otisk jejího těla), takže nejde poznat, " +
            "který text prošel revizí. Dnešní otisk $($Zaznam.Id) je $dnes.")
    }
    $mSpec = [regex]::Match($predmet, '\b' + (Get-RbadVzorCisla SPEC -Skupiny -MinCislic 1))
    if (-not $mSpec.Success -or $mSpec.Groups['autor'].Value -cne $Zaznam.Autor -or [long] $mSpec.Groups['cislo'].Value -ne $Zaznam.Cislo) {
        throw "Revize $popis je k jinému předmětu ('$predmet'), ne k $($Zaznam.Id)."
    }
    $mOtisk = [regex]::Match($predmet, '(?i)\b[0-9a-f]{64}\b')
    if (-not $mOtisk.Success) { throw "Pole Předmět revize $popis nenese otisk SHA-256 (64 šestnáctkových znaků): '$predmet'." }
    $otisk = $mOtisk.Value.ToLowerInvariant()

    # Každý nález má rozhodnutí v tabulce Zařazení.
    $nezarazene = @(Test-RbadNalezyZarazene $text)
    if ($nezarazene.Count) {
        throw "Nálezy revize $popis nemají rozhodnutí v tabulce Zařazení: $($nezarazene -join ', '). Nejdřív je vyhodnoť."
    }

    if ($otisk -eq $dnes) { return "revize $popis, otisk sedí" }
    # Výjimka z otisku platí jen pro změnu zapsanou ke konkrétnímu existujícímu nálezu té revize
    # ('R-001 N2'). Revize bez nálezů výjimku nedává: změna po ní k nálezům patřit nemůže (R-003 N7).
    $nalezyRevize = @((Get-RbadNalezy $text).Nalezy | ForEach-Object Cislo)
    $zmena = "Text $($Zaznam.Id) se od revize $popis změnil: revize čeká otisk $otisk, dnešní tělo má $dnes."
    $historie = Get-RbadOddil $Zaznam.Text 'Historie změn'
    $jmenovane = [Collections.Generic.List[string]]::new()
    if ($null -ne $historie) {
        foreach ($radek in @($historie -split "`n" | Where-Object { $_ -match '^\|' })) {
            # Čísla nálezů za odkazem na revizi: 'R-RL-001 N2', 'R-RL-001 N2, N3' (starší 'R-001 N2').
            foreach ($m in [regex]::Matches($radek, (Get-RbadVzorId $revize) + "\s+(N\d+(?:\s*(?:,|a)\s*N\d+)*)")) {
                foreach ($n in [regex]::Matches($m.Groups[1].Value, 'N\d+')) { $jmenovane.Add($n.Value) }
            }
        }
    }
    if ($nalezyRevize.Count -eq 0) {
        $uvedene = if ($jmenovane.Count) { " (Historie změn jmenuje $(@($jmenovane | Select-Object -Unique) -join ', '))" } else { '' }
        throw "$zmena Revize $popis je bez nálezů$uvedene, takže změna po ní k nálezům patřit nemůže; pusť novou revizi návrhu."
    }
    if ($jmenovane.Count -eq 0) {
        throw ("$zmena Změnu z nálezů zapiš do Historie změn s číslem nálezu ($popis $($nalezyRevize[0])), " +
            'jinak pusť novou revizi návrhu.')
    }
    $neexistujici = @($jmenovane | Where-Object { $nalezyRevize -notcontains $_ } | Select-Object -Unique)
    if ($neexistujici.Count) {
        throw "$zmena Historie změn jmenuje nález $($neexistujici -join ', '), který revize $popis nemá (má $($nalezyRevize -join ', ')); pusť novou revizi návrhu."
    }
    return "revize $popis, změny po ní zapsané k jejím nálezům ($(@($jmenovane | Select-Object -Unique) -join ', '))"
}

if (-not [string]::IsNullOrWhiteSpace($Duvod)) { $Duvod = $Duvod.Trim() }

$hotovo = $false
Invoke-Serialized -Root $repoRoot -Telo {
    $zaznamy = @(Get-RbadZaznamy -Root $repoRoot)
    $z = Find-RbadZaznam -Root $repoRoot -Id $Id -Zaznamy $zaznamy
    $d = Get-RbadDruh $z.Druh
    $mapa = Get-RbadStavy $d
    $cil = Resolve-RbadStav $d $Stav
    $cilSlozka = $mapa[$cil]

    $aktualni = $z.Stav
    if (-not $mapa.Contains($aktualni)) {
        $aktualni = switch ($z.Slozka) {
            'rozpracovano' { $d.Pocatek }
            'realizovano' { $d.Konec }
            'odlozeno' { 'odloženo' }
            default { 'zamítnuto' }
        }
        Write-Warning "$($z.Id) má v poli Stav '$($z.Stav)', což u $($d.Prefix) není stav; beru '$aktualni' podle složky $($z.Slozka)/."
    }

    $schvaleni = $null -ne $d.Schvaleny -and $cil -eq $d.Schvaleny
    $konecne = @('odloženo', 'zamítnuto')
    if ($cil -eq $aktualni -and $z.Slozka -eq $cilSlozka) { throw "$($z.Id) už je ve stavu '$cil'." }
    if ($cil -eq $d.Automaticky) {
        throw "Stav '$cil' nastavuje new-sprint.ps1, když zařadí zadání záznamu do sprintu; ručně se nenastavuje."
    }
    if ($aktualni -eq $d.Konec) {
        throw "$($z.Id) je ukončený ('$aktualni'); znovu se neotevírá. Založ nový záznam a odkaž na tenhle v poli Souvislosti."
    }
    if ($aktualni -in $konecne -and $cil -notin $konecne -and $cil -ne $d.Pocatek) {
        throw "$($z.Id) je '$aktualni'; znovu otevřít jde jen do počátečního stavu '$($d.Pocatek)'."
    }
    if ($cil -in $konecne -and [string]::IsNullOrWhiteSpace($Duvod)) {
        throw "Stav '$cil' vyžaduje -Duvod. Záznam se nemaže a bez důvodu by za půl roku nikdo nevěděl proč."
    }
    if (-not $schvaleni -and ($Citace -or $Vyrok -or $Revize)) {
        throw "-Citace, -Vyrok a -Revize patří jen ke schválení (stav '$(if ($d.Schvaleny) { $d.Schvaleny } else { 'u ' + $d.Prefix + ' žádný' })')."
    }

    $text = $z.Text
    $puvodni = $text
    $zprava = [Collections.Generic.List[string]]::new()

    # Zadání se připíše k těm, která záznam už má.
    $zadaniIds = [Collections.Generic.List[string]]::new()
    foreach ($m in [regex]::Matches([string] $z.Zadani, "\b$vzorZ")) { if (-not $zadaniIds.Contains($m.Value)) { $zadaniIds.Add($m.Value) } }
    if ($Zadani) {
        foreach ($m in [regex]::Matches($Zadani, "\b$vzorZ")) { if (-not $zadaniIds.Contains($m.Value)) { $zadaniIds.Add($m.Value) } }
        $text = Set-RbadPole $text 'Zadání' ($zadaniIds -join ', ')
    }

    if ($schvaleni) {
        $poradi = [array]::IndexOf($d.Rozpracovano, $aktualni)
        if ($poradi -lt 0 -or $poradi -gt [array]::IndexOf($d.Rozpracovano, $d.Schvaleny)) {
            throw "$($z.Id) je '$aktualni'; schválit jde jen záznam před schválením ($(@($d.Rozpracovano | Select-Object -First ([array]::IndexOf($d.Rozpracovano, $d.Schvaleny))) -join ', ')), nebo znovu otevřený."
        }
        # Citace autora, nebo výrok při vypnutých citacích.
        if ($citaceNastaveni -eq 'vypnuto') {
            if ($Citace) { throw "Projekt má vypnuté citace; schválení zapiš doslovným výrokem autora: -Vyrok 'text autora'." }
            if ([string]::IsNullOrWhiteSpace($Vyrok)) { throw "Schválení chce doslovný výrok autora: -Vyrok 'text autora' (projekt má vypnuté citace)." }
            # Uvozovky „“ jsou pro PowerShell taky oddělovač řetězce, proto se skládají ze znaků.
            $schvalil = "$datum — " + [char] 0x201E + $Vyrok.Trim() + [char] 0x201C
        }
        else {
            if ($Vyrok) { throw "Projekt citace vede; výrok autora zapiš new-citace.ps1 a schválení dolož jejím číslem: -Citace C-RL-NNN." }
            if (-not $Citace) { throw "Schválení chce citaci autora: -Citace C-RL-NNN. ARCH sám neschvaluje; výrok autora zapiš new-citace.ps1." }
            $slozkaCitaci = Join-Path $repoRoot $citaceNastaveni
            # Jiné jméno než parametr $Citace: proměnné v PowerShellu nerozlišují velikost písmen.
            $nalezenaCitace = Find-RbadCitace -Slozka $slozkaCitaci -Id $Citace
            if ($null -eq $nalezenaCitace) {
                $popisCitace = if ($Citace.Trim() -match '^(?i)C') { $Citace.Trim() } else { 'C-' + $Citace.Trim() }
                throw "Citace $((ConvertFrom-RbadCislo C $popisCitace).Id) v $citaceNastaveni neexistuje."
            }
            $schvalil = "$($nalezenaCitace.Id) ($datum)"
        }
        $otevrene = @($z.Otazky | Where-Object Otevrena)
        if ($otevrene.Count) {
            $seznam = ($otevrene | ForEach-Object { "Q$($_.Cislo)$(if ($_.Odpoved -eq 'navrh') { ' (jen návrh AI)' } else { ' (bez odpovědi)' })" }) -join ', '
            throw "$($z.Id) má otevřené otázky: $seznam. Schválit jde, až na každou odpoví autor."
        }
        if ($d.Druh -eq 'req' -and -not (Test-RbadMaFR $text)) {
            throw ("$($z.Id) nemá v oddílu Požadavek žádné FR-n. Malý požadavek se neschvaluje: jde do zadání rovnou " +
                "a new-sprint.ps1 ho přepne na 'realizuje se'. Velký doplň o FR-n a schval znovu.")
        }
        if ($d.Druh -eq 'spec') {
            if (-not $Revize) {
                throw "Schválení SPEC chce revizi návrhu: -Revize R-RL-NNN. Dnešní otisk těla $($z.Id) je $(Get-RbadOtiskTela $text)."
            }
            $zprava.Add((Assert-RevizeNavrhu $z $Revize))
        }
        $text = Set-RbadPole $text 'Schválil' $schvalil
    }
    elseif ($cil -eq $d.Konec) {
        $ids = @($zadaniIds)
        if ($d.Druh -eq 'spec') {
            $rozpad = Get-RbadOddil (Remove-RbadKod $text) 'Rozpad na zadání'
            if ($null -ne $rozpad) {
                foreach ($m in [regex]::Matches($rozpad, "\b$vzorZ")) { if ($ids -notcontains $m.Value) { $ids += $m.Value } }
            }
        }
        $chybi = Test-ZadaniPrevzata $ids
        if ($d.Druh -eq 'gap') {
            if ($chybi -and -not (Test-RbadOddilVyplneny $text 'Rozhodnutí')) {
                throw "Do '$cil' jde GAP s vyplněným oddílem Rozhodnutí, nebo s převzatým zadáním ($chybi)."
            }
        }
        elseif ($chybi) {
            throw "Do '$cil' jde $($d.Prefix) jen s převzatým zadáním: $chybi."
        }
    }
    elseif ($cil -notin $konecne -and $null -ne $d.Schvaleny) {
        # Návrat před schválení schválení ruší; nové chce novou citaci.
        $zaSchvalenim = [array]::IndexOf($d.Rozpracovano, $aktualni) -ge [array]::IndexOf($d.Rozpracovano, $d.Schvaleny)
        if ($zaSchvalenim -and -not (Test-RbadPrazdne (Get-RbadPole $text 'Schválil'))) {
            $text = Set-RbadPole $text 'Schválil' '–'
            $zprava.Add('schválení zrušeno; nové chce novou citaci')
        }
    }

    $text = Set-RbadPole $text 'Stav' $cil
    if ($cil -in $konecne) { $text = Set-RbadPole $text 'Důvod' "$datum — $Duvod" }

    $koren = Join-Path $repoRoot $d.Slozka
    $cilSoubor = Join-Path (Join-Path $koren $cilSlozka) $z.Soubor.Name
    $prilohy = Join-Path $z.Soubor.DirectoryName $z.Id
    $cilPrilohy = Join-Path (Join-Path $koren $cilSlozka) $z.Id
    if (-not $PSCmdlet.ShouldProcess($z.Soubor.FullName, "$($z.Id): $aktualni → $cil")) { return }

    Set-TextAtomic -Path $z.Soubor.FullName -Text $text
    $presunuto = $false
    $presunutyPrilohy = $false
    try {
        if ($z.Slozka -ne $cilSlozka) {
            if (Test-Path -LiteralPath $cilSoubor) { throw "Cílový soubor už existuje: $cilSoubor" }
            Move-RbadSoubor -Root $repoRoot -Z $z.Soubor.FullName -Do $cilSoubor
            $presunuto = $true
            if ([IO.Directory]::Exists($prilohy)) {
                if (Test-Path -LiteralPath $cilPrilohy) { throw "Cílová složka příloh už existuje: $cilPrilohy" }
                Move-RbadSoubor -Root $repoRoot -Z $prilohy -Do $cilPrilohy
                $presunutyPrilohy = $true
            }
        }
        $null = Update-RbadIndex -Root $repoRoot
    }
    catch {
        if ($presunutyPrilohy) { Move-RbadSoubor -Root $repoRoot -Z $cilPrilohy -Do $prilohy }
        if ($presunuto) { Move-RbadSoubor -Root $repoRoot -Z $cilSoubor -Do $z.Soubor.FullName }
        Set-TextAtomic -Path $z.Soubor.FullName -Text $puvodni
        throw
    }
    $script:hotovo = $true
    $script:popis = "$($z.Id)$(if ($z.Id -ne $Id.Trim()) { " ($($Id.Trim()))" }): $aktualni → $cil" +
        $(if ($z.Slozka -ne $cilSlozka) { " ($($z.Slozka)/ → $cilSlozka/)" } else { '' })
    $script:zpravy = @($zprava)
}

if ($script:hotovo) {
    Write-Host $script:popis
    foreach ($zp in $script:zpravy) { Write-Host "  $zp" }
    Write-Host 'Přehled přegenerován: dev/evidence/INDEX.md'
    Write-Host 'Nástroj nic necommitoval.'
}

exit 0
