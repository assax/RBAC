# Jak RBAD funguje

> **Tenhle dokument není autoritativní.** Je to výklad pro lidi — souvislé vysvětlení toho,
> co jinde stojí jako pravidla. Kanonická pravidla, kterými se agent řídí, jsou
> v [`v1.0.0/generovane/AGENTS.md`](../v1.0.0/generovane/AGENTS.md); při rozporu platí ona.
> Tenhle text se **udržuje a aktualizuje podle změn** a popisuje verzi **1.0.0**.
> Co se měnilo dřív, drží [CHANGELOG.md](../CHANGELOG.md). Průběh v diagramu je
> [prubeh-vyvoje.puml](prubeh-vyvoje.puml).

RBAD je **Role-Based Agent Development**: způsob, jak s agenty vyvíjet tak, aby rozhodoval člověk,
práci dělal levnější model a po všem zůstal dohledatelný výsledek. Není to knihovna ani nástroj.
Je to **sada pravidel a pár skriptů**, které se nainstalují do projektu a tam žijí.

## Problém, který řeší

Tři věci se při vývoji s agenty kazí samy od sebe:

1. **Kontext.** Agent, který před každým úkolem čte půlku repozitáře a celou historii chatu,
   spálí víc tokenů na rozkoukání než na práci — a čím déle session běží, tím je nepozornější.
2. **Rozhodování.** Model pod tlakem „dokonči úkol“ si chybějící údaj doplní sám. Vypadá to
   jako práce, ale je to odhad, který nikdo neschválil.
3. **Paměť.** Co se řeklo jen v chatu, po vyčištění session neexistuje.

RBAD na to jde čtyřmi principy:

- **ARCH je mozek, DEV jsou svaly.** Rozhoduje silný model s autorem, práci dělá slabší model
  s čistým kontextem.
- **Vždy zadání.** Cokoli přijde, skončí sebestačným zadáním `Z-NNN`; subagent nic jiného nečte.
- **Nejdřív zápis, pak odpověď.** Paměť je v souborech a v gitu, kontext je jen pracovní stůl.
- **Malé soubory.** Co roste s časem, je složka malých souborů; čte se jen to, na čem se pracuje.

## Kdo je kdo

| Kdo | Co je | Dělá |
|---|---|---|
| **autor** | ty | obsah a rozhodnutí — asi 90 % všech rozhodnutí je tvých |
| **ARCH** | jediná stálá session, nejsilnější model | formu: zapisuje, rozebírá, kriticky se doptává, píše zadání, staví sprinty, přebírá výsledky |
| **DEV** | subagent `rbad-dev`, slabší kódovací model | jeden sprint s čistým kontextem: kód, testy, commity; co neví, eskaluje |
| **REV** | subagent `rbad-rev`, jiný model než ARCH | nezávislou revizi na hranicích; nic neopravuje |

**Mluvíš jen s ARCH.** Píšeš mu kdykoli a klidně neuspořádaně. Jeho práce je dát tomu formu
a být **kritický a otravný**: doptávat se na detaily, navrhovat, rozporovat cenu i riziko. Konečné
slovo o obsahu, chování, rozsahu a prioritách máš ty; ARCH sám rozhoduje jen implementační detail.

DEV nemá vlastní chat. Spouští ho ARCH na začátku sprintu a na konci skončí. Proto se nemusí čistit
a každý sprint začíná s čistou hlavou.

## Jak proteče jeden kus práce

1. **Vstup.** Poznámka v chatu, `bug:`, rozhodnutí, nález revize. ARCH zapíše tvůj výrok doslova
   jako citaci (`new-citace.ps1`) a založí požadavek nebo chybu (`new-polozka.ps1`).
2. **Rozbor — tolik kol, kolik je potřeba.** ARCH dává vstupu formu, rutinu (průzkum kódu, měření)
   deleguje na subagenta a doptává se tě. Otázky mají stálá čísla `N.M`, takže odpovídáš čísly.
3. **Rozhodnutí.** Nedělat → položka jde do `odlozeno/` nebo `zamitnuto/` s důvodem (`set-stav.ps1`).
   Dělat → koncept, architektura a **zadání `Z-NNN`, vždy** — i pro jednořádkovou opravu.
4. **Sprint.** ARCH ho založí (`new-sprint.ps1`) s **cílem napsaným jednou větou**, zkontroluje zadání
   (cíl, „Hotovo, když“, opsané hodnoty, „Mimo rozsah“, Podklady) a dá **GO = spustí subagenta**.
5. **Vývoj.** Subagent pracuje v krátkém cyklu kód → testy → commit. Co neví jistě, **eskaluje**:
   zastaví se a vrátí otázku. ARCH odpoví, nebo se zeptá tebe, a subagenta obnoví.
   Ty mezitím dál mluvíš s ARCH.
6. **Uzavření.** Subagent spustí `close-sprint.ps1`: záznam do archivu, stav zadání a úlomek změn
   pro CHANGELOG. Skončí závěrečnou zprávou.
7. **Převzetí.** ARCH zapíše měření (`set-mereni.ps1` — tokeny, volání, doba, eskalace), ověří výsledek
   proti „Hotovo, když“ a projde průběh subagenta. Sedí → zadání `převzato`, požadavek `realizovano/`.
   Nesedí → drobnost opraví obnovený subagent, větší vada vede k opravě zadání a novému sprintu.
8. **Vydání** na tvůj pokyn: ARCH připraví obsah a číslo, subagent spustí `vydani.ps1`, který složí
   úlomky do `CHANGELOG.md`.

### Proč „sprint = jeden cíl“

Subagent má čistý kontext jen tehdy, když řeší jednu věc. Tři nesouvisející funkce v jednom sprintu
by si kontext předávaly, eskalace k jedné by blokovala ostatní a sprint by nešel převzít ani vrátit
jako celek. Test je jednoduchý: **jde cíl napsat jednou větou?** Výjimkou je dávka drobných chyb
v jedné oblasti, protože každý start subagenta něco stojí.

### Proč subagent nesmí hádat

Zadání říká *co a proč*, kód říká *jak*. Když v zadání chybí údaj, správná reakce je otázka, ne
odhad — a počet eskalací je ukazatel, jak dobré zadání bylo. Když ARCH v průběhu subagenta vidí,
že četl koncept nebo citace, je to díra v zadání.

## Kontext ARCH

ARCH je stálá session, ale jeho kontext jednou skončí. **Kdy ho vyčistit, rozhoduješ ty**; ARCH
k tomu musí být kdykoli připravený:

- zapisuje hned, ne „na konci“, a ve svém statusu vede **rozpracovanou debatu** (téma, kde jsme,
  co se zamítlo a proč, další otázka),
- v šesti bodech procesu udělá **„zapiš → zkontroluj kontext“** a po každých 100 tisících tokenech
  připíše k odpovědi jeden řádek se zaplněním,
- vyčištění navrhuje jen v těchto bodech, kdy je všechno zapsané — nikdy za běhu subagenta,
- po vyčištění přečte status, plán a otevřené otázky a naváže jednou větou. Když to nesedí, víme,
  co v zápisu chybělo.

## Kde co je

```
koncept/                      co se staví a proč               ARCH
koncept/citace/C-NNN.md       doslovné výroky autora           ARCH
ARCHITEKTURA.md               jak je to postavené              ARCH
dev/pozadavky/<stav>/P-NNN    požadavky, stav = složka         ARCH
dev/chyby/<stav>/B-NNN        chyby, stav = složka             ARCH
dev/zadani/Z-NNN, FRONTA.md   zadání a plán                    ARCH
dev/agent-architekt.md        status a rozpracovaná debata     ARCH
dev/SPRINTY.md, sprinty/      sprinty                          nástroje
dev/changelog/nevydano/       úlomky změn                      subagent přes nástroj
src/ tests/ docs/ build       kód                              subagent
CHANGELOG.md                  snapshot do vydané verze         nástroj při vydání
AGENTS.md, tools/, .claude/   generuje RBAD                    nikdo
```

Stav požadavku a chyby je **složka**: `rozpracovano/`, `realizovano/`, `odlozeno/`, `zamitnuto/`.
Kdo hledá otevřené, vylistuje jednu složku. Nic se nemaže; přehled `INDEX.md` generují nástroje.

## Co hlídají nástroje

Deterministický úkon patří skriptu, ne modelu. A soubor, který jen roste, zapisuje skript — agent
by si ho musel celý načíst do kontextu.

| Nástroj | K čemu |
|---|---|
| `new-citace.ps1` | citace autora jako `C-NNN.md`, číslo se nebere z paměti |
| `new-polozka.ps1` | nový požadavek `P-NNN` nebo chyba `B-NNN`, přehled |
| `set-stav.ps1` | změna stavu = přesun do složky (`git mv`); odložení a zamítnutí jen s důvodem |
| `sync-zadani.ps1` | registr zadání z hlaviček; `-Check` ohlásí rozejití |
| `new-sprint.ps1` | sprint nad `Z-NNN` s cílem jednou větou, zadání → `v práci` |
| `close-sprint.ps1` | uzavření sprintu, stav a výsledek zadání, úlomek změn |
| `set-mereni.ps1` | tokeny, volání, doba a eskalace subagenta; další běh po obnovení přičte |
| `vydani.ps1` | složí úlomky do `CHANGELOG.md` pod číslo verze |
| `check-dev.ps1` | invarianty `dev/` — sprinty, zadání, evidence, přehledy |
| `check-vlastnictvi.ps1`, `install-hooks.ps1` | pre-commit hook: commit nesmí míchat vlastníky |
| `rbad-lib.ps1` | knihovna: zámek, bezpečný zápis, přehledy |

### Zámek a společný git index

ARCH a subagent zapisují **současně do jednoho stromu**. Přečíst soubor těsně před zápisem nedělá
z dvojice operací atomickou operaci — změřeno: osm souběžných zápisů, šest výsledků. Procesní
zápisy proto běží pod krátkým zámkem `dev/.rbad.lock` a čísla se přidělují vytvořením souboru,
který nesmí existovat.

Git index je společný, takže široké `git add` přibalí cizí práci. Commituje se jen výčtem
vlastních cest a subagent navíc s `git -c rbad.role=dev`. Hook zastaví commit, který míchá soubory
různých vlastníků.

## Jak se RBAD aktualizuje

Procesní soubory v projektu **nikdo nevlastní**. Vadí-li pravidlo, opraví se v RBAD a do
projektu se vrátí přegenerováním:

```powershell
.\v1.0.0\install.ps1 -Target <projekt> -Update
```

Co se přepíše a co zůstane, řídí **značka `RBAD:PROJEKTOVA-CAST`**. Nad ní je procesní text, který
vlastní RBAD; pod ní projektová data, kterých se `-Update` nedotkne. Ruční změnu nad značkou pozná
instalátor podle otisků v manifestu `dev/.rbad.json` a aktualizaci **zastaví**. Celá aktualizace
běží jako transakce: při chybě se projekt vrátí do stavu před spuštěním.

Přechod z 0.x rozseká velké soubory na malé se zachovanými čísly; zálohou je git, proto migrace
odmítne necommitnuté změny.

## Co RBAD vědomě neřeší

- **Víc současných zapisovatelů kódu.** Jeden subagent na sprint. Paralelní práce potřebuje
  izolované worktrees a integraci.
- **Merge.** Sdílený strom ho nemá a RBAD ho nenahrazuje — obchází ho vlastnictvím.
- **Bezpečnost.** Pravidla chrání před omylem spolupracujících agentů, ne před útočníkem.

## Kde hledat dál

| Chci vědět | Kde |
|---|---|
| celý průběh v diagramu | [prubeh-vyvoje.puml](prubeh-vyvoje.puml) |
| kanonická pravidla, kterými se řídí agent | [`v1.0.0/generovane/AGENTS.md`](../v1.0.0/generovane/AGENTS.md) |
| jak RBAD nainstalovat a udržovat | [README.md](../README.md) |
| co se v RBAD měnilo | [CHANGELOG.md](../CHANGELOG.md) |
| co se plánuje | [BACKLOG.md](../BACKLOG.md) |
| naměřená data procesu | [MERENI.md](../MERENI.md) |
| nezávislé revize frameworku | [revize/](../revize/), [arch-review.md](../arch-review.md) |
