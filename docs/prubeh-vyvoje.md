# Průběh vývoje v RBAD — diagram

> **Tenhle dokument není autoritativní.** Je to obrazový výklad pro lidi; kanonická pravidla jsou
> v [`v0.14.3/generovane/AGENTS.md`](../v0.14.3/generovane/AGENTS.md) a při rozporu platí ona.
> Diagramy popisují verzi **0.14.3** a udržují se podle změn. Souvislý text je
> v [jak-to-funguje.md](jak-to-funguje.md).

## Diagramy

Diagramy jsou v PlantUML v souboru **[prubeh-vyvoje.puml](prubeh-vyvoje.puml)** — ten je jejich
jediným zdrojem; tady je jen výklad. Jsou dva:

- **`prubeh-vyvoje`** — od podnětu po vydání,
- **`cyklus-sprintu`** — krátký pracovní cyklus DEV uvnitř sprintu.

Sloupce (dráhy) jsou aktéři, takže je vidět, kdo co dělá a kde se práce předává:

| Dráha | Kdo |
|---|---|
| Autor | rozhoduje o obsahu a chování |
| ARCH | architekt: koncept, zadání, převzetí |
| DEV | vývojář: kód, sprinty, BACKLOG, BUGS |
| REV | revizor: nezávislá kontrola, nic neopravuje |

Oranžové poznámky jsou místa, kde pravidla dnes nejsou jednoznačná; každá odkazuje na položku
v [BACKLOG.md](../BACKLOG.md).

Vykreslí je každý nástroj s PlantUML — Symbolon, rozšíření PlantUML ve VS Code, nebo přímo:

```powershell
java -jar plantuml.jar -charset UTF-8 -tpng docs/prubeh-vyvoje.puml
```

Dráhy potřebují PlantUML s Javou 11 nebo novější; Graphviz nepotřebují.

## Kde co leží

| Krok | Soubor nebo nástroj | Zapisuje |
|---|---|---|
| citace podnětu | `concept/citace-autora.md` přes `new-citace.ps1` | ARCH |
| rozhodnutí o obsahu | `concept/**` | ARCH |
| zadání | `dev/zadani/Z-NNN-*.md` | ARCH; DEV jen `Stav`, `Výsledek`, `Vazba` |
| registr zadání | `dev/zadani/README.md` přes `sync-zadani.ps1` | ARCH; DEV jen řádek svého tasku |
| fronta | `dev/zadani/FRONTA.md` | ARCH; DEV jen `Stav` a `Výsledek` |
| rozbor změny | `BACKLOG.md` | DEV |
| chyba | `BUGS.md` | DEV |
| sprint | `dev/sprint-NNN-*.md` → `dev/sprinty/` přes `new-sprint.ps1`, `close-sprint.ps1` | DEV |
| otevřené body | `dev/OTEVRENE.md` | DEV |
| technická rozhodnutí | `ARCHITEKTURA.md` | DEV |
| revize | `dev/revize/R-NNN-*.md` | REV; ARCH jen tabulku zařazení |

## Nejasná místa

- **Rozcestí podnětu a schválení zadání** ([BACKLOG 36](../BACKLOG.md)) — pravidla neříkají, kdy
  podnět jde přes rozbor v `BACKLOG.md` a kdy rovnou do zadání `Z-NNN`, ani co přesně autor
  schvaluje. Sebestačnost zadání nikdo nekontroluje.
- **Registr po zahájení sprintu** ([BACKLOG 33](../BACKLOG.md)) — task přejde na `v práci`,
  registr zůstane `čeká`.
- **Tokeny a průběh sprintu** ([BACKLOG 34, 35](../BACKLOG.md)) — při uzavření se nezapíše
  skutečná spotřeba ani průběh.
