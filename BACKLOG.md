# Backlog RBAD

Nedodělané procesní nástroje a naměřená data, převzatá 2026-09-21 ze zrušené role auditora
(`dev/agent-A.md` v `game-2d-platformer`). Patří sem, protože jde o proces, ne o obsah projektu:
až nástroj vznikne, přidá se do `generovane/tools/` a rozešle se `install.ps1 -Update`.

## Fronta nástrojů

1. **Pre-commit hook na vlastnictví souborů** – „jeden soubor = jeden zapisovatel“ je dnes vynucené
   jen pamětí modelu a v repech nejsou žádné hooky. Váží víc od chvíle, kdy role obsluhují různé modely.
2. **Kontrola, že položka `CHANGES.md` nezůstala `čeká`, když ji uzavřený sprint hlásí hotovou.**
   Zbylý bod z původního zadání `check-dev.ps1`; vyžaduje spolehlivé párování sprintu s položkou,
   proto zatím není implementovaný.

Hotovo v 0.3.0: `new-citace.ps1` a `check-dev.ps1` (bez bodu 2 výše).

Dál nezařazeno: generátor registru zadání z hlaviček `Z-*.md`, lint `CHANGELOG.md`, linter
sebestačnosti zadání, kontrola, že existující `CLAUDE.md` obsahuje import `@AGENTS.md`.

## Měření procesu

Naměřeno v platformeru 2026-09-20, ještě se třemi rolemi. Je to jediný tvrdý podklad, proč jsou
pravidla nastavená takhle — nová měření patří sem, ať je s čím srovnávat.

- **Režie mezi sprinty:** před zavedením průběžné fronty medián ~26 min (režie ~124 % práce),
  s frontou medián ~4 min (~22 % práce).
- **Tokeny na vložený řádek:** před procesními změnami 38–285 (medián ~78), po nich 46–66
  (medián ~56). Průkaznější než medián je **kolaps rozptylu** – drahé sprinty s opakovaným
  rámováním a chozením do zdrojů pravdy se po změnách nevyskytly.
- Metrika má smysl jen při vyplněném poli `Tokeny`; dělit tokeny **délkou sprintu nefunguje**,
  protože délka obsahuje čekání a tokeny s aktivním časem rostou společně.
