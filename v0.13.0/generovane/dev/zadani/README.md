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

Stav je v hlavičce souboru. `čeká` a `zrušeno` zapisuje architekt; `v práci` a `hotovo` zapisuje
vývojář, který task skutečně provádí:

| Stav | Význam |
|---|---|
| `čeká` | připraveno, vývojář se do toho ještě nepustil |
| `v práci` | vývojář task převzal a pracuje na něm |
| `hotovo` | dokončeno; pole `Výsledek` obsahuje commit/verzi a jednu větu |
| `zrušeno` | neplatí; **soubor se nemaže**, jen se napíše proč |

## Šablona

```markdown
# Z-NNN — název

| | |
|---|---|
| **Stav** | čeká |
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
