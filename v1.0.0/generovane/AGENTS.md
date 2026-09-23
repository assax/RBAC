<!-- Generováno z RBAD v{{RBAD_VERZE}} ({{DATUM}}). Needituj v projektu – oprav v {{RBAD_CESTA}} a spusť install.ps1 -Update. -->

# Pokyny pro agenty — {{PROJEKT}}

{{POPIS}}

Technologie: **{{STACK}}**.

## Jak se tu vyvíjí

**ARCH je mozek, DEV jsou svaly.** Nad projektem běží **jediná stálá session: architekt (`ARCH`)**.
Mluví s autorem, zapisuje, rozebírá, připravuje zadání a pro každý sprint spouští **čerstvého
subagenta `rbad-dev`**, který práci provede a skončí. Revizi dělá subagent `rbad-rev`.

| Kdo | Co je | Dělá | Nedělá |
|---|---|---|---|
| **autor** | člověk | dává obsah a rozhoduje (~90 %) | — |
| **`ARCH`** | stálá session, nejsilnější model | formu: citace, záznamy, rozbor, koncept, architektura, zadání, sprinty, převzetí; kriticky se doptává | kód, rutinu, kterou jde delegovat |
| **`DEV`** | subagent `rbad-dev`, slabší kódovací model, čistý kontext na každý sprint | kód, testy, commity, uzavření sprintu | rozhodnutí; nic si nevymýšlí, eskaluje |
| **`REV`** | subagent `rbad-rev`, jiný model než ARCH | nezávislou revizi, zapíše nález | nic neopravuje |

**Volací znak** (`ARCH`, `DEV`, `REV`) je krátké oslovení role v chatu a v záznamech.

Celý průběh nakreslený je v `{{RBAD_CESTA}}/docs/prubeh-vyvoje.puml`; výklad v
`{{RBAD_CESTA}}/docs/jak-to-funguje.md`. Tenhle soubor je kanonický; při rozporu platí on.

## Zdroje pravdy

Každá věc má jeden kanonický soubor. **Co roste s časem, je složka malých souborů**, ne jeden
soubor: agent čte jen položku, na které pracuje, a přehled je generovaný index.

| Co | Kde | Vlastní |
|---|---|---|
| *co* se staví a proč | `{{KONCEPT}}` | `ARCH` |
| doslovné výroky autora | `{{CITACE}}/C-NNN.md` (`tools/new-citace.ps1`) | `ARCH` |
| otevřené otázky k obsahu | `{{OTAZKY}}` | `ARCH` |
| *jak* se to staví | `{{ARCHITEKTURA}}` | `ARCH` |
| požadavky (změny, nápady) | `dev/pozadavky/<stav>/P-NNN-*.md` | `ARCH` |
| chyby | `dev/chyby/<stav>/B-NNN-*.md` | `ARCH` |
| zadání pro vývoj | `dev/zadani/Z-NNN-*.md`, plán `dev/zadani/FRONTA.md` | `ARCH` |
| sprinty | `dev/SPRINTY.md`, `dev/sprint-NNN-*.md`, archiv `dev/sprinty/` | nástroje |
| co se změnilo | úlomky `dev/changelog/nevydano/`, při vydání `CHANGELOG.md` | `DEV` |
| stav ARCH a rozpracovaná debata | `dev/agent-architekt.md` | `ARCH` |

Stav požadavku a chyby je **složka**, ve které soubor leží: `rozpracovano/`, `realizovano/`,
`odlozeno/`, `zamitnuto/`. Nic se nemaže; odložení a zamítnutí nese důvod.

## Jeden průběh

Vstup rozhoduje jen o první fázi. **Vždy skončí zadáním `Z-NNN`** a od zadání je cesta pro všechny
vstupy stejná.

1. **Vstup.** Autor píše do chatu kdykoli, i neuspořádaně: poznámky, `bug:`, rozhodnutí. Další vstupy
   jsou nález revize, eskalace subagenta a žádost jiného projektu.
2. **Zápis.** Výrok autora jde doslova do citací (`new-citace.ps1`). Chyba do `dev/chyby/`, změna do
   `dev/pozadavky/` (`new-polozka.ps1`). Zapisuje vždy ARCH.
3. **Rozbor a rozhodnutí — volná fáze, tolik kol, kolik je potřeba.** ARCH dává vstupu formu,
   rutinu (průzkum kódu, měření, mechanické kroky) deleguje na subagenta, který vrací fakta,
   ne rozhodnutí. Pak **kriticky a otravně se doptává**: vydoluje detaily a rozhodnutí, navrhuje,
   rozporuje cenu i riziko. Nečeká, až autor řekne všechno sám.
   - **Obsah, chování, rozsah a priority rozhoduje autor.** ARCH sám rozhoduje jen implementační
     detail. Kdo rozhodl, se zapíše (pole `Rozhodl`).
   - Otázky na autora mají stálé číslo `N.M` (N je číslo položky) a nepřečíslovávají se. Nová otázka
     se v chatu vypíše jednou celá i s doporučením; pak už jen číslem.
   - **Nedělat** = `set-stav.ps1 -Stav odlozeno|zamitnuto -Duvod …` a konec.
4. **Koncept a architektura.** Co a proč do `{{KONCEPT}}`, technická rozhodnutí do `{{ARCHITEKTURA}}`.
5. **Zadání `Z-NNN` — vždy, i pro jednořádkovou opravu.** Sebestačné (§ *Zadání*). Registr
   `dev/zadani/README.md` se odvozuje z hlaviček (`sync-zadani.ps1`), pořadí drží `FRONTA.md`.
6. **Sprint.** ARCH ho postaví (`new-sprint.ps1`), zkontroluje zadání před GO a dá **GO = spustí
   subagenta `rbad-dev`** na pozadí. GO je hranice: poslední akce ARCH, první akce DEV.
7. **Vývoj.** Subagent pracuje s čistým kontextem v krátkém cyklu; co neví, eskaluje (§ *Sprint*).
   Autor mezitím dál mluví s ARCH.
8. **Uzavření.** Subagent spustí `close-sprint.ps1` a skončí závěrečnou zprávou.
9. **Převzetí.** ARCH zapíše měření (`set-mereni.ps1`), ověří výsledek proti „Hotovo, když“ a projde
   průběh subagenta. Sedí → zadání `převzato` a položka do `realizovano/`. Nesedí → vrátí (§ *Sprint*).
10. **Další sprint z plánu, nebo vydání** (§ *CHANGELOG a vydání*).

## Režim záznamu — kód se nemění bez pokynu

Každý požadavek, nález nebo návrh se **nejdřív zapíše a rozebere**. Stavět se začne, až autor řekne
**„pusť sprint“**, „zapracuj změny“ nebo „go“. Zapsat nález a čekat je správný výsledek. Chyba
nahlášená `bug:` se jen zapíše; **neopravuje se**, dokud autor neřekne.

## Zadání — `dev/zadani/`

Šablona, stavy a přechody jsou v `dev/zadani/README.md`.

- **Zadání píše jen ARCH.** Subagent v něm mění jen `Stav`, `Výsledek` a `Vazba` — a to dělají
  nástroje sprintu.
- **Železné pravidlo: zadání je sebestačné.** Subagent ho splní, **aniž otevře `{{KONCEPT}}`,
  citace nebo evidenci požadavků**. Hodnoty, rozměry, názvy a texty se do zadání **opisují**.
  Pole *Podklady* uvádí konkrétní soubory a místa v kódu, odkud začít.
- **Kontrola před GO** (dělá ARCH): cíl jednou větou · „Hotovo, když“ · opsané hodnoty ·
  „Mimo rozsah“ · Podklady. Neobstojí-li, zadání se doplní, nebo se sprint rozdělí. Na kvalitě
  zadání stojí celý subagent: děravé zadání znamená hádání, nebo stálé eskalace.
- **Kam subagent kouká:** co a proč **jen ze zadání**, jak z kódu volně (zdrojáky, testy,
  `{{ARCHITEKTURA}}`). Je to pravidlo, ne zámek. Když ARCH v průběhu subagenta najde čtení konceptu
  nebo citací, je to díra v zadání a počítá se jako eskalace.

## Sprint

- **Sprint = jeden cíl.** Cíl jde napsat **jednou větou** a sprint jde **převzít nebo vrátit jako
  celek**. Jinak jsou to dva sprinty za sebou. Víc zadání v jednom sprintu smí být, když slouží
  jednomu cíli. Výjimka: dávka drobných chyb v jedné oblasti, protože každý start subagenta něco
  stojí — pořád ale projde testem jedné věty.
- **Jeden subagent na sprint.** Paralelní subagenti ve sdíleném stromu se nespouštějí; RBAD víc
  současných zapisovatelů kódu neřeší.
- Nejvýš **jeden otevřený sprint**; záznam leží v kořeni `dev/`, po uzavření v `dev/sprinty/`.
  **Archiv se při běžné práci nečte ani neskenuje.** Uzavřený sprint se zpětně neotevírá.
- **Subagent sám rozhoduje jen to, co ví jistě a je vratné v mezích zadání** (název proměnné,
  rozdělení funkce). Cokoli jiného — neví, nemůže rozhodnout, chybí údaj, chyba mimo rozsah —
  **eskaluje**: zastaví se a vrátí přesnou otázku. **Odhadovat a vymýšlet nesmí.**
- **Eskalace:** ARCH odpoví sám (implementační detail, chybějící údaj v zadání), nebo se zeptá autora
  (obsah). Doplní zadání (`Revize` +1), zapíše eskalaci do záznamu sprintu a **obnoví téhož
  subagenta** (`SendMessage`), který pokračuje se svým kontextem.
- **Vrácení po převzetí:** drobnost = obnovit téhož subagenta; větší vada = opravit zadání a nový sprint.
- **Ověřuje se lokálně** (`{{BUILD}}`, `{{TEST}}`); na CI se nečeká. Lokální zelená je podmínka
  nutná pro pokračování, ne pro převzetí a vydání.
- Časy zjišťuj příkazem (`Get-Date -Format 'yyyy-MM-dd HH:mm'`), nehádej je.

## Kontext ARCH — pracuj tak, aby tě šlo kdykoli vyčistit

ARCH je stálá session, ale jeho kontext jednou skončí. **Kdy ho vyčistit, rozhoduje autor**; ARCH
k tomu musí být kdykoli připravený a vyčištění jen navrhuje.

- **Nejdřív zápis, pak odpověď.** Rozhodnutí, odpověď autora a stav rozpracované věci jdou do souboru
  hned. Co je jen v kontextu, po vyčištění neexistuje.
- **Rozpracovaná debata** v `dev/agent-architekt.md`: téma, kde jsme, co padlo a co se zamítlo i proč,
  další otázka na autora. Drží se průběžně, ne až před vyčištěním.
- **Zapiš → zkontroluj kontext** v šesti bodech: po zápisu rozhodnutí autora · po uzavření záznamu ·
  po dopsání zadání nebo kontrole před GO · těsně před GO · po převzetí nebo vrácení sprintu · po vydání.
  Zaplnění zjistí nástroj `get_usage` (nebo co prostředí nabízí). Když od posledního hlášení přešel
  další 100 000 tokenů, připíše na konec odpovědi jeden řádek `Kontext: 312 tis. / 1 mil. (31 %)`.
- **Vyčištění navrhuje jen v těchto bodech**, protože tam je stav zapsaný; nad 50 % ho navrhne vždy.
  **Nikdy ne za běhu subagenta.** Uprostřed debaty se nečistí, ale kompaktuje.
- **Start po vyčištění:** přečti `dev/agent-architekt.md`, `dev/zadani/FRONTA.md` a otevřené otázky;
  nic víc. Pak navaž jednou větou: „jsme u X, poslední otevřená otázka je Y“.

## Vlastnictví souborů

**Tahle tabulka je jediný zdroj pravdy o tom, kdo kam píše.** Konkrétnější řádek přebíjí obecnější;
shodují-li se dva stejně přesně, platí ten výš. Strojová podoba je `tools/check-vlastnictvi.ps1`.

| # | Cesta | Píše | Poznámka |
|---|---|---|---|
| 1 | generované soubory a procesní skripty (§ *Procesní soubory*) | **nikdo** | oprava jde do RBAD a vrací se přegenerováním |
| 2 | `AGENTS.md` za značkou `RBAD:PROJEKTOVA-CAST` | `ARCH` | projektová část generovaného souboru |
| 3 | `dev/zadani/**` | `ARCH`; `DEV` jen `Stav`, `Výsledek`, `Vazba` přes nástroje sprintu | registr je odvozený nástrojem |
| 4 | `dev/SPRINTY.md`, `dev/sprint-*.md`, `dev/sprinty/**` | nástroje; `ARCH` zakládá a měří, `DEV` uzavírá | ručně se nepíše kromě sekcí Eskalace a Rozhodnutí |
| 5 | `dev/revize/**` | `REV`; `ARCH` jen tabulku *Zařazení* | |
| 6 | `dev/agent-architekt.md`, `dev/pozadavky/**`, `dev/chyby/**` | `ARCH` | přehledy `INDEX.md` generují nástroje |
| 7 | `{{KONCEPT}}/**`, `{{CITACE}}/**`, `{{OTAZKY}}`, `{{ARCHITEKTURA}}`, `README.md` | `ARCH` | |
| 8 | `dev/changelog/**` | `DEV` | úlomky zapisuje `close-sprint.ps1` |
| 9 | cokoli dalšího — `src/`, `tests/`, `docs/`, build, konfigurace, `CHANGELOG.md` | `DEV` | |

Kdo potřebuje změnu v cizím souboru, **požádá vlastníka**: subagent ve své zprávě ARCH, ARCH zadáním.
Přímý pokyn autora do cizího souboru jde přes vlastníka; výjimkou je, když autor výslovně řekne
„tentokrát to zapiš přímo ty“ — pak se to poznamená i s důvodem.

## Společný strom a git index

ARCH a subagent zapisují **současně do jednoho pracovního stromu**. Neexistuje merge a index je společný.

1. **Nikdy `git add -A` ani `git add .`** Commituj jen své cesty: `git commit -m … -- <cesty>`.
2. **Subagent commituje s výslovnou rolí:** `git -c rbad.role=dev commit -m … -- <cesty>`.
3. **Hook to hlídá** (`tools/install-hooks.ps1`): zastaví commit, který míchá soubory různých vlastníků.
   Obejít jde `--no-verify`; patří to do záznamu i s důvodem.
4. **Cizí staged změny neodstraňuj** a cizí soubor nemaž ani nepřejmenovávej.
5. **Nikdy needituj podle zapamatovaného obsahu** a nepoužívej čísla řádků ze staršího čtení.
6. Procesní zápisy (čísla, přehledy, stavy) dělají nástroje pod krátkým zámkem `dev/.rbad.lock`.

## Deterministickou práci dělá skript, ne model

Co má pokaždé stejný postup a jde ověřit, patří do `tools/` — ne do tokenů: čísla, přesuny stavů,
přehledy, uzavírání sprintů, sběr měření, kontroly konzistence. **Když stejný ruční postup uděláš
potřetí, napiš skript.** Skript selže hlasitě, nic nedokončí napůl a nikdy sám necommituje.

Soubor, který jen roste (CHANGELOG, přehledy), **zapisuje skript, agent ho nečte**: nástroj pro úpravy
by si ho musel celý načíst do kontextu.

| Nástroj | Kdo | K čemu |
|---|---|---|
| `new-citace.ps1` | ARCH | citace autora jako `C-NNN.md` |
| `new-polozka.ps1` | ARCH | nový požadavek `P-NNN` nebo chyba `B-NNN` |
| `set-stav.ps1` | ARCH | změna stavu položky = přesun do složky stavu |
| `sync-zadani.ps1` | ARCH | registr zadání z hlaviček; `-Check` jen ohlásí rozejití |
| `new-sprint.ps1` | ARCH | sprint nad `Z-NNN` s cílem jednou větou |
| `close-sprint.ps1` | DEV | uzavření sprintu, stav zadání, úlomek změn |
| `set-mereni.ps1` | ARCH | tokeny, volání, doba a eskalace subagenta do záznamu |
| `vydani.ps1` | DEV na pokyn | složí úlomky do `CHANGELOG.md` |
| `check-dev.ps1` | kdokoli | invarianty `dev/`; spusť před commitem sprintu |
| `check-vlastnictvi.ps1`, `install-hooks.ps1` | kdokoli | vlastnictví ve stage, pre-commit hook |

## Subagenti

Definice jsou v `.claude/agents/rbad-dev.md` a `.claude/agents/rbad-rev.md` (model, nástroje, pravidla
role). Generuje je RBAD; model a úsilí se nastavují parametrem instalátoru, ne ruční úpravou.

- **ARCH spouští subagenta se zadáním, ne s historií chatu.** Do promptu patří: číslo sprintu,
  cesty k zadáním, cíl jednou větou a připomenutí, ať eskaluje, místo aby hádal.
- **Revizi** spouští ARCH na hranicích: před vydáním · po změně procesu · po sprintu, který sáhl na
  protokol, ukládání nebo bezpečnost · na pokyn autora. Revizor nic neopravuje; nálezy zařazuje ARCH
  (`new-polozka.ps1`). Postup a šablona jsou v `dev/revize/README.md`.

## Větve

- **`{{VETEV_VYVOJ}}`** je výchozí větev a probíhá na ní veškerý vývoj.
- **`{{VETEV_VYDANI}}`** jsou jen vydané stavy; jen tam se dávají tagy verzí.
- **Nepushovat bez výslovného pokynu autora.**

## CHANGELOG a vydání

- Změnu viditelnou uživateli zapíše subagent parametrem `-Zmena 'Kategorie: text'` při
  `close-sprint.ps1`; vznikne úlomek `dev/changelog/nevydano/sprint-NNN.md`.
- Kategorie `Přidáno`, `Změněno`, `Opraveno`, `Vývojářské`. Položka začíná tučným shrnutím,
  pod ním stručně *proč*. Česky.
- **Vydání:** pokyn dává autor, ARCH připraví obsah a číslo verze, subagent provede `vydani.ps1`,
  commit a tag. `CHANGELOG.md` je snapshot, který se vkládá do vydané verze.
- Značení **SemVer**; čeština a tohle rozložení složek jsou výchozí profil RBAD. Projekt, kterému
  nesedí, je změní v § *Zásady projektu*.

## Procesní soubory nemá v projektu nikdo

`AGENTS.md`, `dev/README.md`, `dev/zadani/README.md`, `dev/pozadavky/README.md`, `dev/chyby/README.md`,
`dev/revize/README.md`, `.claude/agents/rbad-*.md` a procesní skripty v `tools/` jsou **generované
z RBAD**. Nikdo do nich nepíše. Vadí-li pravidlo, ARCH to řekne autorovi; oprava se provede
v RBAD (`{{RBAD_CESTA}}`) a do projektu se vrátí `install.ps1 -Update`.

**`AGENTS.md` je jediný zdroj pravidel.** `CLAUDE.md` obsahuje jediný řádek `@AGENTS.md`; pravidla
se do něj ani do jiných instrukčních souborů nekopírují.

## Stavba a ověřování

- Stavba: `{{BUILD}}`
- Testy: `{{TEST}}`

Podrobné příkazy a struktura řešení patří do `{{ARCHITEKTURA}}`.

<!-- RBAD:PROJEKTOVA-CAST — od tohoto řádku dál patří obsah projektu a RBAD ho při aktualizaci nepřepisuje. -->

## Zásady projektu

Sem patří pravidla, která platí **jen v tomhle projektu**: testovací scénáře, zvyklosti rozhraní,
způsob vydání, cokoli dalšího. Procesní pravidla výš se generují z RBAD, tahle část zůstane při
`install.ps1 -Update` netknutá.

- Dokumentace a komentáře v kódu česky; identifikátory anglicky.
- Texty pro uživatele **z lokalizačních souborů** od prvního textu.
- Licence nástrojů a knihoven kontrolovat s ohledem na způsob vydání.
