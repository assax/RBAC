# {{KONCEPT}}/ — co se staví a proč

Vstupní bod zdrojů pravdy o **obsahu** projektu. Vlastní **architekt**; subagent sem nechodí —
vše potřebné se opisuje do `dev/zadani/Z-RL-NNN-*.md` (`RL` je prefix autora).

## Mapa složky

| Soubor | Obsah |
|---|---|
| `README.md` | tato mapa a pravidla, kam co zapsat |
| `01-cile.md` | k čemu to má být, podle čeho se poměřuje každý nápad |
| `citace/` | doslovné citace autora, jedna na soubor `C-RL-NNN.md` — rozhodují při sporu, co bylo myšleno |

Další tematické soubory se přidávají podle potřeby a zapisují se sem do mapy.

## Pravidla

- **Rozhodnutí o obsahu jsou autorova.** Agent navrhuje, nerozhoduje.
- Nové rozhodnutí autora: doslovná citace přes `tools/new-citace.ps1` (další číslo,
  **nikdy nepřečíslovávat**) + řádek do příslušného tematického souboru.
- Technický dopad rozhodnutí patří do `{{ARCHITEKTURA}}`, ne sem.
- Otevřená otázka se značí `[?]`, přijaté rozhodnutí `[R]`. Otázka na autora, která potřebuje
  rozhodnutí, je záznam `GAP` v `dev/evidence/gap/`; otevřené vypíše `tools/get-otazky.ps1`.
