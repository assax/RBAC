# Zadání: subagent ve vlastním worktree

| | |
|---|---|
| **Pro** | session RBAD (rozpracovaná verze `v1.0.0/`) |
| **Zdroj** | [napady-z-harness-engineeringu.md](napady-z-harness-engineeringu.md) bod 1; rozhovor s autorem 2026-10-08 |
| **Rozhodl** | autor (izolace ano, pro DEV i REV); technické detaily session RBAD v mezích níž |
| **Revize** | 1 |
| **Pořadí** | **první** ze čtyř zadání (invarianty kódu, `AGENTS.md` jako mapa, revize údržba): mění, jak se ostatní ověřují |

## Cíl

Subagenti `rbad-dev` a `rbad-rev` pracují v **izolovaném git worktree** na vlastní větvi, ne
v pracovním stromu ARCH. DEV commituje do větve sprintu, ARCH ji po převzetí sloučí do větve
vývoje; REV worktree po zápisu záznamu zahodí. Pravidla o sdíleném stromu se zúží na to, co
zbývá: proč merge nikdy nekonfliktuje.

## Proč

ARCH a subagent dnes zapisují současně do jednoho stromu. Kvůli tomu existuje tabulka vlastnictví,
zákaz `git add -A`, pre-commit hook, zámek `dev/.rbad.lock`, pravidlo „při vydání se zastavují
zápisy“ a test souběhu A01, který selhává ve čtyřech bězích ze čtyř (z osmi souběžných zápisů
vznikne pět až sedm). Revize R-001 v Symbolonu běžela nad živým stromem: sdílený `out/` se
přegeneroval uprostřed e2e a sada neměla jeden vstup. Hook chytí cizí soubor až v commitu,
necommitnutý zápis nikdy.

OpenAI dává každému běhu vlastní worktree s vlastní instancí aplikace a celou tuhle třídu
problémů nemá. Harness Claude Code to umí: Agent tool má `isolation: "worktree"` (worktree
vznikne pod `.claude/worktrees/`, nezměněný se po skončení sám uklidí).

## Konkrétní hodnoty

### 1. Větve a worktree

- Větev sprintu: `sprint/NNN` z aktuální hlavy větve vývoje (`{{VETEV_VYVOJ}}`). Zakládá ji
  `new-sprint.ps1` (nový krok), nikoli subagent.
- Worktree DEV: ARCH spouští subagenta s `isolation: "worktree"`; worktree musí být na větvi
  `sprint/NNN`. Protože harness zakládá worktree na vlastní větvi s vlastním jménem, `new-sprint.ps1`
  vypíše přesný pokyn pro prompt subagenta: první příkaz subagenta je
  `git switch sprint/NNN` (větev už existuje) – nebo, umí-li to harness, ARCH worktree založí sám
  `git worktree add .claude/worktrees/sprint-NNN sprint/NNN` a subagenta spustí s `cwd` do něj.
  Session RBAD vybere variantu, která v Claude Code skutečně funguje, a **ověří ji zkušebním
  během**; obě možnosti popsat v `dev/README.md`, platí ta ověřená.
- Worktree REV: vždy `isolation: "worktree"`, větev `rev/NNN`; po zápisu záznamu commit jen
  záznamu, ARCH ho cherry-pickne do větve vývoje (`dev/revize/` je jediný soubor, který REV
  mění) a worktree zahodí.
- Parametr instalátoru `-Izolace worktree|strom`, výchozí `worktree`. `strom` zachová dnešní
  chování pro projekt, který worktree nemůže (neplatí pro REV: ten je vždy ve worktree).
- Parametr `-WorktreeInit <příkaz>`: příkaz, který subagent pustí v novém worktree před prací
  (např. příprava závislostí). Prázdný = nic. Propíše se do `rbad-dev.md` a `AGENTS.md`
  § *Stavba a ověřování*.

### 2. Co dělá DEV ve worktree

- Cyklus zadání beze změny, jen: commituje **do větve sprintu**, bez `-- <cesty>` omezení
  (ve worktree je sám; `git add -A` zůstává zakázané z jiného důvodu: aby nepřibalil výstupy
  buildu, to řeší `.gitignore`).
- `set-zadani.ps1` a `close-sprint.ps1` zapisují do záznamu sprintu a do zadání **ve worktree**;
  commitují se spolu s kódem do větve sprintu.
- Závěrečná zpráva navíc obsahuje: větev, poslední commit, cestu worktree.

### 3. Co dělá ARCH

- **Viditelnost průběhu:** tabulku *Průběh zadání* čte ARCH **z cesty worktree**
  (`<worktree>/dev/sprint-NNN-*.md`), ne z hlavního stromu. `new-sprint.ps1` cestu vypíše a zapíše
  do záznamu sprintu v hlavním stromu (pole *Worktree*). Pravidlo do `dev/README.md`: „sprint běží
  jinde; co vidíš v hlavním stromu, je stav při GO“.
- **Převzetí = sloučení:** po závěrečné zprávě ARCH ověří zadání proti „Hotovo, když“ (čte
  worktree), zapíše měření, a pak `tools/merge-sprint.ps1 -Sprint NNN`:
  1. `git merge --no-ff sprint/NNN` do větve vývoje (ne fast-forward: ARCH mezitím commituje
     zadání, koncept, status, takže FF obvykle nejde),
  2. při konfliktu merge **přeruší** (`git merge --abort`), nic nezapíše a vypíše seznam
     konfliktních souborů s větou „konflikt znamená, že ARCH a DEV sáhli na týž soubor; viz
     tabulka vlastnictví“ – to je ten jediný případ, kdy vlastnictví dál platí,
  3. po úspěchu spustí `check-dev.ps1` nad hlavním stromem, smaže worktree
     (`git worktree remove`) a větev `sprint/NNN` ponechá (historie; mazání větví je mimo rozsah),
  4. nic nepushuje.
- **Vrácení** (zadání neprošlo): ARCH worktree nemaže; obnoví subagenta ve stejném worktree
  (`SendMessage`), merge až po opravě. Větší vada: merge toho, co prošlo (po zadáních, jak
  1.0.0 slibuje) – tohle zadání to **nedělá**, vrací se celý sprint; po zadáních je samostatná
  položka.

### 4. Co se z pravidel zúží

V `AGENTS.md` (nebo po zkrácení v `dev/README.md`):

- § *Společný strom a git index* se **nahradí** odstavcem *Worktree a sloučení*: tři věty (DEV
  pracuje ve worktree na větvi sprintu; ARCH slučuje `merge-sprint.ps1`; konflikt = porušené
  vlastnictví, řeší se vrácením, ne ručním mergem).
- Tabulka vlastnictví zůstává, ale s novou úvodní větou: „Vlastnictví není pravidlo pro zápis
  (každý je ve svém stromu), ale **záruka, že sloučení nekonfliktuje**.“
- Zákaz `git add -A`, hook `check-vlastnictvi` a zámek `dev/.rbad.lock` zůstávají pro režim
  `strom`; v režimu `worktree` hook ARCH dál hlídá jeho vlastní commity (nic to nestojí),
  zámek se nepoužívá (jediný zapisovatel), test souběhu A01 se v režimu `worktree` označí
  jako netýká se (ne smaže: režim `strom` zůstává).
- „Při vydání se zastavují zápisy“ zůstává (přepnutí větve mění hlavní strom), ale týká se
  jen ARCH; běžící sprint ve worktree vydání nevidí.

### 5. Projektová cena (Symbolon jako vzor do dokumentace)

Do `docs/jak-to-funguje.md` a do `ARCHITEKTURA.md` seedu (sekce *Worktree*) ukázka, co projekt
typu Symbolon potřebuje v `-WorktreeInit`:

- `node_modules`: junction na hlavní strom (`New-Item -ItemType Junction node_modules ..\..\node_modules`),
  balíčky se při sprintu nemění; změna `package.json` ve sprintu = eskalace,
- `out/` a `dist/` vlastní ve worktree (jsou v `.gitignore`, vzniknou buildem),
- přibalené zdroje (`resources/jre`, `resources/plantuml`, `sqlcheck`) jsou sledované gitem,
  nebo se junctionují stejně jako `node_modules`,
- e2e profil mimo worktree v `%TEMP%` (už tak je).

Změřit a zapsat do `MERENI.md`: čas `-WorktreeInit` a první `npm run build` ve worktree Symbolonu.

### 6. Změny v RBAD

- `v1.0.0/install.ps1`: parametry `-Izolace`, `-WorktreeInit`; propis do manifestu a šablon.
- `v1.0.0/generovane/tools/new-sprint.ps1`: založí větev `sprint/NNN`, zapíše pole *Worktree*
  a *Větev* do záznamu, vypíše pokyn pro prompt subagenta; v režimu `strom` beze změny.
- Nový `v1.0.0/generovane/tools/merge-sprint.ps1` (sekce 3).
- `rbad-dev.md`: první kroky (ověř větev, `-WorktreeInit`), commit do větve sprintu, závěrečná
  zpráva s větví a cestou.
- `rbad-rev.md`: vždy worktree; commit jen záznamu; ARCH cherry-pick.
- `AGENTS.md`, `dev/README.md`, `dev/revize/README.md`: sekce 4.
- `check-dev.ps1`: otevřený sprint v režimu `worktree` musí mít pole *Worktree* a *Větev*;
  existence worktree se ověří `git worktree list`.
- `docs/jak-to-funguje.md`, `docs/prubeh-vyvoje.puml` (nový krok *sloučení*), `README.md`
  (parametry), `CHANGELOG.md` § Nevydáno s oddílem **Migrace** (projekt zvolí režim při `-Update`;
  výchozí `worktree`; běžící sprint se před migrací uzavře).
- Testy, nová sada `tests/test-worktree.ps1` nad dočasným git repem:
  1. `new-sprint` založí větev a zapíše pole; `check-dev` to vyžaduje,
  2. commit ve worktree do větve sprintu a `merge-sprint` ho sloučí `--no-ff`; záznam sprintu
     a zadání jsou po sloučení v hlavním stromu ve stavu z worktree,
  3. konflikt (ARCH i DEV změní týž soubor) → `merge-sprint` přeruší, strom čistý, výpis souborů,
  4. ARCH commituje mezitím do větve vývoje jiný soubor → merge projde,
  5. `merge-sprint` odmítne sprint, jehož záznam ve worktree není `hotovo`,
  6. režim `strom`: `new-sprint` větev nezakládá a `merge-sprint` odmítne běžet,
  7. REV: commit jen `dev/revize/*` ve větvi `rev/NNN` a cherry-pick do větve vývoje,
  8. `-WorktreeInit` se zapíše do `rbad-dev.md` a prázdný se vynechá.
- **Zkušební běh v Claude Code** (sekce 1 to vyžaduje): jeden skutečný sprint se dvěma zadáními
  nad klonem Symbolonu se subagentem ve worktree; výsledek (varianta spuštění, která fungovala,
  časy z `-WorktreeInit`) do CHANGELOGu a `MERENI.md`.

## Podklady

- `v1.0.0/generovane/tools/new-sprint.ps1`, `close-sprint.ps1`, `set-zadani.ps1`, `check-dev.ps1`.
- `v1.0.0/generovane/.claude/agents/rbad-dev.md`, `rbad-rev.md`.
- `v1.0.0/generovane/AGENTS.md` § *Společný strom a git index*, § *Vlastnictví souborů*.
- `tests/test-role-soubeh.ps1` – co se v režimu `worktree` označí jako netýká se.
- `REQUESTS.md` 2026-10-05 (R-001 nad živým stromem) a BACKLOG 41 § *Paralelní workeři*
  (poznámka o `node_modules` a `out/` ve worktree Symbolonu).
- Dokumentace Agent tool v Claude Code: `isolation: "worktree"` a `SendMessage` pro obnovení
  subagenta; ověřit chování větve a `cwd` zkušebním během, ne z paměti.

## Hotovo, když

- [ ] `new-sprint.ps1` zakládá větev sprintu a zapisuje *Worktree* / *Větev*; `merge-sprint.ps1`
      slučuje `--no-ff`, při konfliktu nic nezapíše.
- [ ] Osm scénářů `tests/test-worktree.ps1` zelených; celá sada RBAD zelená (A01 v režimu
      `worktree` označeno jako netýká se, v režimu `strom` dál evidováno jako známé selhání).
- [ ] Zkušební sprint nad klonem Symbolonu proběhl ve worktree, sloučen `merge-sprint.ps1`,
      varianta spuštění a časy zapsané.
- [ ] `AGENTS.md` / `dev/README.md` mají místo *Společný strom a git index* odstavec *Worktree
      a sloučení*; tabulka vlastnictví má novou úvodní větu.
- [ ] REV běží ve worktree a jeho záznam se do větve vývoje dostane cherry-pickem.
- [ ] `jak-to-funguje.md`, `prubeh-vyvoje.puml`, `README.md`, `CHANGELOG.md` (s Migrací) aktualizované.

## Mimo rozsah

- Paralelní subagenti (víc sprintů najednou) a integrační vlastník.
- Sloučení po zadáních při částečně neúspěšném sprintu (teď se vrací celý sprint).
- Mazání větví `sprint/NNN` a `rev/NNN`.
- Oprava zámku pro režim `strom` (A01) – samostatná položka, nebo ponechat jako známé omezení
  režimu `strom`.
- Migrace Symbolonu na 1.0.0 a jeho konkrétní `-WorktreeInit` – udělá ARCH Symbolonu po migraci
  podle ukázky ze sekce 5.
