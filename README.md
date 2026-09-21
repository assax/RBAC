# RBAD vývojového flow

Referenční podoba procesu, kterým se v těchto projektech vyvíjí s více agenty. Vypreparováno
z `game-2d-platformer` (2026-09-21). Tady se flow **udržuje**; do projektů se **instaluje**.

## Co to je

Dvě session nad jedním pracovním stromem, každá s jasně vymezeným vlastnictvím souborů:

| Volací znak | Vlastní | Nesahá na |
|---|---|---|
| **ARCH** — architekt | zdroje pravdy o obsahu, zadání `Z-NNN`, `README.md` | kód |
| **DEV** — vyvojar | `src/`, `tests/`, sprinty, `CHANGES.md`, `BUGS.md`, `CHANGELOG.md`, `ARCHITEKTURA.md` | zdroje pravdy o obsahu |

K tomu **REV** — revizor: jednorázová nezávislá kontrola na vyžádání. Vlastní jen `dev/revize/**`, nic
neopravuje a **musí ji dělat jiný model v čerstvé session, ideálně od jiného dodavatele** — jinak
jen potvrdí vlastní předpoklady. Vlastní revize RBAD jsou v `revize/`.

Kolem toho: sebestačná zadání, krátký pracovní cyklus, sprinty se záznamem a archivem, protokol
zápisu proti přepisování mezi session, režim CHANGES/BUGS a pravidla vydání.

**Procesní soubory nemá v projektu nikdo jako vlastníka.** Obě role je čtou, ani jedna do nich
nepíše. Když pravidlo vadí, opraví se tady a do projektů se vrátí přegenerováním — proto
zlepšení nedriftují po projektech.

## Použití

Nový projekt:

```powershell
C:\MyWork\_project
ole-based-agent-development\install.ps1 -Target C:\MyWork\_project\novy-projekt `
  -Popis 'Jedna až tři věty o tom, co projekt je.' `
  -Stack 'C# / .NET 9' -Build 'dotnet build' -Test 'dotnet test'
```

Existující projekt po zlepšení RBAD:

```powershell
C:\MyWork\_project
ole-based-agent-development\install.ps1 -Target C:\MyWork\_project\novy-projekt -Update
```

Nanečisto (nic nezapíše):

```powershell
C:\MyWork\_project
ole-based-agent-development\install.ps1 -Target C:\MyWork\_project\novy-projekt -WhatIf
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

**Generované** (`generovane/`, při `-Update` se přepisují):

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

**Seed** (`seed/`, jen při instalaci, nikdy se nepřepisují):

```
CLAUDE.md  CHANGES.md  BUGS.md  CHANGELOG.md  ARCHITEKTURA.md
dev/SPRINTY.md  dev/OTEVRENE.md  dev/agent-architekt.md  dev/agent-vyvojar.md
dev/zadani/FRONTA.md  dev/sprinty/
<koncept>/README.md  <koncept>/01-cile.md  <koncept>/otevrene-otazky.md  <koncept>/citace-autora.md
```

**Manifest** `dev/.rbad.json` — verze RBAD, použité hodnoty a otisky generovaných souborů.
Podle otisků `-Update` pozná, že byl soubor v projektu ručně změněn, a takový soubor **nepřepíše**;
vypíše varování. Změnu pak přenes do RBAD a spusť `-Update` znovu.

## Jak RBAD udržovat

1. Zlepšení se objeví při práci v konkrétním projektu.
2. Uprav odpovídající soubor v `generovane/` nebo `seed/` **tady**, ne v projektu.
3. Zvyš `$RBADVerze` v `install.ps1` a přidej řádek do [VERZE.md](VERZE.md).
4. Spusť `-Update` nad projekty, kterých se to týká.

Co je projektově specifické, patří do zástupných symbolů `{{…}}`, ne natvrdo do šablony.
Herní, doménová a obsahová specifika do RBAD nepatří vůbec.

## Co v RBAD vědomě není

- **Role auditora procesu.** V platformeru existovala třetí session, která hlídala pravidla zevnitř
  projektu. Tady tu práci dělá RBAD sám: proces se ladí bokem a instaluje, ne upravuje v běhu.
- **Nástroje závislé na technologii** (release, instalátor, build assetů) — ty patří projektu.
- **Obsah** — cíle, kritéria a rozhodnutí si každý projekt píše sám do `<koncept>/`.
