# Zadání: `AGENTS.md` jako mapa s rozpočtem

| | |
|---|---|
| **Pro** | session RBAD (rozpracovaná verze `v1.0.0/`) |
| **Zdroj** | [napady-z-harness-engineeringu.md](napady-z-harness-engineeringu.md) bod 3; podnět autora 2026-10-07 |
| **Rozhodl** | autor (rozsah); co kam přesunout je technické rozhodnutí session RBAD v mezích níž |
| **Revize** | 1 |
| **Závislost** | nezávislé na zadání *invarianty kódu*; dělá-li se obojí, tohle jde **druhé** (ať se nový text píše už do zkráceného souboru) |

## Cíl

Generovaný `AGENTS.md` je **mapa, ne příručka**: do 100 řádků generované části říká, kdo je kdo,
kde je pravda, jak proteče jeden kus práce a kam jít pro zbytek. Podrobná pravidla žijí tam, kde
je čte ten, kdo je potřebuje, a **každé pravidlo je na jednom místě**.

## Proč

OpenAI se spálilo o monolitický `AGENTS.md` a skončilo na zhruba stovce řádků; delší soubor
spotřebovává kontext, zhoršuje rozlišení podstatného a zastarává. Symbolon 0.14.3 má 449 řádků,
`v1.0.0/generovane/AGENTS.md` dnes 271, a každá session i každý subagent ho čte celý při každém
startu. Cyklus sprintu a eskalace jsou dnes v `AGENTS.md` § *Sprint* **i** v `rbad-dev.md`
§ *Jak pracuješ* s mírně jinou formulací („unit testy + dílčí ověření“ proti „build → test → dílčí
ověření“), což je recept na drift. Autorův `KONCEPT-2` pro `repo-initiate` v2 má stejný cíl
(~100 řádků, test „způsobilo by odstranění řádku chybu agenta?“); RBAD by ho měl splňovat sám.

## Konkrétní hodnoty

### 1. Rozpočet

- Generovaná část `AGENTS.md` (od začátku po značku `RBAD:PROJEKTOVA-CAST`): **nejvýš 100 řádků**
  po dosazení zástupných symbolů, počítáno bez prázdných řádků a bez úvodního HTML komentáře.
- Lint RBAD (`tests/test-texty.ps1`) to měří a nad 100 řádků **selže**; nad 80 varuje.
- Projektová část se nepočítá (patří projektu).

### 2. Co v `AGENTS.md` zůstává

V tomhle pořadí, každá sekce jen to nejnutnější:

1. nadpis, popis projektu, stack (jako dnes),
2. **Jak se tu vyvíjí**: tabulka rolí (4 řádky) a věta „ARCH je mozek, DEV jsou svaly“,
3. **Zdroje pravdy**: tabulka co / kde / vlastní (jako dnes, je to mapa),
4. **Jeden průběh**: deset očíslovaných řádků, každý krok jedna věta; bez vysvětlování proč,
5. **Režim záznamu** – dvě věty (kód se nemění bez „pusť sprint“; `bug:` se jen zapíše),
6. **Vlastnictví souborů**: tabulka (9 řádků) a dvě věty o žádosti; strojová podoba je hook,
7. **Větve** – tři odrážky,
8. **Stavba a ověřování** – čtyři příkazy,
9. **Kde hledat** – nová tabulka téma → soubor, viz sekce 4,
10. věta o procesních souborech („generované z RBAD, nikdo do nich nepíše, oprava v RBAD“)
    a věta o `CLAUDE.md`.

### 3. Co se přesouvá a kam

| Dnes v `AGENTS.md` | Kdo to čte | Nové jediné místo |
|---|---|---|
| § *Zadání* (železné pravidlo, kontrola před GO, pole Ověření, kam subagent kouká) | ARCH při psaní zadání, DEV při práci | `dev/zadani/README.md` (už tam většina je; `AGENTS.md` nechá jednu větu „zadání je sebestačné, pravidla v `dev/zadani/README.md`“) |
| § *Sprint* (dávka, ověřování 1–5, eskalace, vrácení, jeden subagent) | DEV, ARCH při GO a převzetí | `dev/README.md` § *Sprint* (pravidla) a `rbad-dev.md` (cyklus, jak ho subagent provádí). `rbad-dev.md` je kanonický pro kroky subagenta; `dev/README.md` na něj odkazuje, neopisuje |
| § *Kontext ARCH* | jen ARCH | hlavička `dev/agent-architekt.md` (seed) – čte ji ARCH při každém startu, nikdo jiný ji nepotřebuje |
| § *Společný strom a git index* | kdo commituje | `dev/README.md` § *Commit a git index*; v `AGENTS.md` zůstane jen řádek „nikdy `git add -A`; commituj jen své cesty; hook hlídá“ |
| § *Deterministickou práci dělá skript* + tabulka nástrojů | ARCH, DEV | `dev/README.md` (tabulka tam už je; nechat jednu, odstranit duplicitu) |
| § *Subagenti* (jak ARCH spouští subagenta, kdy revize) | ARCH | `dev/README.md` § *Subagenti* a `dev/revize/README.md` (kdy revize už tam je) |
| § *CHANGELOG a vydání* | DEV při uzavření, ARCH při vydání | `dev/README.md` § *Vydání* |

Pravidlo přesunu: **text se přesouvá, ne kopíruje.** Po přesunu `grep` na charakteristickou větu
(např. „plné ověření jednou na konci“) najde právě jeden soubor v `generovane/` a `seed/`.

### 4. Nová sekce *Kde hledat*

Tabulka v `AGENTS.md`, generovaná, s větou „otevři jen tehdy, když se tě to týká“:

| Když potřebuješ | Otevři |
|---|---|
| napsat nebo zkontrolovat zadání | `dev/zadani/README.md` |
| založit, vést nebo uzavřít sprint; commit; vydání | `dev/README.md` |
| provést sprint jako subagent | `.claude/agents/rbad-dev.md` |
| revizi | `dev/revize/README.md` |
| stav ARCH po vyčištění kontextu | `dev/agent-architekt.md` |
| co se staví a proč | `{{KONCEPT}}` |
| jak je to postavené, invarianty | `{{ARCHITEKTURA}}` |
| výklad celého procesu pro lidi | `{{RBAD_CESTA}}/docs/jak-to-funguje.md` |

### 5. Test každého řádku

Před zápisem projít generovanou část větu po větě s otázkou: **„Způsobilo by odstranění téhle
věty chybu agenta?“** Věta, která vysvětluje *proč*, odpověď „ne“ → jde do `jak-to-funguje.md`
(je-li tam už, jen se smaže). Věta, která říká *co* a bez níž agent udělá chybu → zůstává, nebo
jde do souboru podle sekce 3.

### 6. Dokumentace a testy

- `docs/jak-to-funguje.md`: krátký odstavec *Proč je AGENTS.md krátký a kde je zbytek*; sem se
  přesunou vysvětlující odstavce vyřazené testem v sekci 5, pokud tam ještě nejsou.
- `tests/test-texty.ps1`: měření rozpočtu (sekce 1); kontrola, že každý soubor z tabulky
  *Kde hledat* v generované sadě existuje; kontrola jedinečnosti pěti charakteristických vět
  (seznam vět vybere session RBAD, každá z jiné přesunuté sekce) napříč `generovane/` a `seed/`.
- `tests/test-instalace.ps1`: `-Update` nad projektem s vyplněnou projektovou částí ji zachová
  (už se testuje; ověřit, že nová podoba značku nemění).
- `CHANGELOG.md` § Nevydáno, *Změněno*, s oddílem **Migrace**: projekty na 1.0.0 dostanou nový
  `AGENTS.md` při `-Update`; přesunuté sekce jsou v generovaných souborech, takže projekt nic
  ručně nepřenáší. Uvést to výslovně.

## Podklady

- `v1.0.0/generovane/AGENTS.md` (271 řádků) – výchozí stav, sekce podle sekce 3.
- `v1.0.0/generovane/.claude/agents/rbad-dev.md` § *Jak pracuješ* – dnešní duplicita cyklu.
- `v1.0.0/generovane/dev/README.md`, `dev/zadani/README.md`, `dev/revize/README.md` – cíle přesunu.
- `v1.0.0/seed/dev/agent-architekt.md` – cíl pro *Kontext ARCH*.
- `tests/test-texty.ps1` – kam přidat měření.
- Srovnání: `C:\MyWork\_project\symbolon\AGENTS.md` (449 řádků, 0.14.3) jako doklad, jak soubor roste.

## Hotovo, když

- [ ] Generovaná část `AGENTS.md` má po dosazení nejvýš 100 neprázdných řádků a lint to měří.
- [ ] Sekce *Kde hledat* existuje a všechny její cíle v generované sadě existují.
- [ ] Každá přesunutá věta je právě na jednom místě (test jedinečnosti pěti vět zelený).
- [ ] `rbad-dev.md` je jediný kanonický popis kroků subagenta; `dev/README.md` na něj odkazuje.
- [ ] Žádné pravidlo nezmizelo: seznam sekcí z 271řádkové verze proti nové sadě souborů,
      každá sekce má v CHANGELOGu uvedeno, kam šla.
- [ ] Celá sada RBAD zelená (kromě známého selhání souběhu A01).

## Mimo rozsah

- Změna obsahu pravidel (co se mění, je jen umístění a délka). Najde-li se při přesunu rozpor
  mezi dvěma formulacemi téhož pravidla, platí `AGENTS.md`; rozpor se zapíše do CHANGELOGu.
- Projektová část za značkou a `AGENTS.md` samotného RBAD repa.
- `repo-initiate` prompt na H: (vlastní rozpočet řeší `KONCEPT-2`).
- Migrace Symbolonu na 1.0.0.
