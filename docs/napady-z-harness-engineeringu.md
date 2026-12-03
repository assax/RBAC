# Nápady pro RBAD z harness engineeringu

> Co z článku OpenAI ([harness-engineering-openai-adaptace.md](harness-engineering-openai-adaptace.md)),
> ze srovnání se Symbolonem ([harness-engineering-vs-symbolon.md](harness-engineering-vs-symbolon.md))
> a z recenze 1.0.0 ([recenze-1.0.0-harness.md](recenze-1.0.0-harness.md)) stojí za zapracování
> do RBAD. Každý bod říká, **co** udělat, **proč** (kde to bolelo) a **co to přinese**. Pořadí je podle
> poměru přínos / práce, ne podle pořadí v článcích. Nic z toho není rozhodnuto; položky do
> `BACKLOG.md` zakládá autor.
>
> Sepsáno 2026-10-07 nad rozpracovanou 1.0.0. Co 1.0.0 už má, je v závěru, ať se neřeší dvakrát.

## Seznam

### 1. Subagent ve vlastním worktree

**Co:** `rbad-dev` a `rbad-rev` běží v izolovaném `git worktree` (Agent tool to umí parametrem
`isolation: "worktree"`). Subagent commituje na větvi sprintu, ARCH při převzetí sloučí fast-forward
do větve vývoje. Parametr instalátoru `-Izolace worktree|strom`, pro REV vždy worktree.

**Proč:** R-001 v Symbolonu běžela nad živým stromem, sdílený `out/` se přegeneroval uprostřed e2e
a sada neměla jeden vstup. Hook chytí cizí soubor až v commitu, necommitnutý zápis ne. OpenAI tuhle
třídu problémů vůbec nemá, protože každý běh má svůj worktree.

**Co to přinese:** zmizí souběh revize s vývojem, polovina sekce *Společný strom a git index*
a část tabulky vlastnictví; REV fyzicky nemůže změnit kód; test souběhu A01 přestane být kritický,
protože nad jedním stromem bude zapisovat jediný proces. Cena: projekt musí umět worktree připravit
(Symbolon: `node_modules`, `out/`), to patří do `ARCHITEKTURA.md`.

### 2. Slot pro vynucení architektury kódu

**Co:** parametr instalátoru `-Lint <příkaz>`, který `rbad-dev` pouští v cyklu zadání mezi testy
a dílčím ověřením; selhání je regrese jako každá jiná. Seed `ARCHITEKTURA.md` dostane sekci
*Invarianty* s tabulkou „pravidlo → čím je vynucené“; prázdný sloupec „čím“ je viditelný dluh.
Pravidlo pro ARCH: připomínka, která se při převzetí opakuje potřetí, se stává invariantem
s kontrolou, ne další větou v zadání.

**Proč:** RBAD hlídá proces (`check-dev`, `check-vlastnictvi`), kód nehlídá nic. Symbolon má
`App.svelte` o 6 459 řádcích a oba P1 z revize bydlí v něm. Článek: zásadní pravidlo nemá existovat
jen jako odstavec; lintery jsou násobič, jednou zakódované pravidlo platí pro každou další změnu.

**Co to přinese:** architektura přestane záviset na tom, co subagent udrží v kontextu. RBAD nezná
stack, ale vynutí, že projekt má slot a tabulku; co do něj dát, rozhodne projekt.

### 3. `AGENTS.md` jako mapa s rozpočtem

**Co:** jádro `AGENTS.md` nejvýš ~100 řádků: kdo je kdo, zdroje pravdy, jeden průběh v deseti
řádcích, větve, stavba, *kde hledat*. Sprint, eskalace, kontext ARCH, vlastnictví a git index do
`dev/README.md` a definic subagentů (cyklus sprintu už v `rbad-dev.md` je, dnes duplicitně). Lint
RBAD měří řádky a nad rozpočtem varuje. Test každého řádku: „způsobilo by jeho odstranění chybu
agenta?“ Co neprojde, patří do `jak-to-funguje.md`.

**Proč:** OpenAI se spálilo o monolitický soubor a skončilo na stovce řádků. Symbolon 0.14.3 má 449,
1.0.0 má 271, a každá session ho čte celý při každém startu. Duplicita `AGENTS.md` ↔ `rbad-dev.md`
je recept na drift.

**Co to přinese:** levnější start každé session a subagenta, méně míst, kde se pravidla rozcházejí,
a text, který říká, kam jít, místo textu, který říká všechno.

### 4. REV s rozsahem údržba (průběžný úklid)

**Co:** druhý režim revizora, spouštěný na stejných hranicích (před vydáním): nekontroluje chování,
ale soulad. `ARCHITEKTURA.md` proti skutečné struktuře, invarianty z bodu 2, osiřelé testy, duplicitní
pomocné funkce, soubory nad limitem, dokumentace, která už neodpovídá kódu. Výstup jsou položky
`P-NNN` se zdrojem `udrzba`, ne commity. Odstavec v `dev/revize/README.md`, nic víc.

**Proč:** nic v RBAD se nedívá zpět. Archiv sprintů se záměrně nečte (správně), ale nikdo pak
nehledá, co v kódu zestárlo. OpenAI má periodické agentní běhy, které hlásí odchylky a otevírají
cílené opravy; Symbolonu za 26 dní vyrostl soubor, který nikdo neplánoval.

**Co to přinese:** dluh se splácí průběžně malými zadáními místo velkého úklidu po půl roce;
dokumentace zůstává pravdivá, což je podmínka, aby jí subagent mohl věřit.

### 5. Důkazy o běhu v repozitáři

**Co:** `close-sprint.ps1 -Zprava` uloží závěrečnou zprávu subagenta do záznamu sprintu (má pevný
formát, je krátká). Šablona zadání dostane volitelné pole **Důkaz**: cesta k výstupu dílčího ověření,
snímku nebo logu v `dev/sprinty/NNN/`. ARCH přebírá proti artefaktu.

**Proč:** `set-mereni.ps1` bere čísla z hlášení prostředí a pole `Průběh` odkazuje na „přepis
v session ARCH“, který zmizí s vyčištěním kontextu, tedy přesně ve chvíli, kdy by byl potřeba.
Článek: co není v artefaktu, neexistuje. Symbolon si pomáhal sám snímky okna k zadáním.

**Co to přinese:** převzetí i pozdější audit mají co otevřít; měření přestane záviset na tom, že
ARCH čísla opsal včas.

### 6. Dvě cesty revize podle dodavatele

**Co:** v `dev/revize/README.md` výslovně popsat obě: subagent `rbad-rev` (rychlá, stejný dodavatel,
po sprintu) a externí session jiného dodavatele (před vydáním), obě se stejnou šablonou záznamu.
Při externí revizi platí zmrazení zápisů jako při vydání, nebo worktree z bodu 1.

**Proč:** `rbad-rev` má výchozí model `fable`, ARCH `opus`: jiný model, stejný dodavatel. Subagent
Claude Code jiného dodavatele spustit neumí. Nejcennější revize Symbolonu (R-001, dva reprodukované
P1) přišla od Codexu v samostatné session; pravidla to připouštějí, ale 1.0.0 nabízí jen jednu cestu.

**Co to přinese:** nezávislost revize zůstane skutečná, ne jen deklarovaná, a nebude se improvizovat
při každém vydání.

### 7. Kontrola zadání před GO jako skript, ne jen checklist

**Co:** `new-sprint.ps1` už odmítá zadání bez pole `Ověření`. Jít po stejném žebříku dál: odmítnout
zadání bez „Hotovo, když“, bez „Mimo rozsah“, bez *Podklady*, a zadání, jehož tělo odkazuje do
`koncept/` nebo na citaci místo opsané hodnoty (regulární výraz na cestu a `cit. N`).

**Proč:** je to první místo, kde RBAD mechanicky vynucuje kvalitu dokumentu, a je levné ho rozšířit.
Článek: text → pravidlo → kontrola → hláška, která říká, co opravit. Děravé zadání je hlavní příčina
eskalací a hádání subagenta.

**Co to přinese:** kontrola před GO přestane záviset na pozornosti ARCH na konci kontextu;
hláška skriptu rovnou řekne, co v zadání chybí.

### 8. Hlášky kontrol mluví k agentovi

**Co:** každé selhání `check-dev`, `check-vlastnictvi`, `new-sprint`, `set-zadani` a hooku končí
větou, co udělat (ne jen co je špatně): „zadání Z-031 nemá pole Ověření; doplň příkaz dílčího
ověření, vzor: `npm run test:e2e -- "export"`“. Test textů RBAD to hlídá: každá chybová hláška
obsahuje sloveso v rozkazovacím způsobu nebo příklad.

**Proč:** článek na tom staví: linter nemá jen oznámit, že něco neprošlo, má dát agentovi instrukci.
Hláška hooku v 0.14.3 už to dělá („místo `git restore --staged` použij `git commit -- <cesty>`“),
ostatní nástroje nekonzistentně.

**Co to přinese:** méně eskalací kvůli nástrojům samotným; subagent opraví chybu procesu sám místo
toho, aby ji vrátil ARCH.

### 9. Pilot a základní řada měření pro každou verzi RBAD

**Co:** vydání nové verze RBAD vyžaduje zkušební sprint nad klonem skutečného projektu se dvěma
až třemi zadáními a první řádek v `MERENI.md` (tokeny, volání, eskalace, doba, počet běhů plného
ověření). Bez něj se verze nevydává; `CHANGELOG.md` verze na pilot odkazuje.

**Proč:** 1.0.0 má v CHANGELOGu „zbývá ověřit ve zkušebním sprintu“ a `MERENI.md` drží jen data
z platformeru. Článek dává jediné číslo bez metodiky; RBAD má metodiku, ale pro 1.0.0 žádná data.

**Co to přinese:** každá procesní změna bude mít před/po; rozhodnutí o stropu dávky nebo počtu kol
oprav budou podle měření, ne podle dohody.

### 10. Nestabilní testy jako evidovaný stav

**Co:** scénář, který v plném běhu selže a izolovaně projde, se nejen zapíše do závěrečné zprávy,
ale `close-sprint.ps1 -Nestabilni 'název'` ho přidá do seznamu v `dev/` (nebo do `MERENI.md`).
Scénář na seznamu třikrát po sobě je automaticky položka `B-NNN`.

**Proč:** OpenAI nestabilní test raději zopakuje, než aby blokoval; RBAD 1.0.0 to přebírá, ale
nestabilita pak nikde nekumuluje. Symbolon má čtyři „vzácné flaky“ (B049, B052, B058, B059) vedené
ručně ve statusu ARCH.

**Co to přinese:** opakovaná nestabilita se stane prací, ne šumem v závěrečných zprávách.

### 11. Tabulka pravidlo → vynucení v `AGENTS.md`

**Co:** u každého závazného pravidla v generované části stojí, čím je vynucené: skript, hook, test,
nebo „jen text“. Generuje se z RBAD, takže je vždy aktuální. Pravidla „jen text“ jsou kandidáti
na mechanizaci (bod 2, 7, 8).

**Proč:** `KONCEPT-2` pro `repo-initiate` v2 tenhle průzkum plánuje pro cizí repozitáře; RBAD by ho
měl mít o sobě. Dnes nejde na první pohled říct, které pravidlo něco hlídá a které se jen čte.

**Co to přinese:** přehled, kam investovat další skript; a čtenář `AGENTS.md` ví, co se stane,
když pravidlo poruší.

### 12. Pravidlo třídy rozhodnutí do definice subagenta

**Co:** tabulka tří tříd (vratné technické → sám; trvalé technické → sám a zapsat; chování, data,
rozsah → eskalovat) přímo do `rbad-dev.md` místo obecného „eskaluj, když nevíš“. S dodatkem, že
„jistota v procentech“ není kritérium.

**Proč:** je to nejsilnější kus RBAD proti článku (ten má jen výčet, kde má rozhodovat člověk),
ale v 1.0.0 je v `AGENTS.md` § *Sprint* jen jako věta a v definici subagenta jen jako výčet
situací. Subagent čte definici první.

**Co to přinese:** méně zbytečných eskalací (trvalé technické rozhodnutí subagent udělá a zapíše)
a méně hádání (změna chování se nikdy nerozhodne potichu).

## Drobnosti, které stojí za opravu hned

Z recenze 1.0.0, bez nového rozhodnutí:

- seed `dev/zadani/FRONTA.md` říká „jeden řádek = jeden sprint = jeden cíl“ a sloupec „Zdroj
  jednoho zadání“; odporuje sprintu jako dávce,
- cyklus sprintu je v `AGENTS.md` § *Sprint* i v `rbad-dev.md` s jinou formulací; jedno místo,
  druhé odkazuje,
- migrace neříká, kam přenést `dev/OTEVRENE.md` (vyřešené body do `ARCHITEKTURA.md` § *Trvalá
  rozhodnutí*, otevřené do `P-NNN`),
- žádost „hook nezná projektovou část `AGENTS.md`“ (REQUESTS 2026-09-23) není v 1.0.0 vyřešená,
- **test souběhu A01 selhává ve čtyřech bězích ze čtyř** (z osmi zápisů požadavků vznikne pět až
  sedm); BACKLOG 26 to vede jako nereprodukovatelné. Zámek `dev/.rbad.lock` nedrží; s bodem 1
  ztratí na významu, bez něj je to P1 před vydáním 1.0.0.

## Co 1.0.0 už má a neřeší se znovu

Aby se seznam nečetl jako kritika toho, co je hotové:

- ARCH jediná stálá session, DEV a REV čerstvé subagenty (= „čerstvý běh“ z článku),
- sprint jako dávka s dílčím a plným ověřením (= ekonomika merge bran z článku),
- `set-zadani.ps1` a tabulka *Průběh zadání* (= execution plan, podle kterého naváže nový běh),
- malé soubory se stavem jako složkou (= progressive disclosure na úrovni souborů),
- `Ověření` vynucené skriptem (= první příčka žebříku vynucení),
- měření subagenta a eskalace jako ukazatel kvality zadání (článek nemá),
- práce s koncem kontextu ARCH (článek nemá),
- `REQUESTS.md` jako místo, kam jde chyba procesu místo lokální opravy (= „selhání agenta je
  selhání prostředí“).
