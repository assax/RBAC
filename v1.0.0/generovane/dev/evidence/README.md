<!-- Generováno z RBAD v{{RBAD_VERZE}} ({{DATUM}}). Needituj v projektu – oprav v {{RBAD_CESTA}} a spusť install.ps1 -Update. -->

# Evidence — `REQ`, `BUG`, `GAP`, `SPEC`

Vstup od autora, nález revize nebo eskalace se zapíše jako **záznam jednoho ze čtyř druhů**. Jeden záznam
je jeden soubor; čte se jen ten, na kterém se pracuje. Evidenci **píše jen `ARCH`** a subagent `rbad-dev`
ji nečte: co potřebuje, má opsané v zadání.

## Čtyři druhy

| Prefix | Co to je | Poznáš podle | Končí |
|---|---|---|---|
| `BUG` | chyba s jasným zadáním | umíš napsat „opravit takto“ | převzatým zadáním |
| `GAP` | otevřené rozhodnutí nebo dluh | první krok je „domluvit se“ nebo „rozmyslet“ | rozhodnutím; zadání z něj plynout nemusí |
| `REQ` | požadavek na nové nebo změněné chování | „chceme, aby to nově umělo“ | převzatým zadáním |
| `SPEC` | návrh řešení | „takhle to postavíme“ | všemi svými zadáními převzatými |

- `REQ` říká **co** a proč, `SPEC` říká **jak**. Specifikace vzniká, když návrh zasahuje víc míst, mění
  datový model nebo rozhraní, nebo se rozpadne na víc zadání. Malý požadavek jde rovnou do zadání.
- `GAP` je i otázka, která přesahuje jeden záznam, dluh a nález údržby, ze kterého hned nic neplyne.
- Citace autora (`C-RL-NNN`) nejsou záznam k řešení, ale doklad; zůstávají ve své složce.
- Podezření, které se při ověření nepotvrdí, se nezakládá.
- **Mezi záznamy se znění neopisuje**: `SPEC` odkazuje na `REQ-RL-00083 FR-2`. Do zadání `Z` se hodnoty
  naopak opisují dál, protože subagent evidenci nečte.

## Umístění, název a číslo

```text
dev/evidence/
  README.md   tahle pravidla (generovaná)
  INDEX.md    přehled všech druhů (generují nástroje, ručně se needituje)
  sablony/    šablony druhů (generované)
  req/  rozpracovano/ realizovano/ odlozeno/ zamitnuto/
  bug/  …
  gap/  …
  spec/ …
```

- Soubor `<DRUH>-<AUTOR>-<ČÍSLO>-<popis>.md`, například `REQ-RL-00083-export-do-pdf.md`; `RL` je
  prefix autora (`AGENTS.md` § *Autoři a prefixy*). Popis je bez diakritiky, malými písmeny, nejvýš
  60 znaků.
- Číslo má **pět číslic** a vlastní řadu pro každý druh a každého autora (nejvyšší se stejným
  druhem a prefixem + 1). Přiděluje ho nástroj pod zámkem; nemění se a nepoužije se znovu.
- Starší záznamy bez prefixu autora (`REQ-00041`) platí dál a nepřejmenovávají se; nový bez prefixu
  nevznikne.
- Na záznam se odkazuje **jen číslem** (`BUG-RL-00131`), nikdy cestou: soubor se při změně stavu přesouvá.
- Přílohy záznamu patří do složky `<DRUH>-<AUTOR>-<ČÍSLO>/` vedle souboru a přesouvají se s ním.
- Migrované záznamy nesou pole **Původní ID** (`P-083`, `B-124`, `BACKLOG 105`, `otázka 4`). Nástroje
  přijmou i původní číslo a přeloží ho; když odpovídá víc záznamům, selžou a vypíšou je.

## Stavy

Složka říká, kde záznam v životě je; pole **Stav** přesněji, co se s ním děje. Obojí zapisuje jen
nástroj a `check-dev.ps1` hlídá, že si neodporují.

| Druh | Stavy ve složce `rozpracovano/` | `realizovano/` | `odlozeno/` · `zamitnuto/` |
|---|---|---|---|
| `REQ` | `nový` → `upřesňuje se` → `schválený` → `realizuje se` | `hotovo` | `odloženo` · `zamítnuto`, s důvodem |
| `BUG` | `nový` → `potvrzený` → `řeší se` | `opraveno` | `odloženo` · `zamítnuto`, s důvodem (i „není chyba“, „nereprodukovatelné“) |
| `GAP` | `otevřeno` → `řeší se` | `vyřešeno` | `odloženo` · `zamítnuto`, s důvodem |
| `SPEC` | `koncept` → `k připomínkám` → `schválená` → `realizuje se` | `realizováno` | `odloženo` · `zamítnuto`, s důvodem (i „nahrazeno SPEC-…“) |

- `realizuje se` a `řeší se` nastavuje `new-sprint.ps1`, když zařadí zadání záznamu do sprintu; ručně ne.
- Malý `REQ` (bez `FR-n`) se neschvaluje: z `nový` jde rovnou do `realizuje se`.
- Do `realizovano/` jde `REQ`, `BUG` a `SPEC` jen s převzatým zadáním (`SPEC` se všemi); `GAP`
  s vyplněným oddílem *Rozhodnutí*, nebo s převzatým zadáním.
- Odložený nebo zamítnutý záznam jde znovu otevřít do počátečního stavu druhu. Ukončený ne.
- **Nic se nemaže.** Přesun dělá nástroj přes `git mv`.

## Šablony

Hlavička je tabulka pod nadpisem; pole čtou a zapisují nástroje. Pole, pro které údaj není, se
nevynechává: píše se „neuvedeno“. Šablony jsou v `sablony/` a záznam z nich zakládá `new-zaznam.ps1`.

| Pole | Hodnota | Zapisuje |
|---|---|---|
| **Zapsáno** | datum | nástroj |
| **Zdroj** | `cit. C-RL-042`, `chat`, `revize R-RL-012 N2`, `eskalace sprintu RL-031` | ARCH přes nástroj |
| **Stav** | podle druhu, viz výš | jen nástroj |
| **Zadání** | čísla zadání, nebo „–“ | nástroj |
| **Souvislosti** | čísla souvisejících záznamů, nebo „žádné“ | ARCH |
| **Původní ID** | jen u migrovaných | migrace |
| **Důvod** | jen u odložených a zamítnutých, s datem | nástroj |

Navíc: `REQ` **Priorita** (`vysoká`, `běžná`, `nízká`) a **Schválil**; `BUG` **Závažnost** (`P1`–`P3`)
a **Verze**; `GAP` **Priorita**; `SPEC` **Verze**, **Vychází z** a **Schválil**.

## Otázky u textu — `Qn`

Ke každé větě, odrážce nebo buňce tabulky jde položit otázku. Stojí přímo u textu, odpověď pod ní.

```markdown
Text věty nebo odstavce.\
**Q1:** Platí to i pro tisk?\
**A:** (návrh, AI) Ano, tisk používá stejný náhled.

- Text odrážky.
  - **Q2:** Kdo to potvrzuje?
    - **A:** Autor, cit. C-RL-051.
```

- `n` je pořadové číslo v souboru od 1 a nepoužije se znovu, ani když otázka zmizí. Zvenku se odkazuje
  `REQ-RL-00083 Q2`.
- **ARCH smí otázku položit a odpověď navrhnout, nikdy za autora odpovědět.** Návrh nese značku
  `(návrh, AI)` a nepočítá se jako odpověď. Potvrzení autora ARCH zapíše odstraněním značky a doplněním
  čísla citace.
- Zodpovězená otázka zůstane, dokud se odpověď nepromítne do textu. Pak se otázka i odpověď odstraní
  a do oddílu *Rozhodnutí* přibude řádek `Q2 → autor, cit. C-RL-051: …`.
- Otázka, která záznam přesahuje, se zakládá jako `GAP`; v záznamu zůstane jen jeho číslo.
- Otázky `N.M` se nově nepoužívají; v migrovaných záznamech zůstávají jako text.
- Otevřené otázky napříč evidencí vypíše `get-otazky.ps1`. Po vyčištění kontextu ho ARCH pouští místo
  čtení záznamů.

## Schvalování

Schvaluje autor, ARCH to jen zapisuje. Stav `schválený` (`REQ`) a `schválená` (`SPEC`) nástroj nenastaví:

- bez `-Citace` s existující citací autora (projekt s vypnutými citacemi: `-Vyrok 'doslovný text autora'`),
- se otázkou bez odpovědi, s prázdným `**A:**`, nebo s odpovědí `(návrh, AI)`,
- u `REQ` bez aspoň jednoho `FR-n` v oddílu *Požadavek*,
- u `SPEC` bez revize návrhu: `-Revize R-RL-NNN`, jejíž pole **Předmět** nese číslo téže specifikace a otisk
  (SHA-256) jejího těla. Otisk musí sedět s dnešním tělem, nebo musí každá změna po revizi patřit k jejím
  nálezům: v historii změn je řádek, který jmenuje konkrétní existující nález té revize (`R-RL-012 N2`).
  Revize bez nálezů tuhle výjimku nedává. Každý nález revize musí mít v tabulce *Zařazení* rozhodnutí.
  Jiná změna textu znamená novou revizi.

Co kontroluje `new-sprint.ps1` u každého zadání podle pole **Zdroj**:

| Zdroj zadání | Podmínka |
|---|---|
| `SPEC` | stav `schválená` nebo `realizuje se` |
| `REQ` s `FR-n` | stav `schválený` nebo `realizuje se` |
| `REQ` bez `FR-n` | žádná; schválením je pokyn „pusť sprint“ |
| `BUG` | žádná; totéž |
| `GAP` | vyplněný oddíl *Rozhodnutí* |

Zdroj zadání nese číslo záznamu, u `REQ` a `SPEC` i položky, které plní:
`SPEC-RL-00003 (REQ-RL-00083 FR-2, FR-3)`. Podmínku plní záznamy mimo závorku; ty v závorce musí jen
existovat. Aspoň jeden zdroj musí stát mimo závorku, jinak zadání do sprintu nejde. Zadání smí mít víc
zdrojů, i od různých autorů (`BUG-RL-00131, BUG-KK-00002`).

## Nástroje

```powershell
.\tools\new-zaznam.ps1 -Druh req -Nazev 'Export do PDF' -Zdroj 'cit. C-RL-042'
.\tools\new-zaznam.ps1 -Druh bug -Nazev 'Náhled se po zavření záložky nevyčistí' -Zdroj 'chat' -Zavaznost P2
.\tools\set-stav.ps1 -Id REQ-RL-00083 -Stav schvaleny -Citace C-RL-057
.\tools\set-stav.ps1 -Id SPEC-RL-00003 -Stav schvalena -Citace C-RL-060 -Revize R-RL-012
.\tools\set-stav.ps1 -Id P-083 -Stav odlozeno -Duvod 'Až po vydání 1.0.'
.\tools\set-stav.ps1 -Id BUG-RL-00131 -Stav opraveno -Zadani Z-RL-204
.\tools\get-otazky.ps1
```

`obecne.md` ve složce druhu, pokud je tu, drží poznámky, které nepatří k jednomu záznamu (vzniká při
migraci z jednoho velkého souboru); `INDEX.md` na něj odkazuje.
