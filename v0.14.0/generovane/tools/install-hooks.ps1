# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Nainstaluje git hooky RBAD do tohoto projektu.

.DESCRIPTION
Hooky nejsou součástí repozitáře — git je nekomituje a při klonu nevzniknou. Musí je
tedy nainstalovat každý, kdo v projektu pracuje. Proto je to skript, ne návod.

Instaluje se `pre-commit`, který volá `tools/check-vlastnictvi.ps1 -Staged`. Commit s cizími
soubory zastaví dřív, než vznikne; obejít jde přes `git commit --no-verify`.

Existující hook se nepřepisuje bez `-Force`; kdo si ho napsal sám, o něj nepřijde.

.EXAMPLE
.\tools\install-hooks.ps1

.EXAMPLE
.\tools\install-hooks.ps1 -Force
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    # Přepsat existující hook, který nepochází z RBAD.
    [switch] $Force,

    # Jen odstranit hooky nainstalované RBAD.
    [switch] $Odinstalovat
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$znacka = '# RBAD pre-commit'

$hookDir = & git -C $repoRoot rev-parse --git-path hooks 2>$null
if ($LASTEXITCODE -ne 0 -or -not $hookDir) {
    throw "Cíl není git repozitář: $repoRoot"
}
if (-not [IO.Path]::IsPathRooted($hookDir)) { $hookDir = Join-Path $repoRoot $hookDir }
if (-not (Test-Path -LiteralPath $hookDir -PathType Container)) {
    New-Item -ItemType Directory -Path $hookDir -Force | Out-Null
}
$hookPath = Join-Path $hookDir 'pre-commit'

if ($Odinstalovat) {
    if (-not (Test-Path -LiteralPath $hookPath -PathType Leaf)) {
        Write-Host 'Žádný pre-commit hook tu není.'
        exit 0
    }
    if ([IO.File]::ReadAllText($hookPath) -notmatch [regex]::Escape($znacka)) {
        throw "Hook $hookPath nepochází z RBAD; nesahám na něj."
    }
    if ($PSCmdlet.ShouldProcess($hookPath, 'Odstranit hook RBAD')) {
        Remove-Item -LiteralPath $hookPath -Force
        Write-Host 'Hook odstraněn.'
    }
    exit 0
}

if ((Test-Path -LiteralPath $hookPath -PathType Leaf) -and -not $Force) {
    $stavajici = [IO.File]::ReadAllText($hookPath)
    if ($stavajici -notmatch [regex]::Escape($znacka)) {
        Write-Host ''
        Write-Host "V projektu už je vlastní pre-commit hook: $hookPath" -ForegroundColor Red
        Write-Host 'Nic se nezapsalo. Doplň si do něj volání ručně, nebo použij -Force.'
        Write-Host ''
        Write-Host 'Řádek k doplnění:'
        Write-Host '  pwsh -NoProfile -File "$(git rev-parse --show-toplevel)/tools/check-vlastnictvi.ps1" -Staged || exit 1'
        exit 1
    }
}

# Hook je sh, protože git ho tak spouští i na Windows (Git Bash).
$obsah = @"
#!/bin/sh
$znacka — kontrola vlastnictví souborů podle AGENTS.md.
# Nainstalováno tools/install-hooks.ps1. Obejít lze přes 'git commit --no-verify'.
koren="`$(git rev-parse --show-toplevel)"
pwsh -NoProfile -File "`$koren/tools/check-vlastnictvi.ps1" -Staged || exit 1
"@

if ($PSCmdlet.ShouldProcess($hookPath, 'Zapsat pre-commit hook')) {
    [IO.File]::WriteAllText($hookPath, $obsah.Replace("`r`n", "`n"), [Text.UTF8Encoding]::new($false))
    # Na unixových systémech musí být hook spustitelný; na Windows je to bez efektu.
    if ($IsLinux -or $IsMacOS) { & chmod +x $hookPath }
    Write-Host "Hook nainstalován: $hookPath"
    Write-Host 'Commit s cizími soubory se teď zastaví. Obejít jde přes git commit --no-verify.'
}

# Výslovná nula: bez ní zůstane $LASTEXITCODE z předchozího běhu a volající
# nepozná úspěch od cizího selhání.
exit 0
