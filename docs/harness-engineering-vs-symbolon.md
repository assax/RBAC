# Harness engineering podle OpenAI a RBAD na Symbolonu: dvě odpovědi na stejnou otázku

> Srovnání článku *Harness engineering* (OpenAI, únor 2026, adaptace vedle v
> [harness-engineering-openai-adaptace.md](harness-engineering-openai-adaptace.md)) s vlastním
> experimentem: vývoj editoru **Symbolon** metodikou **RBAD** (Role-Based Agent Development)
> v `C:\MyWork\_project\symbolon`, 11. 9. – 6. 10. 2026.
>
> Napsáno 2026-10-07. Čísla jsou z gitu a registrů repozitáře k tomuto datu.
> Poctivá poznámka na úvod: text psal agent (Claude), tedy stejná rodina modelů, která v Symbolonu
> dělala většinu práce. Nezávislá revize to není; je to zkušenost sepsaná zevnitř a porovnaná
> s textem zvenčí.

## O co jde

Dva týmy, které o sobě nevěděly, řešily stejnou otázku: **jak postavit prostředí, ve kterém
agent dělá práci spolehlivě a člověk jen řídí.** OpenAI na to šlo s produktem pro interní
uživatele, sedmi inženýry a Codexem. Autor Symbolonu na to šel sám, se dvěma stálými session
(architekt a vývojář) a jednorázovým revizorem od jiného dodavatele.

RBAD vznikl 21. 9. 2026 vypreparováním z předchozího projektu (plošinovka), článek OpenAI je
z února 2026, ale autor Symbolonu si ho adaptoval až 6. 10., po většině experimentu. Shody níž
tedy **nejsou převzaté, jsou nezávisle objevené.** To je na celém srovnání nejzajímavější.

### Měřítko

| | OpenAI | Symbolon |
|---|---|---|
| lidé | 3 → 7 inženýrů | 1 autor |
| agenti | Codex, běhy až 6 h | ARCH (Claude Opus), DEV (Claude Sonnet), REV (Codex GPT-6) |
| doba | 5 měsíců | 26 dní |
| kód | ~1 000 000 řádků, ~1 500 PR | ~90 000 řádků `src/`, 1 127 commitů (1 047 s agentem jako spoluautorem) |
| jednotka práce | pull request | zadání `Z-NNN` (104) a sprint (108) |
| vydání | průběžné nasazení | 70 tagovaných verzí (0.2.0 → 0.60.0) |
| ověření | CI, lintery, review agent–agent | 1 374 unit testů, 282 e2e scénářů ve skutečném Electronu, 1 revize (R-001) |
| ručně psaný kód | žádný (princip) | podle gitu prakticky žádný; člověk rozhoduje a přebírá |

Řádově desetkrát menší, ale tvar je stejný: člověk nepíše kód, agent nepíše zadání.

## Kde se to shoduje

### 1. Repozitář je systém záznamu

Článek: *„Pokud agent nemá během běhu přístup k určité informaci, z jeho pohledu neexistuje.“*
RBAD: *„Co není v souboru a v gitu, neexistuje.“* Dvě věty, jeden princip. Symbolon ho dotáhl
dál, než článek popisuje:

- `concept/` (co se staví), `architecture/` (jak), `dev/zadani/Z-NNN` (sebestačná zadání),
  `dev/OTEVRENE.md` (co agent nerozhodl a proč), status soubory obou rolí (delta, ne archiv).
- **`concept/citace-autora.md`: 76 doslovných výroků autora** s číslem, které se nikdy nebere
  z paměti a přiděluje ho skript. Při sporu o to, „co bylo myšleno“, rozhoduje citace, ne vzpomínka.
  Tohle v článku není a je to nejsilnější kus RBAD: zdroj pravdy o záměru, ne jen o kódu.
- Zadání musí být **sebestačné**: vývojář ho splní bez otevření jediného souboru v `concept/`.
  Když tam jde, je to díra v zadání. Článek o progressive disclosure říká totéž obecně; RBAD
  z toho udělal měřitelné pravidlo.

### 2. Lidský úsudek je vzácný a má mít hranici

Článek vyjmenovává, kde má člověk rozhodovat (priorita, nejasný požadavek, trade-off, nová
architektura). RBAD má místo výčtu **tabulku tříd rozhodnutí**: vratné technické uvnitř zadání
rozhodne agent sám, trvalé technické rozhodne a zapíše do `architecture`, změna chování nebo
formátu dat jde autorovi do `OTEVRENE.md` a dotčená část se přeskočí. Výslovně se zakazuje
rozhodovat podle „odhadu jistoty v procentech“, protože ten nejde ověřit ani rozporovat.
To je konkrétnější a lépe vymahatelné než článek.

### 3. Deterministickou práci dělá skript

OpenAI: pravidla do linterů a CI, „jednou zakódované pravidlo se aplikuje na každou změnu“.
RBAD: *„Když stejný ruční postup uděláš potřetí, zastav se a napiš skript.“* V Symbolonu to jsou
`new-sprint`, `close-sprint`, `check-dev` (invarianty složky `dev/`), `claim-role` (kdo roli drží),
`check-vlastnictvi` jako pre-commit hook, `new-citace`, a na straně produktu `check-no-elk`
(zákaz EPL knihovny v distribuci), `check-packaged-deps`, `audit-licenses`, `release.mjs`, který
odmítne vydat bez položky v CHANGELOGu. Stejný reflex, jen namířený víc na **proces** než na
architekturu kódu (k tomu níž).

### 4. Selhání agenta je selhání prostředí

Článek: neptat se „proč to model nezvládl“, ale „jaká schopnost, informace nebo omezení chybí“.
RBAD to má jako vlastnictví: procesní soubory v projektu **nikdo nevlastní**, chyba procesu se
zapíše do `REQUESTS.md` v repozitáři metodiky a do projektu se vrátí přegenerováním. Za 26 dní
tam ze Symbolonu přibylo sedm žádostí (pád skriptu v PowerShellu 5, hook neznající projektovou
část, křehké adresování zpráv mezi session, ztráta jazyka po kompresi kontextu, „sprint není
sprint“, souběh revize s vývojem). Žádná se neopravila lokálně. To je přesně reflex z článku,
jen s jedním místem, kde se poučení sbírají napříč projekty.

### 5. Revize může být agentní, ale musí mít nezávislost a důkazy

Článek: důležitější než druhý agent je jeho nezávislý kontext a dostupné důkazy. RBAD jde
o krok dál: revizor je **čerstvá session, jiný model, ideálně jiný dodavatel**, a **každý nález
nese reprodukci**, jinak je označen jako nepotvrzený. R-001 (Codex GPT-6 nad kódem od Claude,
5. 10.) našel šest nálezů, z toho dva P1 se ztrátou dat, každý s vlastní sondou spuštěnou nad
zabaleným Electronem. Všech šest bylo do druhého dne zařazeno jako zadání Z-091 až Z-093 a pět
opraveno se sondou jako regresním testem. Dva reprodukované P1 před vydáním jsou lepší argument
pro revizi jiným dodavatelem než cokoli, co článek uvádí.

### 6. Vkus se převádí do pravidel a testů

OpenAI: opakované připomínky z review se mění na dokumentaci, lintery a testy. Symbolon má
v `AGENTS.md` § *Zásady projektu* (dialogy jen přes vlastní `ask()`, dokument neopustí stroj bez
souhlasu, ovládací prvky nemizí, jen zšednou, lišta kláves nesmí lhát) a část z toho hlídají
testy: dvojjazyčný návod musí mít stejné nadpisy a zkratky, kontrast všech motivů, licence
závislostí, sanitizace HTML. Stejná cesta, jen kratší: víc je toho v testech než v linterech.

### 7. Ekonomika ověřování se při vysoké propustnosti mění

OpenAI: málo blokujících bran, nestabilní test se raději zopakuje. Symbolon došel k témuž bolestí:
1. 10. proběhlo **sedm sprintů za den a každý s plným e2e** (přes 200 scénářů v Electronu).
Autor si všiml, že „to není sprint, to je fronta“, a RBAD 1.0 mění sprint na dávku zadání
s dílčím ověřením po každém a plným jednou na konci. Pravidlo o cloudových scénářích („selhání
zopakuj, než ho prohlásíš za chybu v kódu“) je doslova to, co článek říká o flaky testech.

## Kde je rozdíl

### Izolace: worktree versus sdílený strom

Největší rozdíl, a ten, kde Symbolon platí nejvíc. OpenAI dává každému běhu vlastní git worktree
s vlastní instancí aplikace a observabilitou. Symbolon má **dvě session nad jedním pracovním
stromem** a „poslední zápis vyhrává“. Z toho plyne celá vrstva RBAD, kterou OpenAI nepotřebuje:
tabulka vlastnictví souborů (13 řádků s pravidlem přednosti), držení role s tokenem a stárnutím,
pre-commit hook proti smíchání vlastníků, zákaz `git add -A`, zastavení zápisů při vydání.

Funguje to, ale stojí to kontext a občas to selže: revize R-001 běžela současně s vývojem, sdílený
`out/` se přegeneroval uprostřed e2e a výsledek sady nemá jeden neměnný vstup. V článku tahle
třída problémů prostě neexistuje. **Tady je model OpenAI lepší** a RBAD to sám přiznává: „přibudou-li
další vývojáři, tohle neškáluje; pak patří izolované worktrees.“

### `AGENTS.md`: mapa, nebo encyklopedie

OpenAI se spálilo o monolitický `AGENTS.md` a skončilo na zhruba stovce řádků, které jen říkají,
kde co je. Symbolon má **449 řádků**. Část je mapa (zdroje pravdy, odkazy na `concept`,
`architecture`, `dev/`), ale větší část je encyklopedie procesu: vlastnictví, držení rolí, protokol
zápisu, git index, sprinty, vydání. Je generovaná z RBAD, takže se aspoň nedriftuje po projektech,
ale každá session ji čte celou při každém startu.

Autor to ví: `KONCEPT-2.md` pro `repo-initiate` v2 už zavádí rozpočet ~100 řádků a test
„způsobilo by odstranění řádku chybu agenta?“. Tenhle bod článek vyhrává a Symbolon se k němu
teprve blíží.

### Architektura kódu: co se vynucuje

OpenAI vynucuje **architekturu**: směr závislostí mezi vrstvami, limity velikosti souborů,
strukturované logování, to vše lintery se zprávou, která říká, jak to opravit. Symbolon vynucuje
**proces** a **produktové invarianty** (licence, síť, jazyk), ale architektura kódu stojí na
dokumentaci a úsudku. Důsledek je vidět: `App.svelte` má 6 459 řádků a oba P1 z revize bydlí
v něm. Žádný linter nezastaví další růst. Tohle je **nejslabší místo Symbolonu** a nejsnáz
převoditelné poučení z článku: limit velikosti souboru a zákaz importu směrem renderer → main
jsou jedno odpoledne práce.

### Entropie: kdo uklízí

OpenAI zavedlo periodické agentní úlohy, které hledají odchylky od „golden principles“, hlídají
dokumentaci proti kódu a otevírají cílené refaktoringy. Symbolon nic takového nemá. Má opačný
instinkt: archiv sprintů se **nečte ani neskenuje**, aby nebral kontext. To je správné pro
práci, ale nikdo pak nehledá, co v kódu zestárlo. Zároveň rostou soubory, které se čtou celé:
`BACKLOG.md` 5 279 řádků, `BUGS.md` 1 485, `CHANGELOG.md` 2 929. RBAD 1.0 na to reaguje
(„co roste s časem, je složka malých souborů“ a migrace na `P-NNN`, `B-NNN`), ale periodický úklid
kódu v něm není.

### Role: kdo píše zadání

V OpenAI píší zadání a akceptační kritéria lidé; agenti dělají a recenzují. RBAD posouvá
hranici o patro výš: **architekt je model.** Autor mluví jen s ARCH, ten citace zapisuje, doptává
se, rozhoduje implementační detail, píše sebestačná zadání, spouští vývojáře, ověřuje proti
„Hotovo, když“ a přebírá. Člověk drží obsah a rozhodnutí („asi 90 % rozhodnutí je tvých“), ale
formu dělá model.

Je to odvážnější, než co popisuje článek, a je to taky důvod, proč RBAD potřebuje citace,
tabulku tříd rozhodnutí a `OTEVRENE.md`: když zadání píše model, musí být dohledatelné, z čeho
ho odvodil. Zatím to drží: 104 zadání, žádné nevrácené kvůli špatnému pochopení, a chyby, které
se objevily, byly chyby kódu, ne záměru. Ale vzorek je jeden projekt a jeden autor.

### Observabilita versus měření procesu

OpenAI má na worktree logy, metriky a trace, agent se ptá v LogQL a PromQL. Symbolon je desktop
bez telemetrie; pozoruje se přes e2e, snímky okna (`MDE_SMOKE_SHOT`) a sondy. Méně.

Na druhé straně **RBAD měří proces** a článek ne: režie mezi sprinty klesla po zavedení fronty
z mediánu ~26 min na ~4 min, tokeny na vložený řádek z rozptylu 38–285 na 46–66, a `MERENI.md`
říká, co měřit dál (podíl zadání převzatých napoprvé, čas blokace, počet reprodukovaných nálezů).
Článek nabízí jediné číslo („desetina času“) bez metodiky. V tomhle je Symbolon poctivější.

### Kontext jako spotřební zboží

Článek zmiňuje šestihodinové běhy, ale ne, co se děje, když kontext dojde. RBAD s tím počítá jako
s normálním stavem: status je delta, ne archiv; po kompresi se stav obnovuje ze souborů, ne z paměti;
ARCH navrhuje vyčištění jen v bodech, kde je všechno zapsané. Vzniklo to z konkrétní nehody (session
po kompresi přestala mluvit česky a ztratila rozdělané otázky). Je to malý, praktický kus
harnessu, který v článku chybí.

## Co je kde lepší

| Oblast | Lepší | Proč |
|---|---|---|
| izolace běhů | OpenAI | worktree ruší celou třídu kolizí, kterou RBAD řeší pravidly |
| velikost vstupního souboru | OpenAI | ~100 řádků mapy proti 449 řádkům procesu |
| vynucení architektury | OpenAI | lintery na vrstvy a velikost souborů; Symbolon má 6 459 řádků v jednom souboru |
| průběžný úklid | OpenAI | periodické agentní úlohy; Symbolon neuklízí |
| zdroj pravdy o záměru | Symbolon | 76 číslovaných citací autora, sebestačná zadání, `OTEVRENE.md` |
| hranice rozhodování | Symbolon | tabulka tříd místo výčtu a místo „jistoty v procentech“ |
| revize | Symbolon | jiný dodavatel, povinná reprodukce, dva P1 chycené před vydáním |
| měření procesu | Symbolon | čísla s metodikou; článek má jen „desetkrát rychleji“ |
| práce s koncem kontextu | Symbolon | delta status, obnova ze souborů, body pro vyčištění |
| poučení napříč projekty | Symbolon | `REQUESTS.md` v metodice, procesní soubory nikdo lokálně neopravuje |

## Je to recenze?

Spíš **srovnání dvou nezávislých odpovědí**. Článek je zpráva o velkém experimentu bez čísel
a bez detailů, které by šly reprodukovat; Symbolon je malý experiment s čísly, ale s jedním
autorem a jedním projektem. Oba došly k témuž jádru: model není celý systém, znalosti patří do
repozitáře, člověk rozhoduje o záměru, pravidla se mají vynucovat strojově a revize má být
nezávislá.

Liší se v tom, **kam investovaly**. OpenAI do infrastruktury kolem kódu (worktree, lintery,
observabilita, úklid). RBAD do infrastruktury kolem **rozhodování** (citace, zadání, třídy
rozhodnutí, role, vlastnictví, měření). To není náhoda: OpenAI mělo sedm lidí na psaní zadání,
autor Symbolonu měl jednoho a potřeboval, aby zadání psal model a aby to šlo zpětně doložit.

## Co bych si odnesl

Pro Symbolon, z článku, v pořadí podle poměru přínos / práce:

1. **Limit velikosti souboru a směr závislostí jako test.** Zastaví růst `App.svelte` a dá
   agentovi zprávu, co s tím. Jedno zadání.
2. **Revizor ve vlastním worktree.** R-001 ukázal, že revize nad živým stromem nemá stabilní
   vstup. Je to nejmenší krok k izolaci a nemění pravidla pro ARCH a DEV.
3. **`AGENTS.md` na mapu.** Proces nechat v `dev/README.md` a odkazovat; `KONCEPT-2` už to plánuje.
4. **Periodický úklidový běh** nad `architecture/` a kódem: dokumentace proti skutečnosti,
   duplicitní helpery, osiřelé testy. Jednou týdně, s výstupem jako zadání, ne jako commit.

Pro článek, ze Symbolonu, kdyby někdo z OpenAI četl:

- doslovné citace zadavatele jako zdroj pravdy o záměru,
- tabulka tříd rozhodnutí místo „eskaluj, když si nejsi jistý“,
- povinná reprodukce u každého nálezu revize,
- a aspoň jedno číslo s metodikou.

## Zdroje

- [harness-engineering-openai-adaptace.md](harness-engineering-openai-adaptace.md), adaptace článku
  Ryana Lopopola (OpenAI, 11. 2. 2026).
- Symbolon: `AGENTS.md`, `dev/README.md`, `dev/SPRINTY.md`, `dev/zadani/FRONTA.md`,
  `dev/revize/R-001-2026-10-05-pred-vydanim.md`, `dev/OTEVRENE.md`, `concept/citace-autora.md`,
  `git log` k 2026-10-06.
- RBAD: `C:\MyWork\_project\_role-based-agent-development`, `docs/jak-to-funguje.md`,
  `MERENI.md`, `REQUESTS.md`.
- [KONCEPT-2.md](KONCEPT-2.md), kde autor článek už promítá do `repo-initiate` v2.
