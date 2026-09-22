<!-- Generováno z RBAD v{{RBAD_VERZE}} ({{DATUM}}). Needituj v projektu – oprav v {{RBAD_CESTA}} a spusť install.ps1 -Update. Seznam níž je projektový a při aktualizaci se zachová. -->

# Zadání pro vývoj (tasky) — `ARCH` píše, `DEV` plní

> **Obsah zadání vlastní `ARCH`.** Vývojář ho čte a nesmí měnit cíl, hodnoty ani rozsah.
> U tasku, který plní, smí měnit pouze pole `Stav`, `Výsledek`, `Vazba` a odpovídající stav
> v tabulce níže. Kanonicky to říkají řádky 3 a 4 tabulky v `AGENTS.md` § *Vlastnictví souborů*.

## Proč to existuje

Kdyby zadání žila ve status souboru a odkazovala do `{{KONCEPT}}/`, status by rostl, vývojář by v něm
musel hledat a chodil by do složky, do které nemá zapisovat. Proto: **jedno zadání = jeden soubor,
a v něm je všechno potřebné.**

## Železné pravidlo

**Zadání je sebestačné.** Vývojář má být schopen ho splnit, **aniž otevře jediný soubor
v `{{KONCEPT}}/`**. Všechny hodnoty, rozměry, názvy položek a cesty k podkladům se **opisují sem**,
ne odkazují. Odkaz do `{{KONCEPT}}/` smí být jen jako *„odkud to je“*, nikdy jako *„tam si to najdi“*.

Když vývojář při práci zjistí, že mu něco chybí, **napíše žádost do svého statusu** a architekt
zadání doplní.

## Pojmenování a stav

`dev/zadani/Z-NNN-kratky-nazev.md` – `NNN` je vzestupné číslo, **přiděluje ho architekt**.
Čísla se nikdy nepřečíslovávají ani nerecyklují.

Stav je v hlavičce souboru a je **kanonický** — registr níž je jen přehled, který se z hlaviček
odvozuje (`tools/sync-zadani.ps1`). Kdo který stav zapisuje, říká sloupec *Zapisuje*:

| Stav | Význam | Zapisuje | Důkaz pro přechod |
|---|---|---|---|
| `čeká` | připraveno, vývojář se do toho ještě nepustil | `ARCH` | zadání má cíl, rozsah a kritéria dokončení |
| `v práci` | vývojář task převzal a pracuje na něm | `DEV` | — |
| `blokováno` | práce stojí na něčem, co vývojář nerozhodne | `DEV` | bod v `dev/OTEVRENE.md` a věta, na čem to stojí |
| `hotovo` | vývojář dokončil a ověřil | `DEV` | `Výsledek` nese commit/verzi a jednu větu |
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

    ceka --> vpraci : DEV převzal
    vpraci --> blok : chybí rozhodnutí autora
    blok --> vpraci : odpověď vyřízena
    vpraci --> hotovo : DEV dokončil a ověřil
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
- **Z `blokováno` zpět do `v práci`** se jde, až je odpověď v `dev/OTEVRENE.md` vyřízená.
  Blokace tasku **neuzavírá sprint** — sprint smí skončit stavem `blokováno` a pokračování
  je nový sprint nad týmž zadáním.
- **`hotovo` není převzetí.** Dokud architekt nepřepne na `převzato`, není ověřeno proti
  kritériím. Vrácení je přechod `hotovo → v práci`, ne nový task; důvod se píše do `Výsledek`.

### Změna zadání za běhu

Mění-li se cíl, hodnoty nebo rozsah už rozpracovaného tasku, architekt **nejdřív přepne
`v práci` na `blokováno`**, teprve pak zadání upraví a zvýší `Revize` v hlavičce. Vývojář
si tím všimne, že pracuje podle přepsaného zadání. Tiché přepsání běžícího zadání je chyba.

## Šablona

```markdown
# Z-NNN — název

| | |
|---|---|
| **Stav** | čeká |
| **Revize** | 1 |
| **Zdroj** | odkud zadání vzešlo |
| **Vazba** | BACKLOG NNN (doplní vývojář) |
| **Výsledek** | – |

## Cíl
Jedna věta: co má na konci existovat.

## Proč
Jaký cíl projektu to naplňuje a čím. U čistě procesního nebo nástrojového úkolu napiš konkrétní
procesní důvod; bez jednoho z nich zadání nevzniká.

## Podklady
Konkrétní cesty k souborům.

## Konkrétní hodnoty
Rozměry, čísla, názvy položek, texty. **Opsané, ne odkázané.**

## Hotovo, když
Odrážky, které jdou odškrtnout.

## Mimo rozsah
Co se v tomhle úkolu vědomě nedělá.
```

## Cyklus vývojáře

1. Přečte jeden přidělený task.
2. Přepne jen jeho `Stav` na `v práci`, naprogramuje, ověří a commitne.
3. Přepne `Stav` na `hotovo`, do `Výsledek` napíše commit/verzi a jednu větu a stejně stručně
   upraví stav odpovídajícího řádku v seznamu níže.
4. Byl-li task veden jako sprint, uzavře `dev/SPRINTY.md` a sprintový záznam přesune do
   `dev/sprinty/`. Historii potom znovu nečte.

Vývojář do zadání nepřidává rozbor ani deník práce. Chybějící údaj hlásí architektovi; zadání sám
nerozšiřuje.

## Seznam

<!-- RBAD:PROJEKTOVA-CAST — obsah pod tímto řádkem patří projektu a RBAD ho při aktualizaci nepřepisuje. -->

| # | Task | Cíl | Stav | Výsledek |
|---|---|---|---|---|
