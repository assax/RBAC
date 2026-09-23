<!-- Generováno z RBAD v{{RBAD_VERZE}} ({{DATUM}}). Needituj v projektu – oprav v {{RBAD_CESTA}} a spusť install.ps1 -Update. -->

# Požadavky — `P-NNN`

Změny, nápady a úpravy od autora nebo z revize. **Jedna položka = jeden soubor**; čte se jen ta,
na které se pracuje. Vlastní a zapisuje `ARCH`. Subagent sem nechodí — co potřebuje, má v zadání.

## Stav je složka

| Složka | Znamená | Jak se tam položka dostane |
|---|---|---|
| `rozpracovano/` | nová, v rozboru, rozhodnutá, se zadáním čekajícím na sprint | `new-polozka.ps1` |
| `realizovano/` | zadání bylo převzato | `set-stav.ps1 -Stav realizovano -Zadani Z-NNN` |
| `odlozeno/` | ne teď — s důvodem a podmínkou návratu | `set-stav.ps1 -Stav odlozeno -Duvod …` |
| `zamitnuto/` | nedělat — s důvodem | `set-stav.ps1 -Stav zamitnuto -Duvod …` |

Kdo hledá otevřené, vylistuje `rozpracovano/`. Přehled všech je `INDEX.md`, který generují nástroje;
ručně se needituje. **Nic se nemaže**, změna stavu je přesun (`git mv`), takže historie zůstane.

## Položka

```powershell
.\tools\new-polozka.ps1 -Druh pozadavek -Nazev 'Export do PDF' -Zdroj 'cit. 42'
```

Soubor `rozpracovano/P-NNN-nazev.md` má hlavičku (`Zapsáno`, `Zdroj`, `Zadání`, `Rozhodl`) a sekce
*Popis*, *Rozbor*, *Otázky*, *Rozhodnutí*.

- **Popis** je doslova podle autora, nebo odkaz na citaci `cit. N`.
- **Rozbor**: dopady, varianty, cena, riziko — ARCH rozporuje, ne jen zapisuje.
- **Otázky** na autora mají stálé číslo `N.M` a nepřečíslovávají se; odpověď se připíše za `→`.
- **Rozhodnutí** nese, kdo rozhodl (autor obsah, ARCH jen implementační detail) a proč.

Z rozhodnutého požadavku vzniká **vždy zadání** `Z-NNN` se `Zdroj: P-NNN`.

`obecne.md`, pokud je tu, drží poznámky, které nepatří k jedné položce (vzniká při migraci
z jednoho velkého souboru).
