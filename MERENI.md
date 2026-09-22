# Měření procesu RBAD

Naměřená data, kterými se poměřují procesní pravidla. **Nejsou to plány** — plánované změny
patří do [BACKLOG.md](BACKLOG.md). Nová měření patří sem, ať je s čím srovnávat.

Převzato 2026-09-21 ze zrušené role auditora (`dev/agent-A.md` v `game-2d-platformer`).

## Platformer, 2026-09-20 (ještě se třemi rolemi)

Jediný tvrdý podklad, proč jsou pravidla nastavená takhle.

- **Režie mezi sprinty:** před zavedením průběžné fronty medián ~26 min (režie ~124 % práce),
  s frontou medián ~4 min (~22 % práce).
- **Tokeny na vložený řádek:** před procesními změnami 38–285 (medián ~78), po nich 46–66
  (medián ~56). Průkaznější než medián je **kolaps rozptylu** – drahé sprinty s opakovaným
  rámováním a chozením do zdrojů pravdy se po změnách nevyskytly.
- Metrika má smysl jen při vyplněném poli `Tokeny`; dělit tokeny **délkou sprintu nefunguje**,
  protože délka obsahuje čekání a tokeny s aktivním časem rostou společně.

## Co měřit dál

Vzorek je jeden projekt bez srovnatelnosti úloh, takže pokles rozptylu zatím nelze přisoudit
jednotlivému pravidlu. Vedle tokenů a času sledovat:

- podíl tasků převzatých napoprvé a počet vrácení,
- čas blokace čekáním na doplnění zadání,
- počet kolizí, chybných stavů a ručních oprav registrů,
- počet nálezů revize, které byly reprodukovány a opraveny,
- celkové náklady na převzatý výsledek včetně revize a oprav.

Tokeny na vložený řádek zůstávají jen pomocná metrika: znevýhodňují odstranění kódu, refaktoring
i úlohy bez implementace. Cílem RBAD je levnější spolehlivě převzatá změna, ne větší objem zápisů.
