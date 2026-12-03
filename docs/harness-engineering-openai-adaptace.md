# Inženýrství harnessu: jak stavět vývojové prostředí pro svět agentů

> Adaptace článku OpenAI „Harness engineering: leveraging Codex in an agent-first world“  
> Autor původního článku: Ryan Lopopolo  
> Publikováno: 11. února 2026  
> Zdroj: https://openai.com/cs-CZ/index/harness-engineering/

## Úvod

OpenAI popisuje experiment, při kterém malý tým vytvořil a nasadil interní softwarový produkt, aniž by lidé přímo napsali jediný řádek produkčního kódu. Veškerou aplikační logiku, testy, CI konfiguraci, dokumentaci, observabilitu i interní vývojářské nástroje vytvářel Codex.

Nešlo přitom o demonstraci nebo jednorázový prototyp. Produkt měl každodenní interní uživatele, externí alfa testery, běžně se nasazoval, rozbíjel a opravoval. Podle OpenAI vznikl přibližně za desetinu času, který by podle jejich odhadu vyžadoval tradiční způsob vývoje.

Hlavní změna nebyla jen v tom, kdo píše kód. Změnila se samotná role vývojáře.

> Lidé řídí systém. Agenti vykonávají práci.

Úkolem vývojového týmu se postupně stalo především navrhování prostředí, formulování záměru, budování nástrojů a zpětnovazebních smyček, které umožňují agentům pracovat spolehlivě a stále autonomněji.

---

## Začátek s prázdným Git repozitářem

První commit vznikl koncem srpna 2025. Repozitář nezačínal nad existujícím lidským kódem. Strukturu projektu, CI, formátování, konfiguraci package manageru, aplikační framework i počáteční `AGENTS.md` vytvořil Codex.

Po pěti měsících měl projekt řádově milion řádků kódu a přibližně 1 500 sloučených pull requestů. Na začátku na něm pracovali tři vývojáři a později se tým rozrostl na sedm lidí.

Podstatné je, že lidský tým během celého experimentu přímo nepřispíval kódem. Princip „žádný ručně psaný kód“ se stal součástí způsobu práce.

Toto omezení donutilo tým řešit problémy jinak. Pokud agent něco neuměl, člověk problém jednoduše neopravoval sám. Musel upravit systém tak, aby stejnou nebo podobnou věc dokázal agent zvládnout i příště.

---

## Změna role vývojáře

Na začátku byl postup pomalejší, než tým očekával. Důvodem ale nebyla primárně nedostatečná schopnost modelu.

Problém byl v prostředí.

Agent neměl dostatečně připravené:

- nástroje,
- abstrakce,
- strukturu repozitáře,
- zpětnou vazbu,
- validační mechanismy,
- přístup k informacím potřebným pro rozhodování.

Práce vývojářů se proto posunula od psaní implementace k budování schopností systému.

Velké cíle byly rozděleny na menší stavební bloky. Nejprve bylo třeba agentovi umožnit analyzovat, navrhovat, implementovat, testovat a revidovat menší části. Z těchto schopností se pak skládaly složitější pracovní postupy.

Když agent selhal, tým nepovažoval řešení typu „zkus se víc snažit“ za dostatečné. Místo toho si kladl otázku:

**Jaká schopnost, informace nebo omezení v prostředí chybí a jak je můžeme agentovi zpřístupnit nebo mechanicky vynutit?**

Typický workflow následně vypadal tak, že člověk popsal úkol a spustil Codex. Agent provedl změnu, lokálně ji zkontroloval, požádal další agenty o review, reagoval na připomínky a iteroval, dokud nebyly kontroly spokojeny.

Lidská kontrola pull requestu zůstala možná, ale přestala být nutnou součástí každé změny. Většina review se postupně přesunula do komunikace agent–agent.

---

## Aplikace musí být čitelná nejen pro člověka, ale i pro agenta

S rostoucí rychlostí generování kódu se novým úzkým místem stala lidská kapacita kontroly.

Řešením nebylo přidat více manuálního review, ale rozšířit to, co agent dokáže sám pozorovat a ověřovat.

Každý Git worktree proto mohl spustit vlastní izolovanou instanci aplikace. Codex získal přístup k nástrojům založeným na Chrome DevTools Protocol a k funkcím pro:

- navigaci v DOM,
- pořizování screenshotů,
- snapshoty UI,
- reprodukci chyb,
- ověřování opraveného chování.

Stejný princip se aplikoval na observabilitu.

Každý worktree měl vlastní dočasný observability stack. Agent mohl pracovat s logy, metrikami a traces a například používat dotazy v LogQL nebo PromQL.

Díky tomu bylo možné formulovat cíle na vyšší úrovni, například:

- služba se musí spustit pod stanovený časový limit,
- konkrétní uživatelská cesta nesmí překročit určitý výkonový limit,
- oprava musí být ověřena na skutečně spuštěné aplikaci.

Jednotlivé běhy Codexu mohly podle článku pracovat na jednom úkolu až šest hodin, často v době, kdy lidé nepracovali.

---

## Repozitář jako systém záznamu

Jednou z nejdůležitějších lekcí bylo řízení kontextu.

Tým nejprve zkoušel vložit většinu instrukcí do jednoho velkého `AGENTS.md`. Tento přístup se neosvědčil.

Velký monolitický instrukční soubor má několik problémů:

- spotřebovává drahý kontext,
- potlačuje informace specifické pro aktuální úkol,
- zhoršuje rozlišení mezi zásadním a méně důležitým,
- rychle zastarává,
- špatně se mechanicky kontroluje,
- vede agenta spíše k lokálnímu napodobování vzorů než k vědomé navigaci.

OpenAI proto přešlo k modelu **„mapa, ne encyklopedie“**.

`AGENTS.md` zůstal krátký, přibližně kolem stovky řádků. Jeho hlavní funkcí je navigovat agenta k dalším zdrojům pravdy.

Příklad struktury znalostní báze:

```text
AGENTS.md
ARCHITECTURE.md

docs/
├── design-docs/
│   ├── index.md
│   ├── core-beliefs.md
│   └── ...
│
├── exec-plans/
│   ├── active/
│   ├── completed/
│   └── tech-debt-tracker.md
│
├── generated/
│   └── db-schema.md
│
├── product-specs/
│   ├── index.md
│   ├── new-user-onboarding.md
│   └── ...
│
├── references/
│   └── ...
│
├── DESIGN.md
├── FRONTEND.md
├── PLANS.md
├── PRODUCT_SENSE.md
├── QUALITY_SCORE.md
├── RELIABILITY.md
└── SECURITY.md
```

Repozitář se tím stává nejen místem pro zdrojový kód, ale také verzovaným znalostním systémem.

Významné jsou zejména execution plans. Menší změny mohou používat krátkodobé plány, zatímco komplikovanější práce má trvalejší plán obsahující průběh, rozhodnutí a další informace potřebné k pokračování práce.

Aktivní plány, dokončené plány i technický dluh jsou verzovány společně s kódem.

Agent tedy nemusí být závislý na historii chatu nebo znalostech člověka.

---

## Progressive disclosure místo zahlcení kontextu

Zvolená struktura umožňuje postupné načítání informací.

Agent začne s malým a stabilním vstupním bodem. Ten mu řekne, kde najde informace o:

- architektuře,
- konkrétní doméně,
- bezpečnosti,
- kvalitě,
- aktivních plánech,
- produktových požadavcích.

Kontext se tedy načítá podle potřeby.

Tento princip je důležitý, protože problém agentních systémů není pouze nedostatek informací. Stejně problematický může být jejich nadbytek.

Repozitář proto obsahuje i mechanické kontroly dokumentace. CI a specializované lintery ověřují její strukturu, odkazy a konzistenci. Samostatné agentní úlohy pravidelně vyhledávají dokumentaci, která přestala odpovídat skutečnému kódu, a otevírají opravné pull requesty.

---

## Cílem je srozumitelnost systému pro agenta

Pokud agent nemá během běhu přístup k určité informaci, z jeho pohledu tato informace prakticky neexistuje.

Rozhodnutí uložené pouze:

- v hlavě zkušeného vývojáře,
- ve Slack vlákně,
- v externím dokumentu,
- v dávno skončeném chatu,

není spolehlivou součástí agentního systému.

Proto OpenAI postupně přesouvalo stále více znalostí přímo do verzovaných artefaktů v repozitáři.

Repozitář musí agentovi umožnit pochopit:

- obchodní doménu,
- architektonická pravidla,
- technické standardy,
- produktové principy,
- dosavadní rozhodnutí,
- očekávanou kvalitu.

To ovlivnilo i technologické volby. Technologie se stabilními rozhraními a předvídatelným chováním mohou být v agentním prostředí výhodnější než složité nebo neprůhledné abstrakce.

V některých případech může být dokonce levnější vytvořit vlastní malou implementaci než záviset na externí knihovně, jejíž chování agent obtížně kontroluje nebo vysvětluje.

Smyslem není bezhlavě přepisovat knihovny. Důležitý je princip:

**čím více systému agent dokáže přímo prohlédnout, spustit, změřit, ověřit a upravit, tím větší má skutečnou autonomii.**

---

## Architektura a „vkus“ musí být vymahatelné

Dokumentace sama nestačí.

Plně agentně generovaný systém potřebuje mechanicky vynucované invarianty.

OpenAI proto používá pevnější architektonický model, než jaký by byl nutný u malého tradičního týmu.

Jednotlivé business domény mají předem dané vrstvy a povolené směry závislostí. Nežádoucí vazby jsou zakázány strukturálními testy a vlastními lintery.

Příklad povoleného směru může vypadat přibližně takto:

```text
types
  ↓
config
  ↓
repository
  ↓
service
  ↓
runtime
  ↓
UI
```

Cross-cutting oblasti mají vstupovat přes explicitně definované rozhraní místo libovolných vazeb mezi částmi systému.

Klíčová myšlenka je:

**Vynucovat invarianty, nikoli mikromanagovat implementaci.**

Agent například může mít povinnost validovat data na hranici systému, ale nemusí mít nařízenou jednu konkrétní knihovnu, pokud splní invariant.

Mechanicky lze vynucovat například:

- architektonické závislosti,
- strukturované logování,
- naming conventions,
- limity velikosti souborů,
- pravidla pro schema a typy,
- platformní reliability požadavky.

Důležitým detailem je kvalita chybových hlášení těchto kontrol. Linter nemá jen oznámit, že něco neprošlo. Jeho výstup může být napsán tak, aby agent zároveň dostal konkrétní instrukci, co je špatně a jaký typ nápravy se očekává.

U člověka mohou podobná pravidla někdy působit příliš striktně. V agentním prostředí ale fungují jako násobič.

Jednou zakódované pravidlo se automaticky aplikuje na každou další změnu.

---

## Centrální omezení, lokální autonomie

OpenAI rozlišuje oblasti, kde jsou pravidla kritická, a oblasti, kde má agent prostor.

Pevné jsou především:

- hranice,
- správnost,
- reprodukovatelnost,
- architektonické invarianty,
- bezpečnostní a reliability požadavky.

Uvnitř těchto hranic může mít agent výraznou implementační volnost.

Výsledný kód tedy nemusí vždy přesně odpovídat stylistickým preferencím konkrétního člověka. Pokud je správný, udržovatelný a dobře pochopitelný pro další agentní běhy, může být plně přijatelný.

Lidský „vkus“ se přitom neztrácí. Převádí se do systému.

Opakované připomínky z review, požadavky na refaktoring nebo zjištěné problémy se postupně mění na:

- dokumentaci,
- pravidla,
- testy,
- lintery,
- automatické kontroly.

Pokud samotná dokumentace nestačí, pravidlo se přesune do mechanicky vynucované vrstvy.

---

## Vyšší výkon agentů mění ekonomiku merge procesu

V klasickém vývoji je změna relativně drahá a lidská kontrola bývá levnější než následná oprava.

Při vysoké propustnosti agentů se tento poměr mění.

OpenAI proto používá relativně málo blokujících merge bran. Pull requesty mají krátkou životnost a některé nestabilní testy se raději znovu spustí, než aby změna dlouho čekala na člověka.

Důvod je ekonomický:

**když je oprava levná a čekání na lidskou pozornost drahé, optimum procesu se posouvá.**

Tento přístup by podle autorů nebyl rozumný v prostředí s nízkou rychlostí změn. V agentním systému s vysokou propustností ale může dávat smysl.

---

## Co znamená „agentem generovaný systém“

Agentní generování se netýká pouze aplikačního kódu.

Codex v popsaném systému vytváří mimo jiné:

- produktový kód,
- testy,
- CI konfiguraci,
- release tooling,
- interní developer tools,
- dokumentaci,
- historii návrhových rozhodnutí,
- evaluační harnessy,
- review komentáře a odpovědi,
- skripty spravující repozitář,
- definice produkčních dashboardů.

Lidé zůstávají součástí procesu, ale pracují na jiné úrovni abstrakce.

Určují priority, převádějí zpětnou vazbu od uživatelů na akceptační kritéria a hodnotí výsledky.

Selhání agenta se nepovažuje pouze za lokální problém úkolu. Je to signál, že v systému pravděpodobně chybí:

- nástroj,
- dokumentace,
- omezení,
- validační mechanismus,
- přístup k důležitému kontextu.

Oprava by ideálně měla zlepšit nejen konkrétní změnu, ale celý budoucí proces.

---

## Rostoucí autonomie

Jakmile byly do systému zakódovány testy, validace, review, zpracování připomínek a schopnost opravovat vlastní chyby, agent mohl začít provádět celé úkoly end-to-end.

U popsaného repozitáře dokáže Codex z jediného zadání například:

1. analyzovat aktuální stav kódu,
2. reprodukovat nahlášenou chybu,
3. zachytit důkaz problému,
4. implementovat opravu,
5. spustit aplikaci,
6. ověřit opravu,
7. vytvořit nový důkaz výsledku,
8. otevřít pull request,
9. reagovat na review,
10. opravit build chyby,
11. eskalovat pouze skutečné rozhodnutí vyžadující lidský úsudek,
12. změnu sloučit.

OpenAI zároveň výslovně upozorňuje, že tato úroveň autonomie nevzniká pouze použitím schopného modelu.

Je výsledkem investice do konkrétního repozitáře, jeho struktury, nástrojů a feedback loops.

---

## Entropie a průběžné čištění

Autonomní agentní vývoj vytváří nový typ technického dluhu.

Model přirozeně napodobuje vzory, které v repozitáři vidí. Pokud se někde objeví slabý nebo nekonzistentní vzor, může se rychle rozmnožit.

Tým tento problém zpočátku řešil ručním čištěním. Část pracovního týdne věnoval odstraňování nekvalitních nebo nekonzistentních artefaktů vytvořených AI.

Takový postup ale neškáluje.

Místo ručního úklidu proto začal tým definovat tzv. „golden principles“ a převádět je do automatizovaných kontrol.

Příkladem může být preference sdílených utilit před nahodilými lokálními helpery nebo důsledná validace dat na hranicích systému.

Periodické agentní úlohy následně:

- vyhledávají odchylky,
- aktualizují hodnocení kvality,
- identifikují technický dluh,
- otevírají cílené refaktoringové pull requesty.

Princip je podobný průběžnému splácení technického dluhu.

Malé automatické opravy prováděné průběžně jsou levnější než velké úklidové akce po několika měsících.

---

## Co zůstává otevřené

OpenAI uvádí, že přístup zatím fungoval při interním nasazení reálného produktu, ale stále existuje řada nezodpovězených otázek.

Není například jasné:

- jak bude plně agentně generovaný systém vypadat po několika letech,
- zda dlouhodobě udrží architektonickou koherenci,
- kde má lidský úsudek největší hodnotu,
- jak lidský úsudek co nejlépe převádět do pravidel a nástrojů,
- jak se celý přístup změní s dalšími generacemi modelů.

Experiment proto není prezentován jako dokončená univerzální metodika, ale jako průběžné hledání správného způsobu práce.

---

# Hlavní principy harness engineeringu

Z článku lze odvodit několik obecných principů.

## 1. Model není celý systém

Schopný model nestačí. Výsledná kvalita vzniká kombinací:

```text
Model
+ nástroje
+ struktura repozitáře
+ kontext
+ dokumentace
+ validační pravidla
+ observabilita
+ feedback loops
+ možnost ověřit vlastní práci
= praktická schopnost agenta
```

Právě tuto okolní infrastrukturu lze chápat jako **harness**.

---

## 2. Problém agenta je často problém prostředí

Když agent opakovaně chybuje, nemusí být správným řešením lepší prompt nebo silnější model.

Je třeba hledat, zda mu nechybí:

- informace,
- nástroj,
- test,
- API,
- jasná struktura,
- strojově kontrolovatelné pravidlo,
- přístup k běžící aplikaci,
- observabilita.

---

## 3. Stav a znalosti musí žít v artefaktech

Důležitá znalost nesmí existovat pouze v konverzaci nebo v hlavě člověka.

Musí být součástí prostředí, které agent dokáže sám načíst.

Typicky:

```text
repo/
├── code/
├── tests/
├── AGENTS.md
├── ARCHITECTURE.md
├── docs/
│   ├── decisions/
│   ├── plans/
│   ├── specs/
│   ├── quality/
│   └── security/
└── tooling/
```

---

## 4. `AGENTS.md` má být router

Velký monolitický prompt není ideální dlouhodobá znalostní báze.

Lepší model je:

```text
AGENTS.md
   │
   ├──► Architecture
   ├──► Product specs
   ├──► Security
   ├──► Quality
   ├──► Active plans
   └──► Tooling
```

Agent načítá detail podle aktuální potřeby.

---

## 5. Architektura musí být machine-enforceable

Pokud je pravidlo zásadní, nemělo by existovat pouze jako odstavec dokumentace.

Silnější forma je:

```text
Guidance
   ↓
Rule
   ↓
Lint / test / CI
   ↓
Automatická zpětná vazba
```

Agent pak nemusí pravidlo pouze „znát“. Systém mu nedovolí ho nepozorovaně porušit.

---

## 6. Lidský úsudek je vzácný zdroj

Cílem automatizace není odstranit člověka za každou cenu.

Cílem je odstranit člověka z činností, kde jeho úsudek není potřeba.

Člověk by měl rozhodovat tam, kde se řeší například:

- produktová priorita,
- skutečně nejasné požadavky,
- konfliktní trade-off,
- nové architektonické rozhodnutí,
- riziko, které nelze mechanicky vyhodnotit.

---

## 7. Review může být agentní

Pokud má revizní agent:

- nezávislý kontext,
- jasná kritéria,
- přístup ke změně,
- testům,
- dokumentaci,
- běžící aplikaci,

může převzít velkou část klasického code review.

Důležitější než samotné použití druhého agenta je jeho nezávislost a dostupnost důkazů.

---

## 8. Autonomie je výsledkem infrastruktury

Vyšší autonomie nevzniká jen větším oprávněním agenta.

Vzniká tím, že systém uzavírá jednotlivé feedback loops:

```text
implementace
   ↓
spuštění
   ↓
pozorování
   ↓
validace
   ↓
review
   ↓
oprava
   ↓
nová validace
```

Čím více těchto smyček může agent uzavřít bez člověka, tím větší je jeho praktická autonomie.

---

# Závěr

Harness engineering posouvá centrum softwarového vývoje od samotného generování kódu k návrhu prostředí, ve kterém může agent spolehlivě pracovat.

V tradičním vývoji vytváří vývojář především software.

V agentním vývoji stále více vytváří také **systém, který umožňuje software vytvářet agentům**.

Nejdůležitější artefakt tak nemusí být konkrétní prompt ani samotný model. Může jím být celý vývojový harness:

```text
              ┌───────────────┐
              │     Human     │
              │ intent/judgment│
              └───────┬───────┘
                      │
                      ▼
              ┌───────────────┐
              │     Agent     │
              └───────┬───────┘
                      │
        ┌─────────────┼─────────────┐
        ▼             ▼             ▼
   Repository       Tools       Observability
        │             │             │
        └─────────────┼─────────────┘
                      ▼
               Validation loops
                      │
                      ▼
                  Feedback
                      │
                      └──────────► Agent
```

Ve chvíli, kdy jsou znalosti, pravidla, nástroje, testy a zpětná vazba součástí tohoto prostředí, přestává být agent jen generátorem kódu.

Stává se vykonavatelem vývojového procesu.

A práce softwarového inženýra se posouvá od psaní jednotlivých změn k navrhování systému, ve kterém mohou být tyto změny bezpečně a opakovatelně vytvářeny.
