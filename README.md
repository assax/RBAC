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
| **ARCH** | stálá session, nejsilnější model | formu: citace, evidence, rozbor, koncept, architektura, zadání, sprinty, zařazení nálezů revize, převzetí; kriticky se doptává |
| **DEV** | subagent `rbad-dev`, slabší kódovací model, čistý kontext na sprint | kód, testy, commity, odevzdání sprintu; co neví, eskaluje |
| **REV** | Codex, pracant jiného dodavatele, nebo subagent `rbad-rev` s jiným modelem než DEV | nezávislou revizi po každém sprintu s kódem; nic neopravuje |

Kolem toho: vstup vždy skončí zadáním `Z-RL-NNN`, sprint je dávka zadání (dílčí ověření po každém,
plné jednou na konci), zadání se před GO kontroluje, sprint s kódem projde před uzavřením revizí,
ARCH pracuje s vědomím, že mu kontext jednou skončí, a **co roste s časem, je složka malých
souborů** — evidence `REQ`, `BUG`, `GAP`, `SPEC` i citace. Deterministické kroky dělají skripty.

Na projektu může pracovat **víc autorů**, každý se svým ARCH ve svém klonu a na své větvi. Každé
nové číslo nese prefix autora (`Z-RL-031`, `REQ-RL-00083`, sprint `RL-012`), takže se čísla klonů
nepotkají; starší čísla bez prefixu platí dál.

## Použití

Nový projekt (`-Prefix` je prefix autora, 2–4 velká písmena):

```powershell
.\v1.0.0\install.ps1 -Target C:\MyWork\_project\novy-projekt -Prefix RL `
  -Popis 'Jedna až tři věty o tom, co projekt je.' `
  -Stack 'C# / .NET 9' -Build 'dotnet build' -Test 'dotnet test'
```

Existující projekt po zlepšení RBAD, včetně migrace z 0.x (`-Prefix` jen v klonu, který ještě nemá
identitu autora `dev/.rbad.local.json`):

```powershell
.\v1.0.0\install.ps1 -Target C:\MyWork\_project\novy-projekt -Update -Prefix RL
```

Další autor ve svém klonu existujícího projektu (zapíše jen identitu, řádek v `autori`, svůj stav
ARCH, svou frontu a hook; generované soubory nepřepisuje):

```powershell
.\v1.0.0\install.ps1 -Target C:\MyWork\_project\novy-projekt -Autor -Prefix KK -Vetev feature/kk
```

Nanečisto (nic nezapíše):

```powershell
.\v1.0.0\install.ps1 -Target C:\MyWork\_project\novy-projekt -Update -WhatIf
```

### Parametry

| Parametr | Výchozí | Do čeho se propíše |
|---|---|---|
| `-Target` | povinný | cílová složka projektu |
| `-Prefix` | povinný v klonu bez identity | prefix autora (2–4 velká písmena A-Z): identita `dev/.rbad.local.json`, řádek v `autori` manifestu, soubory `dev/agent-architekt-<PREFIX>.md` a `dev/zadani/FRONTA-<PREFIX>.md` |
| `-Vetev` | `-VetevVyvoj` | pracovní větev autora v identitě klonu; z ní pushuje uzávěrky |
| `-Autor` | – | přidá dalšího autora do existujícího projektu; s `-Update` nejde |
| `-Projekt` | název cílové složky | nadpisy, `CHANGELOG.md` |
| `-Popis` | výzva k doplnění | úvod `AGENTS.md` |
| `-Stack` | výzva k doplnění | `AGENTS.md`, `ARCHITEKTURA.md` |
| `-Build`, `-Test` | výzva k doplnění | pravidlo lokálního ověřování, definice subagenta |
| `-TestDilci` | výzva k doplnění | vzor příkazu dílčího ověření dotčené části (po každém zadání) |
| `-TestPlny` | hodnota `-Test` | příkaz plného ověření (jednou na konci sprintu) |
| `-SprintMax`, `-KolOprav` | `5`, `3` | strop zadání ve sprintu; strop neúspěšných běhů plného ověření |
| `-Koncept` | `koncept` | zdroj pravdy o obsahu — složka, nebo jediný soubor |
| `-Architektura` | `ARCHITEKTURA.md` | zdroj pravdy o architektuře — soubor, nebo složka |
| `-Citace` | `koncept/citace` | složka citací; `vypnuto` ji nezaloží a schválení se pak zapisuje doslovným výrokem (`set-stav.ps1 -Vyrok`) místo `-Citace` |
| `-Otazky` | – | **zaniklo v 1.0.0**: otázky jsou záznamy `GAP` a `Qn` u textu; instalátor parametr přijme, ohlásí a nic s ním neudělá |
| `-DevModel`, `-DevEffort` | `sonnet`, `medium` | `.claude/agents/rbad-dev.md` |
| `-RevModel`, `-RevEffort` | `fable`, `high` | `.claude/agents/rbad-rev.md`; `-RevModel` shodný s `-DevModel` instalátor odmítne (obejít jde `-Force`) |
| `-RevCesty` | `codex,susceptor,subagent` | cesty k revizorovi v pořadí, ve kterém je ARCH zkouší; `codex` a `susceptor` posílají kód jinému dodavateli, projekt, jehož kód ven nesmí, má jen `subagent` |
| `-VetevVyvoj`, `-VetevVydani` | `dev`, `main` | pravidla větví |
| `-Update` | – | přegeneruje procesní soubory a provede migraci |
| `-Force` | – | přepíše i ručně změněné generované soubory |

## Co instalátor zapisuje

**Generované** (`v1.0.0/generovane/`, při `-Update` se přepisují):

```
AGENTS.md                      ← projektová část za značkou RBAD:PROJEKTOVA-CAST se zachovává
dev/README.md  dev/revize/README.md  dev/evidence/README.md  dev/evidence/sablony/{req,bug,gap,spec}.md
dev/zadani/README.md           ← registr za značkou se zachovává
.claude/agents/rbad-dev.md  .claude/agents/rbad-rev.md
tools/rbad-lib.ps1  new-citace  new-zaznam  set-stav  get-otazky  sync-zadani  sync-prehledy
      new-sprint  set-zadani  close-sprint  new-revize  set-mereni  vydani  check-dev
      check-vlastnictvi  install-hooks
```

**Seed** (`v1.0.0/seed/`, jen při instalaci; hlavičky `CHANGELOG.md` a `FRONTA-<PREFIX>.md` řídí
RBAD; stav ARCH a fronta vzniknou pod prefixem autora):

```
CLAUDE.md  README.md  CHANGELOG.md  ARCHITEKTURA.md  .gitattributes
dev/agent-architekt-<PREFIX>.md  dev/zadani/FRONTA-<PREFIX>.md
dev/SPRINTY.md  dev/sprinty/  dev/revize/
dev/evidence/{req,bug,gap,spec}/<stav>/  dev/changelog/nevydano/
<koncept>/README.md  <koncept>/01-cile.md  <citace>/INDEX.md
```

Instalátor navíc hlídá `dev/revize/.gitignore` s řádkem `prace/`: pracovní data revizí nepatří do gitu.
Soubor není generovaný, projekt si do něj smí připsat vlastní pravidla.

Do `.gitignore` projektu přidá `dev/.rbad.local.json`: identita autora patří klonu, ne gitu.
Účinek ověří `git check-ignore`; identitu, kterou git sleduje nebo neignoruje, instalátor odmítne
s návodem. Do `.gitattributes` doplní `merge=union` pro odvozené přehledy (i do existujícího
souboru, cizí řádky nechá).

**Manifest** `dev/.rbad.json` — verze RBAD, použité hodnoty, autoři (`autori`: prefix a příznak
vlastníka) a otisky generovaných souborů.
Podle otisků `-Update` pozná ručně změněný soubor a **nepřepíše** ho; vypíše varování. Změnu pak
přenes do RBAD a spusť `-Update` znovu. Manifest si pamatuje i **dřívější otisky** (`predchozi`):
soubor vrácený na podobu z dřívější verze RBAD (typicky obnovený z gitu) není ruční úprava
a přepíše se bez `-Force`.

### Převod existujícího projektu — řez, ne fúze

Projekt, který už jede podle vlastního, ručně vedeného procesu (vlastní `AGENTS.md`, `CHANGES.md`,
`BUGS.md`, sprinty), se na RBAD **nepřevádí položku po položce**. Starý proces se ukončí a nový začne
čistě; převezme se jen to, co je znalost o produktu (BACKLOG 42, ověřeno na susceptoru).

1. **Bod řezu.** Commit a tag na posledním stavu starého procesu. Stará evidence a záznamy zůstanou
   jen v historii gitu. Pracuj na samostatné větvi (nebo v `git worktree`), ať původní zůstane netknutý.
2. **Smazat starý proces** přes `git rm`: ručně psaný `AGENTS.md`, evidence (`CHANGES.md`, `BUGS.md`,
   `BACKLOG.md`), celé `dev/`. Originál `AGENTS.md` si nech mimo repo jako podklad pro krok 4.
3. **Čistá instalace** — běžná, bez `-Force`; kolize už nejsou. Existující dokumenty zapoj parametry:
   koncept v jednom souboru `-Koncept CONCEPT.md`, architektura popsaná v README `-Architektura README.md`
   a citace mimo koncept `-Citace dev/citace`. Otevřené otázky ze starého procesu založ jako `GAP`
   (`tools/new-zaznam.ps1 -Druh gap`).
4. **Převzít znalost o produktu — to dělá model nebo člověk, ne skript.** Z původních pravidel do
   *Zásad projektu* jen to, co platí o produktu (jak se zkouší, co se nesmí, architektonické hranice,
   nástroje vydání); procesní oddíly vypustit celé. Kolize, které řez nevyřeší (vlastní skript vydání ×
   úlomky změn), založit jako první požadavek nového procesu.
5. **Dočistit:** do `CHANGELOG.md` vložit hlavičku RBAD se značkou nad historii verzí, opravit odkazy
   na smazané soubory, do *Zásad projektu* jednou větou, kam míří stará čísla (`CHANGES 17`, `B008`)
   v kódu a changelogu. `tools/check-dev.ps1`, `tools/install-hooks.ps1` a jeden commit.

Nový projekt s **existujícími dokumenty** (koncept, poznámky) se založí běžnou instalací; dokumenty
lze předem odložit do `koncept/podklady/` — složka jen s podsložkami se bere jako koncept, který si
RBAD zakládá (BACKLOG 43). Obsah se pak rozdělí do souborů konceptu ručně.

### Migrace z 0.x a z rozpracované 1.0.0 na 1.0.0

`-Update` z `v1.0.0` převede evidenci do `dev/evidence/` **se zachovanými čísly** doplněnými na pět
číslic; původní číslo zůstane v poli **Původní ID** a nástroje ho přeloží (`set-stav.ps1 -Id P-083`).
Převedené záznamy a citace mají starý tvar čísla bez prefixu a nic se nepřečísluje; `-Prefix`
přejmenuje jen `dev/agent-architekt.md` a `dev/zadani/FRONTA.md` na soubory autora. Nová čísla už
prefix nesou. Převedená čísla zapíše manifest do pole `prevedena`; `check-dev.ps1` i hook je berou
za stará hned. Jinak je starý jen záznam z commitu. Otevřený sprint bez Výchozího commitu
a Průběhu zadání `-Update` odmítne: dokonči ho starými nástroji.

| Odkud | Co | Kam |
|---|---|---|
| 0.14.x | `BACKLOG.md` / `CHANGES.md`, `BUGS.md`, `citace-autora.md` | `REQ-000NN`, `BUG-000NN`, `C-NNN` |
| rozpracovaná 1.0.0 | `dev/pozadavky/<stav>/P-NNN-*.md`, `dev/chyby/<stav>/B-NNN-*.md` | `dev/evidence/req/<stav>/REQ-00NNN-*.md`, `dev/evidence/bug/<stav>/BUG-00NNN-*.md` |
| obojí | soubor otevřených otázek (dřív `-Otazky`), tabulka i číslovaný seznam | `dev/evidence/gap/<stav>/GAP-000NN-*.md` |
| obojí | `obecne.md` a text registru mimo položky | `dev/evidence/<druh>/obecne.md` beze změny textu |

- **Stav** záznamu určí podle původního textu nebo složky. Text záznamu se nemění, přibudou jen pole
  hlavičky. Otázky `N.M` zůstanou jako text. Odkazy v zadáních, changelogu a commitech se nepřepisují,
  kromě pole **Zdroj** u zadání `čeká`, `v práci` a `blokováno`.
- **Migrace odmítne** soubory s necommitnutými změnami a projekt mimo git (bez `-Force`), protože záloha
  stavu před migrací je git. Odmítne i **otevřený sprint** (`dev/sprint-*.md`): dokonči ho starými
  nástroji a spusť `-Update` znovu.
- Soubory přesouvá jen v pracovním stromu, **bez `git mv`** a beze změny indexu; celé běží v jedné
  transakci a selhání vrátí strom do stavu před spuštěním. Přejmenování git pozná při commitu.
  Na konci vypíše commit, ve kterém jsou původní soubory naposledy, a doporučený commit.
- Soubor otázek, který neodpovídá ani tabulce, ani číslovanému seznamu, nechá na místě a ohlásí;
  manifest si ho pamatuje pod klíčem `OTAZKY_NEPREVEDENO` a `check-dev.ps1` varuje, dokud soubor existuje.

Ověřeno na klonu symbolonu (převod z 0.14.x na první podobu 1.0.0): 94 požadavků, 19 chyb, 18 citací.
Co po migraci udělat, je v [CHANGELOG.md](CHANGELOG.md) § *Nevydáno* › *Migrace*.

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
