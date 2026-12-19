<!-- Generováno z RBAD v{{RBAD_VERZE}} ({{DATUM}}). Needituj v projektu – oprav v {{RBAD_CESTA}} a spusť install.ps1 -Update. -->

# Revize (`REV`) – nezávislá kontrola hotové práce

Revizi spouští ARCH nástrojem `tools/new-revize.ps1`; revizorem je jiný dodavatel, nebo subagent
`rbad-rev`. Tady je, kdy revize běží, kdo ji dělá, co revizor smí a jak vypadá záznam.

## Kdy se spouští

- **Po každém sprintu, který změnil kód.** Běží po plném ověření a odevzdání sprintu
  (`close-sprint.ps1 -Faze odevzdani`), před jeho uzavřením. DEV v tu chvíli nepíše, takže revizor
  čte ustálený strom. Platí i pro sprint nad jediným zadáním.
- **Před schválením každé specifikace (`SPEC`)** – revize návrhu. Bez ní `set-stav.ps1` specifikaci
  neschválí.
- **Na pokyn autora a před vydáním** – může jít přes větší rozsah než jeden sprint; záznam má
  plnou šablonu (§ *Plná šablona*).

Sprint, který kód nezměnil, se uzavírá bez revize s důvodem (`close-sprint.ps1 -Faze uzavreni
-BezRevize 'důvod'`); nástroj přitom vypíše, co se ve sprintu změnilo mimo `dev/`, koncept a architekturu.

## Kdo ji dělá

**Jiný model s čerstvým kontextem, přednostně od jiného dodavatele.** Model, který kód psal, ho čte
s představou, jak má fungovat; revizor tu představu nemá, a proto zkouší vstupy, které autora
nenapadly. To je celá hodnota téhle role. Revize provedená tím, kdo práci dělal, se nepočítá.

Cesty k revizorovi bere ARCH v pořadí projektu: **{{REV_CESTY}}** (nastavuje `install.ps1 -RevCesty`).

| Cesta | Jak běží | Kdy je dostupná | Nezávislost |
|---|---|---|---|
| `codex` | `new-revize.ps1 -Spust` pustí `codex exec` nad projektem se vstupem ze souboru | `codex` je v `PATH` a přihlášený | jiný dodavatel |
| `susceptor` | ARCH předá pracantovi jiného dodavatele přes MCP (`…_ukol`) jedinou větu: přečti vstupní soubor a postupuj podle něj; počká (`…_stav`) a vezme výsledek (`…_odpoved`) | v session je připojený pracant jiného dodavatele | jiný dodavatel |
| `subagent` | ARCH spustí `rbad-rev` s toutéž jedinou větou | vždy | jiný model, nebo stejný model |

- Všechny cesty dostanou **tentýž vstupní soubor** a vrátí **tentýž záznam**; liší se jen spuštěním.
- Když cesta selže (Codex není přihlášený, pracant neodpovídá), ARCH to zapíše do záznamu sprintu
  (oddíl *Rozhodnutí*) a vezme další. Revizi kvůli tomu nevynechá.
- Cesta, kterou projekt v pořadí nemá, se nepoužije: s ní by kód projektu odešel jinému dodavateli
  bez rozhodnutí autora. Projekt, jehož kód ven nesmí, má jen `subagent`.

## Postup

```powershell
# 1. ARCH: číslo R-RL-NNN, rozsah, snímek stromu, vstupní soubor a připravený záznam
.\tools\new-revize.ps1 -Priprav                                     # po odevzdaném sprintu
.\tools\new-revize.ps1 -Priprav -Rozsah navrh -Spec SPEC-RL-00003   # návrh před schválením

# 2. revizor běží kteroukoli cestou; u cesty codex to udělá nástroj
.\tools\new-revize.ps1 -Spust -Revize R-RL-004

# 3. ARCH: kontrola záznamu a stromu; jen při úspěchu řádky Revize do záznamu sprintu
.\tools\new-revize.ps1 -Zaver -Revize R-RL-004
```

- **Rozsah po sprintu** jsou commity od revidovaného commitu poslední platné revize do `HEAD`
  (u první revize v projektu od Výchozího commitu sprintu). Opravy z konce sprintu tak spadnou
  do rozsahu příští revize.
- **Vstup** (`dev/revize/prace/R-RL-NNN/vstup.md`) nese pravidla revizora, rozsah, cesty k zadáním
  sprintu v pořadí práce, příkazy stavby a testů a co revizor smí a nesmí číst.
- **Snímek stromu** (`…/snimek.json`): `HEAD`, stav indexu a otisky změněných a nesledovaných souborů.
  `-Zaver` porovná strom proti snímku, ne proti čistému stromu, takže starší necommitnutá práce revizi
  nezneplatní. Nový commit, změna indexu, nebo změna souboru mimo `dev/revize/` revizi zneplatní.
  Výjimkou jsou cesty, do kterých během revize smí psát ARCH (koncept, citace, evidence, status ARCH)
  a nástroje sprintu (záznam sprintu a `dev/SPRINTY.md`).
- **`-Zaver`** ověří, že záznam má hlavičku, oddíly *Nálezy* a *Prověřeno* s obsahem a že každý
  nález má prioritu, místo a reprodukci (nebo značku *Nepotvrzeno*), za značkou s textem. Revize
  bez nálezů napíše do oddílu *Nálezy* výslovně „žádné“; *Prověřeno* jen s větou šablony neplatí.
  Doplní **Cestu**, **Model** (u cesty `codex` z výpisu běhu), **Nezávislost**, **Trvání**
  a **Nálezy** a záznam potvrdí polem **Ověřeno**. Neplatnou revizi označí v poli Ověřeno a nic
  dalšího nezapíše; co s ní, rozhodne ARCH.
- **Platná revize** je ta, kterou potvrdil úspěšný `-Zaver` a jejíž záznam se od té doby nezměnil mimo
  tabulku *Zařazení*. Jen ta splní podmínku uzavření sprintu a schválení specifikace.

## Co revizor smí a nesmí

| Smí | Nesmí |
|---|---|
| číst kód, testy, zadání sprintu a `{{ARCHITEKTURA}}` | číst záznam sprintu, závěrečnou zprávu DEV, `dev/agent-architekt-*.md`, evidenci, koncept a citace |
| spouštět nástroje, testy a skripty | zapisovat kamkoli mimo svůj záznam a `dev/revize/` |
| reprodukovat chování na dočasných kopiích | opravovat, co našel, ani zjevnou drobnost |
| hlásit rozpor mezi pravidly a skutečností | commitovat nebo pushovat; rozhodovat, co má produkt být |

`{{ARCHITEKTURA}}` popisuje, jak je kód postavený, a bezpečnostní hranice jsou právě tam. Záznam sprintu,
evidence a koncept říkají, co autor chtěl; to má revizor znát jen ze zadání.

**Výjimka u revize návrhu:** jejím předmětem je specifikace, která leží v evidenci. Revizor proto čte
specifikaci a zdrojové záznamy (`REQ`, `GAP`) jmenované ve vstupu revize, a jen ty; zbytek evidence,
koncept a citace ani tady ne.

Revizor nečte `.env`, úložiště tajemství ani soubory klíčů a jejich obsah nepíše do záznamu.

## Nález musí být reprodukovatelný

**Každý nález uvádí, jak byl reprodukován:** příkaz nebo vstup, prostředí a pozorovaný výsledek.
Co reprodukovat nešlo, se **označí jako nepotvrzené** (`**Nepotvrzeno:**` a důvod) a dostane nižší
prioritu. Bez tohohle pravidla vzniká hromada věrohodně znějícího šumu, jejíž ověření stojí víc než
přínos revize. Revize návrhu dokládá nález **místem v textu** (kapitola, věta); reprodukce se u ní
nevyžaduje.

Priority: **P1** – ztráta dat, zápis mimo hranice, nefunkční hlavní cesta · **P2** – chybný stav,
nesoulad s deklarovaným chováním · **P3** – srozumitelnost, konzistence, drobnost.

Na nález se odkazuje číslem revize a nálezu: `R-RL-012 N2`.

## Záznam a pracovní soubory

- Záznam je `dev/revize/R-RL-NNN-YYYY-MM-DD-<předmět>.md`; připraví ho `-Priprav`. `RL` je prefix
  autora, který revizi pustil; každý autor má vzestupnou řadu od 1 a čísla se nikdy nerecyklují.
  Starší revize bez prefixu (`R-016`) platí dál.
- Sondy, které mají cenu jako doklad, patří do `dev/revize/R-RL-NNN/`. Všechno ostatní do
  `dev/revize/prace/R-RL-NNN/`; tu složku má `dev/revize/.gitignore` od instalace. `check-dev.ps1` varuje
  před nesledovaným souborem v `dev/revize/` mimo `prace/` a před souborem nad 1 MB.
- **Revizor necommituje.** Záznam commitne ARCH za něj, jen ten soubor:
  `git -c rbad.role=rev commit -m "R-RL-004: …" -- dev/revize/R-RL-004-….md`.

## Šablona záznamu po sprintu

Kratší než plná šablona: při stovkách revizí musí jít přečíst jedním pohledem. Hlavičku vyplní nástroj.

```markdown
# R-RL-NNN — sprint RL-NNN

| | |
|---|---|
| **Datum** | RRRR-MM-DD |
| **Sprint** | RL-NNN |
| **Rozsah** | abc1234..def5678, zadání Z-RL-031, Z-RL-032 |
| **Cesta** | codex / susceptor / subagent |
| **Model** | model revizora; kód psal model DEV |
| **Nezávislost** | jiný dodavatel / jiný model / stejný model |
| **Trvání** | minuty |
| **Nálezy** | N (P1: x, P2: y, P3: z) |
| **Ověřeno** | new-revize.ps1 -Zaver …; commit …; otisk … |

## Nálezy

### [P1] N1 — krátký název
**Místo:** `cesta/soubor.ext:řádek`
**Reprodukce:** přesný příkaz nebo vstup a pozorovaný výsledek. Nebo **Nepotvrzeno:** a důvod.
**Dopad:** co se stane v praxi.
**Doporučení:** jedna cesta ven.

## Prověřeno
- co bylo skutečně spuštěno a s jakým výsledkem; i to, co je v pořádku

## Zařazení
| Nález | Rozhodnutí | Záznam | Stav |
|---|---|---|---|
```

Revize návrhu má místo pole **Sprint** pole **Předmět**: číslo specifikace, její Verzi a SHA-256 jejího
těla (`SPEC-RL-00003, verze 0.2, SHA-256 …`). Podle něj schválení pozná, který text revizí prošel.

## Zařazení nálezů

Rozhoduje ARCH. Každý nález dostane řádek v tabulce *Zařazení* s jedním ze čtyř rozhodnutí; je to
jediné místo v `dev/revize/**`, kam ARCH píše.

| Rozhodnutí | Kdy | Co ARCH udělá |
|---|---|---|
| **opravit teď** | každé P1; P2 a P3 podle úsudku | založí `BUG` (`new-zaznam.ps1 -Druh bug -Zdroj 'revize R-RL-012 N2'`), napíše zadání a přidá ho do odevzdaného sprintu (`new-sprint.ps1 -Pridat Z-… -Nalez 'R-RL-012 N2'`) |
| **odložit** | P2, P3 | založí `BUG` ve stavu `nový` a nechá ho v evidenci; opravuje se, až řekne autor |
| **zamítnout** | P2, P3, s důvodem v tabulce | nic nezakládá |
| **k autorovi** | ARCH neví; a **vždy, když by chtěl zamítnout P1** | založí `BUG` s otázkou `Q1` a navrženou odpovědí; čeká |

- **P1 se opravuje v témže sprintu.** `new-sprint.ps1 -Pridat Z-… -Nalez 'R-RL-NNN Nk'` vrátí sprint do
  `běží`; ARCH obnoví téhož subagenta (`SendMessage`), a když už neexistuje, nový naváže podle tabulky
  *Průběh zadání*. Strop počtu zadání ve sprintu se na opravná zadání nevztahuje. Jedno zadání smí
  opravovat víc nálezů (`-Nalez 'R-RL-012 N1, N3'`).
- **Vazba na nález je povinná.** `-Nalez` jmenuje existující nález platné revize tohoto sprintu
  a zapíše se do oddílu *Opravy po revizi*. Jen díky ní uzavření bere pozdější odevzdání jako opravy
  nálezů; zadání přidané nebo vrácené po revizi bez platné vazby znamená novou revizi před uzavřením.
  Nová práce patří do dalšího sprintu.
- **Po opravě** DEV pustí dílčí ověření, pak plné jednou na celou dávku oprav a znovu odevzdá.
- **Ověření opravy dělá ARCH reprodukcí z nálezu** a do sloupce *Stav* zapíše „opraveno, reprodukce
  neprojde“. Nová revize se nespouští; opravy uvidí revizor příštího sprintu, protože spadnou do jeho rozsahu.
- **Když reprodukce projde i po opravě**, vrátí ARCH zadání
  (`new-sprint.ps1 -Vratit Z-… -Nalez 'R-RL-NNN Nk' -Duvod …`) a obnoví subagenta. Vazba na nález je
  povinná stejně jako u `-Pridat`. Po {{KOL_OPRAV}} kolech eskaluje k autorovi.
- **Drobnost z převzetí, která není nálezem revize,** se po revizi do sprintu nevrací. Jde do evidence
  jako `BUG`/`GAP`, nebo ARCH před uzavřením pustí novou revizi, která ji uvidí.
- **Nepotvrzený nález** ARCH nejdřív zkusí reprodukovat sám. Nepotvrdí-li se, zamítne ho s důvodem
  „nereprodukováno“; P1 i tak jde k autorovi.
- **Zamítnutí P1 rozhoduje autor.** Do sloupce *Stav* jde „zamítnuto autorem“ s číslem citace (při
  vypnutých citacích s doslovným výrokem v uvozovkách).

**Sprint uzavře ARCH** (`close-sprint.ps1 -Faze uzavreni`), až má každý nález řádek v tabulce
*Zařazení* a každé P1 je „opraveno, reprodukce neprojde“, nebo „zamítnuto autorem“. Sprint, který čeká
na odpověď autora k nálezu P1, zůstává `odevzdáno`.

## Plná šablona

Pro revizi na pokyn autora a před vydáním, která jde přes víc sprintů. Píše ji revizor celou; nástroj
`new-revize.ps1` ji zatím nepřipravuje, takže ji nepotvrzuje a do rozsahu příští revize po sprintu se nepočítá.

```markdown
# R-RL-NNN — rozsah revize

| | |
|---|---|
| **Datum** | YYYY-MM-DD |
| **Model** | přesný model / úsilí — musí být jiný než ten, který práci dělal |
| **Rozsah** | co konkrétně bylo revidováno (soubory, verze, commit) |
| **Nálezy** | N (P1: x, P2: y, P3: z) |

## Shrnutí

Dvě až čtyři věty: co je v pořádku a co ne.

## Nálezy

### [P1] N1 — krátký název nálezu

**Místo:** `cesta/soubor.ext:řádek`

Co je špatně a proč.

**Reprodukce:** přesný příkaz nebo vstup a pozorovaný výsledek.
U nepotvrzeného nálezu místo toho **Nepotvrzeno:** a důvod, proč reprodukce nešla.

**Dopad:** co se stane v praxi.

**Doporučení:** jedna cesta ven, ne výčet možností.

## Prověřeno

- odrážky toho, co bylo skutečně spuštěno, včetně výsledku

## Zařazení

| Nález | Rozhodnutí | Záznam | Stav |
|---|---|---|---|
```
