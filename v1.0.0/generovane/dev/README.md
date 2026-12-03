<!-- Generováno z RBAD v{{RBAD_VERZE}} ({{DATUM}}). Needituj v projektu – oprav v {{RBAD_CESTA}} a spusť install.ps1 -Update. -->

# dev/ — pracovní záznamy vývoje

Kanonická pravidla jsou v `AGENTS.md`. Tady je mapa složky, sprinty a šablona záznamu.

## Mapa

| Cesta | Účel | Kdo |
|---|---|---|
| `agent-architekt.md` | status ARCH a rozpracovaná debata | `ARCH` |
| `evidence/<druh>/<stav>/` | záznamy `REQ`, `BUG`, `GAP`, `SPEC`; stav je složka a pole Stav, přehled `INDEX.md`, pravidla `evidence/README.md` | `ARCH` |
| `zadani/` | zadání `Z-NNN`, registr, `FRONTA.md` | `ARCH` |
| `SPRINTY.md` | index sprintů | nástroje |
| `sprint-NNN-YYYY-MM-DD-nazev.md` | jediný otevřený sprint (`běží`, nebo `odevzdáno`) | nástroje; `DEV` odevzdává, `ARCH` uzavírá |
| `sprinty/` | archiv uzavřených sprintů — **při běžné práci se nečte** | nástroje, `ARCH` měří |
| `changelog/nevydano/` | úlomky změn pro příští vydání | `close-sprint.ps1` |
| `revize/` | záznamy revizí `R-NNN`, pracovní data v `revize/prace/` mimo git; pravidla `revize/README.md` | `REV`, zařazení nálezů `ARCH` |
| `.rbad.json` | manifest instalace RBAD | instalátor |

## Sprint od založení po převzetí

Stav sprintu: `běží` → `odevzdáno` → `hotovo`. Mezi odevzdáním a uzavřením běží revize a opravy
nálezů P1; pravidla revize a zařazení nálezů jsou v `revize/README.md`.

```powershell
# ARCH: založí sprint nad dávkou zadání (pořadí = pořadí práce), pak kontrola zadání a GO
.\tools\new-sprint.ps1 -Title 'Exporty a tisk' -Scope 'Z-031, Z-032, Z-034' -Model 'sonnet / medium'

# DEV (subagent): po KAŽDÉM zadání — dílčí ověření z pole Ověření, jeden commit „Z-031: název“ a zápis
.\tools\set-zadani.ps1 -Id Z-031 -Stav hotovo -Commit abc1234 `
  -Vysledek 'Export do PDF funguje z nabídky i klávesou.' -Overeni 'unit 412/412; dílčí "export" 6 OK'

# DEV (subagent): po posledním zadání plné ověření — jednou — a odevzdání
.\tools\close-sprint.ps1 -Faze odevzdani -Vysledek 'Exporty a tisk: tři zadání hotová.' -CommitOrVersion 'def5678' `
  -PlneOvereni 'plné ověření: 215 OK / 7 SKIP / 0 FAIL' -BehuPlneho 1 `
  -Zmena 'Přidáno: **Export do PDF.** Dokument jde uložit jako PDF se stejným vzhledem jako náhled.'

# ARCH: po výsledku subagenta, čísla z hlášení prostředí
.\tools\set-mereni.ps1 -Sprint 031 -Tokeny 84210 -Volani 57 -DobaMs 612000 -Eskalace 1 -Prubeh '<id běhu>'

# ARCH: revize odevzdaného sprintu; revizor běží mezi -Priprav a -Zaver (u cesty codex přes -Spust)
.\tools\new-revize.ps1 -Priprav
.\tools\new-revize.ps1 -Zaver -Revize R-004

# ARCH: nález P1 k opravě v témže sprintu — záznam BUG, opravné zadání, přidání do sprintu
.\tools\new-zaznam.ps1 -Druh bug -Nazev 'Export bez oprávnění zapíše soubor' -Zdroj 'revize R-004 N1' -Zavaznost P1
.\tools\new-sprint.ps1 -Pridat 'Z-036' -Nalez 'R-004 N1'

# ARCH: oprava neprošla reprodukcí z nálezu — zadání zpět subagentovi
.\tools\new-sprint.ps1 -Vratit 'Z-036' -Nalez 'R-004 N1' -Duvod 'Reprodukce pořád projde.'

# ARCH: všechny nálezy zařazené, P1 opravené — uzavření; sprint bez změny kódu bez revize
.\tools\close-sprint.ps1 -Faze uzavreni
.\tools\close-sprint.ps1 -Faze uzavreni -BezRevize 'Sprint jen přepsal dokumentaci v docs/.'

# ARCH: commit uzávěrky a push vývojové větve — oba příkazy vypíše close-sprint.ps1 -Faze uzavreni
git add -A -- <cesty>; git commit -m "Sprint 031: uzavřeno" -- <cesty>
git push origin {{VETEV_VYVOJ}}
```

**Commity sprintu:** po každém zadání právě jeden commit `Z-NNN: <název zadání>` (kód a testy),
procesní zápisy v `Sprint NNN: odevzdáno` (po opravách `Sprint NNN: odevzdáno (kolo k)`), oprava
regrese nebo nálezu `Z-NNN: oprava <co>` / `Z-NNN: oprava R-NNN Nk`, po uzavření `Sprint NNN: uzavřeno`
a jeden push `{{VETEV_VYVOJ}}` (AGENTS.md § *Sprint* a § *Větve*).

- `new-sprint.ps1` přijme jen rozsah `Z-NNN` (dávka do stropu; jediné zadání jen s `-Jedine`),
  vyžaduje u každého zadání pole `Ověření` a zdroj, který splní podmínku z `evidence/README.md`
  § *Schvalování*. Přepne zadání na `v práci`, zdrojové záznamy na `realizuje se` / `řeší se`, zapíše
  **Výchozí commit** a srovná registr. Odmítne, když už jeden sprint je otevřený.
- `new-sprint.ps1 -Pridat -Nalez 'R-NNN Nk'` přidá opravné zadání do odevzdaného sprintu a vrátí ho
  do `běží` (strop zadání se na opravy nevztahuje). `-Nalez` jmenuje existující nález platné revize
  tohoto sprintu; nová práce bez nálezu do sprintu nejde, patří do dalšího. `-Vratit -Duvod` vrátí
  zadání z `hotovo` do `v práci` a sprint do `běží`; má-li sprint revizi, chce i `-Nalez` (oprava
  nálezu neprošla reprodukcí). Drobnost z převzetí, která není nálezem, jde po revizi do evidence
  (`BUG`/`GAP`), nebo se pustí nová revize. Obojí zapíše do oddílu *Opravy po revizi* i s vazbou
  na nález (`-Vratit` před revizí se značkou „před revizí“); pak ARCH obnoví subagenta.
- Před zápisem nástroj hlavičky zadání a jejich zdroje přečte a ověří **znovu pod zámkem** a zapisuje
  jen z toho, co přečetl tam. Zadání musí mít aspoň jeden zdroj mimo závorky; záznam v závorce jen doplňuje.
- `set-zadani.ps1` uzavře jedno zadání uvnitř sprintu (`hotovo`, nebo `blokováno`) a zapíše řádek
  do tabulky *Průběh zadání*; podle ní naváže nový subagent po přerušeném běhu.
- `close-sprint.ps1 -Faze odevzdani` (DEV) zapíše commit, výsledek plného ověření a řádek do tabulky
  *Odevzdání*, sprint přepne na `odevzdáno` a zapíše úlomek změn; záznam **zůstává** v kořeni `dev/`.
  Při dalším odevzdání po opravách nové položky `-Zmena` připíše a stejnou podruhé nepřidá. Odmítne
  sprint, ve kterém zůstalo zadání `v práci`. `-Status přerušeno` a `-Status blokováno` uzavřou
  sprint rovnou, bez revize.
- `close-sprint.ps1 -Faze uzavreni` (ARCH) uzavře jen odevzdaný sprint s platnou revizí tohoto
  sprintu (řádek **Revize**), se všemi nálezy zařazenými a každým P1 „opraveno, reprodukce neprojde“
  nebo „zamítnuto autorem“; jinak s `-BezRevize 'důvod'`. Odevzdání po revizi bere jako opravy
  nálezů, jen když každé zadání přidané i vrácené po revizi má vazbu na nález (`-Nalez`); jinak
  chce novou revizi, která
  pokryje poslední odevzdání. Doplní konec, délku a stav `hotovo`,
  přesune záznam do `sprinty/` a srovná registr. Nic necommituje ani nepushuje: vypíše příkaz pro
  commit uzávěrky s cestami, které uzavření změnilo, a `git push origin {{VETEV_VYVOJ}}`.
- `close-sprint.ps1 -Faze odevzdani` odmítne odevzdání, když hotové zadání nemá v rozsahu sprintu
  (od Výchozího commitu) právě jeden commit `Z-NNN: …` bez slova oprava, když *Průběh zadání* nenese
  ten commit, nebo když oprava jmenuje zadání mimo sprint. `set-zadani.ps1` ověří jméno commitu hned.
- `set-mereni.ps1` zapíše měření subagenta; po obnovení subagenta přičte další běh (`-Pricist`).
- `check-dev.ps1` ověří invarianty `dev/`; **spusť ho před commitem sprintu.** Bez otevřeného sprintu
  upozorní na commity `{{VETEV_VYVOJ}}`, které nejsou na `origin`.

## Pravidla záznamu

- Záznam má pevnou hlavičku a oddíly `Zadání`, `Průběh zadání`, `Odevzdání`, `Opravy po revizi`,
  `Výsledek`, `Eskalace`, `Rozhodnutí`. Hlavičku, `Průběh zadání`, `Odevzdání`, `Opravy po revizi`
  a `Výsledek` zapisují nástroje; ručně se doplňují jen `Eskalace` (ARCH) a `Rozhodnutí`.
- Řádky hlavičky **Revize**, **Doba revize** a **Nálezy revize** zapisuje jen úspěšný
  `new-revize.ps1 -Zaver`; `close-sprint.ps1 -Faze uzavreni -BezRevize` zapíše do **Revize** důvod.
- Selže-li cesta k revizorovi, ARCH to zapíše do oddílu `Rozhodnutí` (cesta, proč, kterou vzal místo ní).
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
| **Cíl** | téma dávky, nebo seznam zadání |
| **Začátek** | YYYY-MM-DD HH:MM |
| **Výchozí commit** | HEAD při založení sprintu |
| **Konec** | – |
| **Délka** | – |
| **Stav** | běží → odevzdáno → hotovo |
| **Subagent** | model / úsilí |
| **Verze / commit** | nevydáno |
| **Tokeny** | – |
| **Volání nástrojů** | – |
| **Doba subagenta** | – |
| **Eskalace** | 0 |
| **Plné ověření** | – |
| **Běhy plného ověření** | 0 |
| **Revize** | R-NNN, odevzdání N, revidovaný commit — zapisuje jen úspěšný new-revize.ps1 -Zaver; nebo „bez revize — důvod“ |
| **Doba revize** | minuty (cesta) |
| **Nálezy revize** | N (P1: x, P2: y, P3: z) |
| **Průběh** | – |

## Zadání

- [Z-NNN](zadani/Z-NNN-nazev.md)

## Průběh zadání

| Zadání | Stav | Commit | Dílčí ověření |
|---|---|---|---|
| Z-NNN | v práci | – | – |

## Odevzdání

| # | Čas | Commit | Plné ověření |
|---|---|---|---|
| 1 | YYYY-MM-DD HH:MM | HEAD při odevzdání | výsledek plného ověření |

## Opravy po revizi

- žádné

## Výsledek

- Doplní close-sprint.ps1.

## Eskalace

- žádné

## Rozhodnutí

- žádné
```
