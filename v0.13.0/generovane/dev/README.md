<!-- Generováno z RBAD v{{RBAD_VERZE}} ({{DATUM}}). Needituj v projektu – oprav v {{RBAD_CESTA}} a spusť install.ps1 -Update. -->

# Sprinty – záznamy o vývoji

Každý ucelený sprint má právě jeden aktivní záznam v `dev/`. Po uzavření se záznam přesune do
`dev/sprinty/`; archiv se při běžné práci obsahově nečte. Drobné opravy mimo sprint záznam nemají.

## Nástroje

- `tools/new-sprint.ps1` bezpečně zvolí další číslo z indexu i názvů aktivních a archivních záznamů,
  vytvoří stručný záznam a přidá řádek do `SPRINTY.md`. Obsah archivu nečte.
- `tools/close-sprint.ps1` vyžaduje právě jeden aktivní sprint a právě jeden odpovídající řádek indexu,
  doplní čas, délku, stav a commit/verzi, přesune záznam do archivu a opraví odkaz. Před zápisem ověří
  cílovou kolizi; při chybě vrátí soubory do původního stavu. Nic necommituje ani neodesílá.
- `tools/check-dev.ps1` zkontroluje mezisouborové invarianty `dev/`: nejvýš jeden otevřený sprint a jeho
  shodu s indexem, duplicitní čísla včetně archivu, existenci odkazovaných záznamů, platné stavy tasků
  a delta limit statusů. Nic neopravuje; při nálezu končí kódem 1. **Spusť ho před commitem sprintu.**
- `tools/claim-role.ps1` zapíše do hlavičky statusu, kdo roli drží, a odmítne ji sebrat živému
  držiteli. Spouští se **jen na přímý pokyn autora**; `-Show` vypíše obsazení obou rolí.
- `tools/new-citace.ps1` přidělí citaci autora další volné číslo, zapíše ji a ověří, že se žádné číslo
  neopakuje; při kolizi zápis vrátí. Číslo je sdílený čítač mezi session a **nesmí se brát z paměti**.

Příklad založení:

```powershell
.\tools\new-sprint.ps1 -Title 'Krátký název' -Scope 'Z-007' `
  -Assignment 'Jedna přesná věta zadání.' -Model 'Opus 5 / high'
```

Příklad uzavření taskového sprintu:

```powershell
.\tools\close-sprint.ps1 `
  -Result '- Kanonický výsledek: [Z-007](zadani/Z-007-kratky-nazev.md).' `
  -CommitOrVersion 'abc1234'
```

## Pravidla

- Jeden souvislý cíl má jeden otevřený sprint. Navazující iterace jsou součástí stejného záznamu.
- Nový sprint se zakládá před prvním zásahem do implementace. Preferovaný je `new-sprint.ps1`.
- Uzavřený sprint se znovu neotevírá a jeho archiv se bez cíleného auditu nečte ani neskenuje.
- Časy jsou místní ve formátu `YYYY-MM-DD HH:MM` a získávají se ze systému. Tokenový odhad je nepovinný
  a zapisuje se jen tehdy, když ho prostředí spolehlivě poskytuje.
- Běžný záznam má pouze `Zadání`, `Výsledek` a `Rozhodnutí`. Sekce `Odchylky / blokace` se přidává jen,
  když skutečně nastaly. Průběžný deník, prázdný plán, nestihnuté body ani poznámky se nevedou.
- Pro task `Z-NNN`, položku `BACKLOG` nebo `BUGS` obsahuje `Výsledek` jen odkaz na kanonický registr.
  Vlastní výsledkovou větu nese pouze čistý sprint bez jiné vazby.
- Trvalé technické rozhodnutí patří do `{{ARCHITEKTURA}}`; sprintový záznam na něj jen odkáže.
  Není-li žádné, uvede se `- žádné`.
- Aktivní a uzavřený záznam se commituje spolu s příslušnou částí práce. Živá zpráva následuje až po
  trvalém zápisu výsledku.

## Soubory

| Soubor | Účel | Vlastník |
|---|---|---|
| `README.md` | tato pravidla a šablona | RBAD (generováno) |
| `SPRINTY.md` | stručný index všech sprintů | `DEV` |
| `OTEVRENE.md` | blokace a rozhodnutí vyžadující autora | `DEV` |
| `agent-architekt.md` | status session architekta | `ARCH` |
| `agent-vyvojar.md` | status session vývojáře | `DEV` |
| `zadani/` | tasky `Z-NNN` | `ARCH` (obsah), `DEV` (stav a výsledek) |
| `sprint-NNN-YYYY-MM-DD-nazev.md` | jediný aktivní sprint | `DEV` |
| `sprinty/sprint-NNN-YYYY-MM-DD-nazev.md` | archiv uzavřených sprintů | `DEV` |
| `revize/` | nálezy nezávislých revizí (`R-NNN`) | `REV` |

## Šablona

```markdown
# Sprint NNN – krátký název

| | |
|---|---|
| **Začátek** | YYYY-MM-DD HH:MM |
| **Konec** | – |
| **Délka** | – |
| **Stav** | běží |
| **Model** | přesný model / úsilí nebo neuvedeno |
| **Verze / commit** | nevydáno |
| **Tokeny (odhad)** | jen pokud je údaj dostupný |

## Zadání

> Jedna přesná věta zadání a vazba na Z-NNN / BACKLOG / BUGS.

## Výsledek

- Kanonický výsledek: [Z-NNN](zadani/Z-NNN-nazev.md).

## Rozhodnutí

- žádné
```

U čistého sprintu se odkaz ve `Výsledku` nahradí jedinou stručnou výsledkovou větou. Pokud nastala
skutečná odchylka nebo blokace, přidá se za `Rozhodnutí` sekce `## Odchylky / blokace`.
