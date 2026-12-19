# RBAD v{{RBAD_VERZE}} — procesní skript. Needituj v projektu, oprav v {{RBAD_CESTA}}.
<#
.SYNOPSIS
Uzavře jedno zadání uvnitř běžícího sprintu: stav a výsledek do zadání, řádek do průběhu sprintu.

.DESCRIPTION
Sprint je dávka zadání (BACKLOG 41). Subagent `rbad-dev` je dělá postupně a **po každém** zavolá
tenhle skript — ne až na konci. Zápis po zadáních má dva důvody:

- převzetí je po zadáních: jedno nepovedené neblokuje ostatní,
- skončí-li běh subagenta dřív (kontext, pád), nový naváže podle tabulky *Průběh zadání*
  v záznamu sprintu a nezačíná znovu.

`hotovo` vyžaduje commit a výsledek **dílčího** ověření (příkaz z pole Ověření v zadání).
`blokováno` je eskalace nad jedním zadáním: sprint běží dál dalším zadáním, pokud na tomhle nezávisí.
Opakované volání nad hotovým zadáním je oprava po regresi z plného ověření: commit se připíše.

Jeden commit za zadání (BACKLOG 57): u `hotovo` musí commit existovat a první řádek jeho zprávy
začínat `Z-RL-031: ` (bez slova oprava). Zadání, které už commit má (oprava po regresi, zadání vrácené
po revizi), přijme i opravu `Z-RL-031: oprava …`, nebo společnou `Z-RL-031, Z-RL-032: oprava …`.
Starší zadání bez prefixu (`Z-031`) má commity starého tvaru.

Zadání se zapisuje do otevřeného sprintu autora z identity klonu (sprint bez prefixu patří vlastníkovi).

Nic necommituje.

.EXAMPLE
.\tools\set-zadani.ps1 -Id Z-RL-031 -Stav hotovo -Commit abc1234 `
  -Vysledek 'Export do PDF funguje z nabídky i klávesou.' -Overeni 'unit 412/412; e2e "export" 6 OK'

.EXAMPLE
.\tools\set-zadani.ps1 -Id Z-RL-032 -Stav blokováno -Vysledek 'ESKALACE: zadání neurčuje chování při prázdném dokumentu.'
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
param(
    # Číslo zadání: Z-RL-031, starší Z-031.
    [Parameter(Mandatory)]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Id,

    [Parameter(Mandatory)]
    [ValidateSet('hotovo', 'blokováno')]
    [string] $Stav,

    # Jedna věta, co z práce je; u blokováno přesná otázka.
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [ValidatePattern('^[^|\r\n]+$')]
    [string] $Vysledek,

    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Commit,

    # Výsledek dílčího ověření: příkaz a čísla, ne „prošlo“.
    [ValidatePattern('^[^|\r\n]*$')]
    [string] $Overeni
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
. "$PSScriptRoot/rbad-lib.ps1"
$devDir = Join-Path $repoRoot 'dev'
$zadaniDir = Join-Path $devDir 'zadani'
if ($Id -cnotmatch ('^' + (Get-RbadVzorCisla Z) + '$')) { throw "Neplatné číslo zadání '$Id'; tvar je Z-RL-031 (starší Z-031)." }

if ($Stav -eq 'hotovo') {
    if ([string]::IsNullOrWhiteSpace($Commit)) { throw "Stav 'hotovo' vyžaduje -Commit." }
    if ([string]::IsNullOrWhiteSpace($Overeni)) { throw "Stav 'hotovo' vyžaduje -Overeni (výsledek dílčího ověření ze zadání)." }
}

$zapsano = $false
Invoke-Serialized -Root $repoRoot -Telo {
    $otevreny = Get-RbadOtevrenySprint -Root $repoRoot
    if ($null -eq $otevreny) { throw 'Zápis zadání vyžaduje otevřený sprint autora; v kořeni dev/ žádný není.' }
    $sprint = $otevreny.Soubor
    $zaznam = [IO.File]::ReadAllText($sprint.FullName)
    $stavSprintu = Get-RbadPole $zaznam 'Stav'
    if ($stavSprintu -ne 'běží') {
        throw ("Sprint $($sprint.Name) je '$stavSprintu'; zadání se zapisují jen v běžícím sprintu. " +
            'Odevzdaný sprint vrací do práce ARCH (new-sprint.ps1 -Pridat, -Vratit).')
    }

    # Vrácené zadání (new-sprint.ps1 -Vratit) má v tabulce víc řádků; platí poslední.
    $radky = [regex]::Matches($zaznam, "(?m)^\|\s*$([regex]::Escape($Id))\s*\|[ \t]*(.*?)[ \t]*\|[ \t]*(.*?)[ \t]*\|[ \t]*(.*?)[ \t]*\|[ \t]*$")
    if ($radky.Count -eq 0) { throw "Zadání $Id není v tabulce Průběh zadání otevřeného sprintu $($sprint.Name)." }
    $radek = $radky[$radky.Count - 1]

    $soubory = @(Get-ChildItem -LiteralPath $zadaniDir -Filter "$Id-*.md" -File)
    if ($soubory.Count -ne 1) { throw "Zadání $Id musí mít právě jeden soubor v dev/zadani/; nalezeno: $($soubory.Count)." }
    $text = [IO.File]::ReadAllText($soubory[0].FullName)
    $dosud = Get-RbadPole $text 'Stav'
    if ($dosud -notin @('v práci', 'hotovo')) {
        throw "Zadání $Id je ve stavu '$dosud'; uvnitř sprintu jde zapsat jen zadání v práci (nebo hotové při opravě po regresi)."
    }

    # Jeden commit za zadání (BACKLOG 57): hash se zapisuje do záznamů, takže se jméno commitu
    # ověří dřív, než na něj cokoli odkáže. První zápis chce commit „Z-NNN: název“; zadání, které
    # už commit má (oprava po regresi, vrácené zadání), přijme i opravu „Z-NNN: oprava …“.
    if ($Stav -eq 'hotovo') {
        $drivejsi = @($radky | ForEach-Object { $_.Groups[2].Value -split ',\s*' } | Where-Object { $_ -and $_.Trim() -ne '–' })
        $maCommit = $dosud -eq 'hotovo' -or $drivejsi.Count -gt 0
        $info = Get-RbadCommit -Root $repoRoot -Ref $Commit
        if ($null -eq $info) { throw "Commit '$($Commit.Trim())' v repozitáři není; -Commit chce hash commitu zadání." }
        $rozbor = Get-RbadCommitZadani $info.Zprava
        $kratky = $info.Hash.Substring(0, 7)
        if ($null -ne $rozbor -and $rozbor.Chybny) {
            throw ("Commit $kratky ('$($info.Zprava)') začíná jako odkaz na zadání, ale tvar neplatí: prefix velkými písmeny " +
                "a mezera za dvojtečkou ('${Id}: <název zadání>', oprava '${Id}: oprava <co>'). Přejmenuj ho: git commit --amend -m … (u posledního commitu).")
        }
        $jeZadani = $null -ne $rozbor -and $rozbor.CommitZad -and $rozbor.Zadani[0] -eq $Id
        $jeOprava = $null -ne $rozbor -and $rozbor.Oprava -and $rozbor.Zadani -contains $Id
        if ($null -ne $rozbor -and -not $rozbor.Oprava -and $rozbor.Zadani.Count -gt 1) {
            throw ("Commit $kratky ('$($info.Zprava)') jmenuje víc zadání bez slova oprava. Commit zadání jmenuje jedno " +
                "zadání ('${Id}: <název>'), společná oprava se jmenuje '$($rozbor.Zadani -join ', '): oprava <co>'. " +
                "Přejmenuj ho: git commit --amend -m … (u posledního commitu).")
        }
        if (-not $maCommit -and -not $jeZadani) {
            throw ("Commit $kratky ('$($info.Zprava)') není commit zadání ${Id}: první řádek zprávy musí začínat '${Id}: ' " +
                "a název zadání, bez slova oprava. Přejmenuj ho: git commit --amend -m '${Id}: <název zadání>' (u posledního commitu).")
        }
        if ($maCommit -and -not ($jeZadani -or $jeOprava)) {
            throw ("Commit $kratky ('$($info.Zprava)') nepatří k zadání ${Id}: oprava zadání, které už commit má, se jmenuje " +
                "'${Id}: oprava <co>' (přes víc zadání '${Id}, <další zadání>: oprava <co>'). Přejmenuj ho: git commit --amend -m '${Id}: oprava <co>' (u posledního commitu).")
        }
    }

    # Oprava po regresi: commity se sčítají, ať je vidět celá stopa zadání.
    $commity = $Commit
    $puvodniCommit = $radek.Groups[2].Value
    if ($dosud -eq 'hotovo' -and $Commit -and $puvodniCommit -and $puvodniCommit -ne '–' -and
        ($puvodniCommit -split ',\s*') -notcontains $Commit.Trim()) {
        $commity = "$puvodniCommit, $($Commit.Trim())"
    }
    $commitBunka = if ([string]::IsNullOrWhiteSpace($commity)) { '–' } else { $commity.Trim() }
    $overeniBunka = if ([string]::IsNullOrWhiteSpace($Overeni)) { '–' } else { $Overeni.Trim() }

    $novyRadek = "| $Id | $Stav | $commitBunka | $overeniBunka |"
    $novyZaznam = $zaznam.Substring(0, $radek.Index) + $novyRadek + $zaznam.Substring($radek.Index + $radek.Length)

    $vysledekPole = if ($commitBunka -eq '–') { $Vysledek.Trim() } else { "$commitBunka — $($Vysledek.Trim())" }
    $novyText = Set-RbadPole $text 'Stav' $Stav
    $novyText = Set-RbadPole $novyText 'Výsledek' $vysledekPole

    if (-not $PSCmdlet.ShouldProcess("$Id → $Stav ve sprintu $($sprint.Name)", 'Zapsat zadání')) { return }
    try {
        Set-TextAtomic -Path $soubory[0].FullName -Text $novyText
        Set-TextAtomic -Path $sprint.FullName -Text $novyZaznam
    }
    catch {
        Set-TextAtomic -Path $soubory[0].FullName -Text $text
        Set-TextAtomic -Path $sprint.FullName -Text $zaznam
        throw
    }
    $script:zapsano = $true
    $script:zbyva = @([regex]::Matches($novyZaznam, '(?m)^\|\s*(' + (Get-RbadVzorCisla Z) + ')\s*\|\s*v práci\s*\|') | ForEach-Object { $_.Groups[1].Value })
}

if ($script:zapsano) {
    # Registr se srovná až za zámkem: sync-zadani si ho bere sám a zámek není reentrantní.
    & "$PSScriptRoot/sync-zadani.ps1" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Srovnání registru zadání selhalo; spusť tools/sync-zadani.ps1 ručně.' }

    Write-Host "$Id → $Stav."
    if ($script:zbyva.Count) { Write-Host "Ve sprintu zbývá: $($script:zbyva -join ', ')." }
    else { Write-Host 'Všechna zadání sprintu jsou zapsaná. Další krok: plné ověření a close-sprint.ps1.' }
    Write-Host 'Nástroj nic necommitoval.'
}
exit 0
