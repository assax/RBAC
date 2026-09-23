# RBAD v{{RBAD_VERZE}} — procesní knihovna. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Společné funkce procesních skriptů: krátký zámek a bezpečný zápis.

.DESCRIPTION
Nad jedním pracovním stromem pracuje víc session. Přečíst soubor těsně před zápisem z dvojice
operací atomickou operaci neudělá: obě session mohou přečíst stejný původní obsah, přidělit
stejné číslo a jedna pak druhou přepíše celým svým obsahem (nález A01). Proto se procesní
mutace obalují krátkým zámkem a čte se **až pod ním**.

Zámek je soubor `dev/.rbad.lock` držený s výhradním sdílením. Padne-li proces, operační systém
handle zavře sám, takže nezůstávají zapomenuté zámky.

Není to náhrada držení role: `claim-role.ps1` řeší dlouhodobé vlastnictví mezi agenty,
tenhle zámek řeší sekundy kolem jednoho zápisu.

.EXAMPLE
. "$PSScriptRoot/rbad-lib.ps1"
Invoke-Serialized -Root $repoRoot -Telo { ... }
#>

function Invoke-Serialized {
    <#
    .SYNOPSIS
    Spustí blok pod výhradním zámkem repozitáře.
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
            # Do 0.14.1 po sobě zůstával v projektu jako necommitnutý soubor (BACKLOG 30).
            $stream = [IO.FileStream]::new($lockPath, [IO.FileMode]::OpenOrCreate,
                [IO.FileAccess]::ReadWrite, [IO.FileShare]::None, 4096, [IO.FileOptions]::DeleteOnClose)
        }
        catch [UnauthorizedAccessException] {
            # Soubor čeká na smazání po předchozím držiteli; stejná situace jako obsazený zámek.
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
    selhat, aniž by šlo o kolizi mezi session. Bez opakování z toho je test, který jednou
    za čas spadne, a tím se vychová zvyk ignorovat červenou.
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

    $tmp = "$Path.rbad-tmp"
    [IO.File]::WriteAllText($tmp, $Text, $kodovani)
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

function New-RbadToken {
    <#
    .SYNOPSIS
    Krátký náhodný token držení role.
    #>
    return [Guid]::NewGuid().ToString('N').Substring(0, 12)
}
