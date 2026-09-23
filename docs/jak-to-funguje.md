# Jak RBAD funguje

> **Tenhle dokument není autoritativní.** Je to výklad pro lidi — souvislé vysvětlení toho,
> co jinde stojí jako pravidla. Kanonická pravidla, kterými se agent řídí, jsou
> v [`v0.14.3/generovane/AGENTS.md`](../v0.14.3/generovane/AGENTS.md); při rozporu platí ona.
> Tenhle text se **udržuje a aktualizuje podle změn** a popisuje verzi **0.14.3**.
> Co se měnilo dřív, drží [CHANGELOG.md](../CHANGELOG.md).

RBAD je **Role-Based Agent Development**: způsob, jak nechat dva agenty pracovat na jednom
projektu tak, aby si nepřepisovali práci a aby po nich zůstal dohledatelný výsledek.

Není to knihovna ani nástroj. Je to **sada pravidel a pár skriptů**, které se nainstalují
do projektu a tam žijí.

## Problém, který řeší

Dvě session nad jedním pracovním stromem sdílejí soubory. Neexistuje merge — **poslední zápis
vyhrává**. Dva agenti, kteří si navzájem nevidí do práce, se tiše přepisují a nikdo se to
nedozví, dokud něco nezmizí.

Druhý problém je kontext. Agent, který musí před každým úkolem přečíst půlku repozitáře,
aby pochopil zadání, spálí víc tokenů na rozkoukání než na práci.

RBAD na to jde ze tří stran:

1. **Vlastnictví souborů** — každý soubor má právě jednoho zapisovatele.
2. **Sebestačná zadání** — v zadání je všechno potřebné, takže se nechodí do zdrojů pravdy.
3. **Trvalý zápis před oznámením** — výsledek žije v souboru a v gitu, chat je jen budíček.

## Tři role

| Volací znak | Role | Dělá | Nesahá na |
|---|---|---|---|
| **ARCH** | architekt | návrh, rozhodnutí o obsahu, zadání pro vývojáře | kód |
| **DEV** | vyvojar | kód, sprinty, změny, chyby | zdroje pravdy o obsahu |
| **REV** | revizor | jednorázová nezávislá kontrola na vyžádání | cokoli kromě vlastních záznamů — **nic neopravuje** |

ARCH a DEV běží současně jako dvě session. REV není stálá role: spustí se, zkontroluje,
zapíše nález a skončí.

**Autor jsi ty.** Rozhodnutí o tom, co se staví a jak se má chovat, nedělá žádný agent.

### Proč revizor nesmí opravovat

Kdyby opravoval, je z něj třetí zapisovatel do sdíleného stromu a jsme zpátky u kolizí.
Navíc: kdo našel chybu, má tendenci ji vidět všude. Oddělení nálezu od opravy dělá z revize
něco přezkoumatelného.

Revizi má dělat **jiný model v čerstvé session**. Ne proto, že by byl lepší, ale proto,
že nezná „jak to bylo myšleno" — a právě ta neznalost je celá hodnota té role.

## Kdo píše do čeho

Vlastnictví není doporučení, je to tabulka s pravidlem přednosti: **konkrétnější cesta
přebíjí obecnější**. Celá je v `AGENTS.md` § *Vlastnictví souborů*; tady je podstata:

```
koncept/          ARCH     co se staví a proč
README.md         ARCH     rozcestník projektu
dev/zadani/       ARCH     zadání Z-NNN

src/ tests/       DEV      kód
ARCHITEKTURA.md   DEV      jak je to postavené
BACKLOG.md        DEV      plánované změny
BUGS.md           DEV      chyby
CHANGELOG.md      DEV      co se změnilo
dev/sprinty/      DEV      záznamy práce

dev/revize/       REV      nálezy revizí

dev/zadani/FRONTA.md  ARCH  fronta (DEV odškrtává)
cokoli dalšího    DEV      build, konfigurace, závislosti

AGENTS.md         nikdo    generuje RBAD
tools/*.ps1       nikdo    generuje RBAD
```

Výjimky jsou **úzké**: vývojář smí ve svém tasku, jeho řádku registru a ve frontě měnit `Stav`
a `Výsledek` (u tasku i `Vazba`), a architekt smí v záznamu revize doplnit tabulku zařazení
nálezů. Nic víc.

Kdo potřebuje změnu v cizím souboru, **požádá** — napíše to do sekce *Žádosti* ve svém statusu
a upozorní vlastníka. Nesahá tam sám, ani když je to zjevně správné.

### Jak se to vynucuje

Pravidlem v textu a **pre-commit hookem**. `tools/install-hooks.ps1` nainstaluje kontrolu,
která zastaví commit **míchající soubory různých vlastníků**.

Proč ne prostě „soubory cizí role“? Protože když drží roli obě session — což je běžný stav —
hook nemá jak poznat, která z nich zrovna commituje. Nehodu, kvůli které vznikl, ale pozná
i bez toho: přibalená práce druhé session se projeví tím, že se ve stage sejdou soubory dvou
vlastníků. Pravidlo bylo ověřené na 200 commitech skutečného projektu — běžnou práci
neblokuje a chytí zápisy vývojáře do cizích souborů.

Chce-li session kontrolu přísnější, řekne svou roli výslovně: `git -c rbad.role=dev commit …`.
Hooky se neklonují, takže si ho musí nainstalovat každý; obejít jde `git commit --no-verify`
a patří to do statusu i s důvodem.

## Jak proteče jeden kus práce

1. **Autor rozhodne**, co se má stát. Architekt to zapíše do konceptu.
2. **Architekt napíše zadání** `Z-NNN`. Sebestačné: cíl, rozsah, kritéria dokončení, opsané
   hodnoty. Vývojář pak nemusí nikam chodit.
3. **Vývojář založí sprint** (`tools/new-sprint.ps1`) a přepne task na `v práci`.
4. **Pracuje v krátkém cyklu**: kód → testy → commit. Ověřuje lokálně, na CI nečeká.
5. **Uzavře sprint** (`tools/close-sprint.ps1`), zapíše výsledek do zadání, přepne na `hotovo`
   a teprve pak dá vědět.
6. **Architekt ověří proti kritériím** a přepne na `převzato`.

Když vývojáři chybí rozhodnutí autora, **nezastaví se celý**: zapíše bod do `dev/OTEVRENE.md`,
označí ten task `blokováno`, přeskočí dotčenou část a pokračuje vším ostatním.

### Co je „prakticky jisté" a co ne

Agent nemá čekat na svolení u každé drobnosti. Hranici určuje **třída rozhodnutí**, ne odhad
jistoty v procentech:

- **Vratné technické rozhodnutí uvnitř zadání** (název proměnné, rozdělení funkce) — rozhodne sám.
- **Trvalé technické rozhodnutí** (struktura modulu, volba knihovny) — rozhodne a zapíše
  do `ARCHITEKTURA.md`.
- **Změna chování, datového formátu nebo rozsahu** — rozhoduje autor, bod jde do `OTEVRENE.md`.

## Sprinty

Sprint je záznam jednoho souvislého cíle. Vzniká skriptem, ne ručně, a má pevnou hlavičku:
kdo, kdy, jaký rozsah, kolik tokenů.

**V kořeni `dev/` smí být nejvýš jeden otevřený sprint.** Uzavřený se přesune do `dev/sprinty/`
a ten archiv se při běžné práci nečte — jen při retrospektivě nebo auditu. Je to opatření
proti kontextu: archiv roste, ale nesmí zdražovat každodenní práci.

## Držení rolí

Roli si agent **nikdy nebere sám** — jen na přímý pokyn autora („jsi DEV"). Zapisuje se
do hlavičky status souboru přes `tools/claim-role.ps1`, který při obsazení vydá **token**.

Token se předkládá při uvolnění i při oživení držení. Bez něj roli uvolní jen `-Force`
a takové uvolnění se zapíše do historie. Důvod je prostý: dokud stačilo `-Release` bez
jakékoli identity, mohla roli uvolnit cizí session a nikde nezůstala stopa.

Není to bezpečnostní izolace. **Je to ochrana před omylem spolupracujících agentů.**

## Co hlídají nástroje

Deterministický úkon patří skriptu, ne modelu. Co má pokaždé stejný postup, se nemá dělat
tokeny.

| Nástroj | K čemu |
|---|---|
| `new-sprint.ps1`, `close-sprint.ps1` | založení a uzavření sprintu, číslování, archivace |
| `check-dev.ps1` | mezisouborové invarianty `dev/` — duplicity, rozpory stavů, mrtvé odkazy |
| `sync-zadani.ps1` | přegeneruje seznam zadání z hlaviček; `-Check` jen ohlásí rozejití |
| `new-citace.ps1` | přidělí citaci autora další číslo a ověří, že se žádné neopakuje |
| `claim-role.ps1` | držení role, token, historie převzetí |
| `check-vlastnictvi.ps1` | strojová podoba tabulky vlastnictví |
| `install-hooks.ps1` | nainstaluje pre-commit kontrolu |
| `rbad-lib.ps1` | knihovna: zámek a bezpečný zápis, kterou používají ostatní |

### Jeden kanonický stav

Stav jedné práce se dřív objevoval ručně na dvou místech — v hlavičce zadání a v řádku
registru. Dvě ručně udržované kopie se vždycky rozejdou. Proto je **kanonická hlavička**
a registr je odvozený přehled, který přegeneruje `sync-zadani.ps1`.

### Zámek kolem procesních zápisů

Přečíst soubor těsně před zápisem nedělá z dvojice operací atomickou operaci. Dvě session
můžou přečíst stejný obsah, přidělit stejné číslo a jedna druhou přepsat celým svým obsahem —
změřeno: osm souběžných zápisů, šest výsledků. Procesní mutace proto běží pod krátkým
zámkem (`dev/.rbad.lock`) a čte se až pod ním.

## Jak se RBAD aktualizuje

Procesní soubory v projektu **nikdo nevlastní**. Vadí-li pravidlo, opraví se v RBAD a do
projektu se vrátí přegenerováním:

```powershell
.\v0.14.3\install.ps1 -Target <projekt> -Update
```

Co se přepíše a co zůstane, řídí **značka `RBAD:PROJEKTOVA-CAST`**. Nad ní je procesní text,
který vlastní RBAD; pod ní projektová data, kterých se `-Update` nedotkne.

Ruční změnu nad značkou pozná instalátor podle otisků v manifestu `dev/.rbad.json`
a aktualizaci **zastaví**, místo aby přepsal cizí práci. Celá aktualizace běží jako transakce:
při chybě se projekt vrátí do stavu před spuštěním a opakování nepotřebuje `-Force`.

## Co RBAD vědomě neřeší

- **Víc než dva vývojáře.** Pravidla pro společný git index a jeden otevřený sprint na to
  neškálují. Pak patří izolované worktrees a integrační vlastník.
- **Merge.** Sdílený strom ho nemá a RBAD ho nenahrazuje — obchází ho vlastnictvím.
- **Bezpečnost.** Držení rolí chrání před omylem, ne před útočníkem.

## Kde hledat dál

| Chci vědět | Kde |
|---|---|
| celý průběh v diagramu, od podnětu po vydání | [prubeh-vyvoje.puml](prubeh-vyvoje.puml) |
| kanonická pravidla, kterými se řídí agent | [`v0.14.3/generovane/AGENTS.md`](../v0.14.3/generovane/AGENTS.md) |
| jak RBAD nainstalovat a udržovat | [README.md](../README.md) |
| co se v RBAD měnilo | [CHANGELOG.md](../CHANGELOG.md) |
| co se plánuje | [BACKLOG.md](../BACKLOG.md) |
| naměřená data procesu | [MERENI.md](../MERENI.md) |
| nezávislé revize frameworku | [revize/](../revize/), [arch-review.md](../arch-review.md) |
