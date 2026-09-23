# RBAD vývojového flow

Referenční podoba procesu, kterým se v těchto projektech vyvíjí s agenty. Vypreparováno
z `game-2d-platformer` (2026-09-21). Tady se flow **udržuje**; do projektů se **instaluje**.

## Kudy dál

| Chci vědět | Kde |
|---|---|
| **jak to celé funguje** — souvislý výklad pro lidi | [docs/jak-to-funguje.md](docs/jak-to-funguje.md) |
| **průběh vývoje v diagramu** — od vstupu po vydání | [docs/prubeh-vyvoje.puml](docs/prubeh-vyvoje.puml) |
| kanonická pravidla, kterými se řídí agent | [v1.0.0/generovane/AGENTS.md](v1.0.0/generovane/AGENTS.md) |
| jak RBAD nainstalovat do projektu | § *Použití* níž |
| jak pracovat na RBAD samotném | [AGENTS.md](AGENTS.md) |
| co se měnilo a co se plánuje | [CHANGELOG.md](CHANGELOG.md), [BACKLOG.md](BACKLOG.md) |

Tenhle README je o **instalaci a údržbě RBAD**. Chceš-li pochopit proces, začni prvním řádkem
tabulky; kanonická pravidla jsou ve třetím a při rozporu platí ona.

## Co to je

**ARCH je mozek, DEV jsou svaly.** Nad projektem běží jediná stálá session — architekt — a pro každý
sprint spouští čerstvého subagenta, který práci provede a skončí.

| Kdo | Co je | Dělá |
|---|---|---|
| **autor** | člověk | dává obsah a rozhoduje (~90 %) |
| **ARCH** | stálá session, nejsilnější model | formu: citace, požadavky, chyby, rozbor, koncept, architektura, zadání, sprinty, převzetí; kriticky se doptává |
| **DEV** | subagent `rbad-dev`, slabší kódovací model, čistý kontext na sprint | kód, testy, commity, uzavření sprintu; co neví, eskaluje |
| **REV** | subagent `rbad-rev`, jiný model než ARCH | nezávislou revizi; nic neopravuje |

Kolem toho: vstup vždy skončí zadáním `Z-NNN`, sprint má jeden cíl, zadání se před GO kontroluje,
ARCH pracuje s vědomím, že mu kontext jednou skončí, a **co roste s časem, je složka malých
souborů** — požadavky, chyby i citace. Deterministické kroky dělají skripty.

## Použití

Nový projekt:

```powershell
.\v1.0.0\install.ps1 -Target C:\MyWork\_project\novy-projekt `
  -Popis 'Jedna až tři věty o tom, co projekt je.' `
  -Stack 'C# / .NET 9' -Build 'dotnet build' -Test 'dotnet test'
```

Existující projekt po zlepšení RBAD, včetně migrace z 0.x:

```powershell
.\v1.0.0\install.ps1 -Target C:\MyWork\_project\novy-projekt -Update
```

Nanečisto (nic nezapíše):

```powershell
.\v1.0.0\install.ps1 -Target C:\MyWork\_project\novy-projekt -Update -WhatIf
```

### Parametry

| Parametr | Výchozí | Do čeho se propíše |
|---|---|---|
| `-Target` | povinný | cílová složka projektu |
| `-Projekt` | název cílové složky | nadpisy, `CHANGELOG.md` |
| `-Popis` | výzva k doplnění | úvod `AGENTS.md` |
| `-Stack` | výzva k doplnění | `AGENTS.md`, `ARCHITEKTURA.md` |
| `-Build`, `-Test` | výzva k doplnění | pravidlo lokálního ověřování, definice subagenta |
| `-Koncept` | `koncept` | zdroj pravdy o obsahu — složka, nebo jediný soubor |
| `-Architektura` | `ARCHITEKTURA.md` | zdroj pravdy o architektuře — soubor, nebo složka |
| `-Citace`, `-Otazky` | `koncept/citace`, `koncept/otevrene-otazky.md` | složka citací, soubor otázek; `vypnuto` je nezaloží |
| `-DevModel`, `-DevEffort` | `sonnet`, `medium` | `.claude/agents/rbad-dev.md` |
| `-RevModel`, `-RevEffort` | `fable`, `high` | `.claude/agents/rbad-rev.md` |
| `-VetevVyvoj`, `-VetevVydani` | `dev`, `main` | pravidla větví |
| `-Update` | – | přegeneruje procesní soubory a provede migraci |
| `-Force` | – | přepíše i ručně změněné generované soubory |

## Co instalátor zapisuje

**Generované** (`v1.0.0/generovane/`, při `-Update` se přepisují):

```
AGENTS.md                      ← projektová část za značkou RBAD:PROJEKTOVA-CAST se zachovává
dev/README.md  dev/revize/README.md  dev/pozadavky/README.md  dev/chyby/README.md
dev/zadani/README.md           ← registr za značkou se zachovává
.claude/agents/rbad-dev.md  .claude/agents/rbad-rev.md
tools/rbad-lib.ps1  new-citace  new-polozka  set-stav  sync-zadani  new-sprint  close-sprint
      set-mereni  vydani  check-dev  check-vlastnictvi  install-hooks
```

**Seed** (`v1.0.0/seed/`, jen při instalaci; hlavičky `CHANGELOG.md` a `FRONTA.md` řídí RBAD):

```
CLAUDE.md  README.md  CHANGELOG.md  ARCHITEKTURA.md  .gitattributes
dev/agent-architekt.md  dev/SPRINTY.md  dev/zadani/FRONTA.md  dev/sprinty/  dev/revize/
dev/pozadavky/<stav>/  dev/chyby/<stav>/  dev/changelog/nevydano/
<koncept>/README.md  <koncept>/01-cile.md  <koncept>/otevrene-otazky.md  <citace>/INDEX.md
```

**Manifest** `dev/.rbad.json` — verze RBAD, použité hodnoty a otisky generovaných souborů.
Podle otisků `-Update` pozná ručně změněný soubor a **nepřepíše** ho; vypíše varování. Změnu pak
přenes do RBAD a spusť `-Update` znovu.

### Migrace z 0.x na 1.0.0

`-Update` z `v1.0.0` rozseká `BACKLOG.md`, `BUGS.md` a `citace-autora.md` na soubory
`P-NNN`, `B-NNN` a `C-NNN` **se zachovanými čísly**; stav položky určí podle původního textu.
Všechno běží v jedné transakci. Migrace odmítne soubory s necommitnutými změnami a projekt mimo
git (bez `-Force`), protože záloha stavu před migrací je git. Na konci vypíše commit, ve kterém
jsou původní soubory naposledy. Ověřeno na klonu symbolonu: 94 požadavků, 19 chyb, 18 citací.

## Jak RBAD udržovat

1. Zlepšení se objeví při práci v konkrétním projektu.
2. Uprav odpovídající soubor v `generovane/` nebo `seed/` **rozpracované verze tady**, ne v projektu.
3. Přidej řádek do [CHANGELOG.md](CHANGELOG.md); testy `tests/run.ps1` musí zůstat zelené.
4. Spusť `-Update` nad projekty, kterých se to týká.

Co je projektově specifické, patří do zástupných symbolů `{{…}}`, ne natvrdo do šablony.
Herní, doménová a obsahová specifika do RBAD nepatří vůbec.

## Co v RBAD vědomě není

- **Víc současných zapisovatelů kódu.** Jeden subagent na sprint; paralelní práce by potřebovala
  izolované worktrees a integraci.
- **Nástroje závislé na technologii** (release, instalátor, build assetů) — ty patří projektu.
- **Obsah** — cíle, kritéria a rozhodnutí si každý projekt píše sám do `<koncept>/`.
