# Recenze RBAD 1.0.0 (rozpracovaná): co posouvá a co ještě chybí

> **Co se recenzuje:** složka `v1.0.0/` ve stavu k 2026-10-07 (commit `c4b836d` plus necommitnuté
> změny z BACKLOG 41), `docs/jak-to-funguje.md`, `CHANGELOG.md` § Nevydáno, BACKLOG 36–41.
> **Měřítko:** článek OpenAI o harness engineeringu
> ([harness-engineering-openai-adaptace.md](harness-engineering-openai-adaptace.md)) a zkušenost
> ze Symbolonu na 0.14.3 ([harness-engineering-vs-symbolon.md](harness-engineering-vs-symbolon.md)).
> **Kdo:** Claude Fable 5.1, session, která obě srovnání psala. Stejná rodina modelů, jaká RBAD
> stavěla, takže to není nezávislá revize podle `dev/revize/README.md`. Je to recenze návrhu:
> čtení pravidel, šablon a hlaviček skriptů, spuštění regresní sady. Skripty jsem neprocházel
> řádek po řádku a zkušební sprint nad 1.0.0 jsem nespouštěl.

## Shrnutí

**1.0.0 je správný krok a míří přesně na to, co v Symbolonu nejvíc bolelo.** Ze sedmi procesních
žádostí, které Symbolon za 26 dní poslal do `REQUESTS.md`, tři zmizí konstrukčně (držení rolí,
adresování zpráv DEV, status DEV), dvě řeší nová pravidla (sprint jako dávka, obnova po kompresi)
a dvě zůstávají (souběh revize s vývojem, hook a projektová část). Oproti článku OpenAI se RBAD
posouvá z „pravidla pro dvě session nad jedním stromem“ na „jeden řídicí kontext spouští čerstvé
vykonavatele“, což je tvar, který článek popisuje jako cíl.

Co zůstává otevřené, a v tomhle pořadí důležitosti:

1. **Izolace běhu** (worktree pro subagenta) – 1.0.0 ji odkládá, ačkoli se subagenty je levnější než kdy dřív.
2. **Vynucení architektury kódu** – RBAD hlídá proces, kód nehlídá nic; Symbolon má 6 459 řádků v jednom souboru.
3. **`AGENTS.md` je pořád encyklopedie** – 271 řádků místo 449, ale článek i vlastní `KONCEPT-2` míří na ~100.
4. **Úklid a entropie** – žádný mechanismus se nedívá zpět na kód a dokumentaci.
5. **Důkazy o běhu subagenta** jsou mimo repozitář (přepis v session ARCH).
6. **Zkušební provoz neproběhl** – CHANGELOG to sám říká; migrovat Symbolon bez pilotu je riziko.

7. **Souběžné zápisy ztrácejí čísla.** Regresní sada RBAD selhává ve scénářích A01 ve čtyřech bězích ze čtyř: z osmi současných zápisů požadavků vznikne pět až sedm. Zámek nedrží. V 1.0.0 zapisují jen dva procesy, přesto je to mechanismus, na kterém stojí „číslo se nikdy nebere z paměti“ (§ *Výsledek regresní sady*).

A několik drobných rozporů v šablonách, které jde opravit hned (§ *Drobnosti*).

## Co 1.0.0 posouvá

### ARCH je jediná stálá session, DEV a REV jsou subagenti

Nejdůležitější změna. V 0.14.3 stála celá vrstva pravidel na tom, že dvě stálé session nevědí
jedna o druhé: `claim-role` s tokenem a stárnutím, status DEV, křehké adresování zpráv, hook, který
nevěděl, kdo commituje. V Symbolonu se držení role DEV „převzalo přes zapomenuté držení“ devětkrát
za dva týdny – mechanismus hlídal problém, který vznikal hlavně z něj samého. Subagent s čistým
kontextem na sprint to ruší celé a navíc dává to, co článek nazývá čerstvým během: žádné
napodobování vzorů z vlastní historie chatu.

Cena: ARCH teď nese debatu s autorem, zadání i řízení subagentů v jednom kontextu. Sekce *Kontext
ARCH* s tím počítá dobře (zápis před odpovědí, rozpracovaná debata ve statusu, šest kontrolních
bodů, start po vyčištění ze tří souborů). Je to lepší odpověď na konec kontextu, než jakou dává
článek, který o něm mlčí.

Poznámka k nejistotě z BACKLOG 39: klíč `effort` v definici subagenta harness Claude Code čte
(definice nese model, úsilí a nástroje), takže se nemusí ověřovat zkušebním sprintem.

### Sprint je dávka, ověření dílčí a plné

Přesně ekonomika z článku: když je oprava levná a čekání drahé, nemá plné ověření běžet po každém
úkolu. Symbolon to změřil bolestí (sedm sprintů za den, každý s 220 scénáři v Electronu).
Pravidla pro regresi (izolované opakování scénáře, opravy všech nálezů, plné ověření jednou na
dávku, strop tří běhů) jsou konkrétní a dají se dodržet. `set-zadani.ps1` s tabulkou *Průběh zadání*
je v terminologii článku *execution plan*: záznam, podle kterého naváže nový běh. To je vyřešený
problém, který OpenAI popisuje jako důležitý.

### Co roste s časem, je složka malých souborů

Přímá odpověď na 375 KB `BACKLOG.md` v Symbolonu. Stav jako složka, generovaný index, nic se
nemaže, `CHANGELOG.md` se zapisuje úlomky a při práci nečte. Je to „progressive disclosure“ z článku
provedené na úrovni souborového systému, bez nástroje navíc. Migrace ověřená na klonu Symbolonu
(94 požadavků, 19 chyb, 18 citací) je solidní.

### Zadání má kontrolu před GO a skript ji vynucuje

`new-sprint.ps1` odmítne zadání bez pole `Ověření`. Je to první místo, kde RBAD **mechanicky
vynucuje kvalitu dokumentu**, ne jen stavu. To je žebřík z článku (text → pravidlo → kontrola →
hláška) použitý na zadání. Stálo by za to jít po něm dál: skript může stejně levně odmítnout
zadání bez „Hotovo, když“, bez „Mimo rozsah“ nebo s neopsanou hodnotou (odkaz do `koncept/`
v těle zadání je porušení železného pravidla a dá se najít regulárním výrazem).

### Měření a eskalace jako ukazatel

`set-mereni.ps1` (tokeny, volání, doba, eskalace) a pravidlo „počet eskalací je ukazatel kvality
zadání“ dávají RBAD něco, co článek nemá: čísla s metodikou. `MERENI.md` zatím drží jen data
z platformeru; 1.0.0 potřebuje vlastní základní řadu z prvních sprintů, jinak nebude s čím srovnávat.

## Co by se mělo ještě vylepšit

### 1. Izolace: subagent ve vlastním worktree

1.0.0 říká „paralelní subagenti ve vlastních worktree jsou možný další krok“ a nechává ARCH
i subagenta v jednom stromu se zámkem `dev/.rbad.lock`, hookem a pravidly o indexu. Ale izolace
není totéž co paralelismus. **Jeden subagent ve worktree** řeší už dnes:

- souběh revize s vývojem (R-001 v Symbolonu: sdílený `out/` se přegeneroval uprostřed e2e, sada neměla jeden vstup),
- subagenta, který omylem sáhne do souboru ARCH (hook to chytí až při commitu, necommitnutý zápis ne),
- půlku sekce *Společný strom a git index* a část tabulky vlastnictví, které by se zkrátily.

Harness to umí: Agent tool má `isolation: "worktree"`. Návrh: parametr instalátoru
`-Izolace worktree|strom` (výchozí `worktree`), subagent commituje na větvi sprintu, ARCH při
převzetí sloučí fast-forward do větve vývoje. Pro REV je worktree vhodné vždy, protože nic nemění.
Známá cena v Symbolonu: každý worktree potřebuje vlastní `node_modules` a `out/` (BACKLOG 41 to
uvádí); to je projektová věc do `ARCHITEKTURA.md`, ne důvod izolaci nemít.

### 2. Vynucení architektury kódu, ne jen procesu

RBAD má `check-dev` a `check-vlastnictvi`, tedy kontroly nad `dev/`. Nad kódem nemá nic a ani
neříká projektu, že má něco mít. Článek v tom vidí jádro: zásadní pravidlo nemá existovat jen jako
odstavec. Symbolon je důkaz: zásady v `AGENTS.md` jsou dodržované, ale `App.svelte` má 6 459 řádků
a oba P1 z revize bydlí v něm, protože velikost souboru ani směr závislostí nikdo nehlídá.

RBAD nezná stack, ale může vyžadovat **slot**:

- `ARCHITEKTURA.md` (seed) dostane sekci *Invarianty* s tabulkou „pravidlo → čím je vynucené“;
  prázdný sloupec „čím“ je viditelný dluh,
- parametr instalátoru `-Lint` (příkaz), který `rbad-dev` pouští v cyklu zadání mezi testy a dílčím
  ověřením, a jehož selhání je regrese jako každá jiná,
- do šablony zadání nic; ale pravidlo pro ARCH: „připomínka, která se v převzetí opakuje potřetí,
  se stává invariantem s kontrolou, ne další větou v zadání“ (totéž, co RBAD už říká o skriptech).

### 3. `AGENTS.md` jako mapa, ne příručka

271 řádků je lepší než 449, ale pořád je to text, který každá session čte celý při každém startu
a který duplikuje `rbad-dev.md` (cyklus sprintu a eskalace jsou na obou místech, slovy mírně
jinak, což je recept na drift). Článek i `KONCEPT-2` autora mají stejný cíl: ~100 řádků, které
říkají, kdo je kdo, kde je pravda a kam jít dál.

Návrh rozdělení podle toho, kdo text potřebuje:

| Sekce dnes v `AGENTS.md` | Kdo ji čte | Kam patří |
|---|---|---|
| Jak se tu vyvíjí, Zdroje pravdy, Jeden průběh (zkrácený na 10 řádků), Větve, Stavba | všichni | zůstává |
| Sprint (ověřování, eskalace), Subagenti | DEV a ARCH při GO | `rbad-dev.md` (už tam je) a `dev/README.md` |
| Kontext ARCH | jen ARCH | `dev/agent-architekt.md` jako hlavička, nebo `dev/README.md` |
| Vlastnictví, Společný strom a git index | kdo commituje | `dev/README.md`; strojově to drží hook |
| Deterministickou práci dělá skript + tabulka nástrojů | ARCH | `dev/README.md` (tabulka tam už je) |

Test z článku na každý řádek: „Způsobilo by jeho odstranění chybu agenta?“ U odstavců, které
vysvětlují *proč*, je odpověď obvykle ne; ty patří do `jak-to-funguje.md`, které už existuje.

### 4. Entropie: kdo se dívá zpět

Nic v 1.0.0 nehledá, co v kódu nebo dokumentaci zestárlo. Archiv sprintů se záměrně nečte (správně),
`ARCHITEKTURA.md` píše ARCH podle toho, co mu subagent řekl, a kód mezitím žije svým životem.
Článek na to má periodické agentní běhy, které hlásí odchylky a otevírají cílené opravy.

Nejlevnější cesta v RBAD: **REV s rozsahem údržba**, spouštěný na stejných hranicích (před vydáním).
Nekontroluje chování, ale soulad: `ARCHITEKTURA.md` proti skutečné struktuře, invarianty ze
sekce výš, osiřelé testy, duplicitní pomocné funkce, soubory nad limitem. Výstup jsou položky
`P-NNN` se zdrojem `udrzba`, ne commity, takže vlastnictví se nemění. Role už existuje, šablona
záznamu taky; přibude jen odstavec v `dev/revize/README.md`.

### 5. Důkazy o běhu v repozitáři

`set-mereni.ps1` bere čísla z hlášení prostředí a pole `Průběh` odkazuje na „přepis v session ARCH“.
Ten zmizí s vyčištěním kontextu, tedy přesně v situaci, kdy by byl potřeba. Článek: co není
v artefaktu, neexistuje. Symbolon si pomáhal sám: snímky okna k zadáním (`Z-103-*.png`), sondy
revize v `dev/revize/`.

Návrh: `close-sprint.ps1 -Zprava` uloží závěrečnou zprávu subagenta do záznamu sprintu (je krátká
a má pevný formát, který už 1.0.0 předepisuje), a šablona zadání dostane volitelné pole **Důkaz**
(cesta k výstupu dílčího ověření, snímku nebo logu v `dev/sprinty/NNN/`). ARCH pak přebírá proti
artefaktu, ne proti paměti.

### 6. Nezávislost revizora je slabší, než pravidla slibují

`rbad-rev.md` má výchozí model `fable`, ARCH běží typicky na `opus`: jiný model, stejný dodavatel.
Subagent Claude Code jiný dodavatel spustit neumí. Nejcennější revize Symbolonu (R-001, dva
reprodukované P1) přišla od Codexu v samostatné session. Pravidla to připouštějí („ideálně od jiného
dodavatele“), ale 1.0.0 nabízí jen jednu cestu. Stačí v `dev/revize/README.md` výslovně popsat obě:
subagent `rbad-rev` pro revize po sprintu, externí session jiného dodavatele před vydáním, se
stejnou šablonou záznamu. Souběh té externí session se stromem řeší bod 1.

Druhá věc: `rbad-rev.md` nemá omezení nástrojů, takže subagent může editovat cokoli a zákaz drží
jen prompt. Hook chytí commit, ne zápis. I to řeší worktree.

### 7. Pilot před migrací Symbolonu

CHANGELOG sám uvádí, co zbývá ověřit: že subagent zastaví místo hádání, že čísla po obnovení
zahrnují další běh, jak se chová `SendMessage` při navázání. Navíc 1.0.0 mění Symbolonu strukturu
evidence nevratně (migrace je transakce, ale návrat je `git reset`). Doporučení: pilot ze dvou
nebo tří skutečných zadání nad klonem Symbolonu, ideálně právě z bodů 1 a 2 téhle recenze (limit
velikosti souboru jako test, revize ve worktree), a první řádek `MERENI.md` pro 1.0.0.

## Drobnosti k opravě hned

- **`seed/dev/zadani/FRONTA.md`** říká „Jeden řádek = jeden sprint = jeden cíl“ a sloupec se jmenuje
  „Zdroj jednoho zadání“. Odporuje to pravidlu sprint = dávka z `AGENTS.md` § *Sprint*.
- **Duplicita cyklu sprintu** v `AGENTS.md` § *Sprint* a v `rbad-dev.md` § *Jak pracuješ*; formulace
  se liší („unit testy + dílčí ověření“ proti „build → test → dílčí ověření“). Jedno místo, druhé odkazuje.
- **Migrace a `dev/OTEVRENE.md`:** 1.0.0 soubor jen ohlásí k ručnímu přenesení, ale neříká kam.
  Vyřešené body patří do `ARCHITEKTURA.md` § *Trvalá rozhodnutí*, otevřené do položky `P-NNN`.
- **Žádost ze Symbolonu „hook nezná projektovou část `AGENTS.md`“** (REQUESTS 2026-09-23) není
  v 1.0.0 vyřešená; ARCH ji dál obchází přes `--no-verify`.
- **`rbad-dev.md`** říká „Pravidla projektu jsou v `AGENTS.md`; nejdůležitější pro tebe jsou tady“,
  ale subagent `AGENTS.md` stejně načte celý. Buď ho nemá číst (a definice je úplná), nebo ho čte
  a definice jen odkazuje.
- **BACKLOG 26** (test souběhu jednou selhal) zůstává otevřený; s izolací podle bodu 1 většina
  toho testu ztratí smysl, což je další argument pro bod 1.

## Jak si 1.0.0 stojí proti principům z článku

| Princip článku | 0.14.3 | 1.0.0 | Zbývá |
|---|---|---|---|
| model není celý systém | ano, skripty a registry | ano | – |
| problém agenta je problém prostředí | `REQUESTS.md` | `REQUESTS.md` | – |
| stav a znalosti žijí v artefaktech | ano | lépe (malé soubory, průběh zadání) | důkazy o běhu subagenta (bod 5) |
| `AGENTS.md` je router | ne (449 ř.) | částečně (271 ř.) | bod 3 |
| architektura je vynutitelná | proces ano, kód ne | proces lépe (`Ověření`), kód ne | bod 2 |
| lidský úsudek je vzácný | třídy rozhodnutí | třídy rozhodnutí + eskalace | – |
| review může být agentní | REV session | REV subagent | nezávislost dodavatele (bod 6) |
| autonomie je výsledek infrastruktury | dvě session, jeden strom | ARCH + subagenti, jeden strom | izolace (bod 1) |
| entropie a průběžný úklid | nic | nic | bod 4 |
| ekonomika ověřování | plné e2e po každém úkolu | dílčí + plné jednou | – |

## Doporučené pořadí

1. Drobnosti (jedno sezení, bez změny chování).
2. Pilot nad klonem Symbolonu se dvěma zadáními; první řádek měření 1.0.0.
3. Worktree pro REV, pak pro DEV (`-Izolace`).
4. Slot pro lint v cyklu zadání a sekce *Invarianty* v `ARCHITEKTURA.md`.
5. `AGENTS.md` na mapu; zbytek do `dev/README.md` a definic subagentů.
6. REV s rozsahem údržba.
7. Pole *Důkaz* a uložená závěrečná zpráva.

Body 3 až 5 jsou změny procesu a podle vlastních pravidel RBAD si zaslouží revizi po zapracování.

## Provedené ověření

- Přečteno: `v1.0.0/generovane/AGENTS.md`, `.claude/agents/rbad-dev.md`, `rbad-rev.md`, všech pět
  `README.md` v `dev/`, seed (`agent-architekt.md`, `FRONTA.md`, `ARCHITEKTURA.md`, citace, otázky),
  hlavičky všech skriptů v `tools/`, `install.ps1` (osnova funkcí a parametrů), `docs/jak-to-funguje.md`,
  `CHANGELOG.md` § Nevydáno, BACKLOG 36, 38, 39, 41, `REQUESTS.md`, `MERENI.md`, `arch-review.md`.
- Spuštěno: `pwsh -NoProfile -File tests/run.ps1` nad pracovním stromem s necommitnutými změnami;
  výsledek je v § *Výsledek regresní sady* níž.
- Nespuštěno: instalace 1.0.0 do projektu, migrace, zkušební sprint se subagentem.

## Výsledek regresní sady

`pwsh -NoProfile -File tests/run.ps1` 2026-10-07 00:03–00:59 (56 minut; sada konzistence běží zhruba minutu na scénář):

| Sada | Výsledek |
|---|---|
| `test-parser.ps1` | prošla (`run.ps1` ji mezi selhanými neuvádí) |
| `test-texty.ps1` | **2 chyby**: `REQUESTS.md` má CRLF a řídicí znak 0x0D na řádku 98 (necommitnutá změna v pracovním stromu, zapsaná zřejmě session Symbolonu z Windows) |
| `test-instalace.ps1` | prošla |
| `test-role-soubeh.ps1` | **2 z 11 scénářů selhaly**, oba A01: „osm souběžných citací se všechny zapíše s unikátním číslem“ → citací je 7 místo 8; „osm souběžných požadavků dostane osm různých čísel“ → požadavků je 5 místo 8 |
| `test-konzistence.ps1` | 29 scénářů, všechny prošly |

**Selhání A01 je nález, ne šum.** BACKLOG 26 eviduje jednorázové selhání téhož testu jako nereprodukovatelné; tady selhaly oba scénáře souběhu v prvním běhu. Zámek `dev/.rbad.lock` a „vytvoření souboru, který nesmí existovat“ tedy na tomhle stroji neudrží osm současných zápisů. V 1.0.0 to má menší praktický dopad než v 0.14.3 (zapisuje jen ARCH a jeden subagent, ne osm procesů), ale je to přesně ten mechanismus, na kterém stojí tvrzení „čísla se nikdy neberou z paměti“. Doporučení: zařadit jako položku s prioritou P1 před vydáním 1.0.0, reprodukci má test sám; 

**Opakovaný běh:** `test-role-soubeh.ps1` spuštěn ještě třikrát samostatně (00:59–01:20): selhaly 2 z 11, 2 z 11 a 1 z 11 scénářů, vždy A01. Scénář s požadavky selhal ve všech čtyřech bězích, scénář s citacemi ve třech. **Reprodukovatelné, ne nestabilita testu.**
