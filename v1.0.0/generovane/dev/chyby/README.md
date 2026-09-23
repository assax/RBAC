<!-- Generováno z RBAD v{{RBAD_VERZE}} ({{DATUM}}). Needituj v projektu – oprav v {{RBAD_CESTA}} a spusť install.ps1 -Update. -->

# Chyby — `B-NNN`

Chybu hlásí kdokoli (autor zprávou `bug:`, revize, subagent eskalací). **Zapisuje ji vždy `ARCH`**
jako samostatný soubor a **neopravuje se**, dokud o tom nerozhodne autor. Mechanismus je stejný
jako u požadavků (`dev/pozadavky/README.md`), jen šablona je jiná.

## Stav je složka

| Složka | Znamená |
|---|---|
| `rozpracovano/` | nahlášená, v rozboru, rozhodnutá, se zadáním čekajícím na sprint |
| `realizovano/` | opravné zadání bylo převzato |
| `odlozeno/` | ne teď — s důvodem |
| `zamitnuto/` | neopravovat, nereprodukovatelné, není chyba — s důvodem |

Přehled je `INDEX.md`, který generují nástroje. **Nic se nemaže.**

## Záznam chyby

```powershell
.\tools\new-polozka.ps1 -Druh chyba -Nazev 'Náhled se po zavření záložky nevyčistí' -Zdroj 'chat'
```

Soubor `rozpracovano/B-NNN-nazev.md` má hlavičku (`Zapsáno`, `Zdroj`, `Závažnost`, `Verze`, `Zadání`)
a sekce *Popis*, *Kroky*, *Očekávané*, *Skutečné*, *Rozbor*, *Rozhodnutí*.

- **Kroky** musí jít zopakovat. Co zopakovat nejde, se v rozboru označí jako nepotvrzené.
- Oprava je vždy zadání `Z-NNN` se `Zdroj: B-NNN` — krátká šablona stačí.
