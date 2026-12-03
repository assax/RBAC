# Zadání: invarianty kódu – `check-kod.ps1` a slot `-Lint`

| | |
|---|---|
| **Pro** | session RBAD (rozpracovaná verze `v1.0.0/`) |
| **Zdroj** | [napady-z-harness-engineeringu.md](napady-z-harness-engineeringu.md) bod 2; podnět autora 2026-10-07 |
| **Rozhodl** | autor (rozsah a chování), technické detaily session RBAD |
| **Revize** | 1 |

## Cíl

RBAD mechanicky vynucuje invarianty **kódu**, ne jen složky `dev/`: generovaný skript
`tools/check-kod.ps1` čte tabulku invariantů z architektonického souboru projektu a selže, když
kód tabulce neodpovídá; subagent `rbad-dev` ho pouští po každém zadání spolu s volitelným
projektovým lintem (`-Lint`).

## Proč

RBAD má deterministické kontroly jen nad procesem (`check-dev`, `check-vlastnictvi`). Nad kódem
nic, a nic ani neříká projektu, že má něco mít. Důsledek v Symbolonu: `App.svelte` má 6 459 řádků
a oba nálezy P1 z revize R-001 bydlí v něm; směr závislostí renderer → main nikdo nehlídá. Článek
o harness engineeringu: zásadní pravidlo nemá existovat jen jako odstavec, jednou zakódované
pravidlo platí pro každou další změnu. Invarianty se **deklarují jako data** v tabulce, kterou
píše ARCH; projekt tak „stvoří architekturu na míru“ vyplněním řádků, ne programováním.

## Konkrétní hodnoty

### 1. Tabulka invariantů v `ARCHITEKTURA.md`

Seed `v1.0.0/seed/ARCHITEKTURA.md` dostane novou sekci (za *Trvalá rozhodnutí*):

```markdown
## Invarianty

Pravidla, která hlídá `tools/check-kod.ps1` po každém zadání. Prázdný sloupec *Čím* znamená,
že pravidlo stojí jen na textu – to je dluh, ne stav.

| # | Pravidlo | Cesty | Hodnota | Čím |
|---|---|---|---|---|
| 1 | max-radku | `src/**/*.ts`, `src/**/*.svelte` | 1500 | check-kod |
| 2 | zakazany-import | `src/renderer/**` | `from '../main` | check-kod |
| 3 | zakazany-vzor | `src/**` | `dialog.showMessageBox` | check-kod |
| 4 | cesty-existuji | tento soubor | – | check-kod |
```

Řádky v seedu jsou **ukázka s komentářem „uprav podle projektu“**; instalátor je nemění.
Při `-Update` se sekce nepřepisuje (je to projektová část, ne generovaná).

### 2. Druhy pravidel, které `check-kod.ps1` umí

| Druh | Význam | Hodnota |
|---|---|---|
| `max-radku` | žádný soubor odpovídající *Cesty* nemá víc řádků než *Hodnota* | celé číslo |
| `max-kb` | totéž pro velikost | celé číslo (kB) |
| `zakazany-vzor` | žádný soubor odpovídající *Cesty* neobsahuje regulární výraz *Hodnota* | regex (.NET) |
| `zakazany-import` | jako `zakazany-vzor`, ale hláška mluví o směru závislostí | regex |
| `povinny-vzor` | každý soubor odpovídající *Cesty* obsahuje *Hodnota* | regex |
| `ma-test` | ke každému souboru `X.ext` pod *Cesty* existuje soubor podle šablony *Hodnota* | např. `tests/{name}.test.mjs` |
| `cesty-existuji` | všechny cesty v backtickách v souboru *Cesty* existují v repu | – |

Víc druhů se v tomhle zadání nedělá. *Cesty* jsou globy oddělené čárkou, relativní ke kořeni
projektu; `**` přes podsložky. Výjimky: volitelný šestý sloupec *Výjimky* (globy), které se
z kontroly vynechají.

### 3. Skript `tools/check-kod.ps1`

- Generovaný z RBAD (`v1.0.0/generovane/tools/`), hlavička jako ostatní, používá `rbad-lib.ps1`.
- Parametry: `-Architektura <cesta>` (výchozí z manifestu `dev/.rbad.json`, tedy hodnota
  `-Architektura` instalátoru), `-Jen <#,#>` (jen vybrané řádky), `-Strict` (varování = chyba).
- Nic nezapisuje. Končí kódem 1 při porušení, 0 jinak. Chybí-li sekce *Invarianty* nebo je
  tabulka prázdná, skončí 0 s varováním „žádné invarianty“ (projekt bez tabulky není chyba,
  ale musí to být vidět).
- **Hláška mluví k agentovi.** Každé porušení na jednom řádku: číslo pravidla, soubor, naměřená
  hodnota, limit a **co udělat**, například:
  `[2] src/renderer/src/App.svelte:6459 radku > 1500 – rozdel soubor; pravidlo max-radku, ARCHITEKTURA.md § Invarianty #1`.
  Shrnutí na konci: kolik pravidel, kolik souborů, kolik porušení.
- Čte jen soubory sledované gitem (`git ls-files`), aby nenarazil na `node_modules`, `out/`, `dist/`.
- Výkon: Symbolon má ~90 000 řádků ve `src/`; celý běh do 10 s.

### 4. Slot `-Lint` a cyklus subagenta

- Instalátor dostane parametr `-Lint <příkaz>` (nepovinný, propíše se do `AGENTS.md` § *Stavba
  a ověřování* a do `rbad-dev.md`). Bez něj se krok lint vynechá.
- Cyklus zadání v `rbad-dev.md` a v `AGENTS.md` § *Sprint*: **kód → build → test → `check-kod.ps1`
  → lint (je-li) → dílčí ověření → commit → `set-zadani.ps1`**. Selhání `check-kod` nebo lintu je
  regrese jako každá jiná: subagent ji opraví před commitem; nejde-li opravit v mezích zadání
  (pravidlo je špatně, nebo by oprava měnila rozsah), **eskaluje** s výpisem hlášky.
- `set-zadani.ps1 -Overeni` dál nese jen dílčí ověření; výsledek `check-kod` se nezapisuje zvlášť
  (buď prošel, nebo zadání není hotové).

### 5. Pravidlo pro ARCH

Do `AGENTS.md` (generovaná část, § *Deterministickou práci dělá skript*) jedna věta:
*Připomínka, která se při převzetí opakuje potřetí, se stává řádkem v tabulce Invarianty, ne další
větou v zadání.* A do tabulky nástrojů řádek `check-kod.ps1 | DEV po každém zadání, ARCH při převzetí | invarianty kódu podle ARCHITEKTURA.md`.

### 6. Dokumentace a testy

- `docs/jak-to-funguje.md`: odstavec v *Co hlídají nástroje* a řádek v tabulce nástrojů.
- `README.md` RBAD: parametr `-Lint` v tabulce parametrů.
- `CHANGELOG.md` § Nevydáno, *Přidáno*.
- Testy: nová sada `tests/test-kod.ps1` (zařadit do `run.ps1`), nejméně tyto scénáře nad dočasným
  projektem:
  1. soubor nad limitem řádků → kód 1, hláška obsahuje cestu, počet, limit a „rozděl“,
  2. zakázaný import nalezen → kód 1,
  3. `ma-test` bez testu → kód 1; s testem → 0,
  4. `cesty-existuji` s neexistující cestou v backtickách → kód 1,
  5. výjimka ve sloupci *Výjimky* porušení vynechá,
  6. chybějící sekce *Invarianty* → kód 0 s varováním, `-Strict` → 1,
  7. soubory mimo `git ls-files` se nekontrolují,
  8. `-Update` nad projektem s vyplněnou tabulkou ji nepřepíše.
- Lint textů RBAD nad novým skriptem (BOM, azbuka, řídicí znaky) projde.

## Podklady

- `v1.0.0/generovane/tools/check-dev.ps1` – vzor stavby kontrolního skriptu (parametry, `-Strict`,
  sběr chyb a varování, návratový kód).
- `v1.0.0/generovane/tools/rbad-lib.ps1` – čtení manifestu, bezpečný zápis (tady jen čtení).
- `v1.0.0/generovane/.claude/agents/rbad-dev.md` § *Jak pracuješ* – cyklus zadání.
- `v1.0.0/install.ps1` – kde přibývají parametry (`-TestDilci`, `-TestPlny` jsou vzor) a jak se
  propisují do zástupných symbolů.
- `tests/test-konzistence.ps1` – vzor testovací sady nad dočasným projektem.
- Ověření na skutečném repu: klon Symbolonu (`C:\MyWork\_project\symbolon`), tabulka ze sekce 1
  s hodnotou 1500 musí ohlásit `src/renderer/src/App.svelte` a skončit kódem 1; s hodnotou 7000 projde.

## Hotovo, když

- [ ] `check-kod.ps1` existuje v `v1.0.0/generovane/tools/`, umí sedm druhů pravidel ze sekce 2
      a nad klonem Symbolonu s ukázkovou tabulkou skončí kódem 1 s hláškou na `App.svelte`.
- [ ] Hláška každého porušení obsahuje soubor, naměřenou hodnotu, limit a pokyn, co udělat.
- [ ] Seed `ARCHITEKTURA.md` má sekci *Invarianty* s ukázkovými řádky; `-Update` ji nepřepíše.
- [ ] Instalátor přijme `-Lint`; `rbad-dev.md` a `AGENTS.md` mají nový cyklus zadání a pravidlo pro ARCH.
- [ ] `tests/test-kod.ps1` s osmi scénáři je v `run.ps1` a celá sada RBAD je zelená
      (kromě už známého selhání souběhu A01, které tohle zadání neřeší).
- [ ] `jak-to-funguje.md`, `README.md` a `CHANGELOG.md` aktualizované.

## Mimo rozsah

- Skutečný graf závislostí, parsování jazyka, typová pravidla – to je projektový lint přes `-Lint`.
- Automatická oprava porušení (skript nic nemění).
- Údržbový běh REV (bod 4 nápadů) a tabulka pravidlo → vynucení v `AGENTS.md` (bod 11).
- Oprava souběhu A01 (`test-role-soubeh.ps1`) – samostatná položka.
- Migrace Symbolonu na 1.0.0 a vyplnění jeho tabulky invariantů – udělá ARCH Symbolonu po migraci.
