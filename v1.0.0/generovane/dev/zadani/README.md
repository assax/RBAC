<!-- Generováno z RBAD v{{RBAD_VERZE}} ({{DATUM}}). Needituj v projektu – oprav v {{RBAD_CESTA}} a spusť install.ps1 -Update. Seznam níž je projektový a při aktualizaci se zachová. -->

# Zadání pro vývoj — `ARCH` píše, subagent `rbad-dev` plní

> **Obsah zadání vlastní `ARCH`.** Subagent ho čte a nemění cíl, hodnoty ani rozsah. Pole `Stav`,
> `Výsledek` a `Vazba` mění nástroje sprintu (`new-sprint.ps1`, `close-sprint.ps1`). Kanonicky
> to říká tabulka v `AGENTS.md` § *Vlastnictví souborů*.

## Proč to existuje

Subagent začíná s čistým kontextem a **nezná nic jiného než zadání**. Proto: **jedno zadání = jeden
soubor, a v něm je všechno potřebné.** Zadání vzniká vždy — i pro jednořádkovou opravu — a jeho
zdrojem je požadavek `P-NNN` nebo chyba `B-NNN`.

## Železné pravidlo

**Zadání je sebestačné.** Subagent ho splní, **aniž otevře `{{KONCEPT}}/`, citace nebo evidenci
požadavků**. Všechny hodnoty, rozměry, názvy položek a texty se **opisují sem**, ne odkazují.
*Podklady* uvádí konkrétní soubory a místa v kódu, odkud začít.

Když subagentovi něco chybí, **eskaluje**: zastaví se a vrátí otázku. ARCH zadání doplní
(`Revize` +1) a subagenta obnoví.

### Kontrola před GO

ARCH před spuštěním subagenta ověří: **cíl jednou větou · Hotovo, když · opsané hodnoty ·
Mimo rozsah · Podklady**. Neobstojí-li, zadání se doplní, nebo se sprint rozdělí.

## Pojmenování a stav

`dev/zadani/Z-NNN-kratky-nazev.md` – `NNN` je vzestupné číslo, **přiděluje ho architekt**.
Čísla se nikdy nepřečíslovávají ani nerecyklují.

Stav je v hlavičce souboru a je **kanonický** — registr níž je jen přehled, který se z hlaviček
odvozuje (`tools/sync-zadani.ps1`). Kdo který stav zapisuje, říká sloupec *Zapisuje*:

| Stav | Význam | Zapisuje | Důkaz pro přechod |
|---|---|---|---|
| `čeká` | připraveno, sprint ještě nezačal | `ARCH` | zadání prošlo kontrolou před GO |
| `v práci` | běží sprint nad zadáním | `new-sprint.ps1` | — |
| `blokováno` | práce stojí na rozhodnutí autora | `ARCH`, nebo `close-sprint.ps1 -Status blokováno` | otázka `N.M` v položce `P-NNN`/`B-NNN` a eskalace v záznamu sprintu |
| `hotovo` | subagent dokončil a ověřil | `close-sprint.ps1` | `Výsledek` nese commit a jednu větu |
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
    vpraci --> hotovo : close-sprint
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
  Vrácení je přechod `hotovo → v práci` s důvodem ve `Výsledku`: drobnost řeší obnovený subagent,
  větší vadu nový sprint po opravě zadání.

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
| **Zdroj** | P-NNN / B-NNN |
| **Rozhodl** | autor / ARCH |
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
3. Subagent pracuje; `close-sprint.ps1` → `hotovo` a `Výsledek`.
4. ARCH ověří proti „Hotovo, když“ → `převzato`, a položku zdroje přesune do `realizovano/`
   (`set-stav.ps1 -Stav realizovano -Zadani Z-NNN`).

Registr níž se ručně nepíše: odvozuje ho `tools/sync-zadani.ps1` z hlaviček a spouští ho i nástroje sprintu.

## Seznam

<!-- RBAD:PROJEKTOVA-CAST — obsah pod tímto řádkem patří projektu a RBAD ho při aktualizaci nepřepisuje. -->

| # | Task | Cíl | Stav | Výsledek |
|---|---|---|---|---|
