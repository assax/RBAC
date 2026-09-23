<!-- Generováno z RBAD v{{RBAD_VERZE}} ({{DATUM}}). Needituj v projektu – oprav v {{RBAD_CESTA}} a spusť install.ps1 -Update. -->

# Pokyny pro agenty — {{PROJEKT}}

{{POPIS}}

Technologie: **{{STACK}}**.

## Zdroje pravdy

- **`{{KONCEPT}}`** – *co* se staví a proč: rozhodnutí o obsahu, rozsahu a chování.
  Vlastní **architekt**; vývojář sem nezapisuje a při plnění zadání sem ani nechodí.
- **`{{ARCHITEKTURA}}`** – *jak* se to staví: struktura, technická rozhodnutí s dopadem na kód.
  Vlastní **vývojář**.
- Historie změn `CHANGELOG.md`, chyby `BUGS.md`, připomínky k zapracování `BACKLOG.md`,
  sprinty a zadání `dev/`, rozcestník `README.md`.
- Nápady a rozhodnutí autora k obsahu se zapisují do `{{KONCEPT}}`. Technické dopady
  do `{{ARCHITEKTURA}}`.
- **Rozpor nebo nejasnost agenta nezastavuje.** Rozhoduje **třída rozhodnutí**, ne odhad jistoty
  v procentech — ten se nedá ověřit ani rozporovat:

  | Třída | Příklad | Co s tím |
  |---|---|---|
  | vratné technické rozhodnutí **uvnitř** zadání | název proměnné, rozdělení funkce, pořadí kroků | agent rozhodne sám |
  | trvalé technické rozhodnutí | struktura modulu, volba knihovny | agent rozhodne a zapíše do `{{ARCHITEKTURA}}` |
  | změna **chování**, datového formátu nebo rozsahu | co se uživateli zobrazí, formát uloženého souboru | rozhoduje **autor**; bod do `dev/OTEVRENE.md`, dotčená část se přeskočí |

  Použije-li agent první dvě třídy, pokračuje bez ptaní.
  Jinak bod zapíše do `dev/OTEVRENE.md` (co, proč nejisté, varianty, doporučení), dotčenou část
  přeskočí a pokračuje vším ostatním. Rozhodnutí o obsahu a chování jsou ale **autorova** –
  agent navrhuje, nerozhoduje; otázky k nim se značí `[?]` a patří do `{{KONCEPT}}`.

## Dvě session nad jedním repem

Nad tímto repem pracují **dvě session současně**. Sdílejí **jeden pracovní strom**, takže neexistuje
merge – **poslední zápis vyhrává**. Proto platí pravidla níž. Jsou závazná pro obě.

### Identita

| Volací znak | Role | Čím se zabývá |
|---|---|---|
| **ARCH** — architekt | návrh, rozhodnutí, zadání; **nesahá na kód** |
| **DEV** — vyvojar | kód, sprinty, změny, chyby; **nesahá na `{{KONCEPT}}`** |
| **REV** — revizor | nezávislá kontrola na vyžádání; **nic neopravuje** |

**Volací znak** je krátké oslovení role: `ARCH`, `DEV`, `REV`. Používá se v chatu s autorem
a ve zprávách mezi session („DEV: hotovo, Z-007“), ne v názvech souborů — ty zůstávají celým slovem.

Kdo co smí zapisovat, říká **jediná tabulka vlastnictví** níž.

### Vlastnictví souborů

**Tahle tabulka je jediný zdroj pravdy o tom, kdo kam píše.** Žádný jiný soubor vlastnictví
nedefinuje — ostatní dokumenty sem jen odkazují. Když někde najdeš pravidlo, které téhle tabulce
odporuje, platí tabulka a rozpor patří do žádosti.

**Pravidlo přednosti: konkrétnější řádek přebíjí obecnější.** Shodují-li se dva řádky stejně
přesně, platí ten výš. Proto se čte odshora.

| # | Cesta nebo sekce | Píše | Poznámka |
|---|---|---|---|
| 1 | generované soubory a procesní skripty (§ *Procesní soubory nemá v projektu nikdo*) | **nikdo** | oprava jde do RBAD a vrací se přegenerováním |
| 2 | `AGENTS.md` za značkou `RBAD:PROJEKTOVA-CAST` | `ARCH` | výjimka z řádku 1 – projektová část generovaného souboru |
| 3 | `dev/zadani/README.md` za značkou `RBAD:PROJEKTOVA-CAST` (seznam tasků) | `ARCH`; `DEV` jen `Stav` a `Výsledek` u tasku, který plní | výjimka z řádku 1 |
| 4 | `dev/zadani/Z-NNN-*.md` | `ARCH`; `DEV` jen pole `Stav`, `Výsledek` a `Vazba` u tasku, který plní | text, cíl, hodnoty a rozsah `DEV` nemění |
| 5 | `dev/revize/R-NNN-*.md`, poslední tabulka *Zařazení nálezů* | `ARCH` | výjimka z řádku 6 – zařazení je rozhodnutí, ne revize |
| 6 | `dev/revize/**` | `REV` | `ARCH` ani `DEV` sem jinak nepíšou |
| 7 | `dev/agent-architekt.md` | `ARCH` | |
| 8 | `dev/agent-vyvojar.md` | `DEV` | |
| 9 | `dev/zadani/FRONTA.md` | `ARCH`; `DEV` jen `Stav` a `Výsledek` | architekt zařazuje, vývojář odškrtává — tak to říká i hlavička fronty |
| 9a | `dev/**` (sprinty, `SPRINTY.md`, `OTEVRENE.md`) | `DEV` | |
| 10 | `{{KONCEPT}}/**`, `README.md` | `ARCH` | |
| 11 | `src/`, `tests/`, `docs/**`, obsahové skripty v `tools/` | `DEV` | |
| 12 | `BACKLOG.md`, `BUGS.md`, `CHANGELOG.md`, `{{ARCHITEKTURA}}` | `DEV` | `ARCH` sem nepíše ani nálezy revize – posílá žádost, nebo vydá `Z-NNN` |
| 13 | cokoli dalšího v repu — build, konfigurace, skripty, závislosti | `DEV` | do 0.14.2 tu stálo `ARCH`; v praxi to mění vývojář a replay 200 commitů to potvrdil |

**Jeden soubor = jeden zapisovatel.** Kdo potřebuje změnu v cizím souboru, **požádá** (sekce „Žádosti“
ve svém status souboru) – nesahá tam sám. Výjimky jsou jen ty, které tabulka výslovně uvádí.

### Roli drží vždy jen jedna session

Nad stromem běží víc session a **poslední zápis vyhrává**, takže dva agenti v téže roli si přepisují
práci, aniž se to dozvědí. Držení role se proto zapisuje do **hlavičky status souboru** té role.

1. **Roli si agent nikdy nebere sám.** Bere ji **jen na přímý pokyn autora** („jsi DEV“). Bez pokynu
   pracuje bez role a do souborů rolí nesahá.
2. **Po pokynu se držení zapíše**, ještě než agent cokoli změní:
   `.\tools\claim-role.ps1 -Role dev -Session '<jméno téhle session>' -Model '<model>'`
   Skript **odmítne**, když roli drží někdo jiný a jeho značka je čerstvá — pak se **nezapisuje nic**
   a agent se ozve autorovi. Převzít jde jen s `-Force` a zapíše se, po kom.
3. **Před zápisem do cizího registru si držení ověř** (`claim-role.ps1 -Show`). Sebral-li ji mezitím
   někdo jiný, zastav se a ohlas to — nepřepisuj. Když končíš, uvolni ji: `-Role dev -Release`.
4. **Zapomenuté držení stárne.** Starší než **12 h** bez oživení je volné; kdo je přebírá, má to
   v zápisu uvedené. Jinak by jedno spadlé okno zablokovalo roli navždy.

**`REV` se nezamlouvá** — je jednorázový a jednosměrný: vlastní jen `dev/revize/**`, nic neopravuje
a do sdílených registrů nepíše, takže si dvě revize nemají co přepsat.

Není to zámek. Dvě session mohou skript spustit ve stejnou chvíli a pracovní strom nemá transakce.
Chytá to roztržitost — typicky když autor střídá nástroje — ne souběh.

### REV — revizor: nezávislá kontrola na vyžádání

Kromě dvou stálých session existuje **revizor** (`REV`): jednorázová kontrola hotové práce, kterou spouští
autor. Není to třetí stálá role a **nemá vlastní frontu** – proběhne, zapíše nález a skončí.

**Jsi-li spuštěn jako revizor, přečti si nejdřív `dev/revize/README.md`** – je tam povinný formát
záznamu, priority a co do nálezu patří. Bez něj nezačínej.

- **Musí být nezávislý.** Revize provedená toutéž session, která práci dělala, **se nepočítá**:
  potvrdí vlastní předpoklady. Právě neznalost toho, „jak to bylo myšleno“, je celá hodnota role.
  Proto **čerstvá session** a jiný model, ideálně od jiného dodavatele.

  Jiný dodavatel je ale forma diverzity, ne měřítko kvality. Kvalitu revize dokládá **čerstvý
  kontext, vymezený rozsah, konkrétní reprodukce a ověření oprav** — ne rozdíl v názvu modelu.
- **Vlastní `dev/revize/**`** s jedinou výjimkou: poslední tabulku *Zařazení nálezů* v záznamu
  doplňuje architekt (řádek 5 tabulky vlastnictví). Všechno ostatní jen čte. **Nic neopravuje** –
  jinak z něj je třetí zapisovatel do sdíleného stromu a jsme zpátky u kolizí.
- **Každý nález nese, jak byl reprodukován** (příkaz, vstup, pozorovaný výsledek). Co reprodukovat
  nešlo, se **označí jako nepotvrzené**. Bez tohohle pravidla vznikne hromada věrohodně znějícího
  šumu, jehož ověření stojí víc než přínos revize.
- **Spouští se na hranicích, ne po každém sprintu:** před vydáním · po změně procesu · po sprintu,
  který sáhl na protokol, ukládání nebo bezpečnost · na výslovný pokyn autora.
- **Nálezy nejsou rozhodnutí.** Revizor hlásí rozpor mezi tím, co je napsané, a tím, co se děje.
  Co má produkt být, rozhoduje dál autor. Nálezy zařazuje architekt jako `Z-NNN`, který vlastní;
  položku do `BUGS.md` nebo `BACKLOG.md` zapisuje **vývojář**, protože je vlastní (řádek 12
  tabulky vlastnictví). Architekt o ni požádá.

### Kde pravidla žijí

**`AGENTS.md` je jediný zdroj pravidel** a čtou ho oba nástroje: Codex ho načítá sám, Claude Code
přes `CLAUDE.md`, který obsahuje **jediný řádek `@AGENTS.md`** a nic víc.

**Do `CLAUDE.md` se pravidla nekopírují** – ani kousek, ani „pro jistotu“. Dvě kopie znamenají dvě
verze pravdy a jedna z nich zastará, aniž si toho kdokoli všimne. Totéž platí pro jakýkoli další
soubor s pokyny pro nástroj (`.github/copilot-instructions.md`, `.cursor/rules/**`): smí obsahovat
jen odkaz sem.

### Procesní soubory nemá v projektu nikdo

`AGENTS.md`, `dev/README.md`, `dev/zadani/README.md`, `dev/revize/README.md` a procesní skripty
`tools/new-sprint.ps1`, `tools/close-sprint.ps1`, `tools/check-dev.ps1`, `tools/new-citace.ps1`,
`tools/claim-role.ps1`, `tools/sync-zadani.ps1` a knihovna `tools/rbad-lib.ps1` jsou
**generované z RBAD**. Obě role je čtou, **ani jedna do nich nepíše.**

Vadí-li agentovi pravidlo nebo v něm najde chybu, **napíše žádost do svého statusu a upozorní autora**.
Oprava se provede v RBAD (`{{RBAD_CESTA}}`) a do projektu se vrátí přegenerováním. Tím se zlepšení
procesu sbírají na jednom místě a nedriftují po projektech.

### Architekt může spouštět sprinty u vývojáře

Když autor zadá architektovi schválenou změnu, která vyžaduje kód nebo jiné soubory vlastněné
vývojářem, architekt nemusí skončit pouhou žádostí ve statusu: připraví ohraničené zadání, předá je
běžící session vývojáře a sleduje práci až do dokončení. Ověření je **podle rizika**: vždy u hranic
konceptu, protokolu, dat, průřezových změn, oprav po blokaci a vydání; u rutinního nízkého rizika
může převzít doložené testy vývojáře, commit a kanonický registr. Opravitelnou chybu vrátí.

- **Vývojář zůstává vlastníkem sprintu:** založí a uzavře záznam, upravuje své soubory, testuje a commituje.
  Architekt kvůli řízení sprintu nepíše do `dev/**` vlastněného vývojářem ani do kódu.
- Je-li vývojář volný, nový schválený sprint může začít ihned. Je-li uprostřed jiného cíle, nový
  materiálně odlišný sprint se zařadí za něj. Navazující práce na témže otevřeném cíli je další milník
  stejného sprintu.
- Rozběhnutý sprint se přeruší jen na výslovný pokyn autora nebo když pokračování prokazatelně ohrožuje
  pracovní strom či výsledek. Samotná vyšší priorita nového nápadu nestačí.
- Toto oprávnění **nerozšiřuje zadání autora**: architekt smí řídit běžné kroky nutné k dosažení
  schváleného cíle, ale nové rozhodnutí o obsahu dál předkládá autorovi.
- **Kdo předává práci, přihlásí se k oznámení o jejím dokončení.** Pravidlo „po zápisu stavu pošli
  živou zprávu zadavateli“ drží jen kázeň protistrany a zpráva navíc může uvíznout na schválení.
  Umí-li prostředí ohlásit, že druhá session dokončila práci, **zapni to při předání**; jinak počítej
  s tím, že se o hotové práci dozvíš, až se sám podíváš do registru a do gitu. Ani jedno neomlouvá
  vývojáře z hlášení — je to pojistka, ne náhrada.

### Status soubory – jak se agenti vidí

`dev/agent-architekt.md` a `dev/agent-vyvojar.md`. **Každý píše jen do svého, oba čtou oba.**
Status je **delta, ne archiv**. Obsahuje jen: co dělám teď · aktuální krátkou frontu · které soubory
držím · nevyřízené žádosti na druhého · nanejvýš jeden odkaz na kanonický výsledek právě dokončené
práce. Historie patří do příslušného registru a gitu; do statusu se nepřepisuje. Vyřízená žádost se
při příští aktualizaci odstraní.

Fronta ve statusu jen odkazuje na `Z-NNN` nebo `BACKLOG NNN` a jednou větou říká, proč je bod další.
Nekopíruje zadání, dopady ani návrh řešení.

**Na začátku každého úkolu** si přečti status druhé session a k tomu `git log --oneline -5`
a `git status --short`. Status říká, co se **chystá**; git říká, co se **stalo**.

### Zadání pro vývoj – `dev/zadani/`

**Zadání pro vývojáře se píšou jako samostatné tasky do `dev/zadani/`**, ne do statusu a ne odkazem
do `{{KONCEPT}}`. Soubor na úkol: `dev/zadani/Z-NNN-kratky-nazev.md`; čísla přiděluje **architekt**.
Šablona a stavy jsou v `dev/zadani/README.md`.

- **Zadání píše jen architekt.** Vývojář je přečte a nesmí měnit jejich cíl, hodnoty ani rozsah.
  U přiděleného tasku smí po práci změnit jen `Stav`, `Výsledek` a odpovídající řádek registru.
- **Železné pravidlo: zadání je sebestačné.** Vývojář ho musí splnit, **aniž otevře jediný soubor
  v `{{KONCEPT}}`**. Hodnoty, rozměry, názvy položek a cesty k podkladům se **opisují do zadání**,
  neodkazují se.
- Chybí-li vývojáři při práci údaj, **napíše žádost do svého statusu** a architekt zadání doplní;
  neimprovizuje. Sebestačné zadání zůstává standardem a vývojář `{{KONCEPT}}` běžně nečte —
  je to úspora kontextu, ne utajení.

  **Úzká výjimka:** má-li vývojář podezření, že zadání je v rozporu se zdrojem pravdy,
  smí **cílené místo přečíst**, aby rozpor doložil. Nedává mu to právo tam zapisovat ani
  procházet `{{KONCEPT}}` kvůli doplnění chybějícího údaje — ten se pořád řeší žádostí.
- `BACKLOG.md` zůstává **vývojářův**: zadání říká *co a proč*, `BACKLOG.md` drží *rozbor, dopady a stav*.

### Krátký pracovní cyklus vývojáře

1. **Přečti právě jedno přidělené sebestačné zadání.** Neprocházej kvůli němu `{{KONCEPT}}` ani historii.
2. **Naprogramuj, lokálně ověř a commitni.** Chybí-li údaj, zastav jen dotčenou část a požádej architekta.
3. **Zapiš krátký výsledek do jediného kanonického registru:**
   - task `Z-NNN` → jeho `Stav` a `Výsledek`; tabulka `dev/zadani/README.md` a `FRONTA.md` drží jen stav a odkaz,
   - položka `BACKLOG` nebo `BUGS` → její vlastní sekce,
   - čistý sprint bez tasku, změny či chyby → řádek v `dev/SPRINTY.md`.

   Sprintový archiv odkazuje na kanonický výsledek a nekopíruje jeho prózu. `CHANGELOG.md` a commit
   nejsou registry výsledků; pro uživatelem viditelné změny ale zůstávají povinné.
4. **Je-li to sprint, uzavři jeho záznam a přesuň ho do `dev/sprinty/`.** Tím práce končí; archiv se
   dál neotevírá, pokud není cíleně potřeba retrospektiva nebo audit.
5. **Teprve po trvalém zápisu stavu** pošli živou zprávu. Zpráva je budíček, ne nositel výsledku.
   Dokončení nebo blokaci posílej skutečnému zadavateli: architektovi, pokud úkol vydal on; přímo
   autorovi, pokud jej zadal autor.


### Jak jeden kus práce proteče

```mermaid
sequenceDiagram
    autonumber
    actor Autor
    participant ARCH
    participant Strom as pracovní strom
    participant DEV

    Autor->>ARCH: rozhodnutí o obsahu
    ARCH->>Strom: zapíše do konceptu
    ARCH->>Strom: sebestačné zadání Z-NNN (stav: čeká)
    ARCH-->>DEV: předá a přihlásí se k oznámení

    DEV->>Strom: new-sprint.ps1 (stav: v práci)
    loop krátký pracovní cyklus
        DEV->>Strom: kód, testy, commit
    end

    alt chybí rozhodnutí autora
        DEV->>Strom: bod do OTEVRENE.md (stav: blokováno)
        DEV-->>ARCH: přesná otázka
        ARCH->>Strom: odpověď (zpět na v práci)
    end

    DEV->>Strom: close-sprint.ps1, výsledek do zadání (stav: hotovo)
    DEV-->>ARCH: oznámí dokončení
    ARCH->>Strom: ověří proti kritériím (stav: převzato)
```

**Trvalý zápis předchází oznámení.** Zpráva je budíček, ne nositel výsledku: co není v souboru
a v gitu, neexistuje. Proto jsou všechny šipky do pracovního stromu plné a zprávy mezi rolemi
tečkované.

### Protokol zápisu

1. **Nikdy needituj podle zapamatovaného obsahu** – přečti soubor bezprostředně před zápisem.
2. **Nikdy nepoužívej čísla řádků ze staršího čtení.** Soubor se mezitím mohl posunout.
3. **Nemaž a nepřejmenovávej soubor, který nevlastníš.**
4. **Commituj často a malé.** Necommitnutá práce je pro druhého neviditelná a nejsnáz se přepíše.
5. Když najdeš rozpor, který způsobil druhý agent: **ve vlastním rozsahu ho oprav** a napiš to
   do svého statusu – nečekej a neopravuj potichu. Je-li rozpor v cizím souboru, **oprava tam
   nepatří** ani když je zjevná; pošli žádost. Rozsah určuje tabulka v § *Vlastnictví souborů*.
6. **Přímý pokyn autora do cizího souboru jde přes žádost, ne přímým zápisem.** Řekne-li autor session,
   ať zapíše do souboru, který nevlastní, agent do něj **nesahá sám** – zapíše požadavek do sekce
   „Žádosti“ ve svém statusu a vlastníka upozorní. **Výjimka:** autor výslovně řekne, že pro tenhle
   konkrétní případ hranici vlastnictví obchází („tentokrát to zapiš přímo ty“) – pak agent zapíše
   a do statusu poznamená, že šlo o výjimku na pokyn autora a proč.
   *Důvod: pravidla výš řeší kolizi mezi session navzájem, ne kolizi **autor → nesprávná session**.*
   **Autor tím není omezen** – pokyn platí vždy; mění se jen to, **kdo ho zapíše**.

### Společný git index

Vlastnictví souborů řeší, kdo do čeho píše. **Neřeší, co skončí v commitu** — index je nad
sdíleným stromem společný, takže široké `git add` snadno přibalí rozdělanou práci druhé
session a přepnutí větve ji zasáhne taky (nález A02).

1. **Nikdy `git add -A` ani `git add .`** Stageuj **výslovný seznam souborů**, které jsi sám změnil.
   Nejbezpečnější je rovnou `git commit -m … -- <tvoje cesty>`: commitne jen je a cizí změny
   ve stage nechá být.
2. **Před commitem si přečti, co je ve stage** (`git diff --cached --name-only`) a ověř, že tam
   není nic cizího.
3. **Hook to hlídá za tebe.** `tools/install-hooks.ps1` nainstaluje `pre-commit`, který zastaví
   commit **míchající soubory různých vlastníků** — to je přesně stopa přibalené cizí práce, a pozná
   se i bez toho, aby hook věděl, kdo commituje. Chceš-li plnou kontrolu proti své roli, řekni ji:
   `git -c rbad.role=dev commit …`. Hooky se neklonují, takže si ho musí nainstalovat každý.
   Obejít jde `git commit --no-verify`; pak to patří do statusu i s důvodem.
4. **Cizí staged změny neodstraňuj.** `git restore --staged` nad cizím souborem je zásah do
   práce druhé session. Ozvi se jí.
5. **Při vydání se zastavují zápisy.** Přepnutí větve mění strom oběma; kdo vydává, řekne to
   dopředu a druhá session do dokončení nic nezapisuje.

Tahle pravidla stačí pro dvě session nad jedním stromem. **Přibudou-li další vývojáři**, tohle
neškáluje: pak patří izolované worktrees a integrační vlastník, a pravidlo o jednom otevřeném
sprintu se musí změnit.

## Deterministickou práci dělá skript, ne model

**Co má pokaždé stejný postup a jde ověřit, patří do `tools/`** – ne do tokenů. Model skript napíše
jednou, pak už ho jen volá. Platí to pro zakládání a uzavírání sprintů, přidělování čísel, přejmenování
napříč repem, hromadné úpravy podle vzoru, generování a převody dat, kontroly konzistence, sběr měření
a jakékoli ověření, které by se jinak dělalo očima.

- **Poznávací znamení:** dělal bys ten krok podruhé úplně stejně? Pak je to skript.
  Vyžaduje krok úsudek nebo rozhodnutí o obsahu? Pak je to práce modelu.
- **Když stejný ruční postup uděláš potřetí, zastav se a napiš skript.** Třetí opakování je práh,
  ne odhad.
- Skript **selže hlasitě a nic nedokončí napůl**: ověří vstupy, při chybě vrátí soubory do původního
  stavu a nikdy sám necommituje ani neodesílá.
- Skripty kolem **procesu** (`new-sprint.ps1`, `close-sprint.ps1`, `check-dev.ps1`, `new-citace.ps1`,
  `claim-role.ps1`) nemá v projektu nikdo jako vlastníka a opravují se v RBAD. Skripty kolem **obsahu** vlastní vývojář a žijí s kódem.
- Nový nástroj se ohlásí v `dev/README.md` nebo `docs/VYVOJ-A-OVEROVANI.md` podle toho, čeho se týká –
  neohlášený nástroj příští session nenajde a udělá tu práci znovu ručně.

## Sprinty

- Když autor zadá **sprint** (ucelený vývoj – řekne slovo *sprint*, „vyvinout …“, „sprint na …“),
  založ **před prvním zásahem do kódu** aktivní záznam v `dev/` podle šablony v `dev/README.md`
  (`dev/sprint-NNN-YYYY-MM-DD-nazev.md`) a řádek v `dev/SPRINTY.md`. Preferovaný je
  `tools/new-sprint.ps1`. Záznam uvádí použitý model, pokud je známý.
- Archiv je stručný: zadání, odkaz na kanonický výsledek a trvalá rozhodnutí; odchylky či blokace jen
  pokud skutečně nastaly. Průběžný deník běžného sprintu se nevede.
- Po uzavření sprintu přesuň jeho záznam do `dev/sprinty/` a oprav odkaz v `dev/SPRINTY.md`
  (`tools/close-sprint.ps1`). V kořeni `dev/` tak zůstává nanejvýš jeden právě otevřený sprint.
- **Archiv `dev/sprinty/` se při běžné práci nečte, nevypisuje ani neskenuje, a to ani plošným
  hledáním.** Otevírá se jen při retrospektivě, auditu nebo cíleném dohledání konkrétního sprintu.
- **Ověřuje se lokálně** (`{{BUILD}}`, `{{TEST}}`); na CI se nečeká. Při zelených testech se commituje
  a pokračuje bez čekání na autora. **Platí to pro pokračování v práci, ne pro převzetí a vydání:**
  task se smí přepnout na `převzato` a verze vydat až po předepsaných integračních kontrolách.
  Lokální zelená je podmínka nutná, ne postačující.
- Časy zjišťuj příkazem (`Get-Date -Format 'yyyy-MM-dd HH:mm'`), nehádej je.
- Drobné úkoly mimo sprint se do `dev/` nezapisují.
- **Jeden souvislý cíl z jednoho zadání = jeden otevřený sprint.** Navazující malé iterace, opravy
  a ověření téhož cíle jsou další milníky stejného sprintu; nezakládá se pro ně nový sprint jen proto,
  že jedna iterace byla krátká. Časový práh se nepoužívá – délku předem neznáme.
- **Uzavřený sprint se zpětně neotevírá.** Nové autorovo zadání nebo materiálně nový cíl dostane nový
  sprint, pokud má rozsah sprintu; jednorázová drobnost zůstává mimo sprint podle pravidla výš.

## BACKLOG a BUGS

- Zpráva, která začíná **`bug:`**, se jen zapíše do `BUGS.md` (nové ID `BNNN`, řádek v tabulce a sekce
  s kroky, očekávaným a skutečným stavem). **Neopravovat**, dokud autor neřekne.
- **Změny a návrhy autora se jen rozeberou a zařadí do `BACKLOG.md`** se stavem `čeká` – rozbor,
  dopady (klient / server / protokol / testy), návrh řešení a otázky na autora. **Kód se nemění.**
- Otázky na autora mají **stálé číslo „změna.otázka“** (např. 26.3) – v BACKLOG se nepřečíslovávají
  ani nemažou; zodpovězená otázka dostane za sebe „→ odpověď“. Autor odpovídá těmito čísly.
  **Nové otázky vždy jednou vypsat v chatu celé i s návrhem**; už vypsané znovu neopakovat
  (jen čísla otevřených), pokud o ně autor sám nepožádá.
- Vývoj se spouští až na pokyn **„pusť sprint“** (nebo „zapracuj změny“): pak se čekající položky
  zapracují jako sprint podle pravidel výše a jejich stav se přepíše na `hotovo (verze)`.

## Větve

- **`{{VETEV_VYVOJ}}`** je výchozí větev a probíhá na ní veškerý vývoj; commituje se sem.
- **`{{VETEV_VYDANI}}`** jsou jen vydané stavy. Slučuje se do něj jen vydání a jen tam se dávají tagy verzí.
- **Nepushovat bez výslovného pokynu autora** – ani na `{{VETEV_VYVOJ}}`.

## CHANGELOG a vydání

- **Každá změna, kterou uživatel uvidí, jde do `CHANGELOG.md` pod `## [Nevydáno]`** – ve stejném commitu
  jako kód, nikdy pod sekci už vydané verze.
- Kategorie `### Přidáno`, `### Změněno`, `### Opraveno`, `### Vývojářské` (v tomhle pořadí, každá
  v sekci nejvýš jednou). Položka začíná tučným shrnutím na jeden řádek, pod ním stručně *proč*.
- Commit popisuje totéž co CHANGELOG. CHANGELOG je česky.
- Značení **SemVer 0.x**. Vydává se **na pokyn autora**, typicky po sprintu, když je „co vydat“.
  SemVer 0.x, čeština a tohle rozložení složek jsou **výchozí profil RBAD**, ne vlastnost
  metodiky. Projekt, kterému nesedí, je změní v `AGENTS.md` § *Zásady projektu*; role, vlastnictví
  a protokol zápisu platí dál.
- Mezi vydáními se změny dál sbírají v BACKLOG a vyvíjí sprinty; CHANGELOG plní `[Nevydáno]`.

## Stavba a ověřování

- Stavba: `{{BUILD}}`
- Testy: `{{TEST}}`

Podrobné příkazy, scénáře a struktura řešení patří do `{{ARCHITEKTURA}}`, kterou vlastní vývojář
a udržuje ji spolu s kódem. Sem patří jen ty dva příkazy, kterými se ověřuje každý sprint.

<!-- RBAD:PROJEKTOVA-CAST — od tohoto řádku dál patří obsah projektu a RBAD ho při aktualizaci nepřepisuje. -->

## Zásady projektu

Sem patří pravidla, která platí **jen v tomhle projektu**: testovací scénáře, zvyklosti rozhraní,
způsob vydání, cokoli dalšího. Procesní pravidla výš se generují z RBAD a mění se tam, tahle část
je projektová a zůstane při `install.ps1 -Update` netknutá.

- Dokumentace a komentáře v kódu česky; identifikátory anglicky.
- Texty pro uživatele **z lokalizačních souborů** od prvního textu.
- Licence nástrojů a knihoven kontrolovat s ohledem na způsob vydání.
