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
- **Vždy zadání.** Cokoli přijde, skončí sebestačným zadáním `Z-RL-NNN`; subagent nic jiného nečte.
- **Nejdřív zápis, pak odpověď.** Paměť je v souborech a v gitu, kontext je jen pracovní stůl.
- **Malé soubory.** Co roste s časem, je složka malých souborů; čte se jen to, na čem se pracuje.

## Kdo je kdo

| Kdo | Co je | Dělá |
|---|---|---|
| **autor** | ty | obsah a rozhodnutí — asi 90 % všech rozhodnutí je tvých |
| **ARCH** | jediná stálá session, nejsilnější model | formu: zapisuje, rozebírá, kriticky se doptává, píše zadání, staví sprinty, přebírá výsledky |
| **DEV** | subagent `rbad-dev`, slabší kódovací model | jeden sprint s čistým kontextem: kód, testy, commity, odevzdání; co neví, eskaluje |
| **REV** | Codex, pracant jiného dodavatele, nebo subagent `rbad-rev` s jiným modelem než DEV | nezávislou revizi po každém sprintu s kódem; nic neopravuje, necommituje |

**Mluvíš jen s ARCH.** Píšeš mu kdykoli a klidně neuspořádaně. Jeho práce je dát tomu formu
a být **kritický a otravný**: doptávat se na detaily, navrhovat, rozporovat cenu i riziko. Konečné
slovo o obsahu, chování, rozsahu a prioritách máš ty; ARCH sám rozhoduje jen implementační detail.

DEV nemá vlastní chat. Spouští ho ARCH na začátku sprintu a na konci skončí. Proto se nemusí čistit
a každý sprint začíná s čistou hlavou.

### Víc autorů

Na jednom projektu může pracovat víc autorů, každý se svým ARCH ve svém klonu a na své větvi.
Autora pozná projekt podle **prefixu** (2–4 velká písmena, třeba `RL`, `KK`), který nese každé nové
číslo: `Z-RL-031`, `REQ-RL-00083`, `C-RL-057`, `R-RL-004`, sprint `RL-012`. Každý autor čísluje
svou řadu od 1, takže se čísla dvou klonů nepotkají. Starší čísla bez prefixu (`Z-062`,
`REQ-00041`) platí dál a nepřejmenovávají se.

- **Identita klonu** je v `dev/.rbad.local.json` (prefix a pracovní větev), necommituje se.
  Seznam autorů a vlastníka projektu drží manifest `dev/.rbad.json` v poli `autori`.
- Každý autor má svůj stav ARCH `dev/agent-architekt-<PREFIX>.md` a svůj plán
  `dev/zadani/FRONTA-<PREFIX>.md`; ostatní soubory jsou sdílené a vznikají pod čísly autora.
- Nejvýš jeden otevřený sprint **na autora**. Sprint se zakládá a uzavírá na pracovní větvi
  z identity. Další autor pushuje svou větev a otevírá MR do vývojové větve, až nemá otevřený
  sprint a každý jeho sprint, který změnil kód, prošel revizí (`check-dev.ps1 -PredMR`). Vlastník
  MR sloučí běžným merge, ne squash, a přehledy přegeneruje `sync-prehledy.ps1`.
- Dalšího autora přidá instalátor: `install.ps1 -Target . -Autor -Prefix KK -Vetev feature/kk`.

## Jak proteče jeden kus práce

1. **Vstup.** Poznámka v chatu, `bug:`, rozhodnutí, nález revize. ARCH zapíše tvůj výrok doslova
   jako citaci (`new-citace.ps1`) a založí záznam evidence (`new-zaznam.ps1`) jednoho ze čtyř druhů:
   chyba `BUG`, nové chování `REQ`, otevřené rozhodnutí nebo dluh `GAP`, návrh řešení `SPEC`.
2. **Rozbor — tolik kol, kolik je potřeba.** ARCH dává vstupu formu, rutinu (průzkum kódu, měření)
   deleguje na subagenta a doptává se tě. Otázka stojí přímo u věty, které se týká (`Qn`), a odkazuje
   se na ni číslem (`REQ-RL-00083 Q2`). ARCH smí odpověď navrhnout, ale návrh nese značku `(návrh, AI)`
   a za tvou odpověď se nepočítá. Otevřené otázky vypíše `get-otazky.ps1`.
3. **Rozhodnutí.** Nedělat → záznam jde do `odlozeno/` nebo `zamitnuto/` s důvodem (`set-stav.ps1`).
   Dělat → u větší věci ji schválíš: `set-stav.ps1` zapíše schválení jen s citací tvého výroku
   a u specifikace `SPEC` až po revizi návrhu. Pak koncept, architektura a **zadání `Z-RL-NNN`, vždy** —
   i pro jednořádkovou opravu. `GAP` smí skončit samotným rozhodnutím.
4. **Sprint = dávka zadání.** Na „pusť sprint“ ARCH zařadí **všechna připravená zadání** (výchozí
   strop 5), určí pořadí, sprint založí (`new-sprint.ps1`), zkontroluje zadání (cíl, „Hotovo, když“,
   opsané hodnoty, „Mimo rozsah“, Podklady, Ověření) a dá **GO = spustí subagenta**. Sprint nad
   jediným zadáním jen na tvůj výslovný pokyn.
5. **Vývoj.** Subagent dělá zadání postupně: kód → testy → **dílčí ověření dotčené části** → **právě
   jeden commit** `Z-RL-031: <název zadání>` → zápis (`set-zadani.ps1`, ten jméno commitu ověří).
   Oprava má vlastní commit `Z-RL-031: oprava <co>`. Co neví jistě, **eskaluje**; eskalace nad
   jedním zadáním sprint nezastaví, subagent pokračuje dalším. Ty mezitím dál mluvíš s ARCH.
6. **Odevzdání.** Po posledním zadání subagent pustí **jednou plné ověření**. Při regresi opraví
   všechny nálezy, pouští jen dotčená dílčí ověření, dokud neprojdou, a pak plné ověření znovu —
   jednou na celou dávku oprav. Potom sprint **odevzdá** (`close-sprint.ps1 -Faze odevzdani`):
   výsledek plného ověření a úlomek změn pro CHANGELOG; záznam zůstane otevřený. Nástroj odmítne
   odevzdání, když hotové zadání nemá právě jeden commit `Z-RL-031: …`. Procesní zápisy commitne jako
   `Sprint RL-012: odevzdáno` a skončí závěrečnou zprávou.
7. **Revize a uzavření.** Sprint, který změnil kód, projde **revizí** jiným modelem (§ *Revize po
   každém sprintu*). ARCH nálezy zařadí, P1 nechá opravit v témže sprintu a opravu ověří reprodukcí.
   Pak sprint **uzavře** (`close-sprint.ps1 -Faze uzavreni`) a záznam jde do archivu. Sprint bez
   změny kódu uzavře bez revize s důvodem. Po úspěšném uzavření ARCH commitne uzávěrku
   (`Sprint RL-012: uzavřeno`) a **pushne svou pracovní větev** — oba příkazy nástroj vypíše.
   Jedno uzavření = jeden push; subagenti nepushují nikdy.
8. **Převzetí — po zadáních.** ARCH zapíše měření (`set-mereni.ps1` — tokeny, volání, doba,
   eskalace), každé zadání ověří proti „Hotovo, když“ a projde průběh subagenta. Sedí → zadání
   `převzato`, zdrojový záznam `realizovano/`. Nesedí → vrací se jen to jedno: drobnost opraví
   obnovený subagent, větší vada vede k opravě zadání a jde do dalšího sprintu.
9. **Vydání** na tvůj pokyn: ARCH připraví obsah a číslo, subagent spustí `vydani.ps1`, který složí
   úlomky do `CHANGELOG.md`.

### Proč „sprint = dávka zadání“

Sprint s jedním zadáním není sprint, ale fronta — a plné ověření pak běží po každém úkolu. V symbolonu
to 1. 10. 2026 znamenalo sedm sprintů za den, každý s plným během e2e (≈ 220 scénářů v Electronu).
Dávka to obrací: **dílčí ověření po každém zadání, plné jednou na konci** (BACKLOG 41).

Co za to platíme a jak se to drží na uzdě:

- **Kontext jednoho subagenta.** Pět zadání v jednom kontextu je víc než jedno. Proto strop
  (výchozí 5), commit po každém zadání a tabulka *Průběh zadání* v záznamu sprintu — skončí-li
  běh dřív, nový subagent naváže a nezačíná znovu.
- **Hledání viníka.** Plné ověření selže nad pěti změnami najednou. Proto má každé zadání právě
  jeden commit `Z-RL-031: …` (opravy vlastní `Z-RL-031: oprava …`) a záznam sprintu drží mapu zadání →
  commity. Jména se hlídají dřív, než na commit cokoli odkáže: hash se zapisuje do zadání a revize
  se váže na revidovaný commit, takže commity zpětně slučovat nejde (BACKLOG 57).
- **Nestabilní testy.** Scénář, který v plném běhu selže, se nejdřív zopakuje izolovaně. Projde-li,
  je to nestabilita, ne regrese, a kód se kvůli ní neopravuje.
- **Smyčka bez konce.** Po třech neúspěšných bězích plného ověření (nastavitelné) subagent
  další kolo nepouští a eskaluje.
- **Převzetí po zadáních.** Jedno nepovedené zadání neblokuje ostatní; eskalace nad jedním
  zadáním sprint nezastaví.

Paralelní subagenti ve vlastních worktree jsou možný další krok, ne součást tohohle: nejdřív je
potřeba změřit, kolik času sprintu bere vývoj a kolik ověřování.

### Revize po každém sprintu

Model, který kód psal, ho čte s představou, jak má fungovat. Revizor tu představu nemá, a proto zkouší
vstupy, které autora nenapadly. V symbolonu našly tři revize od Codexu na 234 sprintů sedm nálezů
P1, pokaždé při zelených testech; revize „na hranicích“ běžela v praxi skoro nikdy. Proto od 1.0.0
běží **po každém sprintu, který změnil kód** (BACKLOG 56):

1. DEV sprint odevzdá; v tu chvíli nepíše, takže revizor čte ustálený strom.
2. ARCH připraví revizi (`new-revize.ps1 -Priprav`): číslo `R-RL-NNN`, rozsah commitů od poslední
   platné revize, snímek stromu a jeden vstupní soubor. Revizor dostane kód, zadání sprintu
   a architekturu; záznam sprintu, evidenci, koncept ani citace ne — co autor chtěl, má znát jen
   ze zadání.
3. Revizora bere ARCH v pořadí, které projekt nastavil (`install.ps1 -RevCesty`, výchozí
   `codex,susceptor,subagent`): Codex CLI, pracant jiného dodavatele přes susceptor, nebo subagent
   `rbad-rev`. Všechny cesty dostanou tentýž vstup a vrátí tentýž záznam. Cesta jiného dodavatele
   posílá kód projektu ven; projekt, kde to nejde, má jen `subagent`.
4. ARCH revizi uzavře (`new-revize.ps1 -Zaver`): nástroj ověří, že záznam má povinné části
   skutečně vyplněné (prázdná šablona ani prázdné „Místo:“ neprojde) a že revizor nic nezměnil mimo
   `dev/revize/`. Jen platná revize se zapíše do záznamu sprintu.
5. ARCH každý nález zařadí: opravit teď, odložit, zamítnout, nebo k autorovi. **P1 se opraví
   v témže sprintu** (záznam `BUG`, opravné zadání, `new-sprint.ps1 -Pridat … -Nalez R-RL-NNN Nk`) a ARCH
   opravu ověří reprodukcí z nálezu; nová revize se nespouští, opravy uvidí revizor příštího sprintu.
   Opravné zadání jde do sprintu jen s vazbou na nález; nová práce bez ní by chtěla novou revizi.
   Zamítnout P1 smíš jen ty.
6. Až má každý nález zařazení a P1 jsou opravená, ARCH sprint uzavře.

Revize tím stojí na kritické cestě každého sprintu: dokud sprint čeká na revizi a opravy, další nejde
založit. Proto se měří (doba revize, nálezy podle priority) a proto je sprint dávka, ne jedno zadání.

Stejný nástroj dělá **revizi návrhu**: specifikaci `SPEC` nejde schválit bez revize, jejíž záznam
nese otisk jejího textu. ARCH specifikaci napsal sám, takže ji kontrolovat nemá.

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
- po vyčištění přečte svůj status, svůj plán a otevřené otázky a naváže jednou větou. Když to
  nesedí, víme, co v zápisu chybělo.

## Kde co je

```
koncept/                      co se staví a proč               ARCH
koncept/citace/C-RL-NNN.md    doslovné výroky autora           ARCH
ARCHITEKTURA.md               jak je to postavené              ARCH
dev/evidence/<druh>/<stav>/   REQ, BUG, GAP, SPEC              ARCH
dev/zadani/Z-RL-NNN           zadání                           ARCH
dev/zadani/FRONTA-RL.md       plán autora RL                   ARCH autora
dev/agent-architekt-RL.md     status a debata ARCH autora RL   ARCH autora
dev/SPRINTY.md, sprinty/      sprinty                          nástroje
dev/revize/R-RL-NNN           záznamy revizí                   revizor, zařazení ARCH
dev/.rbad.json                manifest a seznam autorů         instalátor
dev/.rbad.local.json          identita klonu, mimo git         instalátor
dev/changelog/nevydano/       úlomky změn                      subagent přes nástroj
src/ tests/ docs/ build       kód                              subagent
CHANGELOG.md                  snapshot do vydané verze         nástroj při vydání
AGENTS.md, tools/, .claude/   generuje RBAD                    nikdo
```

Stav záznamu evidence je **složka**: `rozpracovano/`, `realizovano/`, `odlozeno/`, `zamitnuto/`;
přesněji ho říká pole **Stav** (třeba `schválený`, `řeší se`). Kdo hledá otevřené, vylistuje jednu
složku. Číslo má prefix autora, pět číslic a vlastní řadu pro každý druh a autora
(`REQ-RL-00083`), odkazuje se jen číslem.
Nic se nemaže; přehled `INDEX.md` generují nástroje. Pravidla jsou v `dev/evidence/README.md`
projektu.

## Co hlídají nástroje

Deterministický úkon patří skriptu, ne modelu. A soubor, který jen roste, zapisuje skript — agent
by si ho musel celý načíst do kontextu.

| Nástroj | K čemu |
|---|---|
| `new-citace.ps1` | citace autora jako `C-RL-NNN.md`, číslo se nebere z paměti |
| `new-zaznam.ps1` | nový záznam `REQ`, `BUG`, `GAP` nebo `SPEC` s prefixem autora, číslo pod zámkem, přehled |
| `set-stav.ps1` | změna stavu = pole Stav a přesun do složky (`git mv`); odložení a zamítnutí jen s důvodem, schválení jen s citací autora (u `SPEC` i s revizí návrhu) |
| `get-otazky.ps1` | otevřené otázky `Qn` a otevřené `GAP` napříč evidencí; ARCH ho pouští po vyčištění kontextu |
| `sync-zadani.ps1` | registr zadání z hlaviček; `-Check` ohlásí rozejití |
| `sync-prehledy.ps1` | po sloučení větví autorů přegeneruje oba `INDEX.md`, registr zadání a `SPRINTY.md` ze záznamů; `-Check` ohlásí rozejití |
| `new-sprint.ps1` | sprint `RL-NNN` nad dávkou `Z-RL-NNN` v pořadí práce, jeden otevřený na autora, kontrola zdroje zadání, zadání → `v práci`; jediné zadání jen s `-Jedine`; po revizi `-Pridat … -Nalez` (oprava k nálezu) a `-Vratit … -Nalez` (oprava nálezu neprošla) |
| `set-zadani.ps1` | po každém zadání: stav, commit a dílčí ověření do zadání i do průběhu sprintu; ověří, že commit se jmenuje `Z-RL-031: …` |
| `close-sprint.ps1` | dvě fáze: odevzdání (DEV — výsledek a počet běhů plného ověření, úlomek změn, jeden commit za zadání) a uzavření (ARCH — po revizi a zařazení nálezů; vypíše commit uzávěrky a push) |
| `new-revize.ps1` | revize ve třech krocích: připraví vstup a snímek stromu, pustí Codex, ověří záznam a strom |
| `set-mereni.ps1` | tokeny, volání, doba a eskalace subagenta; další běh po obnovení přičte |
| `vydani.ps1` | složí úlomky do `CHANGELOG.md` pod číslo verze |
| `check-dev.ps1` | invarianty `dev/` — sprinty, zadání, evidence, přehledy, prefixy a autoři; bez otevřeného sprintu upozorní na nepushnuté commity pracovní větve; `-PredMR` odmítne MR s otevřeným sprintem autora, mimo pracovní větev a se sprintem bez revize, který změnil kód |
| `check-vlastnictvi.ps1`, `install-hooks.ps1` | pre-commit hook: commit nesmí míchat vlastníky, nepustí identitu klonu ani nové číslo bez prefixu |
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

Klon bez identity autora potřebuje při instalaci i aktualizaci `-Prefix XX` (a volitelně `-Vetev`);
bez něj instalátor nic nezapíše a vypíše návod.

Co se přepíše a co zůstane, řídí **značka `RBAD:PROJEKTOVA-CAST`**. Nad ní je procesní text, který
vlastní RBAD; pod ní projektová data, kterých se `-Update` nedotkne. Ruční změnu nad značkou pozná
instalátor podle otisků v manifestu `dev/.rbad.json` a aktualizaci **zastaví**. Celá aktualizace
běží jako transakce: při chybě se projekt vrátí do stavu před spuštěním.

Přechod z 0.x rozseká velké soubory na malé záznamy evidence se zachovanými čísly; zálohou je git,
proto migrace odmítne necommitnuté změny a otevřený sprint. Původní číslo zůstane v poli
**Původní ID** a nástroje ho přeloží. Převedené záznamy a citace dostanou starý tvar čísla bez
prefixu; přejmenuje se jen stav ARCH a fronta na soubory autora, který migraci spustil.

## Co RBAD vědomě neřeší

- **Víc současných zapisovatelů kódu.** Jeden subagent na sprint. Paralelní práce potřebuje
  izolované worktrees a integraci.
- **Merge uvnitř klonu.** Sdílený strom ho nemá a RBAD ho nenahrazuje — obchází ho vlastnictvím.
  Větve autorů se slučují běžným merge; konfliktům čísel brání prefix a přehledy srovná nástroj.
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
