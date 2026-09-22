# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Ověří, že soubory chystané k zápisu patří roli, kterou tahle session drží.

.DESCRIPTION
Pravidlo „jeden soubor = jeden zapisovatel“ dosud drželo jen paměť modelu a v repu nebylo
nic, co by ho vynutilo. Nad sdíleným pracovním stromem je přitom společný i git index,
takže jeden commit může nechtěně obsahovat práci druhé session (nález A02).

Tenhle nástroj je strojová podoba tabulky z `AGENTS.md` § *Vlastnictví souborů*. Platí
stejné pravidlo přednosti: **konkrétnější vzor přebíjí obecnější**, čte se odshora.

Roli nezjišťuje z ničeho jiného než ze statusů — kdo roli nedrží, nic nestaguje.

.EXAMPLE
.\tools\check-vlastnictvi.ps1 -Staged

.EXAMPLE
.\tools\check-vlastnictvi.ps1 -Cesty 'src/app.cs', 'koncept/01-cile.md'
#>
[CmdletBinding()]
param(
    # Zkontrolovat soubory připravené ke commitu (git diff --cached).
    [switch] $Staged,

    # Nebo výslovný seznam cest relativních ke kořeni projektu.
    [string[]] $Cesty,

    # Role, za kterou se ptáš. Neuvedeš-li ji, zjistí se z držení rolí.
    [ValidateSet('arch', 'dev', 'rev')]
    [string] $Role,

    # Jen vypsat vlastníka každé cesty, nic nehodnotit.
    [switch] $Show
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))

# Pořadí je významné: první vyhovující vzor rozhoduje.
# Musí odpovídat tabulce v AGENTS.md § Vlastnictví souborů.
$pravidla = @(
    @{ Vzor = '^AGENTS\.md$'; Kdo = 'rbad'; Popis = 'generovaný soubor (projektová část patří ARCH)' }
    @{ Vzor = '^dev/README\.md$'; Kdo = 'rbad'; Popis = 'generovaný soubor' }
    @{ Vzor = '^dev/revize/README\.md$'; Kdo = 'rbad'; Popis = 'generovaný soubor' }
    @{ Vzor = '^dev/zadani/README\.md$'; Kdo = 'arch'; Popis = 'seznam tasků (DEV jen Stav a Výsledek svého tasku)' }
    @{ Vzor = '^tools/(rbad-lib|new-sprint|close-sprint|check-dev|new-citace|claim-role|sync-zadani|check-vlastnictvi|install-hooks)\.ps1$'; Kdo = 'rbad'; Popis = 'procesní skript' }
    @{ Vzor = '^dev/zadani/Z-\d{3}-'; Kdo = 'arch'; Popis = 'zadání (DEV jen Stav, Výsledek a Vazba svého tasku)' }
    @{ Vzor = '^dev/revize/'; Kdo = 'rev'; Popis = 'revize (ARCH jen tabulku Zařazení nálezů)' }
    @{ Vzor = '^dev/agent-architekt\.md$'; Kdo = 'arch'; Popis = 'status architekta' }
    @{ Vzor = '^dev/agent-vyvojar\.md$'; Kdo = 'dev'; Popis = 'status vývojáře' }
    @{ Vzor = '^dev/'; Kdo = 'dev'; Popis = 'sprinty, fronta, otevřené body' }
    @{ Vzor = '^(README\.md|{{KONCEPT}}/)'; Kdo = 'arch'; Popis = 'zdroj pravdy o obsahu a rozcestník' }
    @{ Vzor = '^(src/|tests/|docs/)'; Kdo = 'dev'; Popis = 'kód a dokumentace' }
    @{ Vzor = '^tools/'; Kdo = 'dev'; Popis = 'obsahové skripty' }
    @{ Vzor = '^(BACKLOG\.md|BUGS\.md|CHANGELOG\.md|{{ARCHITEKTURA}})$'; Kdo = 'dev'; Popis = 'registry vývojáře' }
    @{ Vzor = '.'; Kdo = 'arch'; Popis = 'cokoli dalšího v repu' }
)

function Get-Vlastnik {
    param([string] $Cesta)
    $normal = $Cesta -replace '\\', '/'
    foreach ($p in $pravidla) {
        if ($normal -match $p.Vzor) { return $p }
    }
    return @{ Kdo = 'arch'; Popis = 'cokoli dalšího v repu' }
}

function Get-DrzenaRole {
    $soubory = @{ arch = 'dev/agent-architekt.md'; dev = 'dev/agent-vyvojar.md' }
    $drzene = [Collections.Generic.List[string]]::new()
    foreach ($klic in @('arch', 'dev')) {
        $cesta = Join-Path $repoRoot $soubory[$klic]
        if (-not (Test-Path -LiteralPath $cesta -PathType Leaf)) { continue }
        $m = [regex]::Match([IO.File]::ReadAllText($cesta), '(?m)^\|\s*\*\*Drží roli\*\*\s*\|\s*(.*?)\s*\|\s*$')
        if (-not $m.Success) { continue }
        $hodnota = ($m.Groups[1].Value -replace '[—–-]', '').Trim()
        if (-not [string]::IsNullOrWhiteSpace($hodnota) -and $hodnota -notin @('volné', 'volne')) {
            $drzene.Add($klic)
        }
    }
    if ($drzene.Count -eq 1) { return $drzene[0] }
    return $null
}

# --- seznam cest ----------------------------------------------------------
if ($Staged) {
    $vystup = & git -C $repoRoot diff --cached --name-only
    if ($LASTEXITCODE -ne 0) { throw 'Nelze přečíst git index.' }
    $Cesty = @($vystup | Where-Object { $_ })
}
if (-not $Cesty -or $Cesty.Count -eq 0) {
    Write-Host 'Nic ke kontrole.'
    exit 0
}

if ($Show) {
    foreach ($c in $Cesty) {
        $v = Get-Vlastnik $c
        '{0,-8} {1,-45} {2}' -f $v.Kdo, $c, $v.Popis
    }
    exit 0
}

# --- role -----------------------------------------------------------------
if (-not $Role) { $Role = Get-DrzenaRole }
if (-not $Role) {
    Write-Warning 'Nedrží se právě jedna role, takže vlastnictví nelze vyhodnotit.'
    Write-Warning 'Spusť s -Role arch|dev|rev, nebo si roli vezmi přes tools/claim-role.ps1.'
    exit 0
}

# --- vyhodnocení ----------------------------------------------------------
$cizi = [Collections.Generic.List[string]]::new()
foreach ($c in $Cesty) {
    $v = Get-Vlastnik $c
    if ($v.Kdo -eq $Role) { continue }
    if ($v.Kdo -eq 'rbad') {
        $cizi.Add("$c — $($v.Popis); opravuje se v RBAD a vrací přegenerováním")
        continue
    }
    $cizi.Add("$c — vlastní $($v.Kdo.ToUpperInvariant()): $($v.Popis)")
}

if ($cizi.Count -eq 0) {
    Write-Host "Vlastnictví v pořádku: $($Cesty.Count) souborů patří roli $($Role.ToUpperInvariant())."
    exit 0
}

Write-Host ''
Write-Host "Držíš roli $($Role.ToUpperInvariant()), ale chystáš se zapsat do cizích souborů:" -ForegroundColor Red
$cizi | ForEach-Object { Write-Host "  ~ $_" }
Write-Host ''
Write-Host 'Úzké výjimky (stav a výsledek vlastního tasku) tenhle nástroj nerozliší — posuzuje'
Write-Host 'celé soubory. Je-li to jedna z nich, potvrď commit s --no-verify a napiš to do statusu.'
Write-Host 'Jinak požádej vlastníka; pravidla jsou v AGENTS.md § Vlastnictví souborů.'
exit 1
