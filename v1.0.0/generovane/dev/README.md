<!-- Generováno z RBAD v{{RBAD_VERZE}} ({{DATUM}}). Needituj v projektu – oprav v {{RBAD_CESTA}} a spusť install.ps1 -Update. -->

# dev/ — pracovní záznamy vývoje

Kanonická pravidla jsou v `AGENTS.md`. Tady je mapa složky, sprinty a šablona záznamu.

## Mapa

| Cesta | Účel | Kdo |
|---|---|---|
| `agent-architekt.md` | status ARCH a rozpracovaná debata | `ARCH` |
| `pozadavky/<stav>/P-NNN-*.md` | požadavky; stav je složka, přehled `INDEX.md` | `ARCH` |
| `chyby/<stav>/B-NNN-*.md` | chyby; stav je složka, přehled `INDEX.md` | `ARCH` |
| `zadani/` | zadání `Z-NNN`, registr, `FRONTA.md` | `ARCH` |
| `SPRINTY.md` | index sprintů | nástroje |
| `sprint-NNN-YYYY-MM-DD-nazev.md` | jediný otevřený sprint | nástroje, `DEV` |
| `sprinty/` | archiv uzavřených sprintů — **při běžné práci se nečte** | nástroje, `ARCH` měří |
| `changelog/nevydano/` | úlomky změn pro příští vydání | `close-sprint.ps1` |
| `revize/` | nálezy revizí `R-NNN` | `REV` |
| `.rbad.json` | manifest instalace RBAD | instalátor |

## Sprint od založení po převzetí

```powershell
# ARCH: založí sprint nad zadáním, pak kontrola zadání a GO = spuštění subagenta rbad-dev
.\tools\new-sprint.ps1 -Title 'Export do PDF' -Scope 'Z-031' `
  -Cil 'Dokument jde uložit jako PDF se stejným vzhledem jako náhled.' -Model 'sonnet / medium'

# DEV (subagent): na konci práce
.\tools\close-sprint.ps1 -Vysledek 'Export do PDF funguje z nabídky i klávesou.' -CommitOrVersion 'abc1234' `
  -Zmena 'Přidáno: **Export do PDF.** Dokument jde uložit jako PDF se stejným vzhledem jako náhled.'

# ARCH: po výsledku subagenta, čísla z hlášení prostředí
.\tools\set-mereni.ps1 -Sprint 031 -Tokeny 84210 -Volani 57 -DobaMs 612000 -Eskalace 1 -Prubeh '<id běhu>'
```

- `new-sprint.ps1` přijme jen rozsah `Z-NNN`, vyžaduje cíl jednou větou, přepne zadání na `v práci`
  a srovná registr. Odmítne, když už jeden sprint běží.
- `close-sprint.ps1` doplní konec, délku, stav a commit, přesune záznam do `sprinty/`, zapíše stav
  a `Výsledek` zadání a úlomek změn. Nic necommituje.
- `set-mereni.ps1` zapíše měření subagenta; po obnovení subagenta přičte další běh (`-Pricist`).
- `check-dev.ps1` ověří invarianty `dev/`; **spusť ho před commitem sprintu.**

## Pravidla záznamu

- Záznam má pevnou hlavičku a sekce `Zadání`, `Výsledek`, `Eskalace`, `Rozhodnutí`. Hlavičku
  a `Výsledek` zapisují nástroje; ručně se doplňují jen `Eskalace` (ARCH) a `Rozhodnutí`.
- **Eskalace** jsou otázky, se kterými se subagent zastavil: otázka, kdo odpověděl, jak. Jejich počet
  je ukazatel kvality zadání.
- Průběžný deník se nevede: **průběh je uložený přepis subagenta**, na který odkazuje pole `Průběh`.
- Trvalé technické rozhodnutí patří do `{{ARCHITEKTURA}}`; záznam na něj jen odkáže.
- Časy jsou místní `YYYY-MM-DD HH:MM` a berou se ze systému.

## Šablona záznamu

```markdown
# Sprint NNN – krátký název

| | |
|---|---|
| **Cíl** | jedna věta |
| **Začátek** | YYYY-MM-DD HH:MM |
| **Konec** | – |
| **Délka** | – |
| **Stav** | běží |
| **Subagent** | model / úsilí |
| **Verze / commit** | nevydáno |
| **Tokeny** | – |
| **Volání nástrojů** | – |
| **Doba subagenta** | – |
| **Eskalace** | 0 |
| **Průběh** | – |

## Zadání

- [Z-NNN](zadani/Z-NNN-nazev.md)

## Výsledek

- Doplní close-sprint.ps1.

## Eskalace

- žádné

## Rozhodnutí

- žádné
```
