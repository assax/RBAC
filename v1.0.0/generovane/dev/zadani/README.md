<!-- Generováno z RBAD v{{RBAD_VERZE}} ({{DATUM}}). Needituj v projektu – oprav v {{RBAD_CESTA}} a spusť install.ps1 -Update. Seznam níž je projektový a při aktualizaci se zachová. -->

# Zadání pro vývoj — `ARCH` píše, subagent `rbad-dev` plní

> **Obsah zadání vlastní `ARCH`.** Subagent ho čte a nemění cíl, hodnoty ani rozsah. Pole `Stav`,
> `Výsledek` a `Vazba` mění nástroje sprintu (`new-sprint.ps1`, `set-zadani.ps1`, `close-sprint.ps1`). Kanonicky
> to říká tabulka v `AGENTS.md` § *Vlastnictví souborů*.

## Proč to existuje

Subagent začíná s čistým kontextem a **nezná nic jiného než zadání**. Proto: **jedno zadání = jeden
soubor, a v něm je všechno potřebné.** Zadání vzniká vždy — i pro jednořádkovou opravu — a jeho
zdrojem je záznam evidence: `REQ`, `BUG`, `SPEC`, nebo rozhodnutý `GAP` (`dev/evidence/README.md`).

**Zdroj** nese číslo záznamu, u `REQ` a `SPEC` i položky, které zadání plní:
`SPEC-00003 (REQ-00083 FR-2, FR-3)`. Zdrojů smí být víc (`BUG-00131, BUG-00132`). `new-sprint.ps1`
podle něj kontroluje, že zdroj je připravený (schválená `SPEC`, schválený `REQ` s `FR-n`, `GAP`
s rozhodnutím; tabulka podmínek je v `dev/evidence/README.md` § *Schvalování*). Zadání, jehož zdroj
podmínku nesplní, sprint nezaloží. Starší čísla (`P-083`, `B-124`) nástroj přeloží přes pole
**Původní ID**.

## Železné pravidlo

**Zadání je sebestačné.** Subagent ho splní, **aniž otevře `{{KONCEPT}}/`, citace nebo evidenci
požadavků**. Všechny hodnoty, rozměry, názvy položek a texty se **opisují sem**, ne odkazují.
*Podklady* uvádí konkrétní soubory a místa v kódu, odkud začít.

Když subagentovi něco chybí, **eskaluje**: zastaví se a vrátí otázku. ARCH zadání doplní
(`Revize` +1) a subagenta obnoví.

### Kontrola před GO

ARCH před spuštěním subagenta ověří: **cíl jednou větou · Hotovo, když · opsané hodnoty ·
Mimo rozsah · Podklady · Ověření**. Neobstojí-li, zadání se doplní, nebo do sprintu nejde.

**Ověření** je příkaz *dílčího* ověření dotčené části — tak úzký, aby šel pustit po každém zadání.
Plné ověření běží jednou na konci sprintu. Bez vyplněného pole `new-sprint.ps1` sprint nezaloží.

## Pojmenování a stav

`dev/zadani/Z-NNN-kratky-nazev.md` – `NNN` je vzestupné číslo, **přiděluje ho architekt**.
Čísla se nikdy nepřečíslovávají ani nerecyklují.

Stav je v hlavičce souboru a je **kanonický** — registr níž je jen přehled, který se z hlaviček
odvozuje (`tools/sync-zadani.ps1`). Kdo který stav zapisuje, říká sloupec *Zapisuje*:

| Stav | Význam | Zapisuje | Důkaz pro přechod |
|---|---|---|---|
| `čeká` | připraveno, sprint ještě nezačal | `ARCH` | zadání prošlo kontrolou před GO |
| `v práci` | běží sprint nad zadáním | `new-sprint.ps1` | — |
| `blokováno` | práce stojí na rozhodnutí autora | `ARCH`, `set-zadani.ps1 -Stav blokováno`, nebo `close-sprint.ps1 -Faze odevzdani -Status blokováno` | otázka `Qn` ve zdrojovém záznamu (nebo `GAP`) a eskalace v záznamu sprintu |
| `hotovo` | subagent dokončil a prošlo dílčí ověření | `set-zadani.ps1` (sprint s jediným zadáním i `close-sprint.ps1 -Faze odevzdani`) | `Výsledek` nese commit zadání `Z-NNN: <název>` (případně opravy `Z-NNN: oprava …`) a jednu větu; výsledek dílčího ověření je v záznamu sprintu |
| `převzato` | architekt ověřil proti kritériím | `ARCH` | `Výsledek` doplněn o výsledek převzetí |
| `zrušeno` | neplatí; **soubor se nemaže**, jen se napíše proč | `ARCH` | věta proč |

### Přechody

Jiné než uvedené přechody neexistují; kdo potřebuje jiný, řeší to s autorem, ne zápisem.

```mermaid
stateDiagram-v2
    direction LR
    [*] --> ceka

    state "čeká" as ceka
    state "v práci" as vpraci
    state "blokováno" as blok
    state "hotovo" as hotovo
    state "převzato" as prevzato
    state "zrušeno" as zruseno

    ceka --> vpraci : new-sprint
    vpraci --> blok : chybí rozhodnutí autora
    blok --> vpraci : odpověď vyřízena
    vpraci --> hotovo : set-zadani
    hotovo --> vpraci : ARCH vrátil (důvod do Výsledku)
    hotovo --> prevzato : ARCH ověřil proti kritériím
    prevzato --> [*]

    ceka --> zruseno : ARCH
    vpraci --> zruseno : ARCH
    blok --> zruseno : ARCH
    hotovo --> zruseno : ARCH
    zruseno --> [*]
```

- **Zrušit** jde task v kterémkoli stavu kromě `převzato`; zapisuje `ARCH`.
- **Z `blokováno` zpět do `v práci`** se jde, až autor odpověděl. Sprint smí skončit stavem
  `blokováno`; pokračování je nový sprint nad týmž zadáním.
- **`hotovo` není převzetí.** Dokud ARCH nepřepne na `převzato`, není ověřeno proti kritériím.
  Vrácení je přechod `hotovo → v práci` s důvodem ve `Výsledku`: v neuzavřeném sprintu ho zapíše
  `new-sprint.ps1 -Vratit` a opraví obnovený subagent. Po revizi sprintu jde vrátit jen zadání,
  jehož oprava nálezu neprošla reprodukcí (`-Nalez 'R-NNN Nk'`); drobnost, která není nálezem
  revize, jde do evidence (`BUG`/`GAP`), nebo se před uzavřením pustí nová revize. Větší vadu,
  nebo vadu po uzavření sprintu, řeší nový sprint po opravě zadání.

### Změna zadání za běhu

Mění-li se cíl, hodnoty nebo rozsah rozpracovaného zadání (typicky po eskalaci), ARCH zadání upraví,
zvýší `Revize` a subagentovi při obnovení řekne, co se změnilo. Tiché přepsání běžícího zadání je chyba.

## Šablona

```markdown
# Z-NNN — název

| | |
|---|---|
| **Stav** | čeká |
| **Revize** | 1 |
| **Zdroj** | REQ-NNNNN / BUG-NNNNN / SPEC-NNNNN (REQ-NNNNN FR-n) / GAP-NNNNN |
| **Rozhodl** | autor / ARCH |
| **Ověření** | příkaz dílčího ověření dotčené části |
| **Vazba** | – |
| **Výsledek** | – |

## Cíl
Jedna věta: co má na konci existovat.

## Proč
Jaký cíl projektu to naplňuje a čím. U čistě procesního nebo nástrojového úkolu napiš konkrétní
procesní důvod; bez jednoho z nich zadání nevzniká.

## Podklady
Konkrétní soubory a místa v kódu, odkud začít.

## Konkrétní hodnoty
Rozměry, čísla, názvy položek, texty. **Opsané, ne odkázané.**

## Hotovo, když
Odrážky, které jdou odškrtnout.

## Mimo rozsah
Co se v tomhle úkolu vědomě nedělá.
```

## Cyklus

1. ARCH napíše zadání (`čeká`), zařadí ho do `FRONTA.md` a před GO ho zkontroluje.
2. `new-sprint.ps1` → `v práci`; ARCH spustí subagenta `rbad-dev`.
3. Subagent dělá zadání sprintu postupně; po každém dílčí ověření, **právě jeden commit**
   `Z-NNN: <název zadání>` a `set-zadani.ps1` → `hotovo` a `Výsledek`. Oprava hotového nebo
   vráceného zadání má vlastní commit `Z-NNN: oprava <co>`. Po posledním plné ověření jednou
   a `close-sprint.ps1 -Faze odevzdani`; procesní zápisy jdou do commitu `Sprint NNN: odevzdáno`.
4. Revize odevzdaného sprintu (`dev/revize/README.md`). Opravu nálezu P1 dostane subagent jako nové
   zadání navázané na nález (`new-sprint.ps1 -Pridat … -Nalez R-NNN Nk`), neprošlou opravu jako
   vrácené zadání, také s vazbou na nález (`new-sprint.ps1 -Vratit … -Nalez R-NNN Nk`,
   `hotovo → v práci`). ARCH pak sprint uzavře (`close-sprint.ps1 -Faze uzavreni`), commitne
   uzávěrku `Sprint NNN: uzavřeno` a pushne vývojovou větev.
5. ARCH ověří proti „Hotovo, když“ → `převzato`, a zdrojový záznam přesune do `realizovano/`
   (`set-stav.ps1 -Id BUG-00131 -Stav realizovano -Zadani Z-031`).

Registr níž se ručně nepíše: odvozuje ho `tools/sync-zadani.ps1` z hlaviček a spouští ho i nástroje sprintu.

## Seznam

<!-- RBAD:PROJEKTOVA-CAST — obsah pod tímto řádkem patří projektu a RBAD ho při aktualizaci nepřepisuje. -->

| # | Task | Cíl | Stav | Výsledek |
|---|---|---|---|---|
