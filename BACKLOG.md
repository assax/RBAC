# Změny a připomínky k zapracování

Plánované změny RBAD. Každý požadavek, nález nebo návrh se sem nejdřív zapíše a rozebere;
**kód se nemění**, dokud autor neřekne „pusť sprint“ / „zapracuj změny“.

Otázky na autora mají stálé číslo „změna.otázka“ (např. 26.3) — nepřečíslovávají se ani nemažou.
Hotová změna se odsud nemaže, jen dostane stav `hotovo` a odkaz do [CHANGELOG.md](CHANGELOG.md).

| # | Zadáno | Shrnutí | Stav |
|---|---|---|---|
| 1 | 2026-09-21 | **F01/P1** Čistá instalace vytvoří jen první soubor konceptu — test obsazenosti je uvnitř smyčky seedu | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 2 | 2026-09-21 | **F02/P1** Aktualizace není transakční; po chybě zůstane projekt mezi starým manifestem a novými soubory a blokuje vlastní opakování | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 3 | 2026-09-21 | **F03/P1** `Assert-InsideTarget` je jen lexikální, propustí zápis přes adresářový junction mimo cíl | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 4 | 2026-09-21 | **F04/P2** `claim-role -Release` neověřuje držitele; identita session není stabilní | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 5 | 2026-09-21 | **F05/P2** `check-dev` přijme duplicitní ID tasků a rozpor mezi stavem v souboru a v registru | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 6 | 2026-09-21 | **F06/P2** Koncept jako jediný soubor a vlastní `-Architektura` nejsou dotažené — `new-citace` a odkazy míří na neexistující cesty | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 7 | 2026-09-21 | **F07/P2** Pravidla vlastnictví mají navzájem neslučitelné výjimky; chybí jedna tabulka s předností konkrétní cesty | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 8 | 2026-09-21 | **F08/P2** Seed nese procesní pravidla, která `-Update` nikdy neaktualizuje → drift mezi projekty (viz 23) | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 9 | 2026-09-21 | **F09/P3** Kopírovatelné příkazy mají rozžrané escape sekvence; chybí lint na řídicí znaky | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 10 | 2026-09-21 | **A01** Sdílený pracovní strom nemá serializaci procesních zápisů (citace, sprinty, role) | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 11 | 2026-09-21 | **A02** Vlastnictví souborů neřeší společný git index a přepínání větví | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 12 | 2026-09-21 | **A03** Stavový model nepokrývá blokaci, převzetí proti kritériím a změnu zadání za běhu | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 13 | 2026-09-21 | **A04** Jeden výsledek má víc ručně udržovaných kopií stavu; chybí kanonický zdroj | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 14 | 2026-09-21 | **A05** Migrace existujícího projektu nemá kontrakt; `-Force` není migrační strategie (viz 23) | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 15 | 2026-09-21 | **A06** Některé zásady jsou příliš absolutní pro obecný framework (~99 %, zákaz čtení konceptu, SemVer 0.x, čeština) | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 16 | 2026-09-21 | **Pre-commit hook na vlastnictví souborů** — „jeden soubor = jeden zapisovatel“ dnes drží jen paměť modelu | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 17 | 2026-09-21 | **Kontrola, že položka `BACKLOG.md` nezůstala `čeká`, když ji uzavřený sprint hlásí hotovou** — vyžaduje spolehlivé párování sprintu s položkou | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 18 | 2026-09-21 | **Regresní sada** — v repu nebyla žádná automatická kontrola | hotovo — pět sad, 44 scénářů |
| 19 | 2026-09-21 | **`{{RBAD_CESTA}}` na kořen repa + řízená migrace podle verze v manifestu** | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 20 | 2026-09-21 | **Přejmenovat `CHANGES.md` na `BACKLOG.md` v kořeni i v seedu** — viz rozbor níž | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.12.0 |
| 21 | 2026-09-21 | **`BACKLOG.md` → `MERENI.md`** — soubor držel jen naměřená data, název lákal zapisovat tam plány | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 22 | 2026-09-21 | **Skripty neprojdou parserem ve Windows PowerShell 5.1** — chybí BOM, diakritika se čte jako ANSI ([REQUESTS.md](REQUESTS.md)) | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 39 | 2026-09-23 | **RBAD 1.0.0 podle `docs/new-dev-proces-v2.puml`** — zásadní koncepční změna: ARCH jediná stálá session, DEV a REV subagenti, požadavky, chyby a citace jako složky malých souborů. Zastřešuje 36 a 38 | hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno |
| 38 | 2026-09-23 | **Požadavky jako složka, stav = podsložka** — `BACKLOG.md` v symbolonu má 375 KB (≈ 100 tis. tokenů), čte se celý kvůli jedné položce. Místo souboru `dev/pozadavky/<stav>/P-NNN-*.md`, generovaný index; `CHANGELOG.md` se jen zapisuje skriptem, nečte. Odpověď na 36.19 | hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno |
| 37 | 2026-09-23 | **Session držitele role nejde spolehlivě oslovit** — jméno „Symbolon DEV“ má víc session (živá + staré Remote Control), `[ref]` živé se mění po restartu; status role neuvádí adresu ([REQUESTS.md](REQUESTS.md), ARCH symbolonu) | zavřeno — v novém modelu stálá DEV session není (36, souhrn) |
| 36 | 2026-09-23 | **Rozcestí podnětu a schválení zadání bez pravidla** — není určeno, kdy jde podnět přes rozbor v `BACKLOG.md` a kdy rovnou do `Z-NNN`, co autor schvaluje, a sebestačnost zadání nikdo nekontroluje. **36.1 rozhodnuto: vždy zadání**; model úplný, návrh procesu k revizi | hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno |
| 35 | 2026-09-23 | **Průběh sprintu se nedá zpětně zjistit** — deník je záměrně zakázaný a náhrada „průběh je v gitu“ nefunguje: práce bývá jeden commit a v okně sprintu jsou cizí commity ze sdíleného stromu | hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno |
| 34 | 2026-09-23 | **Spotřeba tokenů se nezaznamenává** — v symbolonu naposledy sprint 013 (18. 9.), od 014 prázdné; pole je nepovinné a ptá se na odhad při založení, ne na skutečnost při uzavření. Na poli stojí `MERENI.md` | hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno |
| 33 | 2026-09-23 | **Po zahájení sprintu se rozchází stav zadání a registr** — v symbolonu dvakrát po sobě (Z-011, Z-012): task přejde na `v práci`, registr zůstane `čeká` a `check-dev` hlásí chybu; `new-sprint.ps1` registr nesrovná a v cyklu DEV není krok se `sync-zadani` | hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno |
| 32 | 2026-09-23 | **Hook na vlastnictví padá a při dvou rolích nic nekontroluje** — `check-vlastnictvi.ps1` přiřadí `$null` do `[ValidateSet]` parametru; hlavně ale neumí zjistit, která session commituje ([REQUESTS.md](REQUESTS.md), ARCH symbolonu) | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.14.3 |
| 31 | 2026-09-23 | **Instalátor nepozná zastaralou hlavičku RBAD od ruční úpravy** — hlavička `dev/zadani/README.md` v symbolonu se vrátila na šablonu z 0.10.1 (otisk přesně sedí na starý manifest), a `-Update` ji přesto odmítl jako ruční změnu; pomohl jen `-Force` | rozhodnuto — otisky všech vydaných šablon |
| 30 | 2026-09-23 | **`dev/.rbad.lock` zůstává v projektu** — zámek z 0.13.0 se otevře s `OpenOrCreate` a nikdy nesmaže; v symbolonu se objevil jako necommitnutý soubor | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.14.2 |
| 29 | 2026-09-23 | **`sync-zadani.ps1` maže značku projektové části** — přepisuje registr od `## Seznam`, značka je pod ním; příští `-Update` pak soubor odmítne jako ručně změněný. **Symbolon už je zasažený** (commit `b656a3f`) | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.14.2 |
| 28 | 2026-09-23 | **Zkušební migrace symbolonu 0.10.1 → 0.14.0 našla čtyři chyby** — otisk citlivý na CRLF, evidence citací odvozená mimo existující soubor, `check-dev` nerozumí registru v oddílech, `new-citace -WhatIf` hlásí zápis | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.14.1 |
| 27 | 2026-09-22 | **Nahrazení souboru selhávalo, když ho krátce držel jiný proces** — projevovalo se jako flaky test; nalezeno během celé sady | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 26 | 2026-09-22 | **Test souběhu jednou selhal a nešel reprodukovat** — `test-role-soubeh.ps1` v jednom běhu celé sady spadl, samostatně i v dalších pěti bězích prošel; příčina neznámá | čeká — sledovat |
| 25 | 2026-09-22 | **Projekt nedostával `.gitattributes`** — git na Windows převáděl zapsané LF na CRLF; nalezeno testem souběhu | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 24 | 2026-09-21 | **Pořadí klíčů v manifestu nebylo stabilní** — `-Update` beze změn mohl vyrobit jiný soubor; nalezeno regresní sadou | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 23 | 2026-09-21 | **Kontrakt migrace mezi verzemi** — zastřešuje 8 a 14; rozbor, co je deterministické a co potřebuje člověka | odloženo do vybudování nové struktury (38) |

---

## 39 — RBAD 1.0.0 podle návrhu procesu v2

**Zadáno:** 2026-09-23 (autor). **Stav:** hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno.

*„A pak chci vybudovat zcela novou verzi podle konceptu new-dev-proces-v2.puml do verze v1.0.0.
Nejde ani tak o rozbíjení, ale o dost zásadní koncepční změnu.“* Prázdnou složku pro novou verzi
založil autor (`v0.15.0`); přejmenuje se na `v1.0.0`.

**Rozsah** — zapracovat 36 a 38 celé:

1. `AGENTS.md` nově: ARCH jediná stálá session, DEV a REV subagenti, proces v2, sprint = jeden
   cíl, kontrola zadání před GO, eskalace, „zapiš → zkontroluj kontext“, princip malých souborů.
2. Definice subagentů `.claude/agents/rbad-dev.md` a `rbad-rev.md` (model, effort, nástroje,
   pravidla role).
3. Struktura: `dev/pozadavky/<stav>/P-NNN`, `dev/chyby/<stav>/B-NNN`, indexy,
   `concept/citace/C-NNN`, `dev/changelog/nevydano/`; status ARCH se sekcí *Rozpracovaná debata*;
   status DEV zaniká.
4. Nástroje: `new-pozadavek`, `set-stav`, `new-citace` (složka), `new-sprint` (pole `Cíl:`,
   jen Z-NNN, spustí `sync-zadani`), `close-sprint` (úlomek změn, měření, odkaz na průběh
   subagenta), nový skript pro vydání (složí `CHANGELOG.md`), `check-dev` a
   `check-vlastnictvi` pro novou strukturu.
5. `install.ps1`: migrace 0.14.x → 1.0.0 — rozseká `BACKLOG.md`, `BUGS.md` a citace na soubory
   se zachovanými čísly, odstraní zaniklé soubory; tím se otevírá 23.1 a 23.2 (`schema`, řetěz).
6. Testy: úprava sad + migrace na vzorku ve tvaru symbolonu.
7. Dokumentace: `docs/jak-to-funguje.md` pro 1.0.0, `prubeh-vyvoje.puml` nahradí návrh v2.

**Postup:** kopie `v0.14.3` → `v1.0.0` samostatným commitem (instalační jádro — transakce,
manifest, zámek, ochrana junction — zůstává a je otestované), pak obsahové commity po celcích.
Ověření: migrace symbolonu ve větvi.

**Otázky:**
- **39.1 — `claim-role` a držení rolí?** Doporučení: zrušit. Stálá session je jen ARCH, subagenty
  spouští on; token a historie převzetí nemají co chránit.
- **39.2 — REV jako subagent?** Doporučení: ano, stejným mechanismem, s **jiným modelem** než
  ARCH (pravidlo „jiný model, čerstvá session“ splní subagent sám).
- **39.3 — Model a effort subagentů napevno, nebo volitelně při instalaci?** Doporučení: zástupné
  symboly s výchozí hodnotou (DEV `sonnet`, effort `medium`), změnitelné parametrem instalátoru.

**Rozhodnutí autora 2026-09-23:** *„Souhlasím, go sprint.“* — 39.1 ano (zrušit), 39.2 ano,
39.3 ano (výchozí hodnoty, parametr instalátoru).

**Výsledek sprintu 2026-09-23:** `v1.0.0/` postavena kopií 0.14.3 a přepracována po celcích
(nástroje, pravidla a šablony, instalátor s migrací, testy, dokumentace). Regresní sada:
instalátor 28, konzistence 23, souběh a hook 11 scénářů, parser a lint — vše zelené. Migrace
ověřena na klonu symbolonu (94 požadavků, 19 chyb, 18 citací, `check-dev -Strict` čistý,
opakovaný `-Update` nic nemění).

Zjištěno při stavbě a ověření:
- Výsledek subagenta hlásí tokeny, počet volání a dobu (ověřeno na subagentovi, který zjišťoval
  dokumentaci: 50 322 tokenů, 12 volání, 110 s). Klíč `effort` v definici subagenta
  **dokumentovaný není**; v šabloně zůstává a ověří se zkušebním sprintem.
- Zbývá ověřit ve zkušebním sprintu: že subagent zastaví a nevymýšlí, a zda číslo tokenů zahrnuje
  i běhy po obnovení.
- Mimo rozsah zůstal BACKLOG 31 (otisky všech vydaných šablon).

---

## 38 — požadavky jako složka, stav = podsložka

**Zadáno:** 2026-09-23 (autor, při odpovědi na 36.19). **Stav:** rozhodnuto, čeká na zapracování.

*„36.19: oba stavy jsou možné, ODLOŽENO i ZAMÍTNUTO. Ale nechci tahat obří backlog — má 366 KB
a to není dobré. Co převést backlog na adresář v dev a tam složky jako zamítnuto, odloženo,
realizováno, rozpracováno — tedy status požadavku udělá složka, ne stav uvnitř, a nad tím jen
index a readme. A CHANGELOG.md je jen snapshot toho, co bylo v minulé verzi, zapisuje se do něj
průběžně, ale nečte. Když zápis bude rutina, ocitne se v kontextu jen jednou, a to subagenta.“*

**Změřeno:** symbolon `BACKLOG.md` 374 896 B, 5 216 řádků, 95 položek (≈ 100 tis. tokenů);
`CHANGELOG.md` 131 580 B; `BUGS.md` 38 765 B. RBAD `BACKLOG.md` 50 566 B. Kdo chce jednu položku,
dnes načte všechny.

**36.19 → rozhodnuto:** stavy `odloženo` i `zamítnuto`, vždy s důvodem.

**Upřesnění autora 2026-09-23** (v citaci výše prohodil BACKLOG a CHANGELOG): *„Potřebujeme jen
snapshot CHANGELOGu kvůli vkládání do verze. Backlog převedeme na strukturu, ten původní jen
zazálohujeme a zůstane v repu jako commit.“*

- **`CHANGELOG.md` zůstává souborem** ve stávajícím formátu — vkládá se do vydané verze
  (symbolon ho ukazuje v aplikaci). Zapisuje do něj skript, při práci se nečte.
- **`BACKLOG.md` po migraci zmizí.** Nezůstane ani jako generovaný přehled; přehled je
  `dev/pozadavky/INDEX.md`. Původní soubor je zálohovaný v gitu: migrace ho smaže samostatným
  commitem a do zprávy uvede hash posledního commitu, kde ještě je (v souladu s 23.3 — žádná
  kopie souboru, záloha je git).

**Návrh (revizor):**

```
dev/pozadavky/
  README.md          pravidla (generuje RBAD)
  INDEX.md           číslo · název · typ · stav · zadání — generuje nástroj, ručně se nepíše
  rozpracovano/      P-NNN-slug.md — nové i v rozboru
  realizovano/       má převzaté zadání
  odlozeno/          s důvodem a podmínkou návratu
  zamitnuto/         s důvodem
```

- **Stav = složka.** Změna stavu je `git mv`; historie položky zůstane čitelná jako přejmenování.
  Kdo hledá otevřené, vylistuje jednu složku, nic nečte.
- **Jedna položka = jeden soubor.** ARCH čte jen tu, na které pracuje. Stejný vzor už má
  `dev/zadani/Z-NNN` s registrem — pozadavky ho převezmou včetně nástroje (obdoba `sync-zadani`).
- **Chyby stejným mechanismem**, zvlášť `dev/chyby/<stav>/B-NNN-*.md`, aby platilo 36.8
  (chyby mají vlastní vstup). Alternativa: jedna složka s prefixem P/B — k rozhodnutí 38.1.
- **CHANGELOG jen zapisovat, nikdy nečíst.** Pozor na zápis: nástroj `Edit` musí soubor nejdřív
  přečíst celý, takže „rutina“ musí být **skript**, ne agent. `close-sprint.ps1` připíše
  Výsledek do *Nevydáno* bez čtení (`Add-Content`), vydání přesune *Nevydáno* pod číslo verze.
  V kontextu se pak neocitne ani jednou.
- **Totéž pro zápis požadavků:** `new-pozadavek.ps1` (číslo, soubor, index) a `set-stav.ps1`
  (`git mv` + index). Agent píše jen obsah své položky.
- **Archiv hotových** (`realizovano/`) se při běžné práci nečte, stejně jako `dev/sprinty/`.

**Obecný princip (autor 2026-09-23):** *„Obecně místo velkých souborů složky s malými atomickými
soubory.“*

- Pravidlo pro RBAD: **co roste s časem, je složka souborů, ne jeden soubor.** Agent čte jen
  položku, se kterou pracuje; přehled je generovaný index nebo výpis složky.
- Výjimka: soubor, který je sám výstupem (`CHANGELOG.md` — snapshot do vydané verze). I ten se
  ale jen zapisuje skriptem a nečte. Varianta k úvaze 38.4: průběžné zápisy jako malé soubory
  `dev/changelog/nevydano/sprint-NNN.md` a `CHANGELOG.md` složí skript až při vydání.
- Kandidáti v symbolonu (změřeno): `concept/` a `architecture/` už složky jsou;
  `concept/citace-autora.md` (8 KB, roste s každou citací) → `concept/citace/C-NNN.md` s indexem;
  `dev/zadani/README.md` (14 KB) je generovaný registr — zůstává, ale agent ho nemá číst celý,
  stav zadání nese jeho hlavička; `dev/SPRINTY.md` (5 KB) zatím malý, archiv sprintů už složka je.

**Dopady:**
- Přejmenování a zrušení souborů = **major** podle pravidel verzování (rozbije projekt).
- **První skutečný migrační krok** (BACKLOG 23): rozdělit existující `BACKLOG.md` a `BUGS.md`
  na soubory. Deterministické — `check-dev` už oddíly `## N)` i tabulkový formát parsuje.
  Tím se otevírá 23.1 (`schema`) a 23.2 (řetěz migrací).
- `check-dev` přestane párovat sprint s řádkem tabulky (položka 17) a bude párovat se souborem.
- **Jen pro projekty** (autor: „mluvil jsem o migraci symbolonu, ne zde“). Vlastní `BACKLOG.md`
  repozitáře RBAD zůstává, jak je.

**Otázky:**
- **38.1 — Chyby zvlášť, nebo spolu?** Doporučení: zvlášť (`dev/chyby/`), drží 36.8 a hlášení
  chyby má jinou šablonu. Mechanismus i nástroje stejné. **→ rozhodnuto autorem: `dev/chyby/`.**
- **38.2 — Stav „nové“?** Doporučení: ne, nová položka jde do `rozpracovano/`. Rozdíl mezi „nikdo
  se nedíval“ a „v rozboru“ nese obsah položky, složka by jen přibyla. **→ rozhodnuto: ne.**
- **38.3 — Kam s položkou, která má zadání a čeká na sprint?** Doporučení: zůstává v
  `rozpracovano/`, stav práce nese zadání Z-NNN; do `realizovano/` jde až s převzetím. **→ rozhodnuto: ano.**
- **38.4 — CHANGELOG z úlomků?** Doporučení: ano — každý sprint zapíše malý soubor, skript při
  vydání složí `CHANGELOG.md`. Zápis nic nečte, souběh ARCH a subagenta nemá kde kolidovat
  a výsledný snapshot je stejný. **→ rozhodnuto autorem: ano.**
- **38.5 — Citace autora jako složka?** Doporučení: ano, `concept/citace/C-NNN.md`; `new-citace.ps1`
  založí soubor a index. Čísla citací zůstanou. **→ rozhodnuto autorem: ano.**

---

## 29 a 30 — dvě chyby z 0.13.0 nalezené v provozu symbolonu

**Zadáno:** 2026-09-23. **Stav:** čeká na pokyn. Obě jsou reprodukované na čisté instalaci 0.14.1.

**29 — `sync-zadani.ps1` maže značku.** Nástroj přepíše registr od konce řádku `## Seznam`
dál, jenže šablona má značku `RBAD:PROJEKTOVA-CAST` právě pod tím nadpisem. Po syncu značka
chybí, `Get-RBADHead` vrátí celý soubor a otisk nesedí, takže příští `-Update` skončí hláškou
„dev/zadani/README.md — byl v projektu ručně změněn“. Testy to nechytily, protože žádný
nespouštěl `-Update` **po** syncu.

Symbolon je zasažený: jeho session sync spustila a výsledek commitnula v `b656a3f`.

*Návrh:* sync zachová všechno do značky včetně a přepíše jen to, co je pod ní. V symbolonu
vrátit řádek se značkou pod `## Seznam`. Přidat test „sync → -Update projde“.

**30 — zámek po sobě nechává soubor.** `Invoke-Serialized` otevírá `dev/.rbad.lock`
s `OpenOrCreate` a po uvolnění ho nesmaže.

*Návrh:* otevřít s `FileOptions.DeleteOnClose`, takže soubor zmizí se zavřením handle,
i když proces spadne. Čekající proces pak může dostat `UnauthorizedAccessException`
(soubor ve stavu čekajícího smazání), takže smyčka zámku ji musí chytat stejně jako
`IOException`. Do `seed/.gitignore` to nepatří: skrýt smetí neznamená neudělat ho.

---

## 36 — rozcestí podnětu a schválení zadání

**Zadáno:** 2026-09-23 (rozbor práce ARCH s autorem). **Stav:** čeká.

Na cestě od podnětu autora ke sprintu jsou tři místa bez pravidla:

1. **Rozcestí.** Podnět může jít jako rozbor do `BACKLOG.md` (DEV, otázky N.M, „pusť sprint“),
   jako rozhodnutí do konceptu a zadání `Z-NNN` (ARCH), nebo jako `bug:` do `BUGS.md`. Kdo
   a podle čeho volí cestu, není napsané.
2. **Schválení.** ARCH smí spustit sprint u „schválené změny“ a fronta běží, „jakmile to autor
   schválí“ — co se schvaluje (podnět, chování, zadání, frontu), není určeno. U Z-012 autor
   schválil chování, 84řádkové zadání před předáním neviděl.
3. **Sebestačnost.** Na sebestačném zadání stojí úspora kontextu DEV, ale nikdo ho nekontroluje.

*Doporučení (k potvrzení autorem):*
- 36.1 rozcestí: rozhodnutí o obsahu → ARCH, `Z-NNN`; změna, jejíž dopad je nejasný → DEV,
  rozbor v `BACKLOG.md`; chyba → `BUGS.md`. Volí ARCH a do statusu napíše proč.
- 36.2 schvaluje se **chování** (třída „změna chování, formátu, rozsahu“); technický přepis
  do zadání je odpovědnost ARCH. Zadání, které mění rozsah nebo datový formát, jde autorovi.
- 36.3 lehká kontrola skriptem: všech šest oddílů, neprázdné „Hotovo, když“, žádný odkaz do
  konceptu místo opsané hodnoty.

Nakresleno v [docs/prubeh-vyvoje.puml](docs/prubeh-vyvoje.puml).

**Rozhodnutí autora 2026-09-23 k 36.1:** *„Je jedno, jakou cestou požadavek na změnu přijde —
bug, změna, malá úprava, velká úprava — vznikne zadání.“* Každý sprint tedy stojí na zadání
`Z-NNN`. (Revizor doporučoval zadání jen pro změnu chování nebo rozsahu; autor zvolil jednotnou
cestu.) V symbolonu dnes stojí na zadání 10 z 24 sprintů.

Z rozhodnutí plynou otázky — k potvrzení autorem:

- **36.4 — Kdo píše zadání k chybě a malé úpravě?** Doporučení: vždy ARCH (drží pravidlo
  „zadání píše jen architekt“), ale s **krátkou šablonou** pro chybu a malou úpravu — *Cíl ·
  Kroky k reprodukci / co změnit · Hotovo, když* — aby ARCH jen nepřepisoval hlášení.
- **36.5 — Co se stane s `BUGS.md` a `BACKLOG.md`?** Doporučení: zůstanou jako **vstupní
  registry** — hlášení chyby s kroky, rozbor změny s otázkami N.M. Zadání na ně odkazuje
  v poli *Zdroj* (`B017`, `BACKLOG 93`). Sprint se na ně už neodkazuje přímo.
- **36.6 — Vynucovat to nástroji?** Doporučení: ano — `new-sprint.ps1` odmítne rozsah bez
  `Z-NNN` a `check-dev.ps1` ohlásí sprint bez zadání. Jinak se po pár týdnech vrátí sprinty
  „z BUGS“, jako se po čase přestaly vyplňovat tokeny.
- **36.7 — Rozběhnuté položky?** Doporučení: platí jen pro nové požadavky; co už je
  v `BUGS.md` a `BACKLOG.md` rozebrané, dostane zadání až ve chvíli, kdy se na to půjde.

**Rozhodnutí autora 2026-09-23 — jedna cesta, víc vstupů:** *„může být více cest, jak se tam
dostane: chat > citace > návrh > backlog > řešení > rozhodnutí > koncept a zadání/task > plán
sprintu > sprint > vývoj“.* Vstupy (chat, `bug:`, nález revize, žádost z jiného projektu, nápad
agenta) se liší, fáze jsou společné:

| # | Fáze | Kdo (návrh) | Artefakt | Dnes |
|---|---|---|---|---|
| 1 | podnět | autor | chat | ano |
| 2 | citace | ARCH | `concept/citace-autora.md` | ano |
| 3 | návrh | ARCH | návrh pochopení a postupu | jen chat / poznámka pod citací |
| 4 | backlog | viz 36.9 | položka `BACKLOG.md` | jen změny, vlastní DEV |
| 5 | řešení | DEV | technický rozbor, otázky N.M | ano, v položce |
| 6 | rozhodnutí | autor | odpovědi N.M | ano |
| 7 | koncept + zadání | ARCH | `concept/**`, `Z-NNN` | ano |
| 8 | plán sprintu | viz 36.10 | pořadí a obsah sprintů | částečně (`FRONTA.md`) |
| 9 | sprint | DEV | `dev/sprint-NNN` | ano |
| 10 | vývoj | DEV | kód, commity | ano |

Otevřené otázky (doporučení revizora):

- **36.8 — Backlog i pro chyby?** Ano: jeden `BACKLOG.md` se sloupcem *Typ* (chyba / změna /
  úprava), `BUGS.md` zaniká. Vyžaduje migraci projektů (symbolon má 19 chyb v `BUGS.md`).
- **36.9 — Kdo vlastní `BACKLOG.md`?** ARCH (zakládá položku, návrh, rozhodnutí); DEV úzká
  výjimka na oddíl *Řešení*.
- **36.10 — Plán sprintu?** Je to `FRONTA.md` s jasnější rolí; ARCH určuje, které zadání jde
  do kterého sprintu a v jakém pořadí. Nový soubor ne.
- **36.11 — Přeskakování fází?** Nepřeskakuje se nic, ale fáze smí být krátká (u chyby návrh
  jednou větou); pevné fáze umožní kontrolu nástrojem.

**Rozhodnutí autora 2026-09-23 — cesta chyby:** *„kdokoliv (já, ARCH, DEV) > bug > BUGS.md >
řešení > rozhodnutí > zadání/task > plán > sprint > vývoj“.* Tím jsou rozhodnuté:

- **36.8 → ne:** `BUGS.md` zůstává, chyby mají vlastní vstup a do `BACKLOG.md` nejdou.
- **36.11 → vyřešeno jinak:** počáteční fáze se liší podle vstupu, od *řešení* dál je cesta
  společná a nepřeskakuje se nic.

```
změna:  autor ─► citace ─► návrh ─► BACKLOG ─┐
                                              ├─► řešení ─► rozhodnutí ─► zadání ─► plán ─► sprint ─► vývoj
chyba:  kdokoli ─► bug ─► BUGS.md ────────────┘
```

- **36.12 — Kdo zapisuje do `BUGS.md`, když chybu hlásí kdokoli?** Doporučení: vlastníkem
  zůstává DEV — ARCH hlásí žádostí ve statusu, autor zprávou `bug:`, DEV zapisuje (včetně
  kroků k reprodukci). Jeden zapisovatel = čísla `BNNN` se nesrazí.

**Rozhodnutí autora 2026-09-23 — model:** *„BACKLOG a BUGS jsou jenom záznamy a zdroje požadavků
buď na vývoj, nebo opravy. ARCH může se mnou 1000× iterovat, než je rozhodnuto, nebo on sám
rozhodne o opravě nebo prostě o čemkoliv, ale VŽDY musí vzniknout ZADÁNÍ/TASK a pipeline vývoje
je vždy stejná.“*

```
PŘED ZADÁNÍM — volné, iterativní                 PO ZADÁNÍ — vždy stejné
vstup: chat · bug · revize · žádost projektu
  → záznam v BACKLOG.md / BUGS.md                  ZADÁNÍ Z-NNN
  → ARCH s autorem iteruje 0–1000×          ──►     ─► plán ─► sprint ─► vývoj ─► převzetí
  → rozhodne autor, nebo ARCH sám
```

Tím rozhodnuto:

- **36.5 → ano:** `BACKLOG.md` a `BUGS.md` jsou jen evidence a zdroj požadavků, ne vstup sprintu.
- **Rozhodnutí smí udělat i ARCH**, o čemkoli. **Mění to dnešní pravidlo** v `AGENTS.md`
  (třída „změna chování, formátu, rozsahu → rozhoduje autor“) — při zapracování upravit.
- **Branou je zadání**, fáze před ním nejsou předepsané (iterace, rozbor, citace dle potřeby);
  fáze po něm jsou pevné.

Doporučení revizora k tomu: pole **`Rozhodl: autor / ARCH`** v hlavičce zadání — jedno slovo,
ale zpětně je vidět, co rozhodl autor a co ARCH za něj.

Stále otevřené: 36.4 (šablona zadání pro chybu), 36.6 (vynucení nástroji), 36.7 (rozběhnuté
položky), 36.9 (vlastník `BACKLOG.md`), 36.10 (plán sprintu = `FRONTA.md`?), 36.12 (zapisovatel
`BUGS.md`).

**Odpovědi autora 2026-09-23:**

- **36.4 → ano:** zadání k chybě píše ARCH podle krátké šablony.
- **36.5 → ano** (potvrzeno).
- **36.6 → ano:** nástroje odmítnou sprint bez zadání a `check-dev` ohlásí sprint bez něj.
- **36.7:** autor chtěl vysvětlit; vysvětleno v chatu, čeká na volbu (a) převést vše hned,
  (b) převádět až při práci — doporučeno (b).
- **36.9 → ARCH**, bez výjimky pro DEV (viz 36.12).
- **36.10 → ano:** plán sprintu je `FRONTA.md`.
- **36.12 → ne, jinak:** *„BUGS je registr stejně jako BACKLOG, obojí je ARCH, on řídí vývoj;
  já poskytuju vstupy a rozhodnutí a ARCH je procesuje a má určitě menší rozhodovací pravomoci.
  DEV má zdroj tasky/zadání a až od té chvíle zapisuje do stavu sprintu. Pokud má nějaký
  požadavek na ARCH, bug, prostě něco, zapíše to do kanálu pro ARCH, ARCH vyzvedne a zpracuje.“*

Výsledné rozdělení rolí:

| Role | Dělá | Vlastní |
|---|---|---|
| autor | vstupy a rozhodnutí | — |
| ARCH | řídí vývoj: přijímá vstupy, iteruje s autorem, rozhoduje v menší pravomoci, píše zadání a plán | koncept, `README.md`, `BACKLOG.md`, `BUGS.md`, zadání a registr, `FRONTA.md`, citace, status ARCH |
| DEV | vývoj ze zadání; požadavky a chyby posílá kanálem ARCH | kód, testy, build, sprinty, stav a výsledek v zadání, status DEV; `ARCHITEKTURA.md` a `CHANGELOG.md` viz 36.14 |

Nové otázky:

- **36.13 — Hranice pravomoci ARCH.** Autor říká „menší rozhodovací pravomoci“ (dříve „o čemkoli“).
  Doporučení: ARCH rozhodne sám opravy chyb, technické věci a upřesnění v mezích rozhodnutého
  konceptu; nové chování, rozsah a priority rozhoduje autor. Zadání nese pole `Rozhodl`.
- **36.14 — `ARCHITEKTURA.md` a `CHANGELOG.md`.** Dnes je píše DEV. Doporučení: nechat DEV —
  technická rozhodnutí a záznam změny vznikají u kódu, ve stejném commitu; ARCH je čte.
- **36.15 — Co je kanál pro ARCH.** Doporučení: sekce *Žádosti na architekta* v `dev/agent-vyvojar.md`
  (existuje, zapisuje jen DEV, ARCH čte) + živá zpráva jako budíček. Žádný nový soubor.

**Rozhodnutí autora 2026-09-23 — hranice ARCH / DEV:** *„ARCH končí tam, kde DEV začíná; poslední
akce ARCH je go sprint, do té doby je vše ARCH. Je orchestrátor: zpracovává požadavky, plánuje,
oponuje, zařazuje do sprintu, staví sprint. ARCH je mozek, DEV jsou svaly.“*

```
ARCH — mozek: vstupy ► zpracuje ► oponuje ► rozhodne/iteruje ► zadání ► plán ► staví sprint ► GO
DEV — svaly:                                                                         ► vývoj ► stav sprintu ► hotovo
ARCH:                                                                  převzetí ◄──────────────────────────────┘
```

Důsledky pro zapracování:

- **Oponování je povinnost ARCH:** před rozhodnutím upozorní na rozpor s konceptem, cenu, riziko.
- **Převzetí je znovu ARCH** (výklad revizora — autor nepopřel/k potvrzení).

Nové / upravené otázky:

- **36.16 — Kdo zakládá sprint?** Doporučení: ARCH spustí `new-sprint.ps1` (záznam s rozsahem
  a zadáním, řádek v `SPRINTY.md`) a dá „go“; tím záznam přechází na DEV, který zapisuje stav
  a sprint uzavře. Předávka je vidět i na vlastnictví souboru.
- **36.14 upraveno podle „mozek / svaly“:** `ARCHITEKTURA.md` → ARCH (návrh je mozek; DEV posílá
  trvalá technická rozhodnutí kanálem); `CHANGELOG.md` → DEV (záznam provedeného, vzniká u kódu).

**Odpověď autora 2026-09-23 („ok“) — rozhodnuto podle doporučení:**

- **36.7 → (b):** rozpracované položky dostanou zadání až ve chvíli, kdy se na ně půjde.
- **36.13:** ARCH rozhodne sám opravy, technické věci a upřesnění v mezích konceptu; nové
  chování, rozsah a priority rozhoduje autor. Zadání nese pole `Rozhodl`.
- **36.14:** `ARCHITEKTURA.md` → ARCH, `CHANGELOG.md` → DEV.
- **36.15:** kanál pro ARCH = sekce *Žádosti na architekta* ve statusu DEV + živá zpráva.
- **36.16:** sprint zakládá ARCH (`new-sprint.ps1`) a dá „go“; záznam pak přechází na DEV.

Model je úplný. Návrh procesu nakreslen k revizi autorem v
[docs/new-dev-proces-v1.puml](docs/new-dev-proces-v1.puml); zapracování (0.15.0) čeká na
„pusť sprint“.

**Rozhodnutí autora 2026-09-23 — eskalace a delegace:** *„DEV potřebuje mít kanál, kde řeší
problémy. DEV si nesmí vymýšlet odpovědi; pokud neví nebo nemůže rozhodnout, musí eskalovat
na ARCH. DEV je slabší kódovací model, ARCH je vždy silnější, zpravidla nejlepší. Zároveň ARCH
by pokud možno neměl dělat rutinní věci a delegovat je na DEV.“*

- **36.17 — Eskalace:** DEV sám rozhoduje jen to, co ví jistě a je vratné v mezích zadání.
  Cokoli jiného (neví, nemůže rozhodnout, chybí údaj, chyba mimo rozsah) **eskaluje** do kanálu
  pro ARCH s přesnou otázkou, dotčenou část odloží a dělá ostatní. Odhadovat a vymýšlet nesmí.
  Kanál je týž jako v 36.15 — žádosti, chyby i eskalace.
- **36.18 — Delegace:** ARCH nedělá rutinu (průzkum kódu, měření, mechanické kroky), deleguje
  ji na DEV; DEV vrací fakta, ne rozhodnutí.
- **Modely:** ARCH obsazuje nejsilnější dostupný model, DEV slabší kódovací. Pravidla to mají
  říct výslovně, protože z toho plyne 36.17 i 36.18.

Otevřené (oranžově v diagramu), s doporučením:

- **36.19 — Zamítnutý nebo odložený požadavek?** Doporučení: stavy `zamítnuto` a `odloženo`
  v `BACKLOG.md` i `BUGS.md`, vždy s důvodem; nic se nemaže.
- **36.20 — Vrácení po převzetí?** Doporučení: nový sprint nad týmž zadáním (uzavřený sprint se
  neotevírá, jak platí dnes); zadání se vrací do `v práci`, důvod jde do Výsledku.
- **36.21 — Vydání?** Doporučení: pokyn dává autor, ARCH připraví (co jde do verze, číslo),
  DEV provede (CHANGELOG, tag) — mozek rozhodne, svaly udělají.

**Rozhodnutí autora 2026-09-23 — role ARCH vůči autorovi:** *„Do chatu píšu poznámky kdykoliv,
zmateně. ARCH má za úkol být kritický a otravný a vydolovat ze mě detaily, podrobnosti,
rozhodnutí. Já poskytuju obsah, on formu, a může do toho obsahu kecat, navrhovat, rozporovat,
ale finální rozhodnutí je v 90 % na mně; ARCH může vyřešit implementační detaily.“*

- **36.22 — ARCH jako kritický vyšetřovatel:** vstup autora je neuspořádaný a průběžný; ARCH
  mu dává formu, **aktivně se doptává** na detaily a rozhodnutí, navrhuje a rozporuje. Nečeká,
  až autor řekne všechno sám. Zpřísňuje 36.16 (oponování).
- **36.13 — upraveno (zúženo):** konečné rozhodnutí o obsahu je **u autora** (~90 %); ARCH sám
  rozhoduje **jen implementační detaily**. Dřívější „opravy, technické věci a upřesnění v mezích
  konceptu“ neplatí. Pole `Rozhodl` v zadání zůstává.
- **Obsah × forma:** autor vlastní obsah, ARCH formu (citace, záznamy, koncept, zadání).

**Zjištění 2026-09-23 — čerstvý DEV na sprint:** test v symbolonu ukázal, že stálou DEV session
nejde čistit zvenku. `clear_session` na cizí session odmítne nástroj a zprávu od jiné session
s pokynem „vyčisti se“ auto režim DEV zamítne jako cizí pokyn, i když v projektu existuje
povolení v `.claude/settings.local.json` (nová session ho načte, běžící ne). Druhá možnost:
DEV jako **subagent**. Ten dostane čistý kontext, zvolený model a do kontextu ARCH vrátí jen
závěrečnou zprávu. Umí se zastavit s otázkou a po odpovědi pokračovat se zachovaným kontextem.

**Rozhodnutí autora 2026-09-23:** *„Mně jde o to, aby to ten subagent měl pěkně připravené, ať
nemusí hádat, odvede práci a akorát si dovede pořešit problémy s ARCH. Já do toho zasahovat
nemusím, ARCH rozhodne, a kdyby potřeboval, něco se mnou probere. Určitě může subagent i čekat.“*
Autor potvrdil zápis 36.23 a 36.24 a kontroly zadání před GO.

- **36.23 — DEV jako subagent, kterého spouští ARCH, jeden na sprint.** „GO sprint“ = ARCH
  spustí subagenta `rbad-dev` na pozadí se zadáním Z-NNN. Subagent pracuje s čistým kontextem
  (kód, testy, commity, CHANGELOG, `close-sprint`) a skončí zprávou. Eskalace (36.17): zastaví
  se a vrátí přesnou otázku, ARCH odpoví (nebo se zeptá autora) a obnoví ho přes `SendMessage`.
  Autor mezitím mluví s ARCH dál. Po sprintu se nic nečistí.
  - *Zamítnutá varianta:* stálá DEV session, která pro tasky sprintu spouští vlastní subagenty.
    Obrací mozek a svaly (koordinuje slabší model), vrací hromadění kontextu a nutnost čištění,
    prodlužuje eskalaci (subagent → DEV → ARCH), kde slabší model má sklon odpovídat sám. Paralelní
    tasky ve sdíleném stromu by se srazily; RBAD víc zapisovatelů vědomě neřeší.
  - *Definice agenta:* `install.ps1` vygeneruje `.claude/agents/rbad-dev.md` (případně `rbad-rev.md`)
    s modelem, effortem, povolenými nástroji a pravidly role. Model jde přebít při spuštění, effort
    jen v definici. Ladí se na jednom místě v RBAD.
  - *Měření (BACKLOG 34):* výsledek subagenta hlásí tokeny, počet volání nástrojů a dobu.
    `close-sprint` je může zapsat rovnou. Ověřit, zda číslo zahrnuje i běhy po obnovení.
  - *Ověřit ve zkoušce:* že subagent opravdu zastaví a nevymýšlí (36.17); že ho hook
    `check-vlastnictvi.ps1` pozná jako DEV, když sdílí session s ARCH (asi `git -c rbad.role=dev`);
    že definice agenta přijme klíč `effort`.
  - *Co ztrácí smysl:* držení rolí mezi dvěma session (`claim-role`, tokeny), zprávy mezi session,
    čištění DEV. Nemazat hned; zjednodušit až po ověření. Zámek a vlastnictví zůstávají, protože
    ARCH a subagent zapisují do jednoho stromu současně.
- **36.24 — Sprint = jeden cíl.** Test pro ARCH při stavění: cíl jde napsat **jednou větou**
  a sprint jde **převzít nebo vrátit jako celek**. Jinak je to víc sprintů za sebou podle FRONTA.
  Víc zadání v jednom sprintu smí být, když slouží jednomu cíli. Výjimka: dávka drobných chyb
  v jedné oblasti, protože každý start subagenta stojí systémové instrukce a pravidla (u DEV
  v symbolonu kolem 70 tisíc tokenů ještě před prací). Hlavička sprintu dostane povinné pole
  `Cíl:` (jedna věta), `check-dev` ověří, že existuje. Souvislost věcí nástroj nepozná, za tu
  odpovídá ARCH.
- **36.25 — Kontrola zadání před GO.** Na kvalitě zadání stojí celý subagent: špatné zadání
  znamená hádání nebo stálé eskalace. ARCH před GO ověří, že zadání má cíl jednou větou,
  „Hotovo, když“, opsané hodnoty, „Mimo rozsah“ a *Podklady* — konkrétní soubory a místa
  v kódu, odkud začít. Počet eskalací ve sprintu se měří jako ukazatel kvality zadání.
  - *Kam subagent kouká:* co a proč **jen ze zadání**, jak z kódu volně (soubory, testy,
    `ARCHITEKTURA.md`). Je to pravidlo v `rbad-dev.md`, ne zámek: v kódu se rozhlížet musí,
    a zákaz čtení konceptu v nastavení projektu by zasáhl i ARCH. Chybí-li mu v zadání něco,
    eskaluje, nehledá v konceptu. ARCH po sprintu projde jeho průběh; čtení konceptu nebo
    citací se počítá jako díra v zadání.

**Rozhodnutí autora 2026-09-23 — kontext ARCH:** *„S ARCH komunikuju sám a sám si ho vyčistím,
když mám pocit, že je čas. Ale můžeme mu dát úkoly, aby to sám navrhoval, aby o tom věděl
a pracoval neustále s vědomím, že paměť si musí persistovat.“*

- **36.26 — ARCH pracuje s vědomím, že kontext skončí.** Čištění ARCH je vždy na autorovi.
  ARCH ho jen navrhuje. Pravidla pro ARCH:
  - *Nejdřív zápis, pak odpověď:* rozhodnutí, odpověď autora, stav rozpracované věci jde do
    souboru hned, ne až „na konci“. Co je jen v kontextu, po vyčištění neexistuje.
  - *Hlídá si kontext* (`get_usage`) a vyčištění **navrhne** na přirozené hranici: po převzetí
    sprintu, po uzavření tématu, nebo nad prahem (doporučení 50 %).
  - *Hlásí hranice po 100 000 tokenech* (návrh autora): když od posledního hlášení přešel další
    stovku tisíc, připíše na konec odpovědi jeden řádek, např. `Kontext: 312 tis. / 1 mil. (31 %)`.
    Jinak mlčí. ARCH svůj kontext bez `get_usage` nezná a kontrola stojí jedno volání nástroje.
  - *Kdy kontroluje — v logických bodech procesu* (návrh autora), vždy jako dvojice
    **„zapiš → zkontroluj kontext“**:
    1. zapsal rozhodnutí autora (citace, odpovědi N.M),
    2. uzavřel záznam (nedělat, zamítnuto, odloženo),
    3. dopsal zadání Z-NNN nebo prošla kontrola před GO,
    4. těsně před GO — dlouhý sprint nemá začínat s plným kontextem,
    5. převzal nebo vrátil sprint,
    6. vydání.
    Kontrola přichází hned po zápisu, takže stav je v tu chvíli v souborech a vyčištění je
    bezpečné. Proto je to zároveň jediné místo, kde ARCH vyčištění navrhuje.
  - *Nikdy ne za běhu subagenta:* subagent žije se session, která ho spustila (ověřit ve zkoušce).
    Navrhuje až po jeho skončení; jinak na to autora upozorní.
  - *Předávací kontrola před návrhem:* „co by nová session nevěděla?“ — doplní status ARCH
    (co dělám, otevřené otázky na autora, co běží) a teprve pak řekne „můžeš mě vyčistit“.
  - *Vlákno debaty* (obava autora: „ze zvyku ukazatel ignoruju, mám strach, že ztratí vlákno
    debaty“). **Přijato autorem** („persistence je ta cesta“): status ARCH má sekci **Rozpracovaná debata** — téma, kde jsme, co
    padlo a co se zamítlo i proč, další otázka na autora. ARCH ji drží průběžně v bodech
    „zapiš → zkontroluj“, ne až před čištěním. Uprostřed debaty se nečistí, ale kompaktuje
    (`/compact` s pokynem, co zachovat); čistí se na hranici tématu. Test: po vyčištění musí
    ARCH navázat jednou větou „jsme u X, poslední otevřená otázka je Y“ a autor posoudí, jestli
    sedí.
  - *Start po vyčištění:* přečte status ARCH, FRONTA a otevřené otázky v BACKLOG/BUGS; nic víc.
    Kdyby potřeboval historii chatu, je to díra v zápisu — stejný ukazatel jako u zadání (36.25).

**Rozhodnutí autora 2026-09-23 — souhrn otevřených otázek:**

- **36.15 → ano:** sekce *Žádosti na architekta* i status DEV se ruší; kanálem je zpráva
  subagenta, eskalace se zapisují do záznamu sprintu.
- **36.20 → ano:** drobnost = obnovit téhož subagenta (má kontext); větší vada = nový sprint
  po opravě zadání.
- **36.21 → ano:** pokyn dává autor, ARCH připraví obsah a číslo verze, subagent provede
  (úlomky CHANGELOG → snapshot, tag).
- **Měření → ano:** zapisuje ARCH z výsledku subagenta; zda číslo zahrnuje běhy po obnovení,
  ověří zkouška.
- **38.2 → ne** (žádná složka „nové“), **38.3 → ano**, **38.4 → ano**, **38.5 → ano**.
- **37 → zavřít:** *„DEV umře“* — stálá DEV session v novém modelu není, oslovovat není koho.
- **35 → ano:** záznam sprintu odkáže na uložený průběh subagenta; deník se nezavádí.
- **34 → ano:** tokeny z výsledku subagenta; **34.1 → jen subagent**.
- **33 → ano:** `new-sprint.ps1` sám spustí `sync-zadani`.
- **31:** autor potvrzuje, že soubor ručně neměnil — nález platí; oprava podle doporučení
  (instalátor zná otisky všech vydaných šablon).
- **26 → ano:** nechat otevřené a sledovat.
- **23.1, 23.2 → odložit**, dokud nebude nová struktura vybudovaná.

**Další krok:** zkušební sprint v symbolonu nad Z-013. ARCH spustí subagenta na Sonnetu, měří
se tokeny, eskalace a výsledek. Podle toho RBAD 0.15.0: nový proces, definice `rbad-dev`
a zjednodušení části pro dvě session.

---

## 35 — průběh sprintu se nedá zpětně zjistit

**Zadáno:** 2026-09-23 (autor). **Stav:** rozhodnuto (36, souhrn) — průběh je uložený průběh subagenta. Souvisí s 34 — obě mění `close-sprint.ps1`.

Průběžný deník je v RBAD **záměrně zakázaný** (`dev/README.md`: „Průběžný deník, prázdný plán,
nestihnuté body ani poznámky se nevedou“). Pravidlo je převzaté z platformeru; **měření, které by
dokládalo, že deník byl drahý, RBAD nemá.** (Čísla režie ~124 % → ~22 % v [MERENI.md](MERENI.md)
se týkají čekání mezi sprinty před zavedením fronty a po něm, ne deníku — v první verzi téhle
položky jsem je tak chybně vyložil.) Předpoklad byl, že průběh zůstane v gitu, protože se
commituje často a málo.

**Měření tokenů s deníkem nesouvisí** a je prakticky zadarmo: číslo zbývajícího rozpočtu vidí
agent v kontextu, stačí ho přečíst při založení a uzavření a odečíst. Že se nezapisuje, je vada
procesu (položka 34), ne úspora.

Na sprintu 022 symbolonu ten předpoklad neplatí dvakrát:

1. **Implementace je jeden commit** (`6537ce8`, 22 minut, 31 souborů). „Commituj často“ nic nehlídá.
2. **Okno sprintu obsahuje cizí commity** — migraci RBAD (`9d03998`) a zadání ARCH (`24088cf`).
   `git log` od založení po uzavření vrací práci celého repa, ne sprintu; statistika je zkreslená.

*Návrh — průběh doplní skript, ne model:*
- `close-sprint.ps1` vygeneruje sekci `## Průběh` z gitu: commity z okna sprintu, **bez cizích**
  (podle pravidel vlastnictví z `check-vlastnictvi.ps1` — vypadnou generované soubory a práce
  ARCH), u každého čas, zpráva a počet souborů; k tomu délka a tokeny (položka 34).
- Model do sekce nepíše; zákaz deníku tím zůstává zachovaný, ať už je jeho důvod jakýkoli.
- Vyjde-li průběh na jediný commit, skript to zapíše jako upozornění.

---

## 34 — spotřeba tokenů se nezaznamenává

**Zadáno:** 2026-09-23 (autor si všiml, že ARCH symbolonu tokeny nevykazuje). **Stav:** rozhodnuto (36, souhrn) — tokeny z výsledku subagenta, 34.1 jen subagent.

Stav v symbolonu: pole *Tokeny* je vyplněné naposledy ve sprintu 013
(`≈ 120 000 (14 997 786 → 14 878 000)`), v dalších dvanácti sprintech chybí. Na tom poli stojí
metrika v [MERENI.md](MERENI.md) — od 18. 9. se tedy neměří nic.

Příčina je v RBAD, ne v projektu:

1. Šablona (`dev/README.md`) pole výslovně označuje za **nepovinné** — „jen pokud je údaj dostupný“.
2. Ptá se **ve špatnou chvíli**: `new-sprint.ps1 -TokenEstimate` chce odhad při založení,
   skutečnou spotřebu zná agent až na konci a `close-sprint.ps1` na ni nemá parametr.

Sprint 013 ukazuje, že měřit to jde: agent si při založení a uzavření přečte zbývající
rozpočet tokenů, který vidí v kontextu, a zapíše rozdíl.

*Návrh:*
- `new-sprint.ps1 -TokenyStart <zbývá>` a `close-sprint.ps1 -TokenyKonec <zbývá>`; spotřebu
  spočítá skript, ne model. Zapíše do hlavičky „Tokeny: N (start → konec)“.
- Pole přestane být „nepovinné“: kde údaj dostupný není, zapíše se `nedostupné` a proč.
  Prázdné pole pak `check-dev` hlásí jako upozornění u uzavřených sprintů.
- Sčítání přes víc session v jednom sprintu (ARCH + DEV) zatím neřešit — měří se session,
  která sprint vede.
- Rozdíl start → konec zahrne vše, co session mezitím dělala (i odpovědi autorovi či jiným
  session), a zkreslí ho komprese kontextu. Záznam proto nese poznámku, pokud ke kompresi došlo,
  a sprint, který přešel do nové session, sečte úseky.

**Otázka 34.1:** Mají se do sprintu počítat i tokeny ARCH, který zadání připravoval, nebo jen
DEV, který sprint vede? Doporučení: jen DEV — ARCH práce na zadání se dá měřit zvlášť a smíchat
obojí by znehodnotilo metriku tokenů na řádek kódu.

---

## 32 — hook na vlastnictví v běžném provozu nefunguje

**Zadáno:** 2026-09-23 z [REQUESTS.md](REQUESTS.md) (ARCH symbolonu). **Ověřeno běhově.**

Dvě chyby, druhá je podstatná:

1. **Pád.** `$Role = Get-DrzenaRole` přiřadí `$null` do parametru s `[ValidateSet]`, a to
   PowerShell odmítne. Hook tak zablokuje každý commit, dokud drží roli obě session — což je
   stav, pro který RBAD existuje. Session v symbolonu ho obchází `--no-verify`, tedy se učí
   pojistku vypínat.
2. **Návrhová chyba.** Hook odvozuje roli ze statusů. Když drží roli obě session, nemá jak
   poznat, kdo commituje, a i po opravě pádu by jen varoval a pustil všechno. Testováno bylo
   jen s jednou drženou rolí.

*Návrh:* kontrola, která identitu nepotřebuje. Nehoda, kvůli které hook vznikl (A02), je
commit, do kterého se přibalila cizí práce — a ta se pozná podle toho, že **stage míchá
soubory různých vlastníků**. Pravidlo: všechny staged soubory musí mít jednoho vlastníka;
commit jen z generovaných souborů (přegenerování autorem) je přípustný, generované soubory
smíchané s jinými ne. Chce-li session plnou kontrolu proti své roli, řekne ji výslovně:
`git -c rbad.role=dev commit …` (hook ji přečte přes `git config`). Úzké výjimky vlastnictví
(stav vlastního tasku) se řeší stejně jako dnes — nejsou rozlišitelné po souborech.

---

## 31 — zastaralá hlavička RBAD není ruční změna

**Zadáno:** 2026-09-23. **Stav:** rozhodnuto — autor soubor ručně neměnil; instalátor bude znát otisky všech vydaných šablon.

V symbolonu měl `dev/zadani/README.md` hlavičku přesně podle šablony 0.10.1 — otisk
`1b13f30…` se shoduje s manifestem před migrací. Nejspíš session soubor obnovila z gitu.
Instalátor zná jen **poslední** otisk, takže to vyhodnotil jako ruční úpravu a jediná cesta
dál byl `-Force`. Ten je tady bezpečný, ale jen proto, že jsem otisk ručně ověřil.

*Návrh:* manifest si drží i otisky z předchozích verzí (nebo je instalátor spočítá ze
složek `vX.Y.Z/` v repu). Hlavička, která sedí na **kteroukoli** vydanou šablonu, je
zastaralá, ne ručně změněná, a přepíše se bez `-Force`. Posiluje to i položku 23: `-Force`
přestane být běžnou součástí migrace.

---

## 26 — Test souběhu jednou selhal a nešel reprodukovat

**Zadáno:** 2026-09-22. **Stav:** čeká, příčina neznámá — autor 2026-09-23: nechat otevřené a sledovat.

Při jednom běhu `tests/run.ps1` skončila sada `test-role-soubeh.ps1` nenulovým kódem. Výstup
se nepodařilo zachytit a v šesti dalších bězích — samostatně i v celé sadě — prošla.

Preventivně zvýšeno čekání na zámek v `rbad-lib.ps1` z 15 na 30 sekund: start osmi procesů
PowerShellu je na zatíženém stroji pomalý a vyčerpání timeoutu je nejpravděpodobnější
vysvětlení. **Není to ale potvrzená příčina.**

Flaky test je horší než žádný test, protože učí ignorovat červenou. Až se to zopakuje,
zachytit celý výstup sady do souboru, ne jen návratový kód.

**Doplněno 2026-09-22:** zopakovalo se to, tentokrát se zachyceným výstupem — selhalo
`Set-TextAtomic` při `File.Replace`. Příčina je nejspíš tahle a je opravená v položce 27
(opakování s prodlužující se pauzou). Po opravě proběhly tři čisté běhy celé sady za sebou.

Ponecháno otevřené, protože **první pád byl v jiné sadě** a jistota, že šlo o totéž, není.
Tři běhy jsou slabý důkaz u závady, která se projevila jednou za sedm. Zavřít až po delším
provozu, nebo až se ukáže, že to byla jiná příčina.

---

## 23 — Kontrakt migrace mezi verzemi

**Zadáno:** 2026-09-21. **Zastřešuje položky 8 (F08) a 14 (A05).** Nezapracováno, jde o rozbor.

Otázka autora: zvládneme přechod projektu mezi verzemi RBAD deterministicky skriptem, nebo na to
je potřeba asistence AI?

**Odpověď: deterministické to je.** AI je potřeba jen na konflikty, ne na verzové přechody.

### Důkaz z historie

Klasifikace všech 15 vydání podle toho, co by vyžadovala v už nainstalovaném projektu:

| Co se dělo | Kolikrát | Deterministické |
|---|---|---|
| Změna textu pravidla nebo nový nástroj v `generovane/` | ~12 | ano, funguje dnes |
| Nové pole ve struktuře statusu (0.9.0) | 1 | ano, **už vyřešené** |
| Přejmenování souboru s projektovými daty (0.2.0, role `K`/`P`) | 1 | ano, s explicitním krokem |
| Změna konfigurované cesty (0.7.0, `-Architektura`) | 1 | ano, s explicitním krokem |

Řádek 0.9.0 je průkazný: `Set-Pole` v `claim-role.ps1` má větev „pole ještě není“ a chybějící
řádek do tabulky doplní. Status založený v 0.8.0 se při prvním použití sám dorovná. Migrace
v RBAD tedy **už existuje** — jen nepojmenovaná a zabudovaná v jednom nástroji.

### Hranice

Deterministická je každá **transformace struktury**: přejmenovat soubor a přepsat odkazy,
přidat nebo odebrat pole s výchozí hodnotou, doplnit chybějící seed soubor, přemapovat hodnotu
stavu na novou sadu, přepsat procesní hlavičku a nechat datovou část.

Asistenci potřebují dvě věci, a ani jedna není migrace:

1. **Adopce cizího projektu** s vlastním `AGENTS.md`/`CLAUDE.md` neznámé struktury — slučuje se
   text, ne struktura (položka 14).
2. **Projekt ručně změnil generovaný soubor** — merge dvou verzí pravidla je rozhodnutí. Dnes to
   `-Force` zahodí.

Obojí jsou **konflikty**. Migrace má běžet skriptem a při konfliktu se zastavit a předat člověku.

### Co chybí

- **a) Verze schématu v manifestu, oddělená od verze RBAD.** Dnes je v `dev/.rbad.json` jen
  `verze`. Schéma se hýbe zhruba jednou za pět vydání; bez něj nelze poznat tvar dat v projektu.
- **b) Značka v seed souborech.** Generované soubory mají `<!-- RBAD:PROJEKTOVA-CAST -->`
  a `-Update` za ni nesahá. Seedy ji nemají, proto v nich procesní hlavička driftuje (položka 8).
  Se značkou se hlavička přegeneruje a data zůstanou.
- **c) Řetěz kroků `migrace/X.Y.Z.ps1`.** Jeden skript na vydání, idempotentní, s `-WhatIf`.
  Instalátor je spustí v pořadí od verze v manifestu po svoji.

Klíčová vlastnost **není**, že instalátor migraci uhodne — to neumí a umět nemá. Je to, že
**pozná, že krok chybí**, a místo tichého přeskočení se zastaví. To je dnešní díra: seed se
při `-Update` neřeší vůbec a projekt zůstane se starými pravidly, zatímco manifest hlásí
novou verzi.

### Závislost na pořadí

Migrace musí běžet **uvnitř transakce z položky 2 (F02)**. Migrační krok mění projektová data;
když spadne v půlce, je projekt rozbitý hůř než dnes. Pořadí je tedy dané: nejdřív obnovitelný
zápis, pak migrace. Opačně to nemá smysl dělat.

### Otázky na autora — s doporučením

Ke každé otázce je doporučení revizora a jeho odůvodnění.
**Stav: 23.3 potvrzena autorem 2026-09-21; 23.1 a 23.2 čekají.**

**23.1 — doporučuji celé číslo, ne verzi RBAD.** Klíčové je, že jde o **jinou práci** než
`verze`: `verze` vybírá, které kroky migrace pustit, `schema` hlídá, jaký tvar data reálně mají.
Kdyby se do `schema` psala verze RBAD, oba údaje vypadají zaměnitelně a někdo je dřív nebo
později začne porovnávat mezi sebou. Celé číslo se navíc porovná bez parsování semveru.

Čitelnost se neztratí: co které číslo znamená, patří do tabulky v `CHANGELOG.md`.

Zavést ho **až s prvním skutečným krokem migrace** (položka 8), ne teď — do té doby by to byla
jen ceremonie. Chybějící `schema` ve starším manifestu se čte jako `1`.

**23.2 — doporučuji řetěz; je bezpečnější než průchod po jedné.** Zní to opačně, ale rizika nejsou
symetrická. Řetěz řídí stroj: pořadí je dané, žádný krok se nevynechá. Průchod po jedné řídí
člověk, a ten verzi přeskočí, pustí je v jiném pořadí nebo v půlce skončí — a to je tichá
chyba, která se projeví až za týden. Strojové řazení tuhle třídu chyb odstraňuje celou.

Řetěz je ale bezpečnější jen se třemi vlastnostmi, bez nich ne:

1. **Každý krok idempotentní** — opakované spuštění nic nerozbije.
2. **Celý řetěz v jedné transakci** (položka 2) a `-WhatIf`, který vypíše plánované kroky dřív,
   než se sáhne na první soubor.
3. **Čistý pracovní strom jako podmínka.** Migrace odmítne běžet nad rozdělanou prací.

Složení kroků je pak testovatelné: kromě jednotlivých přechodů otestovat i nejdelší skok
z nejstarší podporované verze.

**23.3 — ROZHODNUTO (autor, 2026-09-21): žádná plošná záloha `dev/`, obnovovací záznam z položky 2 plus čistý git.**

Zálohovat celé `dev/` má tři vady: duplikuje to, co git umí líp; archiv sprintů může být velký;
a složka se zálohou zůstane v projektu ležet, dokud ji někdo omylem nezacommituje. Je to nepořádek,
který sám plodí další nálezy.

Správně je rozšířit mechanismus z položky 2 i na soubory, kterých se dotkne migrace — stejný
žurnál, stejná obnova. Vnější záchranná síť je **čistý pracovní strom** z bodu 23.2: když se
cokoli pokazí, `git checkout` vrátí všechno, a to i to, na co žurnál nedosáhl.

Jediná výjimka: **cíl, který není git repozitář.** Instalátor na to dnes umí upozornit. Tam
před migrací udělat zip `dev/` vedle projektu a cestu vypsat. Je to náhrada za git, ne doplněk
k němu.

Autor potvrdil s odůvodněním, že čistý strom před migrací **je** zálohou stavu před pokusem.
Oproti kopii `dev/` navíc pokrývá i soubory mimo `dev/`, kterých se migrace dotkne — například
přejmenovaný `CHANGES.md` z položky 20 nebo kořenové `README.md`.

---

## 22 — Skripty neprojdou parserem ve Windows PowerShell 5.1

**Zadáno:** 2026-09-21 z [REQUESTS.md](REQUESTS.md) (DEV symbolonu). **Ověřeno běhově.**

`install.ps1` zapisuje všechny soubory v UTF-8 **bez BOM**. Windows PowerShell 5.1 čte skript
bez BOM v systémové kódové stránce, takže česká diakritika v komentářích i řetězcích rozbije
parsování. `pwsh` 7 čte UTF-8 vždy, proto je tam ticho.

**Naměřeno** parserem PS 5.1.26100 nad `v0.11.0`:

| Skript | Chyb v PS 5.1 |
|---|---|
| `new-sprint.ps1` | 14 |
| `check-dev.ps1` | 13 |
| `install.ps1` | 8 |
| `claim-role.ps1` | 1 |
| `close-sprint.ps1` | 0 |
| `new-citace.ps1` | 0 |

Žádost mluvila jen o `claim-role.ps1`; ve skutečnosti neprojde ani samotný instalátor. Nuly
u posledních dvou jsou náhoda — jejich výpisy se v PS 5.1 stejně zobrazí rozsypaně.

**Varianty:**

- **a) BOM u `.ps1`.** Zapisovat skripty s `UTF8Encoding($true)`. Nejmenší zásah, PS 5.1 i pwsh
  čtou správně. Mění se tím otisky všech generovaných skriptů → při `-Update` je potřeba
  ošetřit, aby to nevypadalo jako ruční změna. `.gitattributes` drží LF, BOM tím nekolabuje.
- **b) ASCII v kódu.** Diakritiku vypustit ze skriptů a nechat ji jen v `.md`. Zhorší čitelnost
  výpisů pro uživatele.
- **c) Vyžadovat pwsh 7.** Deklarovat minimální runtime a v seedu to napsat. Nejlevnější, ale
  odřízne projekty na PS 5.1 — což je přesně ten, který žádost poslal.

**Rozhodnutí autora 2026-09-21:** PS 5.1 se podporuje, varianta a). Zapracováno mimo režim
BACKLOG, protože závada lámala už nainstalované projekty, ne budoucí práci.

**Zapracováno:**

- `install.ps1` zapisuje `.ps1` s BOM, `.md` a `.json` beze změny (bez BOM).
- Zdrojové skripty v `v0.11.0/` dostaly BOM, ať jdou spustit i přímo z repa.
- `tests/test-parser.ps1` hlídá BOM a průchod parserem v obou runtimes.

**Otisky v manifestu se nezměnily.** `Get-TextHash` hashuje text, ne bajty, a `ReadAllText`
BOM odstraní při čtení — `-Update` proto nehlásí ruční změnu a migrace není potřeba. Ověřeno.

**Nezapracováno z doporučení:** `#Requires -Version 5.1` v generovaných skriptech. Deklarace
minimálního runtimu patří k položce 15 (provozní profil), ne sem.

---

## 20 — Přejmenovat CHANGES.md na BACKLOG.md

**Zadáno:** 2026-09-21. **Stav: hotovo, vydáno ve 0.12.0 (2026-09-22).**

Autor považoval `BACKLOG.md` za srozumitelnější název než `CHANGES.md` a chtěl ho i v RBAD,
tedy včetně seedu, ne jen v kořeni repozitáře. Jméno se uvolnilo položkou 21.

**Rozsah — provedeno:**

- kořen: `CHANGES.md` → `BACKLOG.md`, odkazy v `AGENTS.md`, `README.md`, `REQUESTS.md`, `MERENI.md`,
- seed: `seed/CHANGES.md` → `seed/BACKLOG.md`,
- generované: `generovane/AGENTS.md`, `generovane/dev/**`, `close-sprint.ps1`, `new-sprint.ps1`,
- rozcestník `seed/README.md` řádek „co čeká na zapracování“,
- položka 17 (kontrola nedokončené položky) se již píše proti novému názvu.

**Dopad — rozbíjející změna.** Každý nainstalovaný projekt má vlastní `CHANGES.md` s projektovými
daty a `-Update` se seedu nedotýká, takže by přejmenování samo neproběhlo a projekt by zůstal
se starým souborem, na který už nic neodkazuje.

**Jak to dopadlo:**

- **Vydáno jako minor `0.12.0`, ne major `1.0.0`** (otázka 20.1). Upřesněno pravidlo verzování:
  dokud je RBAD v `0.x`, smí rozbíjet i minor, když má záznam oddíl **Migrace**. Jednička by
  signalizovala stabilitu, kterou framework po revizi s devíti skupinami závad nemá.
- **Migraci dělá `install.ps1 -Update` sám** (otázka 20.2). Postačila k tomu transakce z položky 2,
  kontrakt z položky 23 celý být nemusel. Krok je idempotentní, běží ve stejné transakci jako
  zbytek a při chybě se vrátí i přejmenování. Odkazy na starý název v **projektových** souborech
  nepřepisuje — jsou to cizí data — ale najde je a vypíše.
- **`BUGS.md` a ostatní se nepřejmenovávaly** (otázka 20.3). Jejich názvy nikdo nerozporoval
  a každé další přejmenování je další migrace navíc.
- **`new-sprint.ps1` přijímá oba názvy rozsahu**, ať jdou opsat rozsahy z archivních sprintů.

**Poznámka k provedení:** plošná záměna `CHANGES` → `BACKLOG` přepisuje i věty, které o starém
názvu **vyprávějí** — historické záznamy v `CHANGELOG.md` a rozbor téhle položky. Obojí se muselo
vrátit ručně. Při dalším přejmenování vyjímat `CHANGELOG.md` a oddíly rozborů předem.

Původní doporučení revizora znelo spojit tohle s položkami 8 a 14 do jednoho vydání „migrace“.
Nebylo potřeba: transakce z položky 2 stačila a přejmenování se stalo prvním skutečným článkem
řetězu z 23.2. Položky 8 a 14 zůstávají otevřené.

---

## Nezařazeno

Generátor registru zadání z hlaviček `Z-*.md`, lint `CHANGELOG.md`, linter sebestačnosti zadání,
kontrola, že existující `CLAUDE.md` obsahuje import `@AGENTS.md`.

## Podklady

- [arch-review.md](arch-review.md) — architektonická revize 0.10.1, zdroj položek 1–15.
- [revize/R-001-2026-09-21-instalator-a-skripty.md](revize/R-001-2026-09-21-instalator-a-skripty.md) — starší revize.
