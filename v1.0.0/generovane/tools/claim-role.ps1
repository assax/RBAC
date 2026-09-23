# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Zapíše, kdo právě drží roli, a odmítne ji sebrat živému držiteli.

.DESCRIPTION
Nad jedním pracovním stromem pracuje víc session a poslední zápis vyhrává. Dva agenti v téže
roli si tedy přepisují práci, aniž se to dozvědí. Držení se proto zapisuje do hlavičky status
souboru té role — tam, kam se každý agent stejně dívá na začátku úkolu.

**Roli si agent nebere sám.** Skript se spouští jen na přímý pokyn autora („jsi DEV“).

Není to zámek: dvě session mohou skript spustit ve stejnou chvíli a pracovní strom nemá transakce.
Je to signalizace mezi spolupracujícími agenty, která chytá roztržitost, ne souběh.

.EXAMPLE
.\tools\claim-role.ps1 -Role dev -Session 'Symbolon DEV' -Model 'Claude Opus 5'

.EXAMPLE
.\tools\claim-role.ps1 -Show

.EXAMPLE
.\tools\claim-role.ps1 -Role dev -Release
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    [ValidateSet('arch', 'dev')]
    [string] $Role,

    # Jméno session tak, jak ji vidíš v nástroji (např. „Symbolon DEV“).
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Session,

    # Model a úsilí, ať je poznat, kdo roli zrovna obsluhuje.
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Model,

    # Stabilní identifikátor session. Nemění se, když se přepne model, a rozliší dvě
    # session se stejným zobrazovaným jménem. Neuvedeš-li ho, použije se -Session.
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $SessionId,

    # Token držení vypsaný při obsazení role. Předkládá se při uvolnění a oživení.
    [ValidatePattern('^[A-Za-z0-9]*$')]
    [string] $Token,

    # Jen vypsat, kdo které role drží.
    [switch] $Show,

    # Uvolnit roli (končím).
    [switch] $Release,

    # Převzít roli živému držiteli. Zapíše se, po kom.
    [switch] $Force,

    # Po kolika hodinách bez oživení je držení považované za zapomenuté.
    [int] $StaleHours = 12
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"
$soubory = @{ arch = 'dev/agent-architekt.md'; dev = 'dev/agent-vyvojar.md' }
$znaky = @{ arch = 'ARCH'; dev = 'DEV' }
$utf8 = [Text.UTF8Encoding]::new($false)
$format = 'yyyy-MM-dd HH:mm'
$culture = [Globalization.CultureInfo]::InvariantCulture

function Get-Pole {
    param([string] $Text, [string] $Nazev)
    $m = [regex]::Matches($Text, "(?m)^\|\s*\*\*$([regex]::Escape($Nazev))\*\*\s*\|\s*(.*?)\s*\|\s*$")
    if ($m.Count -ne 1) { return $null }
    return $m[0].Groups[1].Value
}

function Set-Pole {
    param([string] $Text, [string] $Nazev, [string] $Hodnota)
    $vzor = "(?m)^\|\s*\*\*$([regex]::Escape($Nazev))\*\*\s*\|.*$"
    $radek = "| **$Nazev** | $Hodnota |"
    if ([regex]::Matches($Text, $vzor).Count -eq 1) {
        return [regex]::Replace($Text, $vzor, { $radek })
    }
    # Pole ještě není – vloží se za poslední řádek úvodní tabulky.
    $tabulka = [regex]::Matches($Text, '(?m)^\|.*\|\s*$')
    if ($tabulka.Count -eq 0) { throw "Status $Nazev nemá úvodní tabulku, do které by se držení zapsalo." }
    $posledni = $tabulka[$tabulka.Count - 1]
    $konec = $posledni.Index + $posledni.Length
    return $Text.Substring(0, $konec) + "`n" + $radek + $Text.Substring($konec)
}

function Read-Drzeni {
    param([string] $Klic)
    $cesta = Join-Path $repoRoot $soubory[$Klic]
    if (-not (Test-Path -LiteralPath $cesta -PathType Leaf)) {
        return [pscustomobject]@{ Klic = $Klic; Cesta = $cesta; Existuje = $false }
    }
    $text = [IO.File]::ReadAllText($cesta)
    $drzi = Get-Pole $text 'Drží roli'
    $ozila = Get-Pole $text 'Naposledy ožila'
    # [ref] pro out DateTime potřebuje předem otypovanou proměnnou, jinak se přetížení nenajde.
    [datetime] $cas = [datetime]::MinValue
    $mameCas = $false
    if ($ozila) {
        $mameCas = [datetime]::TryParseExact($ozila, $format, $culture, [Globalization.DateTimeStyles]::None, [ref] $cas)
    }
    # Volné je prázdno, pomlčka, slovo „volné" i obvyklé „— volné".
    $ocistene = ($drzi -replace '[—–-]', '').Trim()
    $volne = [string]::IsNullOrWhiteSpace($ocistene) -or $ocistene -in @('volné', 'volne')
    $stare = (-not $mameCas) -or ((Get-Date) - $cas).TotalHours -gt $StaleHours
    return [pscustomobject]@{
        Klic     = $Klic
        Cesta    = $cesta
        Existuje = $true
        Text     = $text
        Drzi     = $drzi
        Ozila    = $ozila
        Volne    = $volne
        Zapomenute = (-not $volne) -and $stare
    }
}

function Write-Prehled {
    foreach ($klic in @('arch', 'dev')) {
        $s = Read-Drzeni $klic
        $znak = $znaky[$klic]
        if (-not $s.Existuje) { Write-Host "$znak — status chybí ($($soubory[$klic]))"; continue }
        if ($s.Volne) { Write-Host "$znak — volné" }
        elseif ($s.Zapomenute) { Write-Warning "$znak — $($s.Drzi), naposledy ožila $($s.Ozila) (zapomenuté, starší než $StaleHours h)" }
        else { Write-Host "$znak — $($s.Drzi), naposledy ožila $($s.Ozila)" }
    }
}

if ($Show -or -not $Role) {
    Write-Prehled
    if (-not $Role) { return }
}

$znak = $znaky[$Role]

function Add-Historie {
    param([string] $Text, [string] $Kdy, [string] $Radek)
    $nadpis = '## Historie držení'
    $zapis = "- $Kdy $Radek"
    if ($Text.Contains($nadpis)) {
        $index = $Text.IndexOf($nadpis) + $nadpis.Length
        return $Text.Substring(0, $index) + "`n`n" + $zapis + $Text.Substring($index)
    }
    return $Text.TrimEnd() + "`n`n$nadpis`n`n$zapis`n"
}

# Mutace držení běží pod zámkem a status se čte až pod ním. Jinak mohou dvě session
# přečíst stejný původní stav a druhá přepsat rozhodnutí první (nález A01).
Invoke-Serialized -Root $repoRoot -Telo {

    $stav = Read-Drzeni $Role
    if (-not $stav.Existuje) { throw "Chybí status role: $($stav.Cesta)" }
    $ted = (Get-Date).ToString($format)

    $ulozenyToken = Get-Pole $stav.Text 'Token'
    $ulozeneId = Get-Pole $stav.Text 'ID session'
    $maToken = -not [string]::IsNullOrWhiteSpace($ulozenyToken) -and
        ($ulozenyToken -replace '[—–-]', '').Trim().Length -gt 0

    # Identita je stabilní ID, ne zobrazované jméno. Dvě session se stejným názvem a modelem
    # se dřív nerozlišily a změna modelu téže session naopak působila jako nový držitel (F04).
    $mojeId = if ($SessionId) { $SessionId.Trim() } elseif ($Session) { $Session.Trim() } else { '' }
    $ulozeneIdCiste = if ($ulozeneId) { ($ulozeneId -replace '[—–-]', '').Trim() } else { '' }
    $tokenSedi = $maToken -and $Token -and ($Token.Trim() -eq $ulozenyToken)
    $idSedi = (-not $maToken) -and $mojeId -and ($ulozeneIdCiste -eq $mojeId)

    # --- uvolnění ---------------------------------------------------------
    if ($Release) {
        if ($stav.Volne) {
            Write-Host "Role $znak už je volná, nic se nezapsalo."
            return
        }
        # Uvolnit smí držitel, ne kdokoli. Dřív stačilo -Release bez jakékoli identity
        # a role se uvolnila i cizí session, bez záznamu po kom (nález F04).
        if (-not ($tokenSedi -or $idSedi -or $Force -or $stav.Zapomenute)) {
            Write-Host ''
            Write-Host "Roli $znak drží někdo jiný:" -ForegroundColor Red
            Write-Host "  $($stav.Drzi), naposledy ožila $($stav.Ozila)"
            Write-Host ''
            Write-Host 'Nic se nezapsalo. Uvolnit ji smí držitel se svým -Token,'
            Write-Host 'nebo kdokoli s -Force; vynucené uvolnění se zapíše do historie.'
            exit 1
        }

        $duvod = if ($tokenSedi -or $idSedi) { 'držitelem' }
        elseif ($stav.Zapomenute) { 'po zapomenutém držení' }
        else { 'vynuceně (-Force)' }

        $text = Set-Pole $stav.Text 'Drží roli' '— volné'
        $text = Set-Pole $text 'ID session' '–'
        $text = Set-Pole $text 'Token' '–'
        $text = Set-Pole $text 'Naposledy ožila' $ted
        if ($duvod -ne 'držitelem') {
            $text = Add-Historie $text $ted "uvolněno $duvod; drželo $($stav.Drzi)."
        }
        if ($PSCmdlet.ShouldProcess($stav.Cesta, "Uvolnit roli $znak")) {
            Set-TextAtomic -Path $stav.Cesta -Text $text
            Write-Host "Role $znak uvolněna ($duvod)."
        }
        return
    }

    # --- převzetí a oživení -----------------------------------------------
    if (-not $Session) { throw "Chybí -Session: napiš, jak se tahle session jmenuje (např. 'Symbolon $znak')." }
    $kdo = if ($Model) { "$($Session.Trim()) · $($Model.Trim())" } else { $Session.Trim() }

    $tentyz = $tokenSedi -or $idSedi
    $prevzato = $null
    if (-not $stav.Volne -and -not $tentyz) {
        if ($stav.Zapomenute) { $prevzato = "zapomenuté držení $($stav.Drzi)" }
        elseif ($Force) { $prevzato = "živé držení $($stav.Drzi)" }
        else {
            Write-Host ''
            Write-Host "Roli $znak už drží někdo jiný:" -ForegroundColor Red
            Write-Host "  $($stav.Drzi), naposledy ožila $($stav.Ozila)"
            Write-Host ''
            Write-Host 'Nic se nezapsalo. Ozvi se autorovi; převzít jde jen s -Force.'
            Write-Host 'Jsi-li to ty a jen obnovuješ držení, předlož svůj -Token.'
            exit 1
        }
    }

    # Převzetí i nové obsazení vždy vyrobí nový token: starý držitel tím ztratí právo
    # roli uvolnit nebo obnovit, aniž by o převzetí věděl.
    $novyToken = if ($tentyz -and $maToken) { $ulozenyToken } else { New-RbadToken }

    $text = Set-Pole $stav.Text 'Drží roli' $kdo
    $text = Set-Pole $text 'ID session' $(if ($mojeId) { $mojeId } else { '–' })
    $text = Set-Pole $text 'Token' $novyToken
    if ($stav.Volne -or -not $tentyz) { $text = Set-Pole $text 'Obsazeno od' $ted }
    $text = Set-Pole $text 'Naposledy ožila' $ted
    if ($prevzato) { $text = Add-Historie $text $ted "převzato přes $prevzato; nový držitel $kdo." }

    if ($PSCmdlet.ShouldProcess($stav.Cesta, "Zapsat držení role $znak")) {
        Set-TextAtomic -Path $stav.Cesta -Text $text
        if ($prevzato) { Write-Warning "Role $znak převzata: $prevzato. Zapsáno do historie." }
        Write-Host "Roli $znak drží: $kdo (od $ted)."
        if ($novyToken -ne $ulozenyToken) {
            Write-Host ''
            Write-Host "Token držení: $novyToken" -ForegroundColor Cyan
            Write-Host 'Uschovej si ho. Bez něj roli neuvolníš ani neobnovíš bez -Force.'
        }
        Write-Host 'Skript nic necommitoval.'
    }
}

# Výslovná nula: bez ní zůstane $LASTEXITCODE z předchozího běhu a volající
# nepozná úspěch od cizího selhání.
exit 0
