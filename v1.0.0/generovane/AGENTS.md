<!-- Generováno z RBAD v{{RBAD_VERZE}} ({{DATUM}}). Needituj v projektu – oprav v {{RBAD_CESTA}} a spusť install.ps1 -Update. -->

# Pokyny pro agenty — {{PROJEKT}}

{{POPIS}}

Technologie: **{{STACK}}**.

## Jak se tu vyvíjí

**ARCH je mozek, DEV jsou svaly.** Nad projektem běží **jediná stálá session: architekt (`ARCH`)**.
Mluví s autorem, zapisuje, rozebírá, připravuje zadání a pro každý sprint spouští **čerstvého
subagenta `rbad-dev`**, který práci provede a skončí. Po každém sprintu s kódem běží revize: revizor
jiného dodavatele, nebo subagent `rbad-rev`.

| Kdo | Co je | Dělá | Nedělá |
|---|---|---|---|
| **autor** | člověk | dává obsah a rozhoduje (~90 %) | — |
| **`ARCH`** | stálá session, nejsilnější model | formu: citace, záznamy, rozbor, koncept, architektura, zadání, sprinty, revize a zařazení nálezů, uzavření sprintu, převzetí; kriticky se doptává | kód, rutinu, kterou jde delegovat |
| **`DEV`** | subagent `rbad-dev`, slabší kódovací model, čistý kontext na každý sprint | kód, testy, commity, odevzdání sprintu | rozhodnutí; nic si nevymýšlí, eskaluje |
| **`REV`** | Codex, pracant jiného dodavatele, nebo subagent `rbad-rev` s jiným modelem než DEV | nezávislou revizi, zapíše nálezy | nic neopravuje, necommituje |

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
| otevřené otázky k obsahu | záznamy `GAP` v `dev/evidence/gap/` a otázky `Qn` u textu (`tools/get-otazky.ps1`) | `ARCH` |
| *jak* se to staví | `{{ARCHITEKTURA}}` | `ARCH` |
| evidence: požadavky `REQ`, chyby `BUG`, otevřená rozhodnutí a dluh `GAP`, návrhy řešení `SPEC` | `dev/evidence/<druh>/<stav>/REQ-NNNNN-*.md` …, pravidla `dev/evidence/README.md` | `ARCH` |
| zadání pro vývoj | `dev/zadani/Z-NNN-*.md`, plán `dev/zadani/FRONTA.md` | `ARCH` |
| sprinty | `dev/SPRINTY.md`, `dev/sprint-NNN-*.md`, archiv `dev/sprinty/` | nástroje |
| revize | `dev/revize/R-NNN-*.md`, pravidla `dev/revize/README.md` | `REV`, zařazení nálezů `ARCH` |
| co se změnilo | úlomky `dev/changelog/nevydano/`, při vydání `CHANGELOG.md` | `DEV` |
| stav ARCH a rozpracovaná debata | `dev/agent-architekt.md` | `ARCH` |

Stav záznamu evidence je **složka**, ve které soubor leží (`rozpracovano/`, `realizovano/`,
`odlozeno/`, `zamitnuto/`), a přesněji pole **Stav**; obojí zapisují nástroje. Na záznam se odkazuje
jen číslem (`BUG-00131`). Nic se nemaže; odložení a zamítnutí nese důvod.

## Jeden průběh

Vstup rozhoduje jen o první fázi. **Vždy skončí zadáním `Z-NNN`** a od zadání je cesta pro všechny
vstupy stejná; jen `GAP` smí skončit samotným rozhodnutím.

1. **Vstup.** Autor píše do chatu kdykoli, i neuspořádaně: poznámky, `bug:`, rozhodnutí. Další vstupy
   jsou nález revize, eskalace subagenta a žádost jiného projektu.
2. **Zápis.** Výrok autora jde doslova do citací (`new-citace.ps1`). Vstup jde do evidence jako
   záznam jednoho ze čtyř druhů (`new-zaznam.ps1`): chyba `BUG`, nové chování `REQ`, otevřené
   rozhodnutí nebo dluh `GAP`, větší návrh řešení `SPEC`. Zapisuje vždy ARCH.
3. **Rozbor a rozhodnutí — volná fáze, tolik kol, kolik je potřeba.** ARCH dává vstupu formu,
   rutinu (průzkum kódu, měření, mechanické kroky) deleguje na subagenta, který vrací fakta,
   ne rozhodnutí. Pak **kriticky a otravně se doptává**: vydoluje detaily a rozhodnutí, navrhuje,
   rozporuje cenu i riziko. Nečeká, až autor řekne všechno sám.
   - **Obsah, chování, rozsah a priority rozhoduje autor.** ARCH sám rozhoduje jen implementační
     detail. Kdo rozhodl, se zapíše (pole `Rozhodl`).
   - Otázka na autora stojí **u textu záznamu** jako `Qn` a zvenku se na ni odkazuje `REQ-00083 Q2`.
     ARCH smí odpověď jen navrhnout se značkou `(návrh, AI)`, nikdy za autora odpovědět. Otázka,
     která záznam přesahuje, je `GAP`. Nová otázka se v chatu vypíše jednou celá i s doporučením;
     pak už jen číslem. Otevřené vypíše `get-otazky.ps1`.
   - **Schválení** `REQ` a `SPEC` dává autor, ARCH ho jen zapíše s citací:
     `set-stav.ps1 -Id REQ-00083 -Stav schvaleny -Citace C-057` (při vypnutých citacích
     `-Vyrok 'doslovný text autora'`). Nejde s otevřenou otázkou a u `SPEC` jen po platné revizi
     návrhu (`-Revize R-NNN`). Podrobně `dev/evidence/README.md` § *Schvalování*.
   - **Nedělat** = `set-stav.ps1 -Stav odlozeno|zamitnuto -Duvod …` a konec.
4. **Koncept a architektura.** Co a proč do `{{KONCEPT}}`, technická rozhodnutí do `{{ARCHITEKTURA}}`.
5. **Zadání `Z-NNN` — vždy, i pro jednořádkovou opravu.** Sebestačné (§ *Zadání*); pole **Zdroj**
   nese číslo záznamu evidence. Registr `dev/zadani/README.md` se odvozuje z hlaviček
   (`sync-zadani.ps1`), pořadí drží `FRONTA.md`.
6. **Sprint = dávka zadání.** ARCH do něj zařadí **všechna připravená zadání** (nejvýš {{SPRINT_MAX}}),
   určí pořadí, postaví ho (`new-sprint.ps1`), zkontroluje zadání před GO a dá **GO = spustí
   subagenta `rbad-dev`** na pozadí. GO je hranice: poslední akce ARCH, první akce DEV.
7. **Vývoj.** Subagent dělá zadání postupně; po každém pustí **dílčí ověření dotčené části**
   a zapíše ho (`set-zadani.ps1`). Co neví, eskaluje (§ *Sprint*). Autor mezitím dál mluví s ARCH.
8. **Odevzdání, revize a uzavření.** Po posledním zadání subagent pustí **jednou plné ověření**,
   případnou regresi opraví (§ *Sprint*), sprint **odevzdá** (`close-sprint.ps1 -Faze odevzdani`)
   a skončí závěrečnou zprávou. Sprint, který změnil kód, pak projde **revizí** (§ *Subagenti*):
   ARCH nálezy zařadí, P1 nechá opravit v témže sprintu a sprint **uzavře**
   (`close-sprint.ps1 -Faze uzavreni`; sprint bez změny kódu s `-BezRevize 'důvod'`).
9. **Převzetí — po zadáních, s nálezy revize v ruce.** ARCH zapíše měření (`set-mereni.ps1`), každé
   zadání ověří proti „Hotovo, když“ a projde průběh subagenta. Sedí → zadání `převzato` a zdrojový
   záznam do `realizovano/` (`set-stav.ps1 -Id BUG-00131 -Stav realizovano -Zadani Z-031`). Nesedí →
   vrátí jen to jedno (§ *Sprint*); ostatní na něj nečekají.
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
  citace nebo evidenci `dev/evidence/`**. Hodnoty, rozměry, názvy a texty se do zadání **opisují**.
  Pole *Podklady* uvádí konkrétní soubory a místa v kódu, odkud začít.
- **Kontrola před GO** (dělá ARCH): cíl jednou větou · „Hotovo, když“ · opsané hodnoty ·
  „Mimo rozsah“ · Podklady · **Ověření**. Neobstojí-li, zadání se doplní, nebo do sprintu nejde.
  Na kvalitě zadání stojí celý subagent: děravé zadání znamená hádání, nebo stálé eskalace.
- **Pole `Ověření`** je příkaz **dílčího** ověření dotčené části (vzor: `{{TEST_DILCI}}`), tak úzký,
  aby šel pustit po každém zadání. Bez něj `new-sprint.ps1` sprint nezaloží.
- **Zdroj zadání musí být připravený.** `new-sprint.ps1` nezaloží sprint nad zadáním, jehož `SPEC`
  nebo `REQ` s `FR-n` není schválený, nebo jehož `GAP` nemá vyplněné *Rozhodnutí*; `BUG` a malý `REQ`
  schvaluje pokyn „pusť sprint“ (`dev/evidence/README.md` § *Schvalování*).
- **Kam subagent kouká:** co a proč **jen ze zadání**, jak z kódu volně (zdrojáky, testy,
  `{{ARCHITEKTURA}}`). Je to pravidlo, ne zámek. Když ARCH v průběhu subagenta najde čtení konceptu
  nebo citací, je to díra v zadání a počítá se jako eskalace.

## Sprint

- **Sprint = dávka zadání.** Na „pusť sprint“ ARCH zařadí všechna zadání `čeká`, která prošla
  kontrolou před GO, nejvýš **{{SPRINT_MAX}}**, a určí pořadí (závislá a ta, co sahají do stejného místa,
  za sebou). Sprint nad **jediným zadáním jen na výslovný pokyn autora** (`new-sprint.ps1 -Jedine`).
  Jeden úkol na sprint není sprint, ale fronta; a plné ověření by pak běželo po každém úkolu.
- **Ověřování ve sprintu** — pevný postup:
  1. Po každém zadání: unit testy + **dílčí ověření** z pole `Ověření` → **právě jeden commit**
     `Z-NNN: <název zadání>` (kód a testy zadání, procesní soubory ne) → `set-zadani.ps1`.
     Průběžné commity během zadání se nedělají: kód zapisuje jen jeden subagent a hash commitu
     zadání je odkaz v záznamech. Procesní zápisy jdou do commitu `Sprint NNN: odevzdáno` (po
     opravách `Sprint NNN: odevzdáno (kolo k)`); oprava regrese nebo nálezu má vlastní commit
     `Z-NNN: oprava <co>`, u nálezu `Z-NNN: oprava R-NNN Nk`, přes víc zadání `Z-031, Z-032: oprava <co>`.
     Názvy hlídají `set-zadani.ps1` a `close-sprint.ps1 -Faze odevzdani`.
  2. Po posledním zadání: **plné ověření jednou** (`{{TEST_PLNY}}`).
  3. Selže-li: scénář nejdřív zopakuj **izolovaně**. Projde → je to nestabilita testu, zapiš ji do
     závěrečné zprávy a neopravuj kód. Neprojde → regrese.
  4. Regrese: oprav **všechny** nálezy; po opravách pouštěj **jen dotčená dílčí ověření**, dokud
     neprojdou. Pak plné ověření znovu — **jednou na celou dávku oprav**, nikdy po jednotlivé opravě.
  5. Po **{{KOL_OPRAV}}** neúspěšných bězích plného ověření subagent další kolo nepouští a **eskaluje**.
- **Převzetí je po zadáních,** ne po sprintu: nepovedené zadání neblokuje ostatní.
- **Jeden subagent na sprint,** zadání dělá postupně. Paralelní subagenti ve sdíleném stromu se
  nespouštějí; RBAD víc současných zapisovatelů kódu neřeší. Průběh po zadáních je v záznamu
  sprintu (tabulka *Průběh zadání*): skončí-li běh dřív, ARCH spustí nového subagenta a ten naváže.
- Nejvýš **jeden otevřený sprint** (`běží` nebo `odevzdáno`); záznam leží v kořeni `dev/`, po uzavření
  v `dev/sprinty/`. **Archiv se při běžné práci nečte ani neskenuje.** Uzavřený sprint se zpětně neotevírá.
- **DEV sprint odevzdává, ARCH ho po revizi uzavírá.** Odevzdaný sprint čeká na revizi a opravy
  nálezů P1; do té doby další sprint nejde založit. Řádky záznamu a postup jsou v `dev/README.md`.
- **Subagent sám rozhoduje jen to, co ví jistě a je vratné v mezích zadání** (název proměnné,
  rozdělení funkce). Cokoli jiného — neví, nemůže rozhodnout, chybí údaj, chyba mimo rozsah —
  **eskaluje**: zastaví se a vrátí přesnou otázku. **Odhadovat a vymýšlet nesmí.**
- **Eskalace:** ARCH odpoví sám (implementační detail, chybějící údaj v zadání), nebo se zeptá autora
  (obsah). Doplní zadání (`Revize` +1), zapíše eskalaci do záznamu sprintu a **obnoví téhož
  subagenta** (`SendMessage`), který pokračuje se svým kontextem.
- **Eskalace nad jedním zadáním sprint nezastaví.** Subagent zadání zapíše jako `blokováno`
  (`set-zadani.ps1`) a pokračuje dalším, pokud na něm nezávisí; otázky vrátí najednou.
- **Vrácení po převzetí:** před revizí jde drobnost v odevzdaném sprintu vrátit
  (`new-sprint.ps1 -Vratit Z-NNN -Duvod …`) a obnovit téhož subagenta; revize ji pak uvidí.
  Po revizi vrací `-Vratit` jen zadání, jehož oprava nálezu neprošla reprodukcí, a chce vazbu
  `-Nalez 'R-NNN Nk'`. Drobnost, která není nálezem revize, se po revizi do sprintu nevrací: jde do
  evidence jako `BUG`/`GAP`, nebo se před uzavřením pustí nová revize. Větší vada, nebo už uzavřený
  sprint = opravit zadání a zařadit ho do dalšího sprintu.
- **Ověřuje se lokálně** (`{{BUILD}}`, `{{TEST}}`, dílčí a plné ověření); na CI se nečeká. Lokální zelená je podmínka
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
- **Start po vyčištění:** přečti `dev/agent-architekt.md`, `dev/zadani/FRONTA.md` a výpis otevřených
  otázek (`tools/get-otazky.ps1`); nic víc. Pak navaž jednou větou: „jsme u X, poslední otevřená otázka je Y“.

## Vlastnictví souborů

**Tahle tabulka je jediný zdroj pravdy o tom, kdo kam píše.** Konkrétnější řádek přebíjí obecnější;
shodují-li se dva stejně přesně, platí ten výš. Strojová podoba je `tools/check-vlastnictvi.ps1`.

| # | Cesta | Píše | Poznámka |
|---|---|---|---|
| 1 | generované soubory a procesní skripty (§ *Procesní soubory*) | **nikdo** | oprava jde do RBAD a vrací se přegenerováním |
| 2 | `AGENTS.md` za značkou `RBAD:PROJEKTOVA-CAST` | `ARCH` | projektová část generovaného souboru |
| 3 | `dev/zadani/**` | `ARCH`; `DEV` jen `Stav`, `Výsledek`, `Vazba` přes nástroje sprintu | registr je odvozený nástrojem |
| 4 | `dev/SPRINTY.md`, `dev/sprint-*.md`, `dev/sprinty/**` | nástroje; `ARCH` zakládá, měří a po revizi uzavírá, `DEV` odevzdává | ručně se nepíše kromě sekcí Eskalace a Rozhodnutí |
| 5 | `dev/revize/**` | `REV`; `ARCH` jen tabulku *Zařazení* | revizor necommituje: záznam commitne `ARCH` za něj s rolí revizora, jen ten soubor: `git -c rbad.role=rev commit -m "R-NNN: …" -- dev/revize/R-NNN-….md` |
| 6 | `dev/agent-architekt.md`, `dev/evidence/**`, `dev/revize/.gitignore` | `ARCH` | přehled `INDEX.md` generují nástroje; v `.gitignore` řádek `prace/` hlídá instalátor |
| 7 | `{{KONCEPT}}/**`, `{{CITACE}}/**`, `{{ARCHITEKTURA}}`, `README.md` | `ARCH` | |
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
| `new-zaznam.ps1` | ARCH | nový záznam evidence `REQ`, `BUG`, `GAP` nebo `SPEC` s pětimístným číslem, přehled `INDEX.md` |
| `set-stav.ps1` | ARCH | stav záznamu = pole Stav a složka; schválení jen s citací (`-Citace`, nebo `-Vyrok`), u `SPEC` i s revizí návrhu (`-Revize`); bere i původní čísla (`P-083`) |
| `get-otazky.ps1` | ARCH | otevřené otázky `Qn` a otevřené `GAP` napříč evidencí; nic nezapisuje |
| `sync-zadani.ps1` | ARCH | registr zadání z hlaviček; `-Check` jen ohlásí rozejití |
| `new-sprint.ps1` | ARCH | sprint nad dávkou `Z-NNN` v pořadí práce (jediné zadání jen s `-Jedine`), kontrola zdroje zadání; po revizi `-Pridat … -Nalez R-NNN Nk` opravné zadání k nálezu a `-Vratit … -Nalez R-NNN Nk` neopravené |
| `set-zadani.ps1` | DEV | po každém zadání: stav, commit a dílčí ověření do zadání i průběhu sprintu |
| `close-sprint.ps1` | DEV, ARCH | `-Faze odevzdani` (DEV): výsledek plného ověření, úlomek změn; `-Faze uzavreni` (ARCH): po revizi a zařazení nálezů, nebo s `-BezRevize 'důvod'` |
| `new-revize.ps1` | ARCH | revize: `-Priprav` vstup a snímek stromu, `-Spust` Codex, `-Zaver` kontrola záznamu a stromu |
| `set-mereni.ps1` | ARCH | tokeny, volání, doba a eskalace subagenta do záznamu |
| `vydani.ps1` | DEV na pokyn | složí úlomky do `CHANGELOG.md` |
| `check-dev.ps1` | kdokoli | invarianty `dev/`; spusť před commitem sprintu |
| `check-vlastnictvi.ps1`, `install-hooks.ps1` | kdokoli | vlastnictví ve stage, pre-commit hook |

## Subagenti

Definice jsou v `.claude/agents/rbad-dev.md` a `.claude/agents/rbad-rev.md` (model, nástroje, pravidla
role). Generuje je RBAD; model a úsilí se nastavují parametrem instalátoru, ne ruční úpravou.

- **ARCH spouští subagenta se zadáním, ne s historií chatu.** Do promptu patří: číslo sprintu,
  cesty k zadáním **v pořadí práce** a připomenutí, ať eskaluje, místo aby hádal. Navazuje-li
  subagent na přerušený běh, i to, že má začít od tabulky *Průběh zadání*.
- **Revize běží po každém sprintu, který změnil kód** — po odevzdání, před uzavřením; dál před
  schválením každé `SPEC` (revize návrhu), na pokyn autora a před vydáním. ARCH ji připraví a uzavře
  nástrojem `new-revize.ps1`. Revizora bere v pořadí projektu **{{REV_CESTY}}**: `codex` (Codex CLI,
  jiný dodavatel), `susceptor` (pracant jiného dodavatele přes MCP), `subagent` (`rbad-rev`). Když
  cesta selže, zapíše proč do záznamu sprintu a vezme další; revizi nevynechá.
- **Nálezy vyhodnotí a zařadí ARCH** (opravit teď, odložit, zamítnout, k autorovi); když neví,
  ptá se autora. **P1 se opravuje v témže sprintu** (`new-zaznam.ps1 -Druh bug`, opravné zadání,
  `new-sprint.ps1 -Pridat … -Nalez 'R-NNN Nk'`) a opravu ověří ARCH reprodukcí z nálezu; neprošlou
  opravu vrátí `-Vratit … -Nalez 'R-NNN Nk'`. Opravné i vrácené zadání jde do sprintu jen s vazbou
  na nález platné revize; nová práce patří do dalšího sprintu.
  **Zamítnout P1 může jen autor.**
  Revizor nic neopravuje ani necommituje. Postup a šablona jsou v `dev/revize/README.md`.

## Větve

- **`{{VETEV_VYVOJ}}`** je výchozí větev a probíhá na ní veškerý vývoj.
- **`{{VETEV_VYDANI}}`** jsou jen vydané stavy; jen tam se dávají tagy verzí.
- **Jedno uzavření sprintu = jeden push `{{VETEV_VYVOJ}}`.** Po `close-sprint.ps1 -Faze uzavreni`
  ARCH commitne uzávěrku (`Sprint NNN: uzavřeno`) a pushne `git push origin {{VETEV_VYVOJ}}`; oba
  příkazy nástroj vypíše. Historie, která je jen na jednom disku, se dá ztratit celá.
- Nepushuje se, když uzavření neprošlo. Subagenti (`rbad-dev`, `rbad-rev`) nepushují nikdy.
- `{{VETEV_VYDANI}}` a značky verzí se pushují jen při vydání na pokyn autora.

## CHANGELOG a vydání

- Změnu viditelnou uživateli zapíše subagent parametrem `-Zmena 'Kategorie: text'` při odevzdání
  sprintu (`close-sprint.ps1 -Faze odevzdani`); vznikne úlomek `dev/changelog/nevydano/sprint-NNN.md`.
  Při dalším odevzdání po opravách se nové položky připíšou a stejná se podruhé nepřidá.
- Kategorie `Přidáno`, `Změněno`, `Opraveno`, `Vývojářské`. Položka začíná tučným shrnutím,
  pod ním stručně *proč*. Česky.
- **Vydání:** pokyn dává autor, ARCH připraví obsah a číslo verze, subagent provede `vydani.ps1`,
  commit a tag. `CHANGELOG.md` je snapshot, který se vkládá do vydané verze.
- Značení **SemVer**; čeština a tohle rozložení složek jsou výchozí profil RBAD. Projekt, kterému
  nesedí, je změní v § *Zásady projektu*.

## Procesní soubory nemá v projektu nikdo

`AGENTS.md`, `dev/README.md`, `dev/zadani/README.md`, `dev/evidence/README.md`, šablony
`dev/evidence/sablony/*.md`, `dev/revize/README.md`, `.claude/agents/rbad-*.md` a procesní skripty
v `tools/` jsou **generované z RBAD**. Nikdo do nich nepíše. Vadí-li pravidlo, ARCH to řekne autorovi; oprava se provede
v RBAD (`{{RBAD_CESTA}}`) a do projektu se vrátí `install.ps1 -Update`.

**`AGENTS.md` je jediný zdroj pravidel.** `CLAUDE.md` obsahuje jediný řádek `@AGENTS.md`; pravidla
se do něj ani do jiných instrukčních souborů nekopírují.

## Stavba a ověřování

- Stavba: `{{BUILD}}`
- Testy: `{{TEST}}`
- Dílčí ověření dotčené části (po každém zadání): `{{TEST_DILCI}}`
- Plné ověření (jednou na konci sprintu): `{{TEST_PLNY}}`

Podrobné příkazy a struktura řešení patří do `{{ARCHITEKTURA}}`.

<!-- RBAD:PROJEKTOVA-CAST — od tohoto řádku dál patří obsah projektu a RBAD ho při aktualizaci nepřepisuje. -->

## Zásady projektu

Sem patří pravidla, která platí **jen v tomhle projektu**: testovací scénáře, zvyklosti rozhraní,
způsob vydání, cokoli dalšího. Procesní pravidla výš se generují z RBAD, tahle část zůstane při
`install.ps1 -Update` netknutá.

- Dokumentace a komentáře v kódu česky; identifikátory anglicky.
- Texty pro uživatele **z lokalizačních souborů** od prvního textu.
- Licence nástrojů a knihoven kontrolovat s ohledem na způsob vydání.
