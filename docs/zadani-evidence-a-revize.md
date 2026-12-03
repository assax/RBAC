# Zadání: evidence čtyř druhů a revize po každém sprintu

| | |
|---|---|
| **Pro** | session RBAD (rozpracovaná verze `v1.0.0/`), úkoly dělá subagent s čerstvým kontextem |
| **Zdroj** | [spec-evidence-a-revize-po-sprintu.md](spec-evidence-a-revize-po-sprintu.md) verze 0.3, schválená 2026-11-30 |
| **Rozhodl** | autor: BACKLOG 55 a 56, otázky Q1–Q9, schválení specifikace, pokyn „pusť sprint“ (2026-12-01) |
| **Ověření** | `pwsh -NoProfile -File .\tests\run.ps1` |

Obsah je ve specifikaci; tohle zadání ji nepřepisuje, jen ji dělí na dávky a říká, co platí pro práci.
Kde se zadání a specifikace rozcházejí, platí specifikace a rozpor se hlásí.

## Dávky

Úkoly jsou z kapitoly 11 specifikace. Dávka je jeden běh subagenta; další dávka začne, až ARCH
předchozí zkontroluje.

| Dávka | Úkoly | Hlavní soubory |
|---|---|---|
| A | 1–4: knihovna, šablony a seed, `new-zaznam` / `set-stav` / `get-otazky`, podmínky v `new-sprint`, invarianty `check-dev` | `v1.0.0/generovane/tools/`, `v1.0.0/generovane/dev/`, `v1.0.0/seed/` |
| B | 5: migrace z 0.14.x a z rozpracované 1.0.0 | `v1.0.0/install.ps1` |
| C | 6–7: revize (`new-revize.ps1`, `rbad-rev.md`, `-RevCesty`), dvě fáze `close-sprint`, `new-sprint -Pridat` a `-Vratit` | `v1.0.0/generovane/tools/`, `v1.0.0/install.ps1`, `tests/run.ps1` |
| D | 8: pravidla a dokumentace | `v1.0.0/generovane/AGENTS.md`, `rbad-dev.md`, `dev/**/README.md`, `docs/`, `README.md`, `CHANGELOG.md` |

Úkol 9 (zkouška nad kopií symbolonu) dělá ARCH po revizi sprintu.

## Pravidla pro práci

- Pracuje se jen v `v1.0.0/`, `tests/` a v souborech, které dávka jmenuje. Vydané složky, `revize/**`,
  `arch-review.md` a `BACKLOG.md` se nemění.
- `.ps1` v UTF-8 **s BOM**, Markdown a JSON bez BOM, konce řádků jen LF.
- Testy z kapitoly 8 specifikace vznikají s úkolem, kterého se týkají. Nová sada se zapojí do `tests/run.ps1`.
- Dávka je hotová, když prochází `tests/run.ps1` celý. Selhání, které existovalo už před dávkou, se hlásí,
  neopravuje se mimo rozsah.
- Nic se necommituje. Nic mimo repozitář se nemění.
- Volba, kterou specifikace nerozhoduje a jde vrátit, se udělá a zapíše do zprávy. Nevratná nebo
  obsahová volba se nedělá: hlásí se jako otázka.

## Výstup dávky

Zpráva pro ARCH: co je hotové po úkolech, seznam změněných souborů, výsledek `tests/run.ps1`, volby
udělané bez specifikace a otevřené otázky.
