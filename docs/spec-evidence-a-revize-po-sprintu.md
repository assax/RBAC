# SPEC — evidence čtyř druhů a revize po každém sprintu (RBAD 1.0.0)

| | |
|---|---|
| **Založeno** | 2026-11-30 |
| **Autor** | ARCH (session nad RBAD), na pokyn autora „Ano, napiš SPEC“ |
| **Stav** | schválená — autor 2026-11-30, verze 0.3 („Ano, schvaluji“), po revizi návrhu R-002 |
| **Verze** | 0.4 |
| **Vychází z** | [BACKLOG 55](../BACKLOG.md) (evidence po vzoru CLM), [BACKLOG 56](../BACKLOG.md) (revize po každém sprintu) |
| **Týká se** | rozpracovaná `v1.0.0/`: šablony v `generovane/`, `seed/`, nástroje v `generovane/tools/`, `install.ps1`, `tests/`, `docs/` |

Návrh, jak do rozpracované verze 1.0.0 zapracovat dvě rozhodnutí autora z 2026-11-29: evidenci po vzoru
CLM a revizi po každém sprintu. Je psaný osnovou, kterou sám zavádí pro záznam `SPEC`; je to její první
zkouška. Devět otázek z verze 0.1 autor potvrdil 2026-11-30 a jsou promítnuté do textu (kapitola 10).
Verzi 0.2 zrevidoval Codex jako revizi návrhu ([R-002](../revize/R-002-2026-11-30-navrh-evidence-a-revize.md),
13 nálezů); verze 0.3 je všechny zapracovává. Autor verzi 0.3 schválil 2026-11-30 („Ano, schvaluji“).
Implementace začne až na pokyn „pusť sprint“; rozpad na úkoly je v kapitole 11.

> [!SUMMARY]
> - Evidence projektu má čtyři druhy záznamů: `REQ`, `BUG`, `GAP`, `SPEC`. Leží v `dev/evidence/<druh>/<stav>/`,
>   číslo je pětimístné a přiděluje ho nástroj. Soubor `otevrene-otazky.md` zaniká.
> - Otázka na autora stojí u věty, které se týká (`Qn`). ARCH smí odpověď jen navrhnout; schválit záznam
>   s nezodpovězenou otázkou nástroj nedovolí.
> - Po každém sprintu s kódem běží revize: nejdřív Codex, pak jiná cesta k jinému modelu, nakonec místní
>   subagent. Revizor dostane kód a zadání, nic víc.
> - Sprint uzavírá ARCH, až má každý nález zařazení. P1 se opraví v témže sprintu.
> - Projekty to dostanou jedinou migrací při `install.ps1 -Update`.

## 1. Shrnutí

RBAD 1.0.0 dnes eviduje požadavky (`P-NNN`) a chyby (`B-NNN`). Chybí mu místo pro otevřené rozhodnutí
a dluh a místo pro návrh řešení; obojí končí v požadavcích nebo v jednom rostoucím souboru otázek.
Specifikace zavádí čtyři druhy záznamů převzaté z CLM, bez mechaniky pro souběh lidí, a schvalování
autorem tam, kde je co schvalovat.

Druhá polovina mění roli revizora. Dnes běží „na hranicích“ a v praxi skoro nikdy; nově běží po každém
sprintu, přednostně jiným dodavatelem, a bez zařazení nálezů sprint nejde uzavřít.

Obojí je jedna dodávka, protože se potkává na třech místech: nález revize se zakládá jako `BUG`,
`close-sprint.ps1` se mění kvůli obojímu a migrace projektů má proběhnout jednou.

## 2. Výchozí stav

Ověřeno čtením `v1.0.0/` ke dni 2026-11-30; nic z toho jsem nespouštěl.

**Evidence**

- Dva druhy, `dev/pozadavky/<stav>/P-NNN-*.md` a `dev/chyby/<stav>/B-NNN-*.md`; stav je složka
  (`rozpracovano`, `realizovano`, `odlozeno`, `zamitnuto`). Zakládá `new-polozka.ps1`, přesouvá `set-stav.ps1`,
  přehled `INDEX.md` generuje `rbad-lib.ps1` (`Update-RbadIndex`).
- Otázky k položce mají číslo `N.M` v oddíle *Otázky*; otázky k obsahu jsou v jednom souboru `{{OTAZKY}}`
  (seed `koncept/otevrene-otazky.md`, tabulka s pěti sloupci).
- Rozhodnutí je text v oddíle *Rozhodnutí*. Stav „schváleno autorem“ neexistuje; `new-sprint.ps1` kontroluje
  u zadání jen pole `Ověření`.
- Čísla: evidence a citace snesou i víc než tři číslice (`\d{3,}` v `Get-RbadPolozky`, `Get-RbadCitace`).
  Zadání a sprinty ne: `Z-\d{3}` a `sprint-(\d{3})-` jsou v `new-sprint.ps1`, `close-sprint.ps1`,
  `set-zadani.ps1`, `set-stav.ps1`, `sync-zadani.ps1`, `check-dev.ps1` a `check-vlastnictvi.ps1`.
  Symbolon má dnes zadání Z-203 a sprint 234.

**Revize**

- `AGENTS.md` ř. 221–223 a `dev/revize/README.md` říkají „na hranicích, ne po každém sprintu“.
- Jediná popsaná cesta je subagent `rbad-rev` (výchozí model `fable`, `install.ps1` ř. 400).
- Sprint uzavírá DEV: `close-sprint.ps1` zapíše výsledek a rovnou přesune záznam do `dev/sprinty/`.
  Na revizi se nedívá `close-sprint.ps1`, `check-dev.ps1` ani `vydani.ps1`.
- Záznam sprintu nenese commit, od kterého sprint začal, takže rozsah změn sprintu nejde určit strojově.
- `rbad-rev.md` ř. 24 říká, že revizor svůj záznam commituje; `dev/revize/README.md` ř. 33 to zakazuje
  (BACKLOG 52).

**Praxe** (symbolon, RBAD 0.14.3, ověřeno v jeho repozitáři 2026-11-29): tři revize od Codexu na
234 sprintů, 18 nálezů, z toho 7 P1, pokaždé při zelených testech. Revize běžely nad živým stromem
a nechaly v `dev/revize/` 42,8 MB pracovních souborů, z nich část nesledovaná a neignorovaná.

**Codex CLI** je na stroji autora (`codex-cli 0.170.0`, přihlášený účtem ChatGPT). Umí neinteraktivní
běh s volbami `-C <složka>`, `-s read-only|workspace-write|danger-full-access`, `-m <model>`, `-o <soubor>`
pro poslední zprávu a `--worktree`. **Ověřeno během revize R-002 (2026-11-30):** ARCH ho spustil z shellu
této session příkazem

```powershell
Get-Content vstup.md -Raw | codex exec -C <kořen projektu> -s read-only --ephemeral --color never -o zaznam.md -
```

Běh trval 6,3 minuty, skončil kódem 0, poslední zpráva byla celý záznam v předepsané podobě a pracovní
strom zůstal beze změny. Model revizor sám neznal („GPT-6, přesnou variantu neznám“); výpis běhu ho uvádí
na řádku `model: gpt-6.1-sol`.

**Susceptor** vystavuje své pracanty jako servery MCP s nástroji `…_ukol`, `…_stav`, `…_odpoved`
(vidět na serveru `susceptor-claude-…` v téhle session). Je to tedy cesta, kterou volá ARCH, ne příkaz
pro skript. Projekt jsem nečetl a pracanta Codex jsem neviděl připojeného.

## 3. Cíl a rozsah

**V rozsahu:**

- čtyři druhy záznamů, jejich šablony, stavy, čísla a umístění,
- otázky u textu a schvalování autorem,
- změny nástrojů evidence a sprintu,
- revize po sprintu: kdy, kdo, vstup, záznam, zařazení nálezů, uzavření sprintu,
- migrace projektů z 0.14.x i z rozpracované 1.0.0,
- testy RBAD a dokumentace.

**Mimo rozsah:**

- revize v rozsahu údržba (BACKLOG 51) a izolace přes worktree (48); specifikace jen říká, kde se jich dotýká,
- zkrácení `AGENTS.md` na mapu (50); nová pravidla proto jdou do `dev/`, ne do `AGENTS.md`,
- přechod RBAD samotného z `BACKLOG.md` na tuhle evidenci,
- verze záznamu jako nový soubor, řešitel, pole Jira task, oblast v názvu, přehled požadavku v HTML
  (z CLM se nepřebírá, BACKLOG 55).

**Předpoklady a omezení:**

- Evidenci dál píše jen ARCH a subagent `rbad-dev` ji nečte. Železné pravidlo zadání (hodnoty se opisují)
  platí beze změny.
- 1.0.0 není vydaná; smí se měnit bez ohledu na zpětnou kompatibilitu s jejím rozpracovaným stavem.
  Instalaci rozpracované 1.0.0 mají `jira-desktop-client` a `susceptor-rbad`.
- Nástroje nic necommitují a jdou pustit v pwsh 7 i v PowerShellu 5.1.

## 4. Pokrytí rozhodnutí

Každé rozhodnutí z položek 55 a 56 má řádek. Znění se neopakuje.

| Rozhodnutí | Kde je řešeno | Stav |
|---|---|---|
| 55.1 druhy a obsah z CLM, ne mechanika pro lidi | 5.2, 5.4 | pokryto |
| 55.2 prefixy `REQ`, `BUG`, `GAP`, `SPEC`, pět číslic, *Původní ID* | 5.3, 5.10 | pokryto |
| 55.3 čtyři složky stavu, schvalování v hlavičce | 5.5 | pokryto |
| 55.4 `otevrene-otazky.md` nahradí `GAP` | 5.2, 5.10 | pokryto |
| 55.5 do 1.0.0 jedinou migrací | 5.10 | pokryto |
| 55.6 schvalování s výjimkou malého požadavku | 5.7 | pokryto |
| 56 směr: revize po každém sprintu, pořadí revizorů, vstup | 5.11–5.13 | pokryto |
| 56 směr: nálezy vyhodnotí a zařadí ARCH, při nejistotě eskaluje | 5.14 | pokryto |
| 56.6 revize blokuje uzavření sprintu | 5.15 | pokryto |
| 56.7 sprint bez kódu bez revize, s důvodem | 5.15 | pokryto |
| 56.8 zamítnutí P1 jde autorovi | 5.14 | pokryto |
| 56.9 po opravě jen reprodukce, ne nová revize | 5.14 | pokryto |
| 56.3 nezávislost v záznamu a varování | 5.13, 5.9 | navrženo, čeká na autora |
| 56.4 revize návrhu (`SPEC`) před schválením | 5.7, 5.16 | pokryto (autor 2026-11-30) |
| 56.1 revize 1.0.0 před vydáním | 8, 11 úkol 9 | navrženo, čeká na autora |
| 56.5 stejné pravidlo pro RBAD samotné | — | mimo tuhle specifikaci, čeká na autora |
| 56.10 susceptor | 5.12 | částečně: cesta popsaná, neověřená |

## 5. Návrh řešení

### 5.1 Přehled

Vstup od autora se zapíše jako záznam jednoho ze čtyř druhů. Od záznamu vede cesta k zadání, sprintu,
revizi a převzetí; `GAP` smí skončit i samotným rozhodnutím.

```mermaid
flowchart LR
  V[Vstup autora<br>nález revize<br>eskalace] --> K{První krok?}
  K -- opravit takto --> BUG
  K -- rozhodnout --> GAP
  K -- nově umět --> REQ
  GAP -- rozhodnuto --> REQ
  REQ -- větší návrh --> SPEC
  SPEC -- schválená --> Z[Zadání Z]
  REQ -- malý, nebo schválený --> Z
  BUG --> Z
  GAP -- úklid dluhu --> Z
  Z --> S[Sprint]
  S --> R[Revize R]
  R -- nálezy --> BUG
  R -- bez P1 --> U[Uzavření a převzetí]
```

Diagram ukazuje jedinou novou smyčku: nález revize se vrací jako `BUG` do téhož sprintu, dokud je to P1.

### 5.2 Čtyři druhy záznamů

| Prefix | Co to je | Poznáš podle | Končí |
|---|---|---|---|
| `BUG` | chyba s jasným zadáním | umíš napsat „opravit takto“ | převzatým zadáním |
| `GAP` | otevřené rozhodnutí nebo dluh | první krok je „domluvit se“ nebo „rozmyslet“ | rozhodnutím; zadání z něj plynout nemusí |
| `REQ` | požadavek na nové nebo změněné chování | „chceme, aby to nově umělo“ | převzatým zadáním |
| `SPEC` | návrh řešení | „takhle to postavíme“ | všemi svými zadáními převzatými |

- `REQ` říká **co** a proč, `SPEC` říká **jak**. Specifikace vzniká, když návrh zasahuje víc míst, mění
  datový model nebo rozhraní, nebo se rozpadne na víc zadání. Malý požadavek jde rovnou do zadání.
- `GAP` nahrazuje soubor `{{OTAZKY}}` i požadavky, ze kterých hned nic neplyne (dluh, nález údržby).
- Citace autora (`C-NNN`) zůstávají, jak jsou: nejsou záznam k řešení, ale doklad.
- Podezření, které se při ověření nepotvrdí, se nezakládá.

**Znění se nekopíruje jen mezi záznamy evidence.** `SPEC` odkazuje na `REQ-00083 FR-2` a text neopisuje.
Do zadání `Z` se hodnoty dál opisují, protože subagent evidenci nečte; bez téhle hranice by převzetí
principu z CLM zrušilo železné pravidlo.

### 5.3 Umístění, název a čísla

```text
dev/evidence/
  README.md            pravidla evidence (generovaný, čte jen ARCH)
  INDEX.md             přehled všech druhů (generuje nástroj)
  req/  rozpracovano/ realizovano/ odlozeno/ zamitnuto/
  bug/  …
  gap/  …
  spec/ …
```

- Název souboru: `<PREFIX>-<ČÍSLO>-<popis>.md`, například `REQ-00083-export-do-pdf.md`. Popis je bez
  diakritiky, malými písmeny, nejvýš 60 znaků (`ConvertTo-RbadSlug`, už existuje).
- Číslo má pět číslic, vlastní řadu pro každý prefix, přiděluje ho nástroj pod zámkem `dev/.rbad.lock`.
  Je stabilní: nemění se a nepoužije se znovu.
- Závažnost a oblast v názvu nejsou. Přehled dělá `INDEX.md`, který píše jediný nástroj; důvod, proč je
  CLM dalo do názvu (srážky tabulky mezi větvemi), v RBAD neplatí.
- Na záznam se odkazuje jen číslem (`BUG-00131`), nikdy cestou; soubor se při změně stavu přesouvá.
- Přílohy záznamu patří do složky `<PREFIX>-<ČÍSLO>/` vedle souboru a přesouvají se s ním.

**Proč jedna složka.** Dnešní `dev/pozadavky/` a `dev/chyby/` zanikají. Složka se jmenuje jako prefix,
takže odpadá překlad druh → složka; pravidla jsou v jednom `README.md` místo čtyř, které by opakovaly
tentýž mechanismus stavu; vlastnictví je jeden řádek. Cena je přesun souborů ve dvou projektech
s rozpracovanou 1.0.0, který migrace stejně dělá kvůli přejmenování.

**Zadání, sprinty, citace a revize si nechávají dnešní tvar čísel** (`Z-203`, `sprint-234-…`, `C-080`,
`R-003`). Nástroje se opraví, aby braly tři a víc číslic (`\d{3,}`) a řadily podle hodnoty, ne podle
textu. Přejmenování by v symbolonu znamenalo 203 souborů zadání a 234 záznamů sprintů plus odkazy
v changelogu a commitech a nic by nepřineslo; chyba je jen v tom, že `Z-\d{3}` z `Z-1000` vezme `Z-100`.

### 5.4 Šablony

Hlavička je tabulka pod nadpisem; pole čtou a zapisují nástroje (`Get-RbadPole`, `Set-RbadPole`).
Pole, pro které údaj není, se nevynechává: píše se „neuvedeno“.

**Společná pole**

| Pole | Hodnota | Zapisuje |
|---|---|---|
| **Zapsáno** | datum | nástroj |
| **Zdroj** | `cit. C-042`, `chat`, `revize R-012 N2`, `eskalace sprintu 031`, `migrace z …` | ARCH přes nástroj |
| **Stav** | podle druhu, viz 5.5 | jen nástroj |
| **Zadání** | čísla zadání, nebo „–“ | nástroj |
| **Souvislosti** | čísla souvisejících záznamů, nebo „žádné“ | ARCH |
| **Původní ID** | jen u migrovaných: `P-083`, `B124`, `BACKLOG 105`, `otázka 4` | migrace |
| **Důvod** | jen u odložených a zamítnutých, s datem | nástroj |

Řádek **Otázky** v hlavičce není; počet otevřených otázek je sloupec v `INDEX.md` (5.6).

**`REQ`** — navíc pole **Priorita** (`vysoká`, `běžná`, `nízká`) a **Schválil** (číslo citace, nebo „–“).

```markdown
# REQ-00000 — co má systém nově umět

## Koncept
Volný text: co se chce, proč, pro koho, odkud podnět přišel. Doslova podle autora, nebo odkazem
na citaci. Informativní.

## Požadavek
Závazná část. Popisuje chování, ne řešení. U malého požadavku zůstane „nevyplňuje se“.

- **FR-1:** Co má systém umět. Jedna schopnost na položku.
- **NFR-1:** Výkon, bezpečnost, provoz, kompatibilita, nebo „žádné“.

## Akceptační kritéria
- Podle čeho se pozná splnění; na položky odkazuj číslem (FR-1).

## Mimo rozsah

## Rozbor
Dopady, varianty, cena, riziko. ARCH rozporuje, ne jen zapisuje.

## Rozhodnutí
- kdo rozhodl, kdy, číslo citace a jednou větou co
```

**`BUG`** — navíc **Závažnost** (`P1`, `P2`, `P3`; stejná stupnice jako nálezy revize, 5.13) a **Verze**
(ve které se chyba projevila).

```markdown
# BUG-00000 — co se děje špatně

## Popis
Jak se program chová a jak se chovat má.

## Kroky
1. Musí jít zopakovat. Co zopakovat nejde, se v rozboru označí jako nepotvrzené.

## Očekávané

## Skutečné

## Rozbor

## Rozhodnutí
- zatím žádné; chyba se neopravuje, dokud o tom nerozhodne autor
```

**`GAP`** — navíc **Priorita**.

```markdown
# GAP-00000 — co není rozhodnuté, nebo co je dluh

## Popis
Jaký je současný stav a proč nestačí.

## Dopad
Co hrozí nebo co to stojí, dokud se nerozhodne.

## Co je potřeba
Jaké rozhodnutí nebo změna; známé varianty a doporučení ARCH.

## Rozhodnutí
- kdo rozhodl, kdy, číslo citace, co a kde se to promítlo
```

**`SPEC`** — navíc **Verze** (`0.1`, `1.0`), **Vychází z** (čísla `REQ` a `GAP`) a **Schválil**.
Osnova je ta, kterou má tenhle dokument: Shrnutí · Výchozí stav · Cíl a rozsah · Pokrytí požadavků ·
Návrh řešení · Bezpečnost · Dopady · Testování · Zvažované varianty · Otevřené otázky · Rozpad na zadání ·
Historie změn. Kapitola, která se návrhu netýká, se nemaže: napíše se „netýká se“ a jednou větou proč.

Schválená specifikace se mění jen se zvýšením **Verze** a řádkem v historii změn; změna obsahu ji vrací
do stavu `k připomínkám` a čeká na nové schválení.

### 5.5 Stavy

Složka říká, kde záznam v životě je; pole **Stav** říká přesněji, co se s ním děje. Obojí zapisuje jen
`set-stav.ps1` a `check-dev.ps1` hlídá, že si neodporují.

| Druh | Stavy ve složce `rozpracovano/` | `realizovano/` | `odlozeno/` · `zamitnuto/` |
|---|---|---|---|
| `REQ` | `nový` → `upřesňuje se` → `schválený` → `realizuje se` | `hotovo` | s důvodem |
| `BUG` | `nový` → `potvrzený` → `řeší se` | `opraveno` | s důvodem (i „není chyba“, „nereprodukovatelné“) |
| `GAP` | `otevřeno` → `řeší se` | `vyřešeno` | s důvodem |
| `SPEC` | `koncept` → `k připomínkám` → `schválená` → `realizuje se` | `realizováno` | s důvodem (i „nahrazeno SPEC-…“) |

- Malý `REQ` (bez `FR-n`) přeskakuje `upřesňuje se` a `schválený`: z `nový` jde rovnou do `realizuje se`,
  když `new-sprint.ps1` zařadí jeho zadání (5.7).
- `realizuje se` a `řeší se` nastavuje `new-sprint.ps1`, ne ARCH ručně.
- Do `realizovano/` jde `REQ`, `BUG` a `SPEC` jen s převzatým zadáním; `GAP` s vyplněným oddílem
  *Rozhodnutí*, nebo s převzatým zadáním.
- Nic se nemaže. Přesun dělá `git mv`.

### 5.6 Otázky u textu

Ke každé větě, odrážce nebo buňce tabulky záznamu jde položit otázku. Stojí přímo u textu, odpověď pod ní.

```markdown
Text věty nebo odstavce.\
**Q1:** Platí to i pro tisk?\
**A:** (návrh, AI) Ano, tisk používá stejný náhled.

- Text odrážky.
  - **Q2:** Kdo to potvrzuje?
    - **A:** Autor, cit. C-051.
```

- `n` je pořadové číslo v souboru od 1; nepoužije se znovu, ani když otázka zmizí. Zvenku se odkazuje
  `REQ-00083 Q2`.
- **ARCH smí otázku položit a odpověď navrhnout, nikdy za autora odpovědět.** Návrh nese značku
  `(návrh, AI)` a nepočítá se jako odpověď. Potvrzení autora ARCH zapíše odstraněním značky a doplněním
  čísla citace.
- Zodpovězená otázka zůstane, dokud se odpověď nepromítne do textu záznamu. Pak se otázka i odpověď
  odstraní a do oddílu *Rozhodnutí* přibude řádek (`Q2 → autor, cit. C-051: …`). Stopa rozhodnutí tak
  nezmizí s otázkou.
- Otázka, která záznam přesahuje, se zakládá jako `GAP` a v záznamu zůstane jen její číslo.
- V chatu ARCH novou otázku vypíše jednou celou i s návrhem, pak už jen odkazem (`REQ-00083 Q2`).

**Otázky `N.M` se nově nepoužívají.** Se čtyřmi řadami čísel by `83.2` mohlo znamenat `REQ-00083`
i `BUG-00083`. Jeden mechanismus stačí: `Qn` v záznamu a `GAP` pro rozhodnutí, které záznam přesahuje.
Otázky `N.M` v migrovaných záznamech zůstanou jako text. `BACKLOG.md` RBAD samotného tím dotčený není.

### 5.7 Schvalování

Schvaluje autor, ARCH to jen zapisuje: `set-stav.ps1 -Id SPEC-00003 -Stav schvalena -Citace C-057`.

- Stav `schválený` (`REQ`) a `schválená` (`SPEC`) nástroj nenastaví bez `-Citace` s existující citací.
- Nenastaví ho ani tehdy, když má záznam otázku bez odpovědi nebo s odpovědí označenou `(návrh, AI)`.
- `REQ` nejde schválit, dokud oddíl *Požadavek* nemá aspoň jedno `FR-n`.
- `SPEC` nejde schválit bez revize návrhu: `-Revize R-NNN` se záznamem v rozsahu *návrh*, jehož pole
  **Předmět** nese číslo téže specifikace a otisk jejího těla (5.16). Otisk musí sedět s dnešním tělem,
  nebo musí každá změna po revizi patřit k jejím nálezům: v historii změn je řádek, který jmenuje
  konkrétní existující nález té revize (`R-012 N2`), a každý nález má rozhodnutí (obdoba 56.9 pro návrh).
  Revize bez nálezů tuhle výjimku nedává. Jiná změna textu po revizi znamená novou revizi. Nástroj ověří
  jen vazbu na nález, ne že se každá změněná věta nálezu týká. To posoudí autor, když specifikaci schvaluje
  ([R-003](../revize/R-003-2026-12-01-sprint-evidence-a-revize.md) N7).
- **Projekt s vypnutými citacemi** (`-Citace vypnuto`) schvaluje parametrem `-Vyrok 'doslovný text autora'`
  místo `-Citace`; výrok se s datem zapíše do pole **Schválil**. Totéž platí pro zamítnutí nálezu P1 (5.14).

Co kontroluje `new-sprint.ps1` u každého zadání podle pole **Zdroj**:

| Zdroj zadání | Podmínka |
|---|---|
| `SPEC` | stav `schválená` nebo `realizuje se` |
| `REQ` s `FR-n` | stav `schválený` nebo `realizuje se` |
| `REQ` bez `FR-n` | žádná; schválením je pokyn „pusť sprint“ |
| `BUG` | žádná; totéž |
| `GAP` | vyplněný oddíl *Rozhodnutí* |

Zadání se zdrojem, který podmínku nesplní, sprint nezaloží a nástroj řekne, co chybí.

Pro pokyn „pusť sprint“ citaci `new-sprint.ps1` nechce. Pokyn se zapisuje do záznamu sprintu jako dosud;
citaci nástroj vyžaduje tam, kde autor schvaluje text, ne tam, kde spouští práci.

### 5.8 Zadání a specifikace

- Zadání `Z` vzniká dál vždy, i pro jednořádkovou opravu, a je sebestačné.
- **Zdroj** zadání nese číslo záznamu a u `REQ` a `SPEC` i položky, které plní:
  `SPEC-00003 (REQ-00083 FR-2, FR-3)`. Jedno zadání smí mít víc zdrojů (`BUG-00131, BUG-00132`).
- Kapitola *Rozpad na zadání* specifikace je tabulka čísel `Z`. `SPEC` jde do `realizovano/`, až jsou
  všechna převzatá; hlídá to `set-stav.ps1`.
- Převzetí proti „Hotovo, když“ se nemění. U zadání ze `SPEC` ARCH navíc odškrtne akceptační kritéria
  zdrojového `REQ`.

### 5.9 Nástroje evidence

| Nástroj | Změna |
|---|---|
| `new-zaznam.ps1` | **nahrazuje `new-polozka.ps1`.** `-Druh req\|bug\|gap\|spec -Nazev … -Zdroj … [-Text …]`; založí soubor ze šablony v `rozpracovano/` a přegeneruje `INDEX.md` |
| `set-stav.ps1` | `-Id` bere nové i původní číslo; `-Stav` bere stav z 5.5 a podle něj určí složku; `-Citace` (nebo `-Vyrok` při vypnutých citacích) pro schválení a u `SPEC` i `-Revize`; podmínky z 5.5 a 5.7 |
| `get-otazky.ps1` | **nový.** Vypíše otevřené otázky napříč evidencí (záznam, `Qn`, první řádek, má-li návrh). Nic nezapisuje. ARCH ho pouští po vyčištění kontextu místo čtení souboru otázek |
| `rbad-lib.ps1` | čtyři druhy v `Get-RbadDruh`, pět číslic, hledání podle pole **Původní ID**, počítání otázek, jeden `INDEX.md` se sloupci druh · číslo · název · stav · priorita · zadání · otevřené otázky |
| `check-dev.ps1` | nové invarianty: složka odpovídá poli **Stav**; schválený záznam má citaci a žádnou otevřenou otázku; duplicitní číslo; duplicitní `Qn` v souboru; `INDEX.md` odpovídá souborům; zadání `čeká` má zdroj, který existuje |
| `new-sprint.ps1` | podmínky z 5.7; zdrojové záznamy přepne na `realizuje se` / `řeší se`; zapíše **Výchozí commit**; `-Pridat` a `-Vratit` (5.14) |
| `sync-zadani.ps1`, `set-zadani.ps1`, `close-sprint.ps1`, `set-mereni.ps1`, `check-vlastnictvi.ps1` | čísla `Z` a sprintů se třemi a víc číslicemi (Q3) |
| `install.ps1` | seznam generovaných souborů, kostra `dev/evidence/`, migrace (5.10), parametr `-Otazky` zaniká |

Nástroj, který dostane původní číslo (`P-083`), ho přeloží přes **Původní ID** a pracuje s novým.
Když původní číslo odpovídá víc záznamům, selže a vypíše je.

### 5.10 Migrace

Běží při `install.ps1 -Update` ve stejné transakci jako dnešní migrace; stará podoba zůstane v gitu.
Instalátor ji odmítne nad necommitnutými změnami dotčených souborů, jak to dělá dnes.

- **Migrace nesahá na git index.** Soubory přesouvá jen v pracovním stromu operacemi, které umí vrátit
  žurnál instalátoru (`Restore-FromJournal`); `git mv` nepoužívá. Přejmenování git pozná při commitu podle
  podobnosti obsahu a commit dělá člověk. Selhání uprostřed migrace tak vrátí celý stav, i index (R-002 N1).
- **Migraci instalátor odmítne, když v `dev/` leží otevřený sprint** (`sprint-*.md` v kořeni `dev/`).
  Sprint se nejdřív dokončí starými nástroji; bez **Výchozího commitu** by nešel sestavit rozsah jeho
  revize (R-002 N2).

| Odkud | Co | Kam |
|---|---|---|
| 0.14.x | `BACKLOG.md` / `CHANGES.md`, oddíl `## N` | `dev/evidence/req/<stav>/REQ-000NN-*.md`, **Původní ID** `BACKLOG N` |
| 0.14.x | `BUGS.md`, oddíl `## B-N` | `dev/evidence/bug/<stav>/BUG-000NN-*.md`, **Původní ID** `B-N` |
| rozpracovaná 1.0.0 | `dev/pozadavky/<stav>/P-NNN-*.md` | `dev/evidence/req/<stav>/REQ-00NNN-*.md`, **Původní ID** `P-NNN` |
| rozpracovaná 1.0.0 | `dev/chyby/<stav>/B-NNN-*.md` | `dev/evidence/bug/<stav>/BUG-00NNN-*.md`, **Původní ID** `B-NNN` |
| obojí | `dev/pozadavky/obecne.md`, `dev/chyby/obecne.md` a text registru 0.14.x, který nepatří k položce | `dev/evidence/req/obecne.md`, `dev/evidence/bug/obecne.md` beze změny textu; `INDEX.md` na ně odkazuje jako dnes (R-002 N3) |
| obojí | soubor `{{OTAZKY}}` | `dev/evidence/gap/…/GAP-000NN-*.md`, **Původní ID** `otázka N` |
| obojí | `dev/pozadavky/README.md`, `dev/chyby/README.md`, oba `INDEX.md` | zanikají; nahradí je `dev/evidence/README.md` a `INDEX.md` |

- **Čísla se zachovají**, jen se doplní na pět číslic. Text záznamu se nemění; přibudou jen pole hlavičky.
- **Stav** se odvodí jako dnes (`Get-CilovyStav`) a pole **Stav** dostane koncový stav složky, nebo první
  stav druhu u rozpracovaných (`nový`, `otevřeno`).
- **Soubor otázek** má v projektech dva tvary a migrace umí oba.
  - **Tabulka ze seedu** (`| # | Zapsáno | Otázka | Návrh agenta | Odpověď |`): `#` jde do **Původní ID**,
    *Zapsáno* do pole **Zapsáno**, *Otázka* do *Popisu*, *Návrh agenta* do *Co je potřeba* jako návrh ARCH.
    Vyplněná *Odpověď* znamená `realizovano/` se stavem `vyřešeno` a odpověď jde do *Rozhodnutí*;
    prázdná znamená `rozpracovano/` se stavem `otevřeno` (R-002 N4).
  - **Číslovaný seznam** (symbolon: `1. ~~Framework~~ → **Svelte** ✔`): bod s přeškrtnutím nebo se
    značkou ✔ jde do `realizovano/` a text za šipkou do *Rozhodnutí*; ostatní do `rozpracovano/`.
  - Soubor, který neodpovídá ani jednomu tvaru, zůstane na místě a instalátor ho ohlásí k ručnímu převodu.
- **Odkazy se nepřepisují.** `P-083` v zadáních, changelogu a commitech zůstane; dohledá se polem
  **Původní ID** a nástroje ho přeloží. Výjimkou je pole **Zdroj** u zadání ve stavu `čeká`, `v práci`
  a `blokováno`: to migrace přepíše na nové číslo, protože ho čte `new-sprint.ps1`.
- **Otázky `N.M`** v převáděných záznamech zůstanou jako text.
- Hodnota `OTAZKY` z manifestu `dev/.rbad.json` zmizí, **až když se soubor převedl**. Nepřevedený soubor
  si v manifestu nechá cestu pod klíčem `OTAZKY_NEPREVEDENO`; dokud soubor na té cestě existuje,
  `check-dev.ps1` varuje a `get-otazky.ps1` ho vypíše jako nepřevedený. Klíč zmizí při dalším `-Update`,
  když soubor už neexistuje (R-002 N5). Parametr `-Otazky` instalátor ještě přijme, ohlásí, že zanikl,
  a nic s ním neudělá.
- Po migraci instalátor vypíše počty podle druhu a stavu a seznam toho, co nechal k ručnímu dořešení.

Odhad pro symbolon podle dnešního stavu jeho souborů: 109 oddílů `BACKLOG.md` (417 kB), 104 oddílů
`BUGS.md` (225 kB), 80 citací a soubor otázek o 16 řádcích.

### 5.11 Revize: kdy

**Po každém sprintu, který změnil kód.** Běží po plném ověření a před uzavřením sprintu. V tu chvíli
DEV nepíše, takže revizor čte ustálený strom.

Pravidlo je jedno a platí i pro sprint nad jediným zadáním. Projekt, kterému tři až čtyři revize denně
nevyhovují, má důvod přejít na dávky, což 1.0.0 stejně chce; sprint nad jediným zadáním zůstává jen
na výslovný pokyn autora (`-Jedine`).

Zůstává revize na pokyn autora a před vydáním; ta může jít přes větší rozsah než jeden sprint a používá
plnou šablonu záznamu. Věta „na hranicích, ne po každém sprintu“ v `AGENTS.md` a `dev/revize/README.md`
zaniká.

### 5.12 Revize: kdo

Pořadí cest určil autor. Instalátor ho uloží do manifestu (parametr `-RevCesty`, výchozí
`codex,susceptor,subagent`) a ARCH bere první dostupnou.

| Cesta | Jak běží | Kdy je dostupná | Nezávislost |
|---|---|---|---|
| `codex` | `new-revize.ps1 -Spust` pustí `codex exec` nad projektem se vstupem ze souboru | `codex` je v `PATH` | jiný dodavatel |
| `susceptor` | ARCH předá vstupní soubor pracantovi přes MCP (`…_ukol`), počká (`…_stav`) a vezme výsledek (`…_odpoved`) | v session je připojený pracant jiného dodavatele | jiný dodavatel |
| `subagent` | ARCH spustí `rbad-rev` s jedinou větou: přečti vstupní soubor a postupuj podle něj | vždy | jiný model, nebo stejný model |

- Všechny tři cesty dostanou **tentýž vstupní soubor** a vrátí **tentýž záznam**; liší se jen spuštěním.
- Místní subagent má mít jiný model než DEV. Instalátor odmítne `-RevModel` shodný s `-DevModel`
  (obejít jde `-Force`); výchozí hodnoty se liší už dnes. Model ARCH instalátor nezná, proto ho ARCH
  uvádí do záznamu sprintu a `check-dev.ps1` varuje při shodě s modelem revizora (BACKLOG 56.3).
- Když první cesta selže (Codex není přihlášený, pracant neodpovídá), ARCH to zapíše do záznamu sprintu
  a vezme další. Revizi kvůli tomu nevynechá.

> [!WARNING] Co ještě není ověřené
> - **Codex se sondami.** Spuštění z ARCH funguje (kapitola 2, revize R-002 v režimu `read-only`).
>   Neověřené zůstává, jestli sandbox `workspace-write` dovolí sondy nad kódem projektu; `R-002`
>   v symbolonu popisuje, že sandbox první reprodukci zablokoval. Ukáže to zkouška (úkol 9). Když to
>   nepůjde, pouští Codex autor se stejným vstupním souborem; postup se tím nemění.
> - **Susceptor.** Cesta je popsaná podle nástrojů, které jeho server vystavuje. Pracanta Codex jsem
>   připojeného neviděl a projekt jsem nečetl.

**Revize po sprintu běží v pracovním stromu.** Po plném ověření do kódu nikdo nepíše a závislosti jsou
nainstalované; čerstvý worktree by u projektu jako symbolon znamenal novou instalaci balíčků před každou
revizí. Že revizor nic nezměnil, ověří nástroj po běhu (5.13). Oddělený worktree zůstává pro revizi mimo
sprint, kde DEV mezitím pracuje; to řeší BACKLOG 48.

### 5.13 Revize: vstup, záznam a pojistky

Nový nástroj `new-revize.ps1` má tři kroky. Mezi prvním a posledním běží revizor kteroukoli cestou.

```mermaid
sequenceDiagram
  participant D as DEV
  participant A as ARCH
  participant N as new-revize.ps1
  participant R as REV
  D->>A: close-sprint -Faze odevzdani, závěrečná zpráva
  A->>N: -Priprav
  N-->>A: číslo R, vstupní soubor, cesta
  A->>R: vstupní soubor (Codex / susceptor / subagent)
  R-->>A: záznam R s nálezy
  A->>N: -Zaver
  N-->>A: záznam platný, strom beze změn, doba a počty do sprintu
  A->>A: zařazení nálezů, opravy P1
  A->>A: close-sprint -Faze uzavreni
```

Pořadí kroků: DEV odevzdá, ARCH připraví revizi, revizor běží, ARCH revizi uzavře, zařadí nálezy
a teprve potom uzavře sprint.

**Krok `-Priprav`** přidělí číslo `R-NNN`, zjistí rozsah, uloží snímek stromu a zapíše vstupní soubor
`dev/revize/prace/R-NNN/vstup.md`:

- role a pravidla revizora (z `dev/revize/README.md`),
- **rozsah**: commity od **revidovaného commitu poslední platné revize** do `HEAD`; u první revize
  v projektu od **Výchozího commitu** sprintu. Opravy z konce sprintu (5.14) tak spadnou do rozsahu
  příští revize, i když vznikly před založením příštího sprintu (R-002 N10),
- **zadání**: cesty k souborům `Z` sprintu v pořadí práce,
- příkazy stavby, testů a dílčích ověření z manifestu,
- kam zapsat záznam a kam pracovní soubory,
- co revizor **smí číst navíc**: `{{ARCHITEKTURA}}`. Je to popis toho, jak je kód postavený,
  a bezpečnostní hranice jsou právě tam; `R-003` v symbolonu z ní vyšla u obou nálezů P1,
- co revizor **nečte**: záznam sprintu, závěrečnou zprávu DEV, `dev/agent-architekt.md`, evidenci,
  koncept a citace. Říkají, co autor chtěl, a to má revizor znát jen ze zadání.

**Krok `-Spust`** (jen cesta `codex`) pustí Codex nad kořenem projektu se vstupem ze souboru a jeho
poslední zprávu uloží vedle. Ostatní cesty ho přeskakují.

**Krok `-Zaver`** ověří a zapíše:

- záznam existuje, má hlavičku a každý nález má prioritu, místo a reprodukci, nebo značku „Nepotvrzeno“,
- **strom se během revize nezměnil.** `-Priprav` uloží do `prace/R-NNN/snimek.json` `HEAD`, stav indexu
  a otisky souborů, které git hlásí jako změněné nebo nesledované; `-Zaver` porovná proti snímku, ne proti
  čistému stromu, takže starší necommitnutá práce revizi nezneplatní. Nový commit, nebo změna souboru mimo
  `dev/revize/`, revizi zneplatní a nástroj vypíše co. Výjimkou jsou cesty, které podle tabulky vlastnictví
  píše ARCH (koncept, citace, evidence, status): ARCH do nich smí psát i během revize (R-002 N9).
  Nic nevrací, to rozhodne ARCH,
- do hlavičky záznamu doplní **Cestu**, **Nezávislost**, **Trvání** a u cesty `codex` i **Model** z výpisu
  běhu (řádek `model:`); revizor svůj model sám znát nemusí, ukázala to R-002,
- **jen při úspěchu** zapíše do záznamu sprintu řádek **Revize** (číslo záznamu, pořadí odevzdání,
  revidovaný commit) a řádky **Doba revize** a **Nálezy revize**. Neplatná revize řádek **Revize** nedostane.

**Záznam po sprintu** je kratší než dnešní šablona; při stovkách revizí musí jít přečíst jedním pohledem.

```markdown
# R-NNN — sprint NNN

| | |
|---|---|
| **Datum** | RRRR-MM-DD |
| **Sprint** | NNN |
| **Rozsah** | abc1234..def5678, zadání Z-031, Z-032 |
| **Cesta** | codex / susceptor / subagent |
| **Model** | model revizora; kód psal model DEV |
| **Nezávislost** | jiný dodavatel / jiný model / stejný model |
| **Trvání** | minuty |
| **Nálezy** | N (P1: x, P2: y, P3: z) |

## Nálezy

### [P1] N1 — krátký název
**Místo:** `cesta/soubor.ext:řádek`
**Reprodukce:** přesný příkaz nebo vstup a pozorovaný výsledek. Nebo **Nepotvrzeno:** a důvod.
**Dopad:** co se stane v praxi.
**Doporučení:** jedna cesta ven.

## Prověřeno
- co bylo skutečně spuštěno a s jakým výsledkem; i to, co je v pořádku

## Zařazení
| Nález | Rozhodnutí | Záznam | Stav |
|---|---|---|---|
```

- Na nález se odkazuje `R-012 N2`. Priority zůstávají P1, P2, P3 podle `dev/revize/README.md`.
- Sondy, které mají cenu jako doklad, patří do `dev/revize/R-NNN/`. Všechno ostatní do
  `dev/revize/prace/R-NNN/`; tu složku instalátor zapíše do `dev/revize/.gitignore`. `check-dev.ps1` varuje
  při nesledovaném souboru v `dev/revize/` mimo `prace/` a při souboru nad 1 MB.
- **Revizor necommituje.** Záznam commitne ARCH za něj, jen ten soubor:
  `git -c rbad.role=rev commit -m "R-NNN: …" -- dev/revize/R-NNN-…`. Tím se rozhodne rozpor z BACKLOG 52.

### 5.14 Zařazení nálezů

Rozhoduje ARCH. Každý nález dostane řádek v tabulce *Zařazení* s jedním ze čtyř rozhodnutí.

| Rozhodnutí | Kdy | Co ARCH udělá |
|---|---|---|
| **opravit teď** | každé P1; P2 a P3 podle úsudku | založí `BUG` (`-Zdroj 'revize R-012 N2'`), napíše zadání, přidá ho do otevřeného sprintu |
| **odložit** | P2, P3 | založí `BUG` ve stavu `nový` a nechá ho v evidenci; opravuje se, až řekne autor |
| **zamítnout** | P2, P3, s důvodem v tabulce | nic nezakládá |
| **k autorovi** | ARCH neví; a vždy, když by chtěl zamítnout P1 | založí `BUG` s otázkou `Q1` a navrženou odpovědí; čeká |

- **Opravy v témže sprintu.** `new-sprint.ps1 -Pridat Z-…` přidá opravné zadání do sprintu ve stavu
  `odevzdáno` a vrátí ho do `běží`. ARCH obnoví téhož subagenta (`SendMessage`); když už neexistuje,
  spustí nového a ten naváže podle tabulky *Průběh zadání*. Strop počtu zadání ve sprintu se na opravná
  zadání nevztahuje. Jedno zadání smí opravovat víc nálezů.
- **Po opravě** DEV pustí dílčí ověření, pak plné jednou na celou dávku oprav a znovu odevzdá.
- **Ověření opravy dělá ARCH reprodukcí z nálezu**: pustí ji a zapíše do tabulky „opraveno, reprodukce
  neprojde“. Nová revize se nespouští; opravy uvidí revizor příštího sprintu, protože spadnou do jeho
  rozsahu (5.13).
- **Když reprodukce projde i po opravě**, vrátí ARCH zadání nástrojem
  `new-sprint.ps1 -Vratit Z-… -Nalez R-NNN Nk -Duvod …`:
  zadání z `hotovo` do `v práci`, sprint z `odevzdáno` do `běží`, nový řádek v tabulce *Průběh zadání*,
  důvod do *Výsledku* zadání. Pak obnoví subagenta jako u `-Pridat` (R-002 N12). Po `{{KOL_OPRAV}}` kolech
  ARCH eskaluje k autorovi.
- **Vazba na nález je po revizi povinná i u `-Vratit`.** Bez ní by se do sprintu dostal kód, který žádná
  revize neviděla, a uzavření by ho bralo jako opravy nálezů (R-003 N8). Drobnost z převzetí, která není
  nálezem, se po revizi do sprintu nevrací: jde do evidence jako `BUG` nebo `GAP`, nebo se před uzavřením
  pustí nová revize. Před revizí jde `-Vratit` dál bez `-Nalez`.
- **Nepotvrzený nález** (bez reprodukce) ARCH nejdřív zkusí reprodukovat sám, nebo průzkumem deleguje.
  Nepotvrdí-li se, zamítne ho s důvodem „nereprodukováno“; P1 i tak jde k autorovi.

### 5.15 Uzavření sprintu

Uzavření se dělí na dvě fáze téhož nástroje.

| Fáze | Kdo | Co udělá | Stav sprintu |
|---|---|---|---|
| `close-sprint.ps1 -Faze odevzdani` | DEV | výsledek, commit, plné ověření, úlomek změn; záznam **zůstává** v kořeni `dev/`. Při opakovaném odevzdání (po opravách) existující úlomek nepřepíše a neselže: nové položky `-Zmena` atomicky připíše a stejnou položku podruhé nepřidá (R-002 N11) | `odevzdáno` |
| `close-sprint.ps1 -Faze uzavreni` | ARCH | ověří podmínky níž, přesune záznam do `dev/sprinty/`, srovná registr | `hotovo` |

Podmínky fáze `uzavreni`:

- záznam sprintu má řádek **Revize**, který zapsal `new-revize.ps1 -Zaver` po úspěšné kontrole, a jeho
  revidovaný commit pokrývá poslední odevzdání tohoto sprintu; záznam neplatné revize ani revize jiného
  sprintu podmínku nesplní (R-002 N8). **Nebo** je předán `-BezRevize 'důvod'`,
- každý nález v záznamu revize má řádek v tabulce *Zařazení*,
- žádný nález P1 není ve stavu jiném než „opraveno, reprodukce neprojde“ nebo „zamítnuto autorem“
  s číslem citace (při vypnutých citacích s výrokem, 5.7),
- žádné zadání sprintu není `v práci`.

`-BezRevize` je pro sprint, který nezměnil kód. Nástroj přitom vypíše soubory změněné v rozsahu sprintu
mimo `dev/`, koncept a architekturu; důvod se zapíše do záznamu sprintu. Nic neblokuje, jen to dělá viditelným.

Stavy `přerušeno` a `blokováno` fungují jako dosud a revizi nevyžadují; sprint, který čeká na odpověď
autora k nálezu P1, zůstává `odevzdáno`.

Převzetí po zadáních (krok 9 průběhu) se nemění, jen přichází až po revizi: ARCH přebírá s nálezy v ruce.

> [!IMPORTANT] Co to znamená pro tempo
> Dokud sprint čeká na revizi a opravy, další sprint nejde založit. Revize je tím na kritické cestě
> každého sprintu. Proto se měří (kapitola 7) a proto je sprint v 1.0.0 dávka, ne jedno zadání.

### 5.16 Revize návrhu

Třetí rozsah revize: specifikace před schválením. Stejný nástroj, jiný vstup:
`new-revize.ps1 -Priprav -Rozsah navrh -Spec SPEC-00003`. Revizor dostane text specifikace, zdrojové
`REQ` a `GAP` a `{{ARCHITEKTURA}}`; hledá rozpory, chybějící případy a neproveditelné kroky. Nálezy
dokládá místem v textu, ne reprodukcí. `-Priprav` zapíše do vstupu i do hlavičky záznamu pole **Předmět**:
číslo specifikace, její **Verzi** a SHA-256 jejího těla (text pod hlavičkovou tabulkou, takže změna stavu
otisk nemění). Podle něj schválení pozná, který text revizí prošel (5.7, R-002 N7).

Nálezy ARCH vyhodnotí stejně jako u revize po sprintu (5.14): zapracuje je do textu, nebo je položí
autorovi jako `Qn`, nebo je s důvodem zamítne. Každou změnu z nálezů zapíše do historie změn specifikace
s číslem revize.

**U `SPEC` je revize návrhu povinná:** `set-stav.ps1 -Stav schvalena` chce číslo jejího záznamu, stejně
jako chce citaci (5.7). Specifikace je místo, kde se chyba opravuje nejlevněji, a ARCH ji napsal sám,
takže ji kontrolovat nemá. Pořadí cest k revizorovi je stejné jako u revize po sprintu (5.12).
Zadání před GO revizor čte jen na pokyn autora.

### 5.17 Chybové stavy

| Situace | Chování nástroje | Co udělá ARCH |
|---|---|---|
| schválení bez citace, nebo s otevřenou otázkou | `set-stav.ps1` selže a vypíše, co chybí | doptá se autora |
| schválení `SPEC` bez revize návrhu, nebo s revizí jiného textu | `set-stav.ps1` selže a vypíše, který otisk čeká | pustí revizi návrhu (5.16) |
| `-Update` s otevřeným sprintem | instalátor migraci odmítne | nechá sprint dokončit starými nástroji |
| selhání uprostřed migrace | žurnál vrátí pracovní strom; index migrace nezměnila | opraví příčinu a spustí znovu |
| opravené zadání neprošlo reprodukcí | — | `new-sprint.ps1 -Vratit … -Nalez` a obnovení subagenta |
| zadání se zdrojem, který není schválený | `new-sprint.ps1` sprint nezaloží | nechá schválit, nebo zadání vyřadí z dávky |
| původní číslo odpovídá víc záznamům | nástroj selže a vypíše je | použije nové číslo |
| Codex není v `PATH`, není přihlášený, nebo skončí chybou | `new-revize.ps1 -Spust` selže s jeho výstupem | vezme další cestu a zapíše proč |
| revizor změnil soubor mimo `dev/revize/` | `-Zaver` revizi odmítne a vypíše změny | změny vrátí po kontrole, revizi pustí znovu |
| záznam revize nemá povinné části | `-Zaver` vypíše, které | vrátí revizorovi, nebo pustí znovu |
| uzavření sprintu bez zařazených nálezů | `close-sprint.ps1 -Faze uzavreni` selže a vypíše je | zařadí |
| soubor otázek v neznámém tvaru | migrace ho nechá a ohlásí | převede ručně |
| migrace nad necommitnutými změnami | odmítne, jako dnes | commitne a spustí znovu |

## 6. Bezpečnost

- **Co revizor dostane.** Codex a pracant susceptoru jsou služba jiného dodavatele; se vstupem k nim
  odchází zdrojový kód projektu. Je to rozhodnutí autora pro každý projekt, ne výchozí chování, které
  by se zapnulo samo: cesta `codex` se použije jen tam, kde ji autor nechal v `-RevCesty`. Projekt,
  jehož kód ven nesmí, má `-RevCesty subagent`.
- **Tajemství.** Vstupní soubor obsahuje jen cesty a příkazy, žádné hodnoty z prostředí. Pravidlo pro
  revizora: nečte `.env`, úložiště tajemství ani soubory klíčů a jejich obsah nepíše do záznamu.
- **Pracovní soubory.** Nález ze symbolonu: zkušební profil aplikace s kopií uživatelské konfigurace zůstal
  v `dev/revize/` nesledovaný a neignorovaný. Složka `prace/` je proto v `.gitignore` od instalace a
  `check-dev.ps1` varuje před čímkoli nesledovaným vedle ní.
- **Zápis revizora.** Pojistkou není sandbox, ale kontrola po běhu (`-Zaver`). Sandbox Codexu
  `workspace-write` zápis do zdrojů technicky dovolí.
- **Schválení** nejde zapsat bez citace autora; ARCH tak nemůže schválit vlastní návrh omylem.
- **Model hrozeb.** Pojistky nástrojů chrání před **omylem**: zapomenutým krokem, zastaralým záznamem,
  revizí jiného sprintu nebo změnou po revizi. Před **úmyslným podvrhem** nechrání. Kdo smí zapisovat
  do repozitáře, umí pole **Ověřeno**, otisk i citaci autora sestavit ručně a žádný soubor v témže stromu
  to nezmění. Podvrh odhalí historie v gitu a lidská kontrola, ne nástroj. Proto se pojistka proti
  podvrhu nepřidává ([R-003](../revize/R-003-2026-12-01-sprint-evidence-a-revize.md) N4, zamítnuto
  autorem 2026-12-01).

## 7. Dopady

**Zpětná kompatibilita**

- Projekty na 0.14.x i na rozpracované 1.0.0 projdou migrací z 5.10. Stará čísla zůstávají dohledatelná.
- `new-polozka.ps1` zaniká; kdo ho volá z vlastních skriptů projektu, musí přejít na `new-zaznam.ps1`.
- Parametr `-Otazky` zaniká; `-RevModel` shodný s `-DevModel` instalátor nově odmítne.
- Čtyři říjnová zadání (BACKLOG 48–51) počítají se starou evidencí. Zadání k 51 zapisuje nálezy údržby
  jako `P-NNN`; nově to mají být `GAP`. Před GO se musí projít všechna čtyři.

**Provoz a měření**

- Každý sprint s kódem nese navíc jednu revizi a případně jedno kolo oprav.
- Do záznamu sprintu přibudou řádky **Výchozí commit**, **Revize**, **Doba revize**, **Nálezy revize**.
  Do `MERENI.md` RBAD: podíl revizí podle cesty a nezávislosti, medián doby revize, nálezy na sprint
  podle priority, podíl nálezů zamítnutých a nepotvrzených.
- Po deseti sprintech pilotu se z těch čísel rozhodne, jestli tempo sedí.

**Dokumentace**

- `v1.0.0/generovane/AGENTS.md`: tabulka zdrojů pravdy, kroky 2, 3, 8 a 9 průběhu, tabulka vlastnictví
  (řádky 5–7), tabulka nástrojů, odstavec o revizi. Bez nových dlouhých oddílů; podrobnosti jsou v `dev/`.
- `generovane/dev/evidence/README.md` (nový), `generovane/dev/revize/README.md`, `generovane/dev/README.md`,
  `generovane/dev/zadani/README.md`, `generovane/.claude/agents/rbad-rev.md`, `rbad-dev.md`.
- `seed/`: kostra `dev/evidence/`, zanikne `koncept/otevrene-otazky.md`, upraví se `dev/agent-architekt.md`.
- `docs/jak-to-funguje.md`, `docs/prubeh-vyvoje.puml`, `README.md`, `CHANGELOG.md` § Nevydáno.

## 8. Testování

Sada RBAD (`tests/`), všechno nad dočasnými projekty, bez sítě a bez skutečného Codexu.

| Co | Kde | Jak |
|---|---|---|
| založení čtyř druhů, čísla, `INDEX.md` | `test-instalace.ps1` | čtyři `new-zaznam.ps1`, kontrola souborů a přehledu |
| přechody stavů a jejich podmínky | `test-konzistence.ps1` | povolené projdou, nepovolené selžou s důvodem |
| schválení: bez citace, s otevřenou otázkou, s návrhem AI, `SPEC` bez revize návrhu | `test-konzistence.ps1` | čtyři odmítnutí, jedno přijetí |
| revize návrhu | `test-revize.ps1` | `-Rozsah navrh` připraví vstup se specifikací a jejími zdroji; záznam bez reprodukcí je platný; schválení s otiskem jiného textu selže, se změnou zapsanou k nálezům projde |
| snímek stromu | `test-revize.ps1` | starší necommitnutá změna revizi nezneplatní; změna souboru DEV a nový commit během revize ano; zápis ARCH do citací ne |
| rozsah po opravách | `test-revize.ps1` | opravný commit z konce sprintu je v rozsahu příští revize |
| opakované odevzdání a vrácení | `test-revize.ps1` | druhé odevzdání připíše do úlomku bez duplicit; `-Vratit` vrátí zadání i sprint |
| migrace: otevřený sprint, `obecne.md`, tabulka otázek s odpovědí, nepřevedený soubor otázek | `test-instalace.ps1` | odmítnutí; převod beze změny textu; `vyřešeno`; klíč `OTAZKY_NEPREVEDENO` |
| migrace: selhání po přesunu | `test-instalace.ps1` | vynucená chyba po přesunu souborů; pracovní strom i index jako před migrací, staged změny zachované |
| schválení při vypnutých citacích | `test-konzistence.ps1` | `-Vyrok` projde, `-Citace` selže s nápovědou |
| `new-sprint.ps1` a zdroj zadání | `test-konzistence.ps1` | pět řádků tabulky z 5.7 |
| čísla `Z` a sprintů přes 999 | `test-konzistence.ps1` | projekt se zadáním `Z-1000` a sprintem 1000 |
| souběh zakládání záznamů | `test-role-soubeh.ps1` | dva procesy, žádné stejné číslo |
| migrace z 0.14.x | `test-instalace.ps1` | vzorek s tabulkou i s oddíly, oba tvary souboru otázek |
| migrace z rozpracované 1.0.0 | `test-instalace.ps1` | `P-NNN` a `B-NNN` ve všech čtyřech stavech, zadání `čeká` se starým zdrojem |
| původní číslo v nástrojích | `test-konzistence.ps1` | `set-stav.ps1 -Id P-083` najde `REQ-00083` |
| `new-revize.ps1` tři kroky | nový `test-revize.ps1` | revizora nahradí skript, který zapíše záznam; platný, neúplný, se změnou mimo `dev/revize/` |
| uzavření sprintu | `test-revize.ps1` | bez revize selže; s nezařazeným nálezem selže; s otevřeným P1 selže; `-BezRevize` projde a zapíše důvod |
| opravné zadání ve sprintu | `test-revize.ps1` | `-Pridat` vrátí sprint do `běží`, druhé odevzdání projde |
| texty a parser | `test-texty.ps1`, `test-parser.ps1` | nové šablony a skripty |

**Ručně, jednou, před vydáním 1.0.0:**

1. Migrace nad kopií symbolonu; projít výpis instalátoru a namátkou deset záznamů z každého druhu.
2. Jedna skutečná revize Codexem nad kopií symbolonu a jedním jeho sprintem: ověří spuštění, sandbox
   a to, že šablona záznamu jde vyplnit.
3. Táž revize místním subagentem, pro srovnání nálezů a doby.

## 9. Zvažované varianty

| Varianta | Proč ano | Proč ne | Výsledek |
|---|---|---|---|
| stejná struktura jako CLM (`Resolved/`, stav jen v hlavičce, závažnost v názvu) | tytéž prompty v obou světech | mechanika pro souběh lidí, kterou RBAD nepotřebuje; autor rozhodl 55.1 a 55.3 | zamítnuta |
| nechat `P` a `B`, přidat jen `G` a `S` | menší migrace | dva světy čísel; autor rozhodl 55.2 | zamítnuta |
| `dev/pozadavky/`, `dev/chyby/` a dvě nové složky | méně přesunů | čtyři README s týmž mechanismem, překlad druh → složka | zamítnuta (Q2) |
| pět číslic i pro zadání a sprinty | jednotný vzhled | stovky přejmenování bez užitku | zamítnuta (Q3) |
| ponechat otázky `N.M` vedle `Qn` | zvyk | kolize čísel mezi čtyřmi řadami | zamítnuta (Q4) |
| revize návrhu jen na pokyn autora | levnější | ARCH by kontroloval vlastní specifikaci | zamítnuta (Q8) |
| revize jen před vydáním minor a major | levnější | autor rozhodl jinak; tři revize symbolonu našly P1 pokaždé | zamítnuta |
| revize v odděleném worktree vždy | revizor nemůže nic rozbít | instalace závislostí před každou revizí | jen mimo sprint (Q6) |
| po opravě nálezů nová plná revize | jistota | sprint se nemusí nikdy uzavřít; autor rozhodl 56.9 | zamítnuta |
| jeden krok `new-revize.ps1`, který revizora sám pustí | jednodušší | susceptor a subagenta skript pustit neumí | zamítnuta |
| sprint uzavírá DEV jako dnes a revize běží po něm | žádná změna nástroje | uzavřený sprint se zpětně neotevírá, opravy P1 by neměly kam | zamítnuta |

## 10. Otevřené otázky

Žádná otevřená. Verze 0.1 jich měla devět, každou s navrženou odpovědí; autor je 2026-11-30 potvrdil
všechny najednou („Ano, platí“). Odpovědi jsou promítnuté do textu a otázky z něj odstraněné, jak to
specifikace sama předepisuje v 5.6; tady zůstává stopa.

| Otázka | Rozhodnutí | Kde je v textu |
|---|---|---|
| Q1 | „znění se nekopíruje“ platí jen mezi záznamy evidence; do zadání se hodnoty dál opisují | 5.2 |
| Q2 | jedna složka `dev/evidence/` se čtyřmi podsložkami | 5.3 |
| Q3 | zadání, sprinty, citace a revize si nechávají tvar čísel; nástroje zvládnou tři a víc číslic | 5.3 |
| Q4 | otázky `N.M` se nově nepoužívají, nahrazuje je `Qn` a `GAP` | 5.6 |
| Q5 | pro „pusť sprint“ se citace nevyžaduje | 5.7 |
| Q6 | revize po sprintu běží v pracovním stromu, worktree jen mimo sprint | 5.12 |
| Q7 | revizor smí číst architekturu; koncept, citace a evidenci ne | 5.13 |
| Q8 | revize návrhu je u `SPEC` povinná před schválením (rozhoduje i BACKLOG 56.4) | 5.7, 5.16 |
| Q9 | revize po sprintu platí i pro sprint nad jediným zadáním | 5.11 |

Mimo tuhle specifikaci zůstávají otázky 56.1, 56.3 a 56.5 v [BACKLOG.md](../BACKLOG.md); 56.3 je tu
zapracovaná jako návrh (5.12, 5.13).

### Zařazení nálezů revize R-002

Revizi návrhu nad verzí 0.2 udělal Codex (`gpt-6.1-sol`, jiný dodavatel), záznam je
[R-002](../revize/R-002-2026-11-30-navrh-evidence-a-revize.md). Záznam v `revize/` se podle pravidel RBAD
neupravuje, proto je jeho zařazení tady. Všech třináct nálezů ARCH ověřil proti kódu a přijal; žádný
nezamítl a žádný nepotřeboval rozhodnutí autora, jeden (N6) je ale rozhodnutí ARCH o chování projektů,
které autor může zvrátit.

| Nález | Rozhodnutí | Kde je v textu |
|---|---|---|
| [P1] N1 obnova git indexu po `git mv` | zapracováno: migrace `git mv` nepoužívá a index nemění | 5.10, 5.17, 8 |
| [P2] N2 otevřený sprint bez výchozího commitu | zapracováno: migrace s otevřeným sprintem se odmítne | 5.10, 5.17, 8 |
| [P2] N3 `obecne.md` | zapracováno: převod beze změny textu | 5.10, 8 |
| [P2] N4 tabulka otázek s odpovědí | zapracováno: mapování všech pěti sloupců | 5.10, 8 |
| [P2] N5 nepřevedený soubor otázek | zapracováno: klíč `OTAZKY_NEPREVEDENO` | 5.10, 8 |
| [P2] N6 vypnuté citace | zapracováno, **rozhodl ARCH**: `-Vyrok` místo `-Citace`; podpora vypnutých citací zůstává | 5.7, 5.9, 5.15, 8 |
| [P2] N7 revize návrhu bez vazby na text | zapracováno: pole **Předmět** s otiskem těla | 5.7, 5.16, 5.17, 8 |
| [P2] N8 uzavření s cizí nebo neplatnou revizí | zapracováno: řádek **Revize** zapisuje jen úspěšný `-Zaver` | 5.13, 5.15 |
| [P2] N9 `git status` nedokládá zásah revizora | zapracováno: snímek stromu, výjimka pro cesty ARCH | 5.13, 8 |
| [P2] N10 opravy mimo rozsah příští revize | zapracováno: rozsah od posledního revidovaného commitu | 5.13, 5.14, 8 |
| [P2] N11 úlomek changelogu při druhém odevzdání | zapracováno: atomické připsání bez duplicit | 5.15, 8 |
| [P2] N12 vrácení odevzdané opravy | zapracováno: `new-sprint.ps1 -Vratit` | 5.9, 5.14, 5.17, 8 |
| [P2] N13 `test-revize.ps1` mimo `tests/run.ps1` | zapracováno: úkol 6 | 11 |

Ověřeno čtením: `install.ps1:250` (`Restore-FromJournal` vrací přesuny přes `IO.File.Move`, index neřeší),
`install.ps1` nemá žádnou kontrolu otevřeného sprintu, `tests/run.ps1:14` má pevný seznam pěti sad,
`install.ps1:583` instaluje bez citací při `-Citace vypnuto`.

## 11. Rozpad na úkoly

Úkoly pro session RBAD; každý dostane zadání v `docs/` jako říjnová čtyři. Pořadí je pořadí práce.

| # | Úkol | Závisí na | Hlavní soubory |
|--:|---|---|---|
| 1 | Knihovna: čtyři druhy, pět číslic, **Původní ID**, počítání otázek, jeden `INDEX.md`; čísla `Z` a sprintů přes 999 ve všech nástrojích | — | `rbad-lib.ps1`, nástroje sprintu z 5.9 |
| 2 | Šablony a pravidla evidence; kostra v seedu | 1 | `dev/evidence/README.md`, `seed/` |
| 3 | `new-zaznam.ps1`, `set-stav.ps1` se stavy a schvalováním, `get-otazky.ps1` | 1, 2 | `generovane/tools/` |
| 4 | Podmínky zdroje v `new-sprint.ps1`, **Výchozí commit**, nové invarianty `check-dev.ps1` | 3 | `new-sprint.ps1`, `check-dev.ps1` |
| 5 | Migrace z 0.14.x a z rozpracované 1.0.0, soubor otázek, zánik `-Otazky` | 1–3 | `install.ps1` |
| 6 | Revize: pravidla, šablona, `rbad-rev.md`, `new-revize.ps1` se snímkem stromu a polem **Předmět**, `-RevCesty`, `.gitignore`; zapojit `test-revize.ps1` do `tests/run.ps1` | 1, 3 | `dev/revize/README.md`, `generovane/tools/`, `install.ps1`, `tests/run.ps1` |
| 7 | Dvě fáze `close-sprint.ps1` se slučováním úlomku, `new-sprint.ps1 -Pridat` a `-Vratit`, řádky záznamu sprintu | 4, 6 | `close-sprint.ps1`, `new-sprint.ps1`, `dev/README.md` |
| 8 | `AGENTS.md`, `rbad-dev.md`, `dev/zadani/README.md`, `docs/`, `README.md`, `CHANGELOG.md` | 1–7 | šablony a dokumentace |
| 9 | Zkouška nad kopií symbolonu: migrace, revize Codexem, revize subagentem | 1–8 | bez změn; výsledek do `MERENI.md` |

Testy z kapitoly 8 vznikají s úkolem, kterého se týkají, ne na konci.

## 12. Historie změn

| Verze | Datum | Kdo | Co se změnilo |
|---|---|---|---|
| 0.1 | 2026-11-30 | ARCH | První návrh k připomínkám |
| 0.2 | 2026-11-30 | ARCH | Autor potvrdil odpovědi Q1–Q9; promítnuty do textu, otázky odstraněny. Revize návrhu je u `SPEC` podmínkou schválení (5.7, 5.16) |
| 0.3 | 2026-11-30 | ARCH | Zapracováno všech 13 nálezů revize R-002 (kapitola 10); výsledek zkoušky Codex CLI do kapitoly 2 |
| 0.3 | 2026-11-30 | autor | Schváleno beze změny textu („Ano, schvaluji“); změněno jen pole **Stav** a úvodní odstavec |
| 0.4 | 2026-12-01 | ARCH | Kapitola 6 doplněna o model hrozeb: pojistky chrání před omylem, ne před úmyslným podvrhem. Zamítnutí nálezu N4 revize R-003 schválil autor („ok go“). § 5.7 sjednocen s opravou N7: výjimka z otisku chce řádek historie se jménem konkrétního nálezu. § 5.14: `-Vratit` po revizi chce `-Nalez` (R-003 N8) |
