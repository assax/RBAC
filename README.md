# RBAD vývojového flow

Referenční podoba procesu, kterým se v těchto projektech vyvíjí s více agenty. Vypreparováno
z `game-2d-platformer` (2026-09-21). Tady se flow **udržuje**; do projektů se **instaluje**.

## Kudy dál

| Chci vědět | Kde |
|---|---|
| **jak to celé funguje** — souvislý výklad pro lidi | [docs/jak-to-funguje.md](docs/jak-to-funguje.md) |
| **průběh vývoje v diagramu** — od podnětu po vydání | [docs/prubeh-vyvoje.puml](docs/prubeh-vyvoje.puml) |
| kanonická pravidla, kterými se řídí agent | [v0.14.3/generovane/AGENTS.md](v0.14.3/generovane/AGENTS.md) |
| jak RBAD nainstalovat do projektu | § *Použití* níž |
| jak pracovat na RBAD samotném | [AGENTS.md](AGENTS.md) |
| co se měnilo a co se plánuje | [CHANGELOG.md](CHANGELOG.md), [BACKLOG.md](BACKLOG.md) |

Tenhle README je o **instalaci a údržbě RBAD**. Chceš-li pochopit proces, začni prvním řádkem
tabulky; kanonická pravidla jsou ve druhém a při rozporu platí ona.

## Co to je

Dvě session nad jedním pracovním stromem, každá s jasně vymezeným vlastnictvím souborů:

| Volací znak | Vlastní | Nesahá na |
|---|---|---|
| **ARCH** — architekt | zdroje pravdy o obsahu, zadání `Z-NNN`, `README.md` | kód |
| **DEV** — vyvojar | `src/`, `tests/`, sprinty, `BACKLOG.md`, `BUGS.md`, `CHANGELOG.md`, `ARCHITEKTURA.md` | zdroje pravdy o obsahu |

K tomu **REV** — revizor: jednorázová nezávislá kontrola na vyžádání. Vlastní jen `dev/revize/**`, nic
neopravuje a **musí ji dělat jiný model v čerstvé session, ideálně od jiného dodavatele** — jinak
jen potvrdí vlastní předpoklady. Vlastní revize RBAD jsou v `revize/`.

Kolem toho: sebestačná zadání, krátký pracovní cyklus, sprinty se záznamem a archivem, protokol
zápisu proti přepisování mezi session, režim BACKLOG/BUGS a pravidla vydání.

### Kdo píše do čeho

Šipka znamená „zapisuje". Co na diagramu není, rozhoduje tabulka v `AGENTS.md`
§ *Vlastnictví souborů*; ta je kanonická a platí v ní, že konkrétnější cesta přebíjí obecnější.

```mermaid
flowchart LR
    AUTOR(["autor"])

    subgraph role["role nad jedním pracovním stromem"]
        ARCH["ARCH<br/>architekt"]
        DEV["DEV<br/>vyvojar"]
        REV["REV<br/>revizor<br/><i>jednorázově</i>"]
    end

    subgraph obsah["zdroje pravdy o obsahu"]
        KONCEPT["koncept/"]
        ZADANI["dev/zadani/Z-NNN"]
        ROOTREADME["README.md"]
    end

    subgraph kod["kód a evidence"]
        SRC["src/ tests/ docs/"]
        ARCHIT["ARCHITEKTURA.md"]
        REGISTRY["BACKLOG.md<br/>BUGS.md<br/>CHANGELOG.md"]
        SPRINTY["dev/sprinty/<br/>dev/SPRINTY.md"]
    end

    REVIZE["dev/revize/"]

    PROCES["AGENTS.md, dev/README.md, tools/*.ps1<br/><b>generuje RBAD, nevlastní nikdo v projektu</b>"]

    AUTOR -->|rozhoduje| ARCH
    AUTOR -->|zadává| DEV

    ARCH --> KONCEPT
    ARCH --> ZADANI
    ARCH --> ROOTREADME
    DEV --> SRC
    DEV --> ARCHIT
    DEV --> REGISTRY
    DEV --> SPRINTY
    REV --> REVIZE

    ZADANI -.->|"jen Stav, Výsledek, Vazba<br/>svého tasku"| DEV
    REVIZE -.->|"jen tabulka<br/>Zařazení nálezů"| ARCH

    PROCES -.->|čtou, nepíšou| ARCH
    PROCES -.->|čtou, nepíšou| DEV
```

Tečkované šipky jsou **úzké výjimky**. Jsou jen dvě a obě jsou v tabulce vlastnictví vypsané.


**Procesní soubory nemá v projektu nikdo jako vlastníka.** Obě role je čtou, ani jedna do nich
nepíše. Když pravidlo vadí, opraví se tady a do projektů se vrátí přegenerováním — proto
zlepšení nedriftují po projektech.

## Použití

Nový projekt:

```powershell
.\v0.14.3\install.ps1 -Target C:\MyWork\_project\novy-projekt `
  -Popis 'Jedna až tři věty o tom, co projekt je.' `
  -Stack 'C# / .NET 9' -Build 'dotnet build' -Test 'dotnet test'
```

Existující projekt po zlepšení RBAD:

```powershell
.\v0.14.3\install.ps1 -Target C:\MyWork\_project\novy-projekt -Update
```

Nanečisto (nic nezapíše):

```powershell
.\v0.14.3\install.ps1 -Target C:\MyWork\_project\novy-projekt -WhatIf
```

### Parametry

| Parametr | Výchozí | Do čeho se propíše |
|---|---|---|
| `-Target` | povinný | cílová složka projektu |
| `-Projekt` | název cílové složky | nadpisy, `CHANGELOG.md` |
| `-Popis` | výzva k doplnění | úvod `AGENTS.md` |
| `-Stack` | výzva k doplnění | `AGENTS.md`, `ARCHITEKTURA.md` |
| `-Build`, `-Test` | výzva k doplnění | pravidlo lokálního ověřování |
| `-Koncept` | `koncept` | zdroj pravdy o obsahu — složka, nebo jediný soubor |
| `-Architektura` | `ARCHITEKTURA.md` | zdroj pravdy o architektuře — soubor, nebo složka |
| `-VetevVyvoj`, `-VetevVydani` | `dev`, `main` | pravidla větví |
| `-Update` | – | přegeneruje jen procesní soubory |
| `-Force` | – | přepíše i ručně změněné generované soubory |

## Co instalátor zapisuje

**Generované** (`v0.14.3/generovane/`, při `-Update` se přepisují):

```
AGENTS.md                ← projektová část za značkou RBAD:PROJEKTOVA-CAST se zachovává
dev/README.md
dev/zadani/README.md     ← seznam tasků za značkou RBAD:PROJEKTOVA-CAST se zachovává
tools/new-sprint.ps1
tools/close-sprint.ps1
tools/check-dev.ps1
tools/new-citace.ps1
tools/claim-role.ps1
dev/revize/README.md
```

**Seed** (`v0.14.3/seed/`, jen při instalaci, nikdy se nepřepisují):

```
CLAUDE.md  BACKLOG.md  BUGS.md  CHANGELOG.md  ARCHITEKTURA.md
dev/SPRINTY.md  dev/OTEVRENE.md  dev/agent-architekt.md  dev/agent-vyvojar.md
dev/zadani/FRONTA.md  dev/sprinty/
<koncept>/README.md  <koncept>/01-cile.md  <koncept>/otevrene-otazky.md  <koncept>/citace-autora.md
```

**Manifest** `dev/.rbad.json` — verze RBAD, použité hodnoty a otisky generovaných souborů.
Podle otisků `-Update` pozná, že byl soubor v projektu ručně změněn, a takový soubor **nepřepíše**;
vypíše varování. Změnu pak přenes do RBAD a spusť `-Update` znovu.


### Co přežije aktualizaci

```mermaid
flowchart TB
    subgraph rbad["RBAD — vX.Y.Z/"]
        GEN["generovane/<br/><i>šablony procesu</i>"]
        SEED["seed/<br/><i>výchozí obsah projektu</i>"]
    end

    INST["install.ps1"]

    subgraph projekt["projekt"]
        PG["generované soubory<br/>AGENTS.md, dev/README.md, tools/*.ps1"]
        PH["seed s řízenou hlavičkou<br/>BACKLOG.md, BUGS.md, FRONTA.md, CHANGELOG.md"]
        PD["projektová data<br/>koncept/, src/, sprinty, zadání"]
        MAN[("dev/.rbad.json<br/>verze + otisky")]
    end

    GEN --> INST
    SEED --> INST
    INST -->|"install: vytvoří<br/>-Update: přepíše"| PG
    INST -->|"install: vytvoří<br/>-Update: jen hlavičku"| PH
    INST -->|"install: vytvoří<br/>-Update: nesahá"| PD
    INST --> MAN
    MAN -.->|"otisky: poznají ruční změnu<br/>a zastaví přepsání"| INST
```

Klíč je **značka `RBAD:PROJEKTOVA-CAST`**: co je pod ní, patří projektu a `-Update` se toho
nedotkne. Nad ní je procesní text, který RBAD vlastní a rozesílá. Ruční změnu nad značkou
pozná podle otisků v manifestu a aktualizaci **zastaví**, místo aby ji přepsal.

## Jak RBAD udržovat

1. Zlepšení se objeví při práci v konkrétním projektu.
2. Uprav odpovídající soubor v `generovane/` nebo `seed/` **rozpracované verze tady**, ne v projektu.
3. Zvyš `$RBADVerze` v `install.ps1` téže verze a přidej řádek do [CHANGELOG.md](CHANGELOG.md).
4. Spusť `-Update` nad projekty, kterých se to týká.

Co je projektově specifické, patří do zástupných symbolů `{{…}}`, ne natvrdo do šablony.
Herní, doménová a obsahová specifika do RBAD nepatří vůbec.

## Co v RBAD vědomě není

- **Role auditora procesu.** V platformeru existovala třetí session, která hlídala pravidla zevnitř
  projektu. Tady tu práci dělá RBAD sám: proces se ladí bokem a instaluje, ne upravuje v běhu.
- **Nástroje závislé na technologii** (release, instalátor, build assetů) — ty patří projektu.
- **Obsah** — cíle, kritéria a rozhodnutí si každý projekt píše sám do `<koncept>/`.
