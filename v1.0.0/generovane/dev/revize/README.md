<!-- Generováno z RBAD v{{RBAD_VERZE}} ({{DATUM}}). Needituj v projektu – oprav v {{RBAD_CESTA}} a spusť install.ps1 -Update. -->

# Revize (`REV`) – nezávislá kontrola hotové práce

Vymezení role je v `AGENTS.md` § *Revizor*. Tady je postup a šablona záznamu.

## Kdo ji smí dělat

**Jiný model v čerstvé session, ideálně od jiného dodavatele.** Revize provedená toutéž session,
která práci dělala, **se nepočítá** – potvrdí vlastní předpoklady. Model, který kód psal, ho čte
s představou, jak má fungovat; revizor tu představu nemá, a proto zkouší vstupy, které autora
nenapadly. To je celá hodnota téhle role.

Použitý model se zapisuje do hlavičky záznamu. Bez něj nejde poznat, jestli byla podmínka splněna.

## Kdy se spouští

Na hranicích, ne po každém sprintu – je to nejdražší role v procesu:

- před vydáním,
- po změně procesu (zvýšení verze RBAD),
- po sprintu, který sáhl na protokol, ukládání, oprávnění nebo bezpečnost,
- na výslovný pokyn autora.

## Co revizor smí a nesmí

| Smí | Nesmí |
|---|---|
| číst cokoli v repu | zapisovat kamkoli mimo `dev/revize/**` |
| spouštět nástroje, testy a skripty | opravovat, co našel |
| reprodukovat chování na dočasných kopiích | commitovat nebo pushovat |
| hlásit rozpor mezi pravidly a skutečností | rozhodovat, co má produkt být |

Opravy zařazuje **`ARCH`** jako `Z-NNN`, který vlastní; položku do `BUGS.md` nebo `BACKLOG.md`
zapisuje **`DEV`** na jeho žádost, protože ty soubory vlastní (řádek 12 tabulky v `AGENTS.md`
§ *Vlastnictví souborů*). Provádí je **`DEV`**. Záznam revize zůstává kanonickým zápisem
o revizi samotné, ne o opravě.

## Nález musí být reprodukovatelný

**Každý nález uvádí, jak byl reprodukován:** příkaz nebo vstup, prostředí a pozorovaný výsledek.
Co reprodukovat nešlo, se **označí jako nepotvrzené** a dostane nižší prioritu. Bez tohohle pravidla
vzniká hromada věrohodně znějícího šumu, jejíž ověření stojí víc než přínos revize.

Priority: **P1** – ztráta dat, zápis mimo hranice, nefunkční hlavní cesta · **P2** – chybný stav,
nesoulad s deklarovaným chováním · **P3** – srozumitelnost, konzistence, drobnost.

## Pojmenování

`dev/revize/R-NNN-YYYY-MM-DD-rozsah.md`. Čísla jsou vzestupná a nikdy se nerecyklují.

## Šablona

```markdown
# R-NNN — rozsah revize

| | |
|---|---|
| **Datum** | YYYY-MM-DD |
| **Model** | přesný model / úsilí — musí být jiný než ten, který práci dělal |
| **Rozsah** | co konkrétně bylo revidováno (soubory, verze, commit) |
| **Nálezy** | N (P1: x, P2: y, P3: z) |

## Shrnutí

Dvě až čtyři věty: co je v pořádku a co ne.

## Nálezy

### [P1] Krátký název nálezu

**Místo:** `cesta/soubor.ext:řádek`

Co je špatně a proč.

**Reprodukce:** přesný příkaz nebo vstup a pozorovaný výsledek.
U nepotvrzeného nálezu místo toho **Nepotvrzeno:** a důvod, proč reprodukce nešla.

**Dopad:** co se stane v praxi.

**Doporučení:** jedna cesta ven, ne výčet možností.

## Provedené ověření

- odrážky toho, co bylo skutečně spuštěno, včetně výsledku

## Zařazení

| Nález | Zařazeno jako | Stav |
|---|---|---|
| [P1] … | Z-NNN / BNNN | čeká |
```

Poslední tabulku doplňuje **architekt** při zařazování nálezů; revizor ji nechává prázdnou.
Je to jediné místo v `dev/revize/**`, kam architekt píše (řádek 5 tabulky vlastnictví).
