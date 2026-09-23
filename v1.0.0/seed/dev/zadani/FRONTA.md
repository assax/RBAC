# Připravená vývojová fronta

> Vývojář zpracovává řádky **shora dolů bez dalšího čekání na pokyn**, jakmile to autor schválí.
> Vždy pracuje jen na jednom řádku a čte jen uvedený task nebo přesně označenou sekci `BACKLOG.md`.
> Neprochází `{{KONCEPT}}/` ani archiv sprintů.

## Pravidla běhu

- Jeden souvislý cíl = jeden sprint. Související dvojice v jednom řádku patří do jednoho sprintu.
- Po každém řádku: lokální testy → commit → krátký výsledek v příslušném registru → uzavření
  a archivace sprintu → okamžitě další řádek.
- Vlastní regresi vývojář opraví před pokračováním. Chybí-li skutečné autorovo rozhodnutí, označí
  jen daný řádek `blokováno`, napíše přesnou otázku architektovi a pokračuje dalším nezávislým řádkem.
- Vývojář smí v této tabulce měnit pouze `Stav` a `Výsledek`.

<!-- RBAD:PROJEKTOVA-CAST — obsah pod tímto řádkem patří projektu a RBAD ho při aktualizaci nepřepisuje. -->

## Pořadí

| # | Zdroj jednoho zadání | Cíl | Stav | Výsledek |
|---|---|---|---|---|
