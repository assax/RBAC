# Zadání: víc autorů, každý se svým ARCH (BACKLOG 60)

| | |
|---|---|
| **Pro** | session RBAD (rozpracovaná verze `v1.0.0/`), úkoly dělá subagent s čerstvým kontextem |
| **Zdroj** | [BACKLOG.md](../BACKLOG.md) položka 60, *Návrh ARCH* a *Otázky na autora* 60.1–60.6 |
| **Rozhodl** | autor 2026-12-18: prefix pro všechny (*„a co to udelat jednotne tedy i ja s prefixem?“*), tvar `Z-KK-001`, staré záznamy jen ke čtení, ostatní podle doporučení (*„souhlas“*), pokyn „pust sprint“ |
| **Ověření** | dílčí: `pwsh -NoProfile -File .\tests\<sada>.ps1 -Jen '<regex>'`; plné: `pwsh -NoProfile -File .\tests\run.ps1` |

Zadání je sebestačné; BACKLOG číst nemusíš, hodnoty jsou opsané tady.

## Proč

Projekt může mít **víc autorů**. Každý má svůj klon, svou pracovní větev a svého ARCH (s DEV a REV)
a vede celý proces RBAD sám. Vlastník projektu slučuje MR do `dev` a `main`. Dnes každý klon
přiděluje čísla jako „nejvyšší + 1“, takže dva autoři vyrobí stejná čísla a sloučení se srazí.
Řešení: **prefix autora v každém novém čísle**, u všech autorů včetně vlastníka.

## Pravidla, která se zavádějí (opsané hodnoty)

1. **Prefix autora:** 2–4 velká písmena ASCII (`^[A-Z]{2,4}$`), např. `RL`, `KK`.
2. **Tvar nového čísla:** `<druh>-<PREFIX>-<číslo>`, číslo se stejným počtem číslic jako dnes:
   - zadání `Z-RL-001`, soubor `dev/zadani/Z-RL-001-<slug>.md`, commit `Z-RL-001: <název>`,
     oprava `Z-RL-001: oprava …`, víc zadání `Z-RL-001, Z-RL-002: oprava …`;
   - evidence `REQ-RL-00001`, `BUG-…`, `GAP-…`, `SPEC-…`;
   - citace `C-RL-001`; revize `R-RL-001`, nález `R-RL-001 N3`;
   - sprint `RL-001`, soubor `dev/sprint-RL-001-<slug>.md`, commity `Sprint RL-001: odevzdáno`,
     `Sprint RL-001: uzavřeno`.
3. **Každý autor čísluje svou řadu od 1**: další číslo = nejvyšší číslo **se stejným prefixem** + 1.
4. **Staré záznamy bez prefixu** (`Z-062`, `REQ-00041`, `R-016`, `C-030`, sprint `010`, commity
   `Z-062: …`) zůstávají, nepřejmenovávají se a nástroje je **dál umí číst, odkazovat, kontrolovat
   a uzavírat** (rozpracovaný sprint bez prefixu se dokončí starým tvarem). **Nové číslo bez prefixu
   nevznikne nikdy.**
5. **Identita autora v klonu:** necommitovaný `dev/.rbad.local.json`:
   `{ "prefix": "RL", "vetev": "dev" }`. `vetev` je **pracovní větev** autora (vlastník `dev`, další
   autor např. `feature/kk`). Instalátor přidá `dev/.rbad.local.json` do `.gitignore` projektu.
   Nástroj, který vytváří číslo, bez tohoto souboru **selže** s návodem
   (`install.ps1 -Target . -Autor -Prefix XX -Vetev <větev>`).
6. **Seznam autorů ve sdíleném manifestu** `dev/.rbad.json`: pole `autori`, např.
   `[{ "prefix": "RL", "vlastnik": true }, { "prefix": "KK", "vlastnik": false }]`. Prefix se
   nesmí opakovat; vlastník je právě jeden.
7. **Stav ARCH na autora:** `dev/agent-architekt-<PREFIX>.md` (start po vyčištění čte svůj);
   **plán na autora:** `dev/zadani/FRONTA-<PREFIX>.md`.
8. **Otevřený sprint:** nejvýš **jeden na prefix**. Autor otevírá MR jen bez otevřeného sprintu
   svého prefixu (sprint je uzavřený po revizi).
9. **Push:** jedno uzavření sprintu = jeden push **pracovní větve** z `dev/.rbad.local.json`
   (u vlastníka `dev`). Další autor pak otevře MR do `dev`; vlastník slučuje **běžným merge**
   (ne squash: hashe commitů v záznamech musí zůstat platné).
10. **Rozhodování:** každý autor rozhoduje obsah své práce (pole *Rozhodl*, citace a schválení nesou
    jeho prefix, např. `autor RL`); vlastník rozhoduje sloučením MR a ve sporu mezi autory.
11. **Revize** běží u každého autora po jeho sprintu jako dnes; MR přichází už revidovaný.
12. **Odvozené přehledy** (`dev/evidence/INDEX.md`, `{{CITACE}}/INDEX.md`, registr
    `dev/zadani/README.md`, `dev/SPRINTY.md`) se po sloučení **přegenerují** nástrojem; konflikt se
    v nich neřeší ručně.

## Dávka A — knihovna, nástroje, kontroly

1. **`rbad-lib.ps1`:** jedno místo pro tvary čísel. Funkce (názvy jsou tvoje volba, drž styl knihovny):
   - prefix z `dev/.rbad.local.json` (a pracovní větev), chyba s návodem, když chybí nebo je neplatný;
   - vzor (regex) čísla druhu s volitelným prefixem pro **čtení** (`Z-(?:[A-Z]{2,4}-)?\d{3,}` …);
   - nové číslo druhu **vždy s prefixem** (`Get-RbadDalsiCislo` počítá jen soubory s daným prefixem);
   - řazení: podle prefixu a pak podle hodnoty čísla (`Get-RbadCisloZ` dnes bere první `\d+`).
   Všechny nástroje přejdou na tyto funkce; natvrdo psané vzory čísel v nástrojích nezůstanou.
2. **Nástroje, které čísla vytvářejí:** `new-citace`, `new-zaznam`, `new-sprint` (číslo sprintu),
   `new-revize` (číslo revize). Vytvářejí s prefixem.
3. **Nástroje, které čísla čtou nebo kontrolují:** `set-stav`, `set-zadani`, `close-sprint`
   (včetně `Get-RbadCommitZadani`, kontroly „jeden commit za zadání“, `Sprint …: odevzdáno`,
   uzávěrky a vypsaného pushe), `new-sprint -Pridat/-Vratit -Nalez 'R-RL-001 N2'`, `sync-zadani`,
   `get-otazky`, `check-dev`, `check-vlastnictvi`, `vydani`, `set-mereni`. Musí přijmout nový tvar
   i starý bez prefixu.
4. **Pracovní větev:** `close-sprint -Faze uzavreni` vypíše push pracovní větve z identity
   (`git push origin '<větev>'`, uvozovky jako dnes); `check-dev` porovnává s `origin/<pracovní větev>`.
   Bez identity se chová jako dnes (`VETEV_VYVOJ` z manifestu).
5. **Otevřený sprint na prefix:** `new-sprint` odmítne založit sprint, když je otevřený sprint **téhož
   prefixu**; `check-dev` hlásí chybu při dvou otevřených sprintech téhož prefixu. Starý sprint bez
   prefixu patří vlastníkovi.
6. **`check-dev`:** nové invarianty:
   - číslo bez prefixu, které **není v gitu** (`git ls-files` / HEAD) = nově vzniklé bez prefixu = chyba;
   - prefix v novém čísle, který není v `autori` manifestu = chyba;
   - `dev/agent-architekt-<PREFIX>.md` a `FRONTA-<PREFIX>.md` pro prefix z identity existují;
   - přepínač `-PredMR`: chyba, když je otevřený sprint prefixu z identity (MR jen po uzavření).
7. **Přegenerování přehledů:** nový `tools/sync-prehledy.ps1` (vlastník `rbad`, generovaný)
   přegeneruje `INDEX.md` evidence, `INDEX.md` citací, registr zadání a `SPRINTY.md` z hlaviček
   a souborů (otevřené sprinty v kořeni `dev/` a archiv `dev/sprinty/`; tady se archiv číst smí).
   `-Check` jen ohlásí rozejití. Použij existující generátory, nepiš druhé.
8. **`check-vlastnictvi`:** vzor `dev/agent-architekt(-[A-Z]{2,4})?\.md` pro `arch`,
   `dev/zadani/FRONTA(-[A-Z]{2,4})?\.md` zůstává `sdilene` (rozhodnutí 60.A); `tools/sync-prehledy.ps1` pro `rbad`.
9. **`.gitattributes` v seedu:** `merge=union` pro `dev/SPRINTY.md` a oba `INDEX.md` a registr zadání
   (po sloučení je stejně přegeneruje `sync-prehledy`). Ověř, že union nezpůsobí rozbitý soubor,
   který `sync-prehledy` nepřegeneruje.

## Dávka B — instalátor, migrace, pravidla, dokumentace

1. **`install.ps1`:**
   - nový projekt i `-Update` chtějí `-Prefix XX` (a volitelně `-Vetev`, výchozí `VETEV_VYVOJ`), když
     `dev/.rbad.local.json` chybí; bez něj odmítnou s návodem a nic nezapíšou;
   - založí `dev/.rbad.local.json`, přidá ho do `.gitignore`, zapíše autora do `autori` (první autor
     projektu je `vlastnik: true`);
   - **migrace** existujícího projektu (přes pracovní strom, ne `git mv`: migrace na index
     nesahá, R-002 N1): `dev/agent-architekt.md` →
     `dev/agent-architekt-<PREFIX>.md`, `dev/zadani/FRONTA.md` → `FRONTA-<PREFIX>.md`; nic jiného se
     nepřejmenovává (pravidlo 4);
   - **nový autor** v existujícím projektu: `install.ps1 -Target . -Autor -Prefix KK -Vetev feature/kk`.
     Zapíše jen identitu, řádek do `autori` (`vlastnik: false`), založí
     `agent-architekt-KK.md` a `FRONTA-KK.md` ze seedu a nainstaluje hook. Generované soubory
     nepřepisuje. Prefix, který v `autori` už je, odmítne, pokud to není jeho vlastní klon
     (identita se stejným prefixem) — pak jen doplní chybějící soubory.
   - seed: `dev/agent-architekt.md` a `FRONTA.md` se zakládají pod jménem s prefixem.
2. **`AGENTS.md` (generovaná část):**
   - nová sekce *Autoři a prefixy* s pravidly 1–12 stručně;
   - tabulka *Zdroje pravdy*, *Vlastnictví souborů*, *Kontext ARCH* (start po vyčištění: svůj
     `agent-architekt-<PREFIX>.md` a `FRONTA-<PREFIX>.md`), § *Větve* (push pracovní větve, MR,
     běžný merge, po sloučení `sync-prehledy.ps1`), tabulka nástrojů (`sync-prehledy.ps1`);
   - příklady čísel v textu přepiš na nový tvar (`Z-RL-031`, `REQ-RL-00083` …), u jednoho místa
     zmiň, že staré bez prefixu platí dál.
3. `rbad-dev.md`, `rbad-rev.md`, `dev/README.md`, `dev/zadani/README.md`, `dev/evidence/README.md`,
   `dev/revize/README.md`, šablony: tvary čísel a commitů.
4. `docs/jak-to-funguje.md`, `docs/prubeh-vyvoje.puml`, `README.md` (kořen RBAD), `CHANGELOG.md`
   `[Nevydáno]` (položky s odkazem „BACKLOG 60“).
5. **Oprava času běhu revize** (zařadil autor): `new-revize.ps1:659` čte `beh.konec` a
   `beh.zacatek` přes `[datetime]::Parse([string] …)`. Pwsh 7 načte ISO čas z `beh.json` jako
   DateTime, převod na text dá `12/18/2026 18:56:46` a česká kultura ho od 13. dne v měsíci
   nepřečte. Scénář „cesta codex“ v `test-revize` proto padá. Čti čas nezávisle na kultuře: když
   hodnota už je DateTime, použij ji, jinak `ParseExact`/`Parse` s `InvariantCulture` a
   `DateTimeStyles.RoundtripKind`. Stejný vzor hledej i jinde v `tools/` (`[datetime]::Parse`).
   Přidej scénář, který na dnešním kódu selže v kultuře `cs-CZ` s datem po 12. dni v měsíci.

**Rozhodnutí ARCH k otázkám z dávky A:**
- **60.A:** `dev/zadani/FRONTA-<PREFIX>.md` zůstává `sdilene` jako dřív `FRONTA.md` (scénář 32).
- **60.B:** migrace (`-Update`) stávajícím záznamům ponechá starý tvar čísla, nic nepřečísluje;
  i citace a záznamy, které migrace převádí ze starých formátů, dostanou starý tvar.

## Testy

- Každá část dostane scénáře, které **na dnešním kódu selžou** (ověř a zapiš citaci výpisu) a po
  opravě projdou. Nejméně:
  - dva klony téhož projektu (holý `origin` v TEMP), autoři `RL` a `KK`, každý založí citaci, záznam,
    zadání, sprint, odevzdá, uzavře; větev `KK` se běžným merge sloučí do `dev`; po
    `sync-prehledy.ps1` je `check-dev` čistý a žádné číslo se nesrazilo;
  - nástroj vytvářející číslo bez identity selže s návodem;
  - projekt se starými záznamy bez prefixu: `-Update -Prefix RL` je zachová, `set-stav`, `set-zadani`,
    `close-sprint` a `-Nalez 'R-016 N2'` s nimi dál fungují, nové číslo má prefix;
  - `check-dev` chytí nové číslo bez prefixu, neznámý prefix a `-PredMR` s otevřeným sprintem;
  - dva otevřené sprinty různých prefixů jsou v pořádku, téhož prefixu chyba;
  - `install.ps1 -Autor` u nového autora i odmítnutí cizího obsazeného prefixu;
  - vypsaný push pracovní větve `feature/kk`.
- Existující scénáře přepiš tak, aby měly identitu (pomocná funkce v testech), a **neoslabuj** jejich
  kontroly. Kde scénář ověřuje konkrétní číslo, ověřuj nový tvar.
- Na konci celé `tests/run.ps1` musí projít.

## Pravidla pro práci

- Pracuje se jen v `v1.0.0/`, `tests/`, `docs/jak-to-funguje.md`, `docs/prubeh-vyvoje.puml`,
  `README.md` a `CHANGELOG.md` (sekce `[Nevydáno]`). Vydané složky, `revize/**`, `BACKLOG.md`,
  `REQUESTS.md` a ostatní `docs/` se nemění.
- Soubory měň **jen nástroji Edit a Write**, ne shellovým skriptem (`Replace`, `WriteAllText`,
  `Set-Content`, `sed -i`, heredoc s kódem). V shellu spouštěj jen jednoduché příkazy
  (`pwsh -File …`, `git`, `grep`); delší logiku napiš do souboru a spusť ho.
- `.ps1` v UTF-8 **s BOM**, Markdown a JSON bez BOM, konce řádků jen LF. Řádky v Markdownu do 100 znaků.
- Kompatibilita s Windows PowerShell 5.1 (hlídá `tests/test-parser.ps1`).
- Nic se necommituje a nepushuje. Nic mimo repozitář se nemění (dočasné projekty testů jsou v TEMP).
- Volba, kterou zadání nerozhoduje a jde vrátit, se udělá a zapíše do zprávy. Obsahová nebo
  nevratná volba se nedělá: zastav se a vrať přesnou otázku.

## Výstup

Zpráva pro ARCH česky po dávce: co je hotové (soubor:řádek), důkaz, že nové scénáře před opravou
selhaly (citace výpisu), výsledek `tests/run.ps1`, volby udělané bez zadání, otevřené otázky.
