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
| 60 | 2026-12-18 | **Víc autorů, každý se svým ARCH** — v projektu `strechy-zdroje` (RBAD 1.0.0) přibude druhý autor: vlastní klon, větev a ARCH, pushuje svou větev; MR a sloučení do `dev` a `main` dělá vlastník. 1.0.0 počítá s jedním autorem: srazí se číselné řady, přehledy, stav ARCH a otevřené sprinty | rozhodnuto 2026-12-18 (60.1–60.6): prefix pro všechny (`Z-KK-001`, staré bez prefixu jen ke čtení), vlastník rozhoduje MR, revize u každého autora, běžný merge, do 1.0.0; hotovo (1.0.0, nevydáno, [CHANGELOG](CHANGELOG.md)) — sprint 2026-12-18 uzavřen 2026-12-19 po revizi [R-005](revize/R-005-2026-12-18-sprint-vice-autoru.md), N1–N13 opraveno, N14 zamítnut; nasazeno do `strechy-zdroje`; otevřený detail k N5, zadání [docs](docs/zadani-vice-autoru.md) |
| 59 | 2026-12-10 | **Skills jako součást instalace** — projekt se má řídit skills autora (např. `unit-tests`) i mimo jeho osobní prostředí; `skills/` s indexem, vlastní skill jde přidat ad hoc, pravidla použití v `AGENTS.md`, při souběhu s místním skillem vyhrává novější verze. RBAD skills dnes vůbec nezná | rozhodnuto 2026-12-10 (59.1–59.5): `skills/` v RBAD, `unit-tests` a upravený `review-workflow-RBAD`, do 1.0.0; čeká na „pusť sprint“ |
| 58 | 2026-12-07 | **Citace jen pro obsah** — krátká odpověď na číslovanou otázku jde přímo do položky s datem a časem, čisté dotazy se nezapisují | zapsáno, čeká na rozbor |
| 57 | 2026-12-03 | **Push `dev` po převzetí a jeden commit za zadání** ([REQUESTS.md](REQUESTS.md), autor 2026-12-03 v ARCH symbolonu) — v symbolonu se ztratily tři týdny historie, které byly jen na jednom disku, protože pravidlo „nepushovat bez pokynu, ani na `dev`“ push nikdy nepustilo. Autor chce jeden push za předání a jeden commit za `Z-NNN`. Navržené slučování commitů přes `git reset --soft` s 1.0.0 nejde (hashe v zadání, sprintu a revizi) | hotovo (1.0.0, nevydáno, [CHANGELOG](CHANGELOG.md)) — sprint 2026-12-03 uzavřen 2026-12-03 po revizi [R-004](revize/R-004-2026-12-03-sprint-push-a-commit-za-zadani.md), 6 nálezů opraveno; 57.4 (pravidlo v symbolonu) provede ARCH symbolonu |
| 56 | 2026-11-29 | **Revize po každém sprintu, přednostně jiným dodavatelem** — ověření na pokyn autora: RBAD měl dvě nezávislé revize, obě 2026-09-21, a sedm verzí i rozpracovaná 1.0.0 po nich žádnou; symbolon tři cílené revize od Codexu na 234 sprintů, dohromady 18 nálezů, z toho 7 P1. Subagent `rbad-rev` nikdy neběžel. Autor rozhodl: revize po každém sprintu (Codex CLI nebo jiná cesta, jinak místní subagent bez kontextu), nálezy vyhodnotí a zařadí ARCH, při nejistotě eskaluje | hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno; sprint 2026-12-01 uzavřen 2026-12-03, revize R-003 vyřízena; úkol 9 (zkouška nad kopií symbolonu) autor odložil; otevřené zůstávají 56.1, 56.3, 56.5, 56.10 |
| 55 | 2026-11-29 | **Evidence po vzoru CLM** — autor chce do RBAD zapracovat princip evidence z `pki-ng` (`Evidence/`: `BUG`, `GAP`, `REQ`, `SPEC`, soubor na záznam, verze, otázky u textu). RBAD 1.0.0 má `P-NNN`, `B-NNN` a stav jako složku; druh pro dluh a rozhodnutí ani pro specifikaci nemá | rozhodnuto 2026-11-29 (55.1–55.6): druhy `REQ`/`BUG`/`GAP`/`SPEC` s pěti číslicemi, čtyři složky stavu, `GAP` místo `otevrene-otazky.md`, schvalování s výjimkou, do 1.0.0 — hotovo (1.0.0, nevydáno), [CHANGELOG.md](CHANGELOG.md) § Nevydáno; sprint 2026-12-01 uzavřen 2026-12-03 |
| 54 | 2026-11-29 | **Nápady z harness engineeringu bez rozhodnutí** — sedm bodů z `docs/napady-z-harness-engineeringu.md`, které nemají vlastní položku: důkazy o běhu v repozitáři, dvě cesty revize, kontrola zadání před GO skriptem, hlášky kontrol, nestabilní testy, tabulka pravidlo → vynucení, třídy rozhodnutí v `rbad-dev.md` | čeká — otázka 54.1 |
| 53 | 2026-11-29 | **Pilot před vydáním 1.0.0** — nad 1.0.0 není v RBAD záznam o žádném sprintu se subagentem; z BACKLOG 39 zbývá ověřit, že subagent zastaví místo hádání a co zahrnuje číslo tokenů; `MERENI.md` nemá pro 1.0.0 řádek | čeká — otázky 53.1, 53.2 |
| 52 | 2026-11-29 | **Drobné rozpory v šablonách 1.0.0** — seed `FRONTA.md` říká „jeden sprint = jeden cíl“; `dev/revize/README.md` zakazuje REV commit, který `rbad-rev.md` přikazuje; migrace neříká, kam přenést `dev/OTEVRENE.md`; `CHANGELOG.md` uvádí hotovou položku 31 jako zbývající | čeká na „zapracuj změny“ |
| 51 | 2026-11-29 | **Revize v rozsahu údržba** — REV se po vydání minor verze dívá zpět na kód a dokumentaci a zapisuje položky `P-NNN` se zdrojem `udrzba`; zadání `docs/zadani-rev-udrzba.md` | rozhodnuto autorem 2026-10-08 (podle hlavičky zadání) — čeká na „pusť sprint“ |
| 50 | 2026-11-29 | **`AGENTS.md` jako mapa s rozpočtem** — generovaná část nejvýš 100 řádků (šablona má dnes 271), každé pravidlo na jednom místě; zadání `docs/zadani-agents-jako-mapa.md` | rozhodnuto autorem 2026-10-07 (podle hlavičky zadání) — čeká na „pusť sprint“ |
| 49 | 2026-11-29 | **Invarianty kódu** — generovaný `tools/check-kod.ps1` čte tabulku invariantů z architektonického souboru, slot `-Lint` v cyklu zadání; zadání `docs/zadani-invarianty-kodu.md` | rozhodnuto autorem 2026-10-07 (podle hlavičky zadání) — čeká na „pusť sprint“ |
| 48 | 2026-11-29 | **Subagent ve vlastním worktree** — `rbad-dev` i `rbad-rev` pracují v izolovaném worktree na vlastní větvi; zadání `docs/zadani-worktree-izolace.md`, první ze čtyř. Řeší i souběh revize s vývojem ([REQUESTS.md](REQUESTS.md), 2026-10-05, problém 1) | rozhodnuto autorem 2026-10-08 (podle hlavičky zadání) — čeká na „pusť sprint“ |
| 47 | 2026-11-29 | **Změna zadání za běhu subagenta** — zbytek žádosti „zprávy mezi session se míjejí“ ([REQUESTS.md](REQUESTS.md), 2026-10-18): stálá DEV session v 1.0.0 není, ale pravidlo o změně zadání počítá jen s obnovením po eskalaci, ne se změnou, kterou autor přinese uprostřed běhu | čeká — otázka 47.1 |
| 46 | 2026-11-29 | **Obnova po kompresi kontextu a jazyk komunikace** ([REQUESTS.md](REQUESTS.md), 2026-09-27) — 1.0.0 řeší start po vyčištění a zápis před odpovědí; automatickou kompresi a jazyk, kterým se mluví s autorem, neřeší | čeká — otázka 46.1 |
| 45 | 2026-11-29 | **`close-sprint.ps1` počítá s místním časem bez posunu** ([REQUESTS.md](REQUESTS.md), 2026-10-25) — při přechodu na zimní čas odmítne uzávěrku („konec před začátkem“), při každém přechodu vyjde délka o hodinu špatně; v 1.0.0 beze změny | čeká — otázka 45.1 |
| 44 | 2026-11-29 | **Hook vlastnictví posuzuje soubor celý** — neumí projektovou část `AGENTS.md` (řádek 2 tabulky vlastnictví) ani tabulku *Zařazení* v `dev/revize/**` (řádek 5); ARCH commit s rolí neprojde a obchází se ([REQUESTS.md](REQUESTS.md), 2026-09-23 a 2026-10-05 problém 2) | čeká — otázka 44.1 |
| 43 | 2026-10-16 | **Neprázdná složka konceptu přepne instalaci do režimu „koncept už existuje“** — v jira-desktop-client stačil jen `koncept/podklady/` s původními dokumenty a instalátor nezaložil `koncept/README.md`, `01-cile.md` ani evidenci uvnitř konceptu; citace a otázky položil do kořene repa. Obešlo se odložením podkladů mimo a druhou instalací | hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno |
| 42 | 2026-10-07 | **Adopce existujícího repozitáře** — instalátor umí čistou složku a `-Update` vlastní instalace, ale ne projekt s ručně vedeným procesem (susceptor: vlastní `AGENTS.md`, `CHANGES.md`, `BUGS.md`, sprinty v kořeni `dev/`). Zkouška na kopii: jde to, ale na dvakrát, s `-Force` a čtyřmi ručními kroky | hotovo (1.0.0, nevydáno) — postup v [README.md](README.md); 42.6: jen postup, bez přepínače |
| 41 | 2026-10-01 | **Sprint jako dávka zadání** — dnes 1 sprint = 1 zadání (kanban, ne sprint) a po každém běží plné e2e; autor chce 4–5 zadání ve sprintu, po každém jen dílčí e2e dotčené části, plné e2e jednou na konci a smyčku oprav při regresi. Podnět ze symbolonu | hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno |
| 40 | 2026-09-27 | **Vložená instalace — celé RBAD v jedné ignorované složce** (např. `pki-ng/_dev/rbad/`), aby záznamy a artefakty neopustily stroj; kód zůstává v týmovém repu, jehož `AGENTS.md`/`CLAUDE.md` patří týmu | zamítnuto pro RBAD 1.x — autor 2026-09-27: v1.0.0 se nemění; rozbor slouží jako inspirace samostatné edice **RBAD-SE**, jejíž MVP vzniká přímo v `pki-ng/_dev/` |
| 39 | 2026-09-23 | **RBAD 1.0.0 podle `docs/new-dev-proces-v2.puml`** — zásadní koncepční změna: ARCH jediná stálá session, DEV a REV subagenti, požadavky, chyby a citace jako složky malých souborů. Zastřešuje 36 a 38 | hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno |
| 38 | 2026-09-23 | **Požadavky jako složka, stav = podsložka** — `BACKLOG.md` v symbolonu má 375 KB (≈ 100 tis. tokenů), čte se celý kvůli jedné položce. Místo souboru `dev/pozadavky/<stav>/P-NNN-*.md`, generovaný index; `CHANGELOG.md` se jen zapisuje skriptem, nečte. Odpověď na 36.19 | hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno |
| 37 | 2026-09-23 | **Session držitele role nejde spolehlivě oslovit** — jméno „Symbolon DEV“ má víc session (živá + staré Remote Control), `[ref]` živé se mění po restartu; status role neuvádí adresu ([REQUESTS.md](REQUESTS.md), ARCH symbolonu) | zavřeno — v novém modelu stálá DEV session není (36, souhrn) |
| 36 | 2026-09-23 | **Rozcestí podnětu a schválení zadání bez pravidla** — není určeno, kdy jde podnět přes rozbor v `BACKLOG.md` a kdy rovnou do `Z-NNN`, co autor schvaluje, a sebestačnost zadání nikdo nekontroluje. **36.1 rozhodnuto: vždy zadání**; model úplný, návrh procesu k revizi | hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno |
| 35 | 2026-09-23 | **Průběh sprintu se nedá zpětně zjistit** — deník je záměrně zakázaný a náhrada „průběh je v gitu“ nefunguje: práce bývá jeden commit a v okně sprintu jsou cizí commity ze sdíleného stromu | hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno |
| 34 | 2026-09-23 | **Spotřeba tokenů se nezaznamenává** — v symbolonu naposledy sprint 013 (18. 9.), od 014 prázdné; pole je nepovinné a ptá se na odhad při založení, ne na skutečnost při uzavření. Na poli stojí `MERENI.md` | hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno |
| 33 | 2026-09-23 | **Po zahájení sprintu se rozchází stav zadání a registr** — v symbolonu dvakrát po sobě (Z-011, Z-012): task přejde na `v práci`, registr zůstane `čeká` a `check-dev` hlásí chybu; `new-sprint.ps1` registr nesrovná a v cyklu DEV není krok se `sync-zadani` | hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno |
| 32 | 2026-09-23 | **Hook na vlastnictví padá a při dvou rolích nic nekontroluje** — `check-vlastnictvi.ps1` přiřadí `$null` do `[ValidateSet]` parametru; hlavně ale neumí zjistit, která session commituje ([REQUESTS.md](REQUESTS.md), ARCH symbolonu) | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.14.3 |
| 31 | 2026-09-23 | **Instalátor nepozná zastaralou hlavičku RBAD od ruční úpravy** — hlavička `dev/zadani/README.md` v symbolonu se vrátila na šablonu z 0.10.1 (otisk přesně sedí na starý manifest), a `-Update` ji přesto odmítl jako ruční změnu; pomohl jen `-Force` | hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno |
| 30 | 2026-09-23 | **`dev/.rbad.lock` zůstává v projektu** — zámek z 0.13.0 se otevře s `OpenOrCreate` a nikdy nesmaže; v symbolonu se objevil jako necommitnutý soubor | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.14.2 |
| 29 | 2026-09-23 | **`sync-zadani.ps1` maže značku projektové části** — přepisuje registr od `## Seznam`, značka je pod ním; příští `-Update` pak soubor odmítne jako ručně změněný. **Symbolon už je zasažený** (commit `b656a3f`) | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.14.2 |
| 28 | 2026-09-23 | **Zkušební migrace symbolonu 0.10.1 → 0.14.0 našla čtyři chyby** — otisk citlivý na CRLF, evidence citací odvozená mimo existující soubor, `check-dev` nerozumí registru v oddílech, `new-citace -WhatIf` hlásí zápis | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.14.1 |
| 27 | 2026-09-22 | **Nahrazení souboru selhávalo, když ho krátce držel jiný proces** — projevovalo se jako flaky test; nalezeno během celé sady | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 26 | 2026-09-22 | **Test souběhu jednou selhal a nešel reprodukovat** — `test-role-soubeh.ps1` v jednom běhu celé sady spadl, samostatně i v dalších pěti bězích prošel; příčina neznámá | čeká — příčina změřena 2026-10-16 (pomalý kritický úsek), k rozhodnutí |
| 25 | 2026-09-22 | **Projekt nedostával `.gitattributes`** — git na Windows převáděl zapsané LF na CRLF; nalezeno testem souběhu | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 24 | 2026-09-21 | **Pořadí klíčů v manifestu nebylo stabilní** — `-Update` beze změn mohl vyrobit jiný soubor; nalezeno regresní sadou | hotovo — [CHANGELOG.md](CHANGELOG.md) § 0.13.0 |
| 23 | 2026-09-21 | **Kontrakt migrace mezi verzemi** — zastřešuje 8 a 14; rozbor, co je deterministické a co potřebuje člověka | odloženo do vybudování nové struktury (38) |

---

## 60 — víc autorů, každý se svým ARCH

**Zadáno:** 2026-12-18, autor v chatu ARCH RBAD: *„mam na jednom projektu konkretne
c:\MyWork\_project\strechy-zdroje\ prizvaneho contributora, ktery mzue pracovat ve feature vetvi
komitovat pushovat ale ja delam MR a sluzuju do dev a main, on bude nad tim prepem pracovat stejne
jako jak s claude ale ted otazka kde se to mzue pobyt?“*

Oprava zadání (2026-12-18): *„ne tak to neni, muj kamarad bude pracovat nad tim jako uzivatel bude mit
sveho arch a ten bude resit, veci podobne jako ja, takze tady nejde o zadny dev“*. První návrh ARCH
(přispěvatel = externí DEV) autor zamítl.

**Stav:** rozhodnuto autorem 2026-12-18 (viz *Otázky na autora*). Kód se nemění do „pusť sprint“.

**Zadání v jedné větě.** Projekt má **víc autorů**. Každý má svůj klon, svou větev a svého ARCH
(a jeho DEV, REV) a vede celý proces RBAD sám. Vlastník projektu slučuje MR do `dev` a `main`.

**Ověření proti 1.0.0 (2026-12-18).** `strechy-zdroje` běží na 1.0.0 (manifest, aktualizace
2026-12-11), větve `dev` a `main` na GitHubu, sprint 010 běží. 1.0.0 předpokládá jednoho autora
a jednoho ARCH. Se dvěma by se rozbilo:
1. **Číselné řady.** `C-NNN`, `REQ/BUG/GAP/SPEC-NNNNN`, `Z-NNN`, sprint `NNN` a `R-NNN` přiděluje
   každý klon jako „nejvyšší + 1“. Dva klony dají stejná čísla: srazí se soubory při sloučení
   a odkazy (`REQ-00041`, `R-016 N3`, commit `Z-063: …`) by mířily na dvě různé věci.
2. **Odvozené přehledy** (`dev/evidence/INDEX.md`, `dev/SPRINTY.md`, registr `dev/zadani/README.md`,
   `FRONTA.md`) se při každém MR srazí, i když obsah sedí.
3. **Stav ARCH** `dev/agent-architekt.md` je jeden soubor pro jednoho ARCH; dva by si ho přepisovali.
4. **Otevřený sprint** v kořeni `dev/`: invariant „nejvýš jeden“ platí na větvi, po sloučení dvou
   větví s otevřeným sprintem by v `dev` byly dva.
5. **Kdo rozhoduje:** `AGENTS.md` zná jednoho „autora“, který rozhoduje obsah. Pole *Rozhodl*,
   citace a schválení `REQ`/`SPEC` nerozliší, kterým autorem.
6. **Push:** pravidlo z 57 pushuje `{{VETEV_VYVOJ}}` (`dev`). Přispěvatel `dev` pushovat nesmí,
   jeho „vývojová větev“ je jeho větev.

**Návrh ARCH.**
- **Identita autora v klonu:** místní, necommitovaný `dev/.rbad.local.json`: jméno autora (zkratka),
  pracovní větev (u vlastníka `dev`, u přispěvatele např. `feature/<zkratka>`). Bez něj se chová jako
  dnes (jeden autor). `install.ps1 -Autor <zkratka> -Vetev <větev>` ho založí.
- **Číselné řady bez srážek:** původně navrženy rozsahy podle autora; autor rozhodl **prefix autora**
  (60.1 níž).
- **Přehledy jsou odvozené:** po sloučení se přegenerují (`sync-zadani.ps1`, nový
  `sync-prehledy.ps1` nebo `check-dev -Oprav`), konflikt v nich se řeší přegenerováním, ne ručně.
  `.gitattributes` pro ně `merge=union` jen tam, kde je soubor čistě po řádcích.
- **Stav ARCH na autora:** `dev/agent-architekt-<zkratka>.md`; start po vyčištění čte svůj.
- **Sprint jen uvnitř větve:** MR jde až po uzavření sprintu (`close-sprint -Faze uzavreni`), takže do
  `dev` nikdy nepřijde otevřený sprint. `check-dev` to na větvi hlídá.
- **Rozhodování:** pole *Rozhodl* a citace nesou zkratku autora (`autor:rl`, `autor:kk`). Každý
  rozhoduje obsah své práce; **vlastník rozhoduje sloučením MR** a spory mezi autory. Sdílený
  koncept a architekturu mění každý ARCH, rozpor řeší vlastník při MR.
- **Push a MR:** jedno uzavření sprintu = jeden push **pracovní větve** (u vlastníka `dev`).
  Přispěvatel pak otevře MR do `dev`. Revize sprintu běží jako dnes u každého autora před uzavřením,
  vlastník při MR nemusí revidovat znovu.
- **Vztah k 48** (subagent ve vlastním worktree): jiný problém. 48 je víc pracovníků jednoho ARCH,
  60 je víc ARCH. Společné je jen „práce na vlastní větvi a sloučení“.

### Otázky na autora

**Rozhodnuto 2026-12-18:** 60.1 prefix pro všechny (s 60.1a, 60.1b); 60.2, 60.3, 60.4 a 60.6 podle
doporučení (autor: *„souhlas“*); 60.5 odpadla.

- **60.1 Číselné řady — rozhodnuto 2026-12-18: prefix autora** (autor: *„mne by se libil pis
  prefix“*; ARCH doporučoval rozsahy). Důsledky a návrh tvaru:
  - ~~Vlastník zůstává bez prefixu, prefix má jen další autor.~~ Nahrazeno upřesněním autora níž:
    prefix mají všichni; existující záznamy bez prefixu zůstávají a čtou se (60.1b).
  - Tvar `<druh>-<PREFIX>-<číslo>`: `Z-KK-001`, `REQ-KK-00001`, `C-KK-001`, `R-KK-001`, sprint
    `KK-001` (soubor `sprint-KK-001-…`), commit `Z-KK-001: …`. Prefix 2–4 velká písmena
    z `dev/.rbad.local.json`, ve sdíleném manifestu seznam použitých prefixů (aby se neopakoval).
  - Každý autor čísluje svou řadu sám od 1; srážka je vyloučená tvarem, ne domluvou.
  - Cena: všechny regexy a parsery čísel (nástroje, `check-dev`, hook, `Get-RbadCommitZadani`,
    odkazy `R-NNN Nk`, migrace) se rozšíří o volitelný prefix. Je to větší sprint než u rozsahů,
    ale formát zůstane čitelný a jednoznačný.
  - **60.1a Tvar:** *doporučuji s pomlčkou* `Z-KK-001`, ne `Z-KK001`: čitelnější a prefix se nedá
    splést s číslem. **Rozhodnuto 2026-12-18** podle doporučení (autor: *„souhlas“*).
  - **Upřesnění autora 2026-12-18:** *„a co to udelat jednotne tedy i ja  sprefixem? nicemu to
    nevadi a bude jedna maska“*. Prefix tedy mají **všichni autoři včetně vlastníka**, i v projektu
    s jedním autorem. Prefix je pak vždy povinný, takže `dev/.rbad.local.json` je povinný všude (60.5
    odpadá); u projektu s jedním autorem ho založí instalátor.
  - **60.1b Staré záznamy bez prefixu:** existující `Z-062`, `REQ-00041`, `R-016`, sprinty, citace
    a commity `Z-062: …` už jsou v textech, v revizích (ty se nepřepisují) a ve zprávách commitů
    (ty přepsat nejde). *Doporučuji:* nové číslo vždy s prefixem (jedna maska pro tvorbu), staré
    zůstanou jak jsou a nástroje je dál umí **číst** (`Z-062` = starý záznam bez autora). Přečíslovat
    je migrací by rozbilo odkazy v revizích a v historii gitu. **Rozhodnuto 2026-12-18** podle
    doporučení (autor: *„souhlas“*).
- **60.2 Kdo rozhoduje obsah:** *doporučuji: každý autor svou práci, vlastník sloučením MR a ve sporu*.
  Nebo má mít přispěvatel u `REQ`/`SPEC` schválení od vlastníka už před sprintem?
- **60.3 Revize u přispěvatele:** *doporučuji stejnou povinnou revizi po sprintu u něj* (jeho Codex nebo
  `rbad-rev`), aby MR přišel už revidovaný. Vlastník při MR revizi neopakuje, jen ji čte.
- **60.4 Sloučení MR:** *doporučuji běžný merge, ne squash.* Commity `Z-NNN` a hashe v záznamech
  přispěvatele musí po sloučení zůstat platné; squash by je zneplatnil (stejný důvod jako v 57).
- **60.5 Kdy je identita `dev/.rbad.local.json` povinná:** ~~jen při víc autorech~~ **odpadá**:
  s prefixem pro všechny je povinná vždy (60.1); u projektu s jedním autorem ji založí instalátor.
- **60.6 Verze a pořadí:** mění manifest, nástroje přidělující čísla, stav ARCH a pravidla. Po 60.1
  dostanou prefix nová čísla ve všech projektech; staré záznamy se dál čtou, nic se nepřejmenuje,
  takže projekt se nerozbije, tedy minor, *do rozpracované 1.0.0*. `-Update` si vyžádá prefix
  (`-Prefix RL`) a založí `dev/.rbad.local.json`. `strechy-zdroje` pak migrovat přes `-Update`.
- **Do rozhodnutí v `strechy-zdroje`:** dokud to RBAD neumí, přispěvatel by **neměl zakládat záznamy,
  zadání ani sprinty** (srazily by se čísla). Bezpečné je jen: jeho ARCH čte, rozebírá a navrhuje do
  popisu MR nebo vlastníkovi. Pravidlo zapíše ARCH projektu do § *Zásady projektu*.

### Sprint: převzetí dávky A (2026-12-18)

- **Dávka A převzata.** Testy `test-autori` prošly 10/10, na kódu před změnou selhaly všechny.
- **Implementační detaily, rozhodl ARCH:**
  - **60.A:** `FRONTA-<P>.md` zůstává `sdilene` jako dřív `FRONTA.md`. Zapisují do ní i nástroje
    DEV a scénář 32 to ověřuje.
  - **60.B:** migrace instalátorem ponechá stávajícím záznamům starý tvar čísla, nepřečíslovává je
    (60.1b).
- **Nález mimo rozsah, opravit v dávce B:** `new-revize.ps1:659` čte čas běhu přes
  `[datetime]::Parse`. Pwsh 7 načte ISO čas z `beh.json` jako DateTime a převede ho na text
  `12/18/2026 …`, který česká kultura od 13. dne v měsíci nepřečte. Kvůli tomu padá scénář
  „cesta codex“ v `test-revize`, i na kódu před sprintem. Opravu do dávky B zařadil autor
  (autor: *„oprav“*).
- **Dávka B převzata.** `tests/run.ps1` prošel celý (7 sad, `test-autori` 14/14, `test-revize`
  30/30); nové scénáře na kódu před dávkou selhaly.
- **Revize [R-005](revize/R-005-2026-12-18-sprint-vice-autoru.md)** (Codex `gpt-6.2-sol`):
  14 nálezů, P1: 7, P2: 6, P3: 1. Zařazení ARCH:
  - **opravit v tomto sprintu:** N1–N13. Namátkou ověřeno v kódu: N2 (`install.ps1:588` pustí
    obsazený prefix s `-Force`) a N4 (`install-hooks.ps1:86` čte `$IsLinux`, které v PS 5.1
    se StrictMode neexistuje).
  - **zamítnout:** N14 (P3). Zadání chtělo `git mv`, ale migrace podle R-002 N1 nesahá na index.
    Volba DEV je správná a zadání se v tom opravuje.
  - **Opravné kolo hotovo (2026-12-19):** N1–N13 opravené. Každý nález má nový scénář
    v `test-autori`; proti stromu před opravou jich selhalo všech 18. Dílčí běhy DEV prošly.
  - **Otevřené k N5 (implementační, na později):** sprint uzavřený `-BezRevize`, který změnil
    kód, blokuje `-PredMR` trvale. Návrh ARCH: blok zruší pozdější platná revize autora, jejíž
    rozsah ten sprint pokrývá. Do té doby se `-BezRevize` u změny kódu nepoužívá.
- **Nasazení (autor, 2026-12-19, bez celé sady testů):** `strechy-zdroje` upgradované
  `-Update -Prefix RL`, `check-dev` čistý. Session strechy-zdroje-ARCH dostala pokyn znovu
  načíst instrukce, commitnout upgrade, pushnout `dev` a pokračovat ve vývoji. Celou sadu RBAD
  pouští ARCH paralelně; při zelené se RBAD commitne a pushne (autor: *„jak dojedou po nasazeni
  testy take RBAD pushni“*).
- **Uzavřeno 2026-12-19 03:40:** celá sada RBAD paralelně zelená (parser, texty, instalátor 42,
  role 15, konzistence 39, revize 30, autoři 32). `strechy-zdroje` commitnulo upgrade (`3e332ab`,
  `4e6d8f9`, `69caf24`) a pushnulo `dev`; další sprint nepustilo, čeká na pokyn autora.
- **Změna postupu testů (autor, 2026-12-19):** *„jeden test na konci tebou, dev pousti dilci
  testy toho ceho se prace tyka ne vse ty pak poustes cele a resisi regrese ktere pak eskalujes
  zpet na dev aty je poustis paralelne nemusi bezet za sebou“*. Platí hned i pro běžící opravné
  kolo, DEV dostal zprávu. Pravidlo je v [AGENTS.md](AGENTS.md) § *Testy ve sprintu*. Zatím
  ARCH pouští sady paralelně ručně; aby to uměl sám `tests/run.ps1`, je potřeba nová položka.
- **Implementační detaily z dávky B, rozhodl ARCH:**
  - ~~Převedený záznam bez prefixu bere `check-dev` za starý, až když ho zná git (index nebo
    HEAD).~~ Nahrazeno opravou R-005 N3: index nestačí, starý je jen záznam známý v commitu nebo
    zapsaný instalátorem v manifestu jako převedený.
  - Dřívější dlouhé řádky generovaného Markdownu, které se prodloužily o prefix, se nezalamují.
    Nové texty limit 100 znaků dodržují.

---

## 59 — skills jako součást instalace

**Zadáno:** 2026-12-10, autor v chatu ARCH RBAD:
- *„jak jsou v tom RBAD reseny skilly? mame je zavedene? priklad mam nejkay prompt/skill pro unit
  testy jak je dleat a chtel bych aby se tento framework podle nich ridil“*
- *„ted by mel jit cely RBAD kamaradovy na test a ten je nema a nema to ani nastaveno a potreboval
  bych aby dodrzoval neco i kdzy to pujde mimo me personalizovane prostredi“*

- Opravy návrhu (2026-12-10): *„pouzivej anglcike terminy obecne takze /skills, dale pak by mel byt
  nekde nejaky skills index, aby si mohl nejaky skill pridat sam adhoc proste jej nakopiruje a uvede
  do indexu skillu … a v agnets pak rules pro pouziti skillu, zamerne nebudu menit jejich nazev
  a format verze takze pokdu ai anjde soubeh s lokalnimi skylly stejneho promptu ad pouzije ten
  lepsi asi rozumej novejsi“*

**Stav:** rozhodnuto autorem 2026-12-10: 59.2 (viz níž), 59.1 a 59.3–59.5 podle doporučení ARCH
(*„souhlas“*). Kód se nemění do „pusť sprint“.

**Ověření (2026-12-10).**
- RBAD skilly nezná: `v1.0.0/` ani instalátor slovo skill neobsahují.
- Skilly autora leží jen v osobních složkách (`~/.claude/skills/`, u Codexu obdobně). Na cizím
  počítači chybí.
- `rbad-dev` nemá omezené nástroje, takže skill použít smí. Nic mu to ale neukládá; rozhoduje jen
  shoda popisu skillu s úkolem.
- Skill `unit-tests` je obecný. Jediná projektová zmínka je v historii verzí (`pki-ng`, ř. 13 postupu
  existing-code).
- Verze skillu `unit-tests` je v názvu souboru promptu (`references/development/unit-test-development-v4.md`,
  `…/unit-test-existing-code-v7.md`); `SKILL.md` vlastní pole verze nemá. Kanonický prompt čte z `H:\`
  a bez něj ze zrcadla v `references/`. Na cizím počítači tedy poběží ze zrcadla, což je správně.

**Návrh ARCH (po opravách autora).** Skill, který má projekt dodržovat, cestuje s RBAD, ne s autorem.
Termíny jsou anglicky: `skills/`, `INDEX.md`, `-Skills`.
- **RBAD:** složka `skills/<name>/` v kořeni repozitáře, verzovaná s RBAD, a `skills/INDEX.md`.
  Názvy a formát verzí autor nemění, takže kopie v RBAD a osobní skill jdou porovnat.
- **Projekt:** instalátor parametrem `-Skills unit-tests` zkopíruje vybrané skills do `skills/<name>/`
  projektu a zapíše je do `skills/INDEX.md`. `-Update` je obnoví.
- **Index skillů** `skills/INDEX.md`, jeden řádek na skill: Skill · Verze · Zdroj (`rbad` / `projekt`)
  · Kdy použít · Role.
  - Řádky `rbad` udržuje instalátor nad značkou, stejně jako generovanou část `AGENTS.md`.
  - Pod značkou jsou vlastní skills projektu a `-Update` je nemění. **Vlastní skill se přidá ad hoc:**
    nakopíruje se složka do `skills/` a připíše řádek do indexu. Nic dalšího.
  - Vlastnictví: skills ze RBAD nikdo (oprava v RBAD), vlastní skills a jejich řádky ARCH.
- **Pravidla v `AGENTS.md`** (generovaná sekce *Skills*):
  - Před úkolem agent projde `skills/INDEX.md`. Když úkol odpovídá sloupci *Kdy použít*, nebo když
    zadání skill jmenuje, přečte celý `SKILL.md` a řídí se jím.
  - **Souběh s místním skillem stejného názvu** (osobní `~/.claude/skills`, Codex apod.): použije
    **novější verzi**; při shodě kopii z projektu. Kterou verzi použil, napíše do zprávy.
  - Skill nemění role a rozsah: pravidla RBAD mají přednost. Tvrdé zastávky skillu („operátor
    schválí“) jsou eskalace DEV → ARCH → autor; DEV sám nic neschvaluje.
  - Důkazy, které skill žádá (u `unit-tests` matice spec → test, baseline, kontrola mutací), patří
    do Výsledku zadání a ARCH je kontroluje při převzetí.
- **Kontrola:** `check-dev` ověří, že každý řádek indexu má složku se `SKILL.md`. Na složku bez
  řádku a na skill `rbad`, jehož kopie se liší od RBAD, upozorní.

**Další skills autora (průzkum ARCH 2026-12-10, čtení `SKILL.md`).** Všechny čtou kanonický prompt
z `H:\` a bez něj zrcadlo v `references/` s verzí v názvu (`-vN`), takže pravidlo „novější vyhrává“
na ně sedí. `synced/` jsou skills Anthropicu, ne autora.

| Skill | Co dělá | Do RBAD? |
|---|---|---|
| `unit-tests` | psaní a oprava unit testů, development / existing-code | **ano, první vlna** (DEV) |
| `review-workflow` | revize kódu podle zadání, existujícího kódu, dokumentu před implementací | **ano, jako upravený `review-workflow-RBAD`** (REV, rozhodnuto 59.2): `code-implementation-review` na revizi sprintu, `spec-review` na revizi návrhu `SPEC`; záznam má tvar `dev/revize/` (R-NNN, P1–P3), ne vlastní artefakt v `review/` |
| `task-workflow` | tři fáze s tvrdými zastávkami nad Jira TASK_ID | **ne**: je to souběžný proces k evidenci → zadání → sprint; obojí naráz by se přetahovalo o fáze a záznamy. Nanejvýš inspirace |
| `technicke-zadani` | technická specifikace pro Confluence | **ne jako výchozí**: výstup je pro Confluence a RBAD má vlastní šablony zadání a `SPEC`. Projekt, který Confluence používá, si ho přidá ad hoc přes index |
| `ai-big-arch-assistent-engine` | SPEC / PLAN / TASKS z nápadu, s branami | **zatím ne**: je ve stavu `development-draft` bez ověření a překrývá se s rolí ARCH. Kandidát pro ARCH u velkého nového projektu, až bude ověřený |
| `symbolon-md` | Markdown pro editor Symbolon | **ne**: osobní nástroj autora, u cizího uživatele bez Symbolonu nemá smysl |

### Otázky na autora

**Rozhodnuto 2026-12-10:** 59.2 podle odpovědi níž; 59.1, 59.3, 59.4 a 59.5 podle doporučení
(autor: *„souhlas“*).

- **59.1 Kanonická kopie:** *doporučuji RBAD (`skills/`)*, protože kamarád dostane jen RBAD.
  Osobní skill se z ní synchronizuje, nebo naopak, to je na tobě; pravidlo „novější vyhrává“ platí obojím směrem.
- **59.2 Které skills — rozhodnuto 2026-12-10** (autor: *„souhlas, review-workflow by upravil do podoby
  review-workflow-RBAD a prizpusobil, ostatni souhlasim ze sem nepatri delaji metodilu kterou zde uz
  ARCH sam ridi nepotrebuje to“*):
  - `unit-tests` jde do RBAD beze změny (DEV);
  - `review-workflow` se upraví na vlastní skill **`review-workflow-RBAD`**: postup revize z originálu,
    formát a umístění záznamu podle `dev/revize/` (R-NNN, P1–P3), revizor nic neopravuje;
  - `task-workflow`, `technicke-zadani`, `ai-big-arch-assistent-engine` a `symbolon-md` do RBAD
    nepatří: řídí metodiku, kterou v RBAD vede ARCH sám.

  Důsledek: `review-workflow-RBAD` má jiný název než originál, takže pravidlo „při souběhu vyhrává
  novější verze“ se na něj nevztahuje. Je to samostatný skill, který RBAD vlastní a verzuje; změny
  v originálu do něj ARCH přenáší ručně.
- **59.3 Kdy povinně:** *doporučuji: když ho zadání jmenuje, nebo když úkol odpovídá sloupci Kdy použít*.
  ARCH ho u zadání s testy jmenuje výslovně, aby to nezáviselo na úsudku DEV.
- **59.4 Kde v projektu:** *doporučuji jen `skills/` v kořeni*, čitelné pro každého agenta. Claude Code
  sám načítá jen `.claude/skills/`. Zrcadlo tam by přidalo nativní načtení a `skills:` ve frontmatteru
  `rbad-dev`, ale i druhou kopii, kterou by musel ad hoc přidávající uživatel udržovat. Pravidlo
  v `AGENTS.md` čtení zajistí i bez něj.
- **59.5 Verze:** nová složka, index a parametr jsou podle semver minor, takže *doporučuji do rozpracované
  1.0.0*, aby ji kamarád zkoušel už s nimi.

---

## 58 — citace jen pro obsah

**Zadáno:** 2026-12-07, autor v chatu ARCH RBAD (*„zapiš jenom“*). **Stav:** zapsáno, rozbor
a otázky zatím nebyly. Kód se nemění do „pusť sprint“.

**Návrh autora (doslova):**

> Návrh pro RBAD:
> - Citace jen pro obsah: nový nápad, pravidlo, změna směru, výhrada nebo odpověď, která něco upřesňuje svými slovy.
> - Krátká odpověď na číslovanou otázku se zapíše přímo do položky s datem a časem, třeba → ano (autor, 2026-12-07 01:32), bez samostatné citace. Pole Rozhodl pak odkazuje na položku.
> - Čistě dotazy se nezapisují vůbec.

---

## 57 — push `dev` po převzetí a jeden commit za zadání

**Zadáno:** 2026-12-03 z [REQUESTS.md](REQUESTS.md) (autor v ARCH symbolonu: *„ano, 1 předání 1 push“*,
*„já bych očekával 1 commit za jednu Z-xxx“*). **Stav:** rozhodnuto autorem 2026-12-03 (*„ano, souhlasím
se všemi doporučeními“*): návrh A a B platí, otázky 57.1–57.4 podle doporučení. Kód se nemění do „pusť sprint“.

**Podnět.** V symbolonu 2026-11-29 zmizela část `.git/objects`. `dev` byl na GitHubu naposledy u 0.74.0;
0.75.0 a Z-193 až Z-203 byly jen na jednom disku. Soubory přežily v pracovním stromu, historie ne.
ARCH RBAD to 2026-12-01 potvrdil čtením: `git fsck` hlásí 134 chybějících objektů včetně stromu HEAD.

**Ověření proti 1.0.0.** Podrobně u žádosti v REQUESTS.md. Shrnutí:
- Push 1.0.0 dál zakazuje (`AGENTS.md` § *Větve*, `rbad-dev.md`). Žádost platí beze změny.
- „Předání“ z 0.14.3 v 1.0.0 neexistuje. Nejbližší je **uzavření sprintu**: DEV odevzdal, revize proběhla,
  nálezy jsou zařazené a P1 opravené.
- Slučování commitů po sprintu (`git reset --soft`) **nejde**: hash zapisuje `set-zadani.ps1` do zadání
  a do *Průběhu zadání*, revize drží revidovaný commit a uzavření ho kontroluje přes
  `git merge-base --is-ancestor`. Přepsaná historie by uzavření rozbila. Podmínka „během sprintu
  commituje jen DEV“ v 1.0.0 neplatí, protože ARCH commituje evidenci a záznam revize.

### Návrh ARCH

**A. Push.** „Jedno uzavření sprintu = jeden push `{{VETEV_VYVOJ}}`.“
- Pushuje **ARCH** hned po `close-sprint.ps1 -Faze uzavreni` a commitu uzávěrky. Je poslední v řetězu
  a ví, že práce prošla ověřením i revizí. Subagenti (`rbad-dev`, `rbad-rev`) nepushují nikdy.
- Skript nepushuje. Platí stejná zásada jako „skript nikdy sám necommituje“: zápis mimo stroj dělá agent.
  `close-sprint.ps1 -Faze uzavreni` na konci vypíše příkaz pro push. `check-dev.ps1` varuje, když
  není otevřený sprint a `{{VETEV_VYVOJ}}` má commity, které na `origin/{{VETEV_VYVOJ}}` nejsou.
- Nepushuje se, když uzavření neprošlo. Zelené plné ověření je podmínkou odevzdání, takže zvláštní
  kontrolu push nepotřebuje.
- `{{VETEV_VYDANI}}` a značky dál jen při vydání na pokyn autora.

**B. Jeden commit za zadání bez přepisu historie.** Autor chce čitelnou historii. Ta jde zajistit
dřív, než na commit cokoli odkáže:
- DEV commituje **jednou za zadání**, až je hotové a dílčí ověření prošlo. Zpráva je
  `Z-NNN: <název zadání>`. Průběžné commity během zadání nedělá. V 0.14.3 chránily proti přepsání
  druhou session ve sdíleném stromu. V 1.0.0 zapisuje kód jen jeden subagent a ARCH píše jen do svých
  souborů, takže ten důvod odpadá.
- Procesní zápisy (`set-zadani.ps1`, záznam sprintu, úlomek změn) jdou do commitu odevzdání
  `Sprint NNN: odevzdáno`. Do commitu zadání nepatří, protože ten hash potřebují.
- Opravy po regresi nebo po revizi mají vlastní commit `Z-NNN: oprava …` (u revize s `R-NNN Nk`).
  Historie sprintu pak vypadá takhle: `Z-031`, `Z-032`, `Sprint 012: odevzdáno`, `Z-032: oprava R-005 N1`,
  `Sprint 012: uzavřeno`. Celou stopu zadání vypíše `git log --grep '^Z-032'`.
- `close-sprint.ps1 -Faze odevzdani` ověří, že každé hotové zadání má v rozsahu sprintu právě jeden
  commit `Z-NNN:` a další jen jako `Z-NNN: oprava`.

**Vztah k 48 (subagent ve vlastním worktree).** Slučitelné. Commity podle B vzniknou na větvi subagenta,
ARCH ji při uzavření začlení do `{{VETEV_VYVOJ}}` a pak pushne. 48 jen mění, kde se commituje.

**Verze.** Nové pravidlo a dvě kontroly jsou podle semver minor, takže patří do rozpracované 1.0.0.

### Otázky na autora

**Rozhodnuto 2026-12-03:** autor přijal všechna čtyři doporučení (*„ano, souhlasím se všemi doporučeními“*).
57.1 push jen po uzavření sprintu · 57.2 varianta B, opravné commity `Z-NNN: oprava …` v pořádku ·
57.3 odevzdání špatný tvar commitů odmítne · 57.4 v symbolonu do migrace pravidlo v projektové části
`AGENTS.md`, provede ARCH symbolonu.

- **57.1 Kdy pushovat:** *doporučuji jen po uzavření sprintu*, jak jsi řekl („po převzetí otestované práce“).
  Druhá možnost je pushovat i po odevzdání. Okno, kdy je práce jen na disku, by se tím zkrátilo
  o dobu revize a oprav, typicky hodiny, někdy den. Na `dev` by se ale dostal kód před revizí.
- **57.2 Jeden commit za zadání:** *doporučuji B* (jeden commit na konci zadání, procesní zápisy
  v commitu odevzdání, opravy zvlášť) místo slučování po sprintu, které s revizí v 1.0.0 nejde.
  Souhlasíš, že opravné commity `Z-NNN: oprava …` jsou v pořádku?
- **57.3 Kontrola tvaru commitů:** *doporučuji, aby odevzdání chybu odmítlo*, ne jen varovalo. Je to
  deterministické a subagent to po odmítnutí sám opraví (`git commit --amend` u posledního zadání).
- **57.4 Symbolon do migrace:** symbolon běží na 0.14.3 a 1.0.0 ještě není vydaná. *Doporučuji* do té
  doby zapsat pravidlo „po převzetí poslední práce dávky ARCH pushne `dev`“ do projektové části
  `AGENTS.md` symbolonu (§ *Zásady projektu*, píše ARCH symbolonu). Bod B tam bez úpravy nástrojů
  nejde a počká na migraci.

### Sprint 2026-12-03

Zadání [docs/zadani-push-a-commit-za-zadani.md](docs/zadani-push-a-commit-za-zadani.md), jedna dávka
(A push, B jeden commit za zadání, C vlastník `dev/revize/.gitignore`). DEV odevzdal 2026-12-03:
podle jeho zprávy prošly všechny sady (118 scénářů) a 6 ze 7 nových scénářů na původním kódu selhalo.
Sedmý hlídá tichý přeskok bez `origin`, takže selhat nemohl. Revize R-004 (Codex) běží.

**Volby DEV bez zadání (vratné, ARCH je přijímá):**
- kontrola commitů jen při odevzdání se stavem `hotovo`;
- u `-Jedine` se kontroluje existence commitu, ne hash v *Průběhu*;
- opravný commit nemůže být prvním commitem zadání;
- `set-zadani` kontroluje jméno commitu jen u `hotovo`;
- příkaz uzávěrky je jeden řádek `git add -A -- <cesty>; git commit … -- <cesty>`.

**Otázky DEV a rozhodnutí ARCH (implementační detail):**
- **57.5** Jak se jmenuje rozdělaný commit blokovaného zadání. *Nechat beze změny.* Blokované zadání
  se dokončuje až v dalším sprintu a jeho dřívější commit leží před Výchozím commitem, takže kontrolu
  nerozbije.
- **57.6** Po části C první commit po `install.ps1 -Update` míchá `dev/revize/.gitignore` (ARCH)
  s generovanými soubory a hook bez role ho odmítne. *Rozhodnuto se zařazením R-004 N3:* instalátor
  vypíše dva commity, generované soubory zvlášť a `.gitignore` s rolí ARCH zvlášť. Výjimka v hooku
  se nezavádí.

**Revize [R-004](revize/R-004-2026-12-03-sprint-push-a-commit-za-zadani.md)** (Codex `gpt-6.1-sol`,
2026-12-03): 6 nálezů. ARCH všechny ověřil čtením kódu a zařadil k opravě v tomto sprintu.

| Nález | P | Zařazení ARCH |
|---|---|---|
| N1 `-Jedine` nezapíše hash commitu do *Průběhu* | P1 | opraveno, ověřeno 2026-12-03: zkratka zapíše commit do *Průběhu* i Výsledku |
| N2 commit `Z-001, Z-002: …` bez slova oprava unikne | P1 | opraveno, ověřeno 2026-12-03: víc zadání jen u opravy, jinak chyba |
| N3 `.gitignore` ARCH blokuje commit po `-Update` | P2 | opraveno, ověřeno 2026-12-03: instalátor vypíše dva commity (57.6), test je spustí s hookem |
| N4 bez hotových zadání se nekontrolují opravy cizích | P2 | opraveno, ověřeno 2026-12-03 |
| N5 Výchozí commit se neověřuje jako předek HEAD | P2 | opraveno, ověřeno 2026-12-03: neexistující, poškozený i nepříbuzný = chyba; celá historie jen u značky `žádný (repozitář bez commitu)` |
| N6 název větve ve vypsaném pushi bez uvozovek | P2 | opraveno, ověřeno 2026-12-03: jednoduché uvozovky, větev z manifestu; i v `check-dev` |

**Uzavřeno 2026-12-03.** Každá oprava má scénář, který na kódu před opravou selhal (7 scénářů,
citace ve zprávě DEV). Celé `tests/run.ps1` jsem pustil sám při převzetí: 6 sad, 125 scénářů,
kód 0. Volby DEV bez zadání ARCH přijímá. Nejdůležitější je, že `close-sprint` a `check-dev` berou
název větve z manifestu (`hodnoty.VETEV_VYVOJ`), ne ze zástupného symbolu. Bez manifestu
`check-dev` push nekontroluje.

---

## 56 — revize po každém sprintu, přednostně jiným dodavatelem

**Zadáno:** 2026-11-29 (autor: *„A ještě bych chtěl ověřit, jak používáme roli revizora.“*).
**Stav:** směr rozhodnut autorem 2026-11-29 (viz *Rozhodnutí autora*), rozhodnuty i 56.4 a 56.6–56.9;
**sprint běží od 2026-12-01** (autor: *„pusť sprint“*), viz *Sprint 2026-12-01* níž.
Otevřené otázky 56.1, 56.3, 56.5 a 56.10. Otázku 56.2 rozhodnutí nahradilo.
Specifikace: [docs/spec-evidence-a-revize-po-sprintu.md](docs/spec-evidence-a-revize-po-sprintu.md)
(společná s 55), verzi 0.3 autor schválil 2026-11-30 („Ano, schvaluji“). Zadání sprintu:
[docs/zadani-evidence-a-revize.md](docs/zadani-evidence-a-revize.md).

**Sprint 2026-12-01.** Čtyři dávky (A–D) dělal subagent s čerstvým kontextem, ARCH každou zkontroloval;
celé `tests/run.ps1` po dávce D prošlo. Rozhodnutí ARCH během sprintu: schválení `SPEC` chce rozhodnutí
u všech nálezů revize návrhu i při shodném otisku a revizi potvrzenou `new-revize.ps1 -Zaver`;
`get-otazky.ps1` vypisuje i otevřené `GAP`; uzavření ověřuje, že revize pokrývá to odevzdání, které
revidovala (opravy po ní spadnou do rozsahu další revize). Revize na pokyn autora a před vydáním zůstává
ruční; nástroj pro ni rozsah nemá (pokračování, zatím bez čísla).

Revize sprintu: Codex, [revize/R-003](revize/R-003-2026-12-01-sprint-evidence-a-revize.md)
(`gpt-6.1-sol`, 15,3 min, jen pro čtení, strom beze změny), 13 nálezů, P1: 10, P2: 3. Zařazení:

| Nález | Rozhodnutí | Stav |
|---|---|---|
| N1 obnova po přerušeném úklidu žurnálu | opravit v tomto sprintu | opraveno, ověřeno 2026-12-01 |
| N2 tabulka uvnitř položky jako registr | opravit v tomto sprintu | opraveno, ověřeno 2026-12-01 |
| N3 `\|` v buňce registru | opravit v tomto sprintu | opraveno, ověřeno 2026-12-01 |
| N4 pole Ověřeno jde vyrobit ručně | **zamítnuto** autorem 2026-12-01 („ok go“ na návrh ARCH): úmyslný podvrh je mimo model hrozeb; doplněno do specifikace kap. 6 (verze 0.4) | zamítnuto |
| N5 zdroj jen v závorce | opravit v tomto sprintu | opraveno, ověřeno 2026-12-01 |
| N6 prázdné `A:` jako odpověď | opravit v tomto sprintu | opraveno, ověřeno 2026-12-01 |
| N7 zmínka revize v historii stačí | opravit v tomto sprintu: řádek historie musí jmenovat existující nález té revize. Zbytek (vazba každé změněné věty) posoudí autor při schválení, spec § 5.7 | opraveno, ověřeno 2026-12-01 |
| N8 `-Pridat` bez vazby na nález | opravit v tomto sprintu: `-Pridat` chce nález platné revize sprintu. Kontrola 2026-12-01 našla obejití přes `-Vratit`; po revizi chce `-Nalez` i `-Vratit` | opraveno, ověřeno 2026-12-01 |
| N9 kontrola zdroje se starou hlavičkou | opravit v tomto sprintu | opraveno, ověřeno 2026-12-01 |
| N10 PS 5.1 čte manifest jako CP1250 | opravit v tomto sprintu | opraveno, ověřeno 2026-12-01 |
| N11 nevyplněná šablona projde `-Zaver` | opravit v tomto sprintu | opraveno, ověřeno 2026-12-01 |
| N12 `rbad-rev` zakazuje číst evidenci pro revizi návrhu | opravit v tomto sprintu | opraveno, ověřeno 2026-12-01 |
| N13 test cizího sprintu nic nezkouší | opravit v tomto sprintu | opraveno, ověřeno 2026-12-01 |

**Stav (2026-12-01 21:30).** Nic není commitnuté.
- **Dávka E převzatá.** Nezávislý subagent prošel opravy proti R-003: N1–N3, N5, N6 a N9–N13 opravené
  s testem. N7 má zbytek, který posoudí autor při schválení (spec § 5.7). N8 šel obejít přes `-Vratit`;
  opraveno v dávce F (`-Vratit` po revizi chce `-Nalez`, `close-sprint` kontroluje vazbu i u vrácených
  zadání), reprodukce před opravou selhala. Idempotence N1 platí, „opakovaný `-Update` mění manifest“
  byl souběžně upravený `seed/CHANGELOG.md`, ne chyba.
- **N4 zamítnutý autorem**, specifikace 0.4 doplněná o model hrozeb.
- `tests/run.ps1` po dávce F: 6 sad, 111 scénářů, vše prošlo.
- **Uzavřeno 2026-12-03** na pokyn autora („pusť sprint“ k návrhu ARCH: přeskočit úkol 9, uzavřít,
  zařadit 57). **Úkol 9 se neudělal:** zkouška nad kopií symbolonu (migrace, revize Codexem, `codex.cmd`,
  stdin a čeština, řádek `model:`, `workspace-write`, CRLF ve snímku, revize subagentem) zůstává
  neověřená a `MERENI.md` pro ni řádek nemá; patří k pilotu před vydáním (53). Symbolon má navíc
  poškozený git (57, Podnět). Rozpor kolem `dev/revize/.gitignore` jde do sprintu s 57.
- Codex se pro R-003 spouštěl z shellu: `codex exec -C <kořen> -s read-only --ephemeral --color never -o
  <soubor> -` se vstupem ze stdin. Vstup a výpis běhu jsou v dočasném scratchpadu staré session (`R-003\vstup.md`,
  `beh.log`); kanonický je záznam v `revize/`.

Autor 2026-11-30 potvrdil jejích devět otázek; tím je rozhodnutá i 56.4 (její Q8).
56.3 zapracovává jako návrh a k 56.10 popisuje cestu přes susceptor podle nástrojů, které jeho server
vystavuje; ověřená není.

**První revize podle nového postupu (2026-11-30).** Na pokyn autora („Ano, pusť Codex“) ARCH spustil
revizi návrhu specifikace přes Codex CLI z shellu své session: `codex exec -s read-only --ephemeral
-o <soubor>`, vstup ze souboru, 6,3 minuty, kód 0, strom beze změny. Záznam
[revize/R-002](revize/R-002-2026-11-30-navrh-evidence-a-revize.md) je uložený beze změny, jak ho Codex
vrátil. Poučení zapracovaná do specifikace: revizor nezná svůj model (doplní ho nástroj z výpisu běhu)
a revize se musí vázat na otisk revidovaného textu. Neověřené zůstává, jestli sandbox `workspace-write`
dovolí sondy nad kódem projektu.

Ověřeno čtením `v1.0.0/`, `revize/`, `arch-review.md`, `CHANGELOG.md` a `docs/`. Symbolon ověřen přímo
v jeho repozitáři 2026-11-29 (autor povolil přístup): `dev/revize/`, `dev/agent-architekt.md`, tagy a historie
gitu k HEAD `adb579cb` (2026-11-22). Nic jsem tam neměnil.

### Jak se role používá

- **RBAD:** dvě nezávislé revize, obě 2026-09-21 — `revize/R-001` (snapshot před gitem, v hlavičce chybí model)
  a `arch-review.md` nad 0.10.1 (Codex / GPT-6). Z druhé vzešly položky 1–15. Od té doby vyšlo sedm verzí
  (0.11.0–0.14.3) a vznikla rozpracovaná 1.0.0, **bez nezávislé revize**. `docs/recenze-1.0.0-harness.md` o sobě
  sama říká, že nezávislá není (stejná rodina modelů) a že jde o čtení návrhu, ne o reprodukci.
- **Symbolon** (RBAD 0.14.3, 234 sprintů, zadání do Z-203, 88 vydání, poslední 0.75.0 z 2026-11-14): tři revize
  kódu, všechny Codex / GPT-6 v samostatné session, vždy cílené na oblast a na pokyn autora.

  | Revize | Datum | Rozsah | Nálezy |
  |---|---|---|---|
  | `R-001` | 2026-10-05 | před vydáním, nad 0.55.0 | 6 (P1: 2, P2: 4) |
  | `R-002` | 2026-10-23 | zápisové cesty gitu | 5 (P1: 3, P2: 2; jeden P2 nepotvrzený) |
  | `R-003` | 2026-11-14 | Confluence před 0.75.0 | 7 (P1: 2, P2: 4, P3: 1) |

  Dohromady **18 nálezů, z toho 7 P1**, pokaždé při zelených testech a po převzetí ARCH. Všechny nálezy mají
  v tabulce *Zařazení* zadání a stav „převzato“ (`R-003` celá přes Z-194 týž den). Od `R-001` vyšlo 24 vydání
  a proběhly dvě další revize. K tomu jedna produktová recenze 0.61.0 (2026-10-08, ne kód).
- **Subagent `rbad-rev`** nikdy neběžel — v RBAD podle záznamů, v symbolonu ani není nainstalovaný
  (`.claude/agents/` tam neexistuje). Všechny cenné revize udělal jiný dodavatel v samostatné session,
  tedy cestou, kterou 1.0.0 nepopisuje.

Co revize v symbolonu ukázaly o mechanismu samotném:

- **Zařazení nálezů funguje.** Revizor nic neopravuje, ARCH zařadí, DEV opraví, ARCH převezme. To se má zachovat.
- **Revize běžela nad živým stromem.** `R-002` uvádí „souběžně rozpracovaný strom DEV“, `R-003` „během revize
  přibývaly cizí commity“. Už evidováno jako 48.
- **Revizor po sobě nechává pracovní soubory.** `dev/revize/` má 422 souborů a 42,8 MB, v gitu je jich 31.
  `dev/revize/r003/temp/` je nesledovaná a **není v `.gitignore`**; obsahuje zkušební profil Electronu včetně
  kopie `home/.claude.json` a jejích záloh. Obsah jsem nečetl. Stačí jedno `git add dev/revize` a je v repozitáři.
- **Sandbox revizora překáží sondám.** `R-002` popisuje, že první reprodukci zablokoval sandbox při spuštění
  `sh.exe`; druhý běh potřeboval širší oprávnění.

### Rozhodnutí autora (2026-11-29)

*„Chci revizi po každém sprintu, primárně jiný model — myslím tím Codex CLI nebo jiný způsob, třeba susceptor;
pokud není jiný, tak lokální subagent bez kontextu, pouze s kódem a původním zadáním.“*

*„Po revizi zapracovat nálezy, a ty samozřejmě také vyhodnotit; rozhoduje ARCH, a pokud neví, eskaluje
na operátora podle dosavadních mechanismů.“*

Tím je dáno:

1. **Kdy:** po každém sprintu, ne jen „na hranicích“ (`AGENTS.md` ř. 221–223 se přepíše).
2. **Kdo, v pořadí:** jiný dodavatel přes Codex CLI → jiná cesta k jinému modelu (susceptor) → místní subagent
   `rbad-rev` s čistým kontextem.
3. **Co revizor dostane:** kód a původní zadání. Ne hlášení DEV, ne poznámky ARCH.
4. **Co s nálezy:** ARCH každý vyhodnotí a zařadí, oprava se zapracuje. Kde ARCH neví, ptá se autora
   číslovanou otázkou jako dosud.

### Názor ARCH

Souhlasím a data to podpírají: tři revize, pokaždé P1, pokaždé při zelených testech. Revize chytá třídu chyb,
kterou testy psané stejným modelem nevidí (souběh, zrušení operace, hranice oprávnění, cesty mimo složku).

K provedení:

- **Sedí to na sprint podle 1.0.0.** Tam je sprint dávka až pěti zadání, takže revize vyjde jedna na dávku.
  V dnešní praxi symbolonu (sprint = jedno zadání, tři až čtyři denně) by to byly tři až čtyři revize denně.
- **Místo v průběhu:** po úplném ověření dávky, před `close-sprint.ps1`. V tu chvíli DEV nepíše, takže
  problém živého stromu (48) pro tuhle revizi odpadá; zůstává jen u revize mimo sprint.
- **Vstup revizora** sestaví nástroj, ne ARCH ručně: rozsah commitů sprintu, texty zadání `Z-NNN`, příkazy
  pro sestavení a testy, invarianty z `AGENTS.md`. Tím je „bez kontextu“ vynucené, ne slíbené.
- **Nezávislost se zapíše, nepředpokládá.** Hlavička záznamu dostane řádek *Nezávislost*: jiný dodavatel /
  stejný dodavatel, jiný model / stejný model. Místní subagent má mít aspoň jiný model, než jakým psal DEV.
  Podíl revizí podle stupně nezávislosti pak jde měřit.
- **Záznam musí být krátký.** Při revizi po každém sprintu jich budou stovky; šablona pro sprint má mít jen
  nálezy a co bylo prověřeno, plná šablona zůstane pro revizi před vydáním. Číslo `R-NNN` přiděluje nástroj.
- **Pracovní soubory revizora** patří mimo repozitář nebo do ignorované složky (nález ze symbolonu výše).
- **Cena se má měřit.** Do `MERENI.md`: trvání revize a počet nálezů podle závažnosti na sprint. Po deseti
  sprintech pilotu bude vidět, jestli tempo sedí.

Dvě rizika, která je třeba ověřit při specifikaci, ne odhadovat:

- **Spuštění Codexu z ARCH.** Codex CLI je na stroji autora nainstalované (`codex-cli 0.170.0`). Jestli ho
  ARCH smí a umí spustit neinteraktivně s oprávněním pro sondy, jsem nezkoušel; automatický režim spouštění
  jiného agenta z shellu u `claude` blokuje. Může se ukázat, že revizi musí pustit autor.
- **Susceptor.** Servery `susceptor-claude-*` a `susceptor-codex-*` má tahle session nakonfigurované, ale
  nepřipojené, a projekt jsem nečetl. Co přesně nabízí, nevím (otázka 56.10).

### Co v návrhu role chybí (v1.0.0)

1. **Nic nehlídá, že revize proběhla.** Hranice („před vydáním, po změně procesu…“) jsou věta v `AGENTS.md`
   a `dev/revize/README.md`. `vydani.ps1` ani `check-dev.ps1` se na revize nedívají.
2. **Nezávislost se nedá ověřit.** Výchozí `-RevModel` je `fable` (`install.ps1` ř. 400), ARCH má být
   „nejsilnější model“. Běží-li ARCH na stejném modelu, podmínka „jiný model než ARCH“ neplatí a nic to neohlásí.
   Tahle session ARCH nad RBAD běží na `claude-fable-5-2`.
3. **Revizor reviduje jen hotovou práci.** Zadání před GO kontroluje ARCH, který je napsal — přesně to,
   o čem `dev/revize/README.md` říká, že se nepočítá. Recenze návrhu 1.0.0 vznikla mimo roli. S evidencí
   podle 55 přibude `SPEC` a s ní přirozené místo pro revizi návrhu před schválením.
4. **Pravidlo pro RBAD samotné není.** Kořenový `AGENTS.md` říká, kde revize frameworku leží, ne kdy se dělají.
5. **Číslo `R-NNN`** si revizor bere sám, bez nástroje; `rbad-rev.md` nemá omezení nástrojů, zákaz zápisu
   drží jen text.

Už evidováno jinde: revize nad živým stromem (48), hook a tabulka *Zařazení* (44), rozpor o commitu (52),
dvě cesty podle dodavatele (54 bod 6), rozsah údržba (51).

### Otázky na autora — s doporučením

- **56.1 Revize 1.0.0 před vydáním:** nechat udělat nezávislou revizi jiným dodavatelem nad klonem?
  *Doporučuji ano, po zapracování evidence (55) a před pilotem (53)* — levněji najde, co by pilot jen potvrdil.
- **56.2 Kdy je revize povinná:** ~~před minor a major vydáním~~ — **nahrazeno rozhodnutím autora 2026-11-29:
  po každém sprintu.** Hlídání v `check-dev.ps1` zůstává jako návrh: sprint bez záznamu revize nejde uzavřít.
- **56.3 Jiný model než ARCH:** pořadí revizorů autor určil. Zbývá: *doporučuji řádek* Nezávislost *v hlavičce
  záznamu a varování `check-dev.ps1`, když místní subagent běží na stejném modelu jako DEV.*
- **56.4 Třetí rozsah „návrh“:** **rozhodnuto 2026-11-30** (autor potvrdil Q8 specifikace): revize návrhu
  je u `SPEC` povinná před schválením; zadání před GO čte revizor jen na pokyn autora.
- **56.5 Pravidlo pro RBAD:** *doporučuji stejné jako pro projekty* — revize po každém sprintu frameworku
  („pusť sprint“ / „zapracuj změny“), záznam do `revize/`.
- **56.6 Blokuje revize uzavření sprintu?** **Rozhodnuto 2026-11-29 (autor: „Ano, platí“): ano.** Sprint se
  zavírá, až má každý nález zařazení. P1 se opraví v témže sprintu; P2 a P3 smí ARCH odložit jako `BUG` do evidence.
- **56.7 Sprint bez kódu** (jen koncept, dokumentace, zadání): **rozhodnuto 2026-11-29: bez revize**, s důvodem
  v záznamu sprintu, aby výjimka byla vidět.
- **56.8 Zamítnutý nález:** **rozhodnuto 2026-11-29:** zamítnutí P1 jde vždy autorovi jako otázka; u P2 a P3
  stačí důvod v tabulce *Zařazení*. Důvod: ARCH zadání psal a práci převzal.
- **56.9 Revize po opravě nálezů:** **rozhodnuto 2026-11-29: ne celá znovu** — ARCH pustí reprodukci z nálezu
  a ověří, že už neprojde; opravy uvidí revizor příštího sprintu. Jinak se sprint nemusí nikdy uzavřít.
- **56.10 Susceptor:** co má jako cesta k revizorovi umět a čím se liší od Codex CLI? *Doporučuji v 1.0.0
  Codex CLI a místního subagenta, a třetí cestu jako nastavitelný příkaz instalátoru*, takže susceptor půjde
  doplnit bez změny frameworku. Potřebuji k tomu popis nebo přístup do `C:\MyWork\_project\susceptor`.

Předpokládám, že změna patří do 1.0.0 spolu s evidencí (55): `close-sprint.ps1` i definice sprintu se tam
stejně mění a nálezy revize se mají zakládat jako `BUG`. Platí, dokud autor neřekne jinak.

---

## 55 — evidence po vzoru CLM

**Zadáno:** 2026-11-29 (autor). **Stav:** rozhodnuto 2026-11-29 (55.1–55.6), specifikace schválena
2026-11-30, kód se nemění do „pusť sprint“. Specifikace: [docs/spec-evidence-a-revize-po-sprintu.md](docs/spec-evidence-a-revize-po-sprintu.md)
(společná s 56). Jejích devět otázek Q1–Q9 autor potvrdil 2026-11-30 („Ano, platí“); verze 0.2 je má
promítnuté v textu. Proti názoru níž se tím mění jedna věc: otázky `N.M` se v projektech nově nepoužívají,
nahrazuje je `Qn` a `GAP` (Q4). Verzi 0.2 zrevidoval na pokyn autora Codex
([revize/R-002](revize/R-002-2026-11-30-navrh-evidence-a-revize.md), 13 nálezů, P1: 1, P2: 12); ARCH
všechny ověřil a přijal a verze 0.3 je zapracovává (zařazení je v kapitole 10 specifikace). Verzi 0.3
autor schválil 2026-11-30 (*„Ano, schvaluji“*).

*„Chci do RBAD zapracovat změněný princip práce s evidencí věcí a chci znát tvůj názor na něj, podívej se
do repa `c:\Work-pki-ng\pki-ng-work-0\` a načti si, jak se pracuje s evidencí gap, bug, spec a req.“*

### Podklad (přečteno 2026-11-29)

`Evidence/README.md` (382 ř.) a čtyři šablony v `Evidence/Templates/` v `pki-ng-work-0`, větev
`docs/release-checklist-1.5.0-update`, commit `ab1c5a442`. Evidence tam drží 420 záznamů.

### Co princip říká

1. **Čtyři druhy podle prvního kroku:** `BUG` (umím napsat „opravit takto“), `GAP` (první krok je rozhodnutí
   nebo rozmyšlení), `REQ` (chceme, aby to nově umělo), `SPEC` (takhle to postavíme; vychází z `REQ` a `GAP`).
2. **Soubor na záznam, žádná souhrnná tabulka.** Závažnost a oblast jsou v názvu souboru, výpis složky je přehled.
   Otevřené leží ve složce druhu, uzavřené v `Resolved/`; stav je v hlavičce.
3. **Čísla** pětimístná, stabilní, vlastní řada pro druh; bere se nejvyšší z větve a z `origin/dev`.
4. **Odkazuje se jen číslem**, nikdy cestou.
5. **Verze** je nový soubor (`-v02`), stará zůstává vedle a uzavře se jako `Nahrazeno`.
6. **`REQ` má dvě části:** volný *Koncept* (informativní) a strukturovaný *Požadavek* (`FR-n`, `NFR-n`,
   akceptační kritéria, mimo rozsah; závazný).
7. **`SPEC`** má pevnou osnovu (pokrytí požadavků, návrh, dopady, varianty, rozpad na úkoly, historie změn).
8. **Otázky u textu** (`**Qn:**` / `**A:**`), počet v hlavičce; AI smí odpověď jen navrhnout a označit;
   záznam s nezodpovězenou otázkou nejde schválit.
9. **Řešitel** v hlavičce, převzetí samostatným MR do `dev`; pole **Jira task**; přehled požadavku v HTML.

### Proti RBAD 1.0.0

| Téma | CLM | RBAD 1.0.0 | Rozdíl |
|---|---|---|---|
| druhy | `BUG`, `GAP`, `REQ`, `SPEC` | `P-NNN` (požadavek), `B-NNN` (chyba), `C-NNN` (citace), `Z-NNN` (zadání) | RBAD nemá místo pro dluh a rozhodnutí ani pro návrh řešení |
| stav | hlavička + `Resolved/` | čtyři složky stavu, přesouvá nástroj | stejná myšlenka, jiné členění |
| přehled | výpis složky (závažnost a oblast v názvu) | generovaný `INDEX.md` | v CLM se tabulka srážela mezi větvemi; v RBAD ji píše jeden nástroj pod zámkem |
| čísla | pět číslic, ručně z větve a `origin/dev` | tři číslice, přiděluje nástroj | viz nález níž |
| otázky | `Qn` u textu, mizí po zapracování; `O-…` pro rozhodnutí | `N.M` v oddíle *Otázky*, nemizí | `N.M` odpovídá `O-…`; otázku ke konkrétní větě RBAD nemá |
| kdo píše | kdokoli na své větvi | jen ARCH; subagent evidenci nečte | záměrný rozdíl |
| konec cesty | Jira task | zadání `Z-NNN`, sebestačné, hodnoty opsané | rozpad specifikace na úkoly = seznam `Z-NNN` |

**Nález při rozboru:** nástroje RBAD počítají s třímístnými čísly (`Z-\d{3}`, `sprint-\d{3}-`; 24 míst
v `v1.0.0/generovane/tools/` a `install.ps1`). Symbolon měl 2026-10-25 sprint 185 a zadání Z-137 po zhruba
pěti týdnech. Co se stane u čísla 1000, jsem nezkoušel; z čtení by `Z-\d{3}` z `Z-1000` vzal `Z-100`.

### Názor ARCH

**Převzít:**

- **`GAP` jako druh.** Dluh, otevřené rozhodnutí a nález údržby (51) dnes končí jako `P-NNN`, i když z nich
  hned žádné zadání neplyne, a pravidlo „vždy skončí zadáním“ pak neplatí. Otázky k obsahu navíc žijí
  v jednom rostoucím souboru `otevrene-otazky.md`, proti zásadě malých souborů.
- **`SPEC` jako druh.** Větší návrh dnes nemá kam: položky 36, 38 a 41 tohohle souboru jsou specifikace
  napsané do backlogu (36 má přes 300 řádků). Specifikace s rozpadem na `Z-NNN` je přesně chybějící stupeň.
- **Dvě části požadavku.** *Koncept* je to, co RBAD dnes píše jako *Popis* a citace; strukturovaná část
  s `FR-n` dá převzetí proti čemu ověřovat a zadání na co odkázat ve *Zdroji*. Malý požadavek smí zůstat u konceptu.
- **Otázky u textu a pravidlo „(návrh, AI)“.** Je to stejné pravidlo, jaké RBAD má slovy („obsah rozhoduje
  autor“), jen vynutitelné skriptem: počet v hlavičce a zákaz schválení s otevřenou otázkou.
- **Pětimístná čísla** — kvůli nálezu výš, ne kvůli shodě s CLM.

**Nepřebírat:**

- **Řešitele, Jira task a převzetí přes MR.** Řeší souběh lidí na větvích; RBAD má jednoho zapisovatele evidence.
- **Ruční přidělování čísel a kontrolu duplicit před sloučením.** Nástroj pod zámkem je silnější; i s worktree (48)
  čísla dál přiděluje jen ARCH.
- **Oblast v názvu a výčet oblastí.** Je to seznam domén CLM; projekt RBAD má obvykle jednu.
- **Verze jako nový soubor.** Zatím ne: u jednoho autora stačí pole `Revize` a nová položka se souvislostí.
  Má smysl jen u `SPEC`, až bude existovat schvalování.
- **Přehled požadavku v HTML.** Patří projektu, ne frameworku.

**Kde se to tře a musí se rozhodnout:**

- **„Znění se nekopíruje, odkazuje se číslem“ platí jen mezi záznamy evidence.** Do zadání `Z-NNN` se hodnoty
  dál opisují; subagent evidenci číst nesmí. Bez téhle věty by převzetí principu zrušilo železné pravidlo.
- **Tři mechanismy otázek** (`Qn`, `O-…`, `N.M`) jsou moc. Návrh: `N.M` zůstane jako otázka k rozhodnutí,
  přibude `Qn` k větě; `O-…` se nezavádí.
- **Rozsah pravidel.** `Evidence/README.md` má 382 řádků; položka 50 míří na `AGENTS.md` do 100. Pravidla
  evidence proto patří do `dev/` (čte je jen ARCH), ne do `AGENTS.md`.
- **Načasování.** Migrace na 1.0.0 už evidenci projektů jednou přestavuje (`BACKLOG.md` → `P-NNN`). Změna druhů
  a čísel po vydání by znamenala druhou migraci stejných souborů; symbolon má 94 požadavků a 19 chyb.

### Upřesnění autora (2026-11-29)

*„Ano, v CLM je to pro práci více lidí. RBAD není pro práci lidí, je to AI role architekta, která si řídí
subagenty, a člověk je jako — já nevím — role designera, solution architekta a byznys ownera, zhruba tak.“*

- **55.1 je tím zodpovězena:** z CLM se přebírají druhy záznamů a jejich obsah, ne mechanika pro souběh lidí.
  Řešitel, převzetí přes MR, Jira task, ruční čísla a kontrola duplicit před sloučením do RBAD nejdou.
- **Výklad ARCH, autor nepotvrdil:** z role člověka jako vlastníka plyne, že **schvalování** z CLM do RBAD patří.
  Stavy `Schválený` (`REQ`) a `Schválená` (`SPEC`) dává autor a záznam s nezodpovězenou otázkou schválit nejde;
  zadání `Z-NNN` pak vzniká jen ze schváleného záznamu. V 1.0.0 dnes takový stav není, rozhodnutí je jen text
  v oddíle *Rozhodnutí*.
- Popis role autora v šablonách („dává obsah a rozhoduje“) se podle téhle věty dá zpřesnit; nechávám na 50.

### Rozhodnutí autora (2026-11-29)

- **55.5** → *„Ano, do 1.0.0.“* Nová evidence jde do rozpracované 1.0.0, projekty ji dostanou jedinou migrací.
- **55.2** → přejmenovat: `REQ`, `BUG`, `GAP`, `SPEC` s pětimístným číslem; staré číslo zůstane v poli *Původní ID*.
- **55.3** → čtyři složky stavu jako dnes; stavy schvalování jsou v hlavičce.
- **55.4** → `otevrene-otazky.md` nahradit záznamy `GAP`; migrace jeho body převede.
- **55.6** → schvalování ano, s výjimkou: stav schválení u `SPEC` a u `REQ` se strukturovanou částí; malý
  požadavek s jedním zadáním schvaluje autor rovnou pokynem „pusť sprint“.

Odpovědi 55.2, 55.3, 55.4 a 55.6 dal autor výběrem z nabídnutých variant; ve všech zvolil doporučenou.
Položka je tím **rozhodnutá**. Další krok je specifikace nové evidence (druhy, šablony, stavy, nástroje,
migrace) a z ní zadání; začne se na pokyn autora.

Důsledky pro pořadí práce:

- vydání 1.0.0 čeká na tuhle položku,
- pilot (53) má smysl až nad novou evidencí, jinak by měřil strukturu, která se nevydá,
- čtyři zadání z října (48–51) se před GO projdou i proti nové evidenci.

### Otázky na autora — s doporučením

- **55.1 Cíl:** stejná struktura jako v CLM (stejné složky, prefixy a šablony, aby tytéž prompty a skilly
  fungovaly v obou), nebo jen převzít myšlenky do struktury RBAD? *Doporučuji shodné druhy a šablony záznamů,
  ale mechaniku RBAD* (stav a čísla dělá nástroj, píše jen ARCH).
- **55.2 Prefixy:** přejmenovat `P-NNN` → `REQ-NNNNN` a `B-NNN` → `BUG-NNNNN`? V kódu a changelogu symbolonu
  jsou odkazy na stará čísla. *Doporučuji ano, teď* — 1.0.0 není vydaná a migrace čísla stejně přepisuje;
  stará čísla zůstanou dohledatelná polem *Původní ID*, jak to udělal převod v CLM.
- **55.3 Stav:** čtyři složky stavu jako dnes, nebo otevřené + `Resolved/` se stavem v hlavičce jako v CLM?
  *Doporučuji nechat čtyři složky*; pokud 55.1 dopadne na shodnou strukturu, pak `Resolved/`.
- **55.4 `otevrene-otazky.md`:** nahradit záznamy `GAP`? *Doporučuji ano.*
- **55.6 Schvalování:** má mít `REQ` a `SPEC` stav schválení, který dává autor, a zadání vznikat jen ze
  schváleného záznamu? *Doporučuji ano u `SPEC` a u `REQ` se strukturovanou částí; malý požadavek s jedním
  zadáním schvaluje autor rovnou pokynem „pusť sprint“*, jinak by drobnost stála dvě potvrzení.
- **55.5 Verze:** do 1.0.0, nebo 1.1.0 po pilotu (53)? *Doporučuji do 1.0.0 kvůli jediné migraci*; cena je
  odklad vydání a nový průchod zadání z října, která s evidencí počítají (51 zapisuje položky `P-NNN`;
  ostatní tři jsem na to neprocházel).

---

## 44 až 54 — zatřídění žádostí a recenze (2026-11-29)

Položky 44–54 vznikly najednou na pokyn autora („Ano, zatřiď“): pět žádostí z [REQUESTS.md](REQUESTS.md),
které neměly stav, a nálezy z `docs/recenze-1.0.0-harness.md` a `docs/napady-z-harness-engineeringu.md`
(obojí 2026-10-07), které neměly položku. Všechno je ověřené **čtením** rozpracované `v1.0.0/`
ke dni 2026-11-29; kde není řečeno jinak, nic jsem nespouštěl. Kód se nemění.

## 54 — nápady z harness engineeringu bez rozhodnutí

**Zadáno:** 2026-11-29 (zatřídění). **Stav:** čeká, otázka 54.1.

Zdroj: `docs/napady-z-harness-engineeringu.md`. Body 1–4 mají vlastní položky (48–51), bod 9 je položka 53.
Zbývá sedm bodů, o kterých autor nerozhodl:

| Bod | Co | Poznámka ARCH |
|---|---|---|
| 5 | důkazy o běhu v repozitáři: `close-sprint.ps1 -Zprava`, pole *Důkaz* v zadání | pole `Průběh` dnes odkazuje na přepis v session ARCH, který zmizí s vyčištěním |
| 6 | dvě cesty revize podle dodavatele | zadání k 51 už říká „GPT externě na milníku“; zbytek je odstavec v `dev/revize/README.md` — spojit s 51 |
| 7 | kontrola zadání před GO skriptem (bez „Hotovo, když“, „Mimo rozsah“, s odkazem do konceptu → odmítnout) | totéž co „linter sebestačnosti zadání“ v oddíle *Nezařazeno* |
| 8 | hlášky kontrol říkají, co udělat | které hlášky subagent nepochopí, ukáže pilot (53) |
| 10 | nestabilní testy jako evidovaný stav (`close-sprint.ps1 -Nestabilni`) | dnes jen řádek v závěrečné zprávě subagenta |
| 11 | tabulka pravidlo → čím je vynucené | závisí na 49 (invarianty) |
| 12 | třídy rozhodnutí do `rbad-dev.md` | ověřeno: § *Kdy se zastavíš* má výčet situací, tabulku tří tříd ne |

- **54.1 Které body zařadit a kam:** *doporučuji 5, 7 a 12 do 1.0.0* (malé, řeší věci, které pilot
  jinak jen znovu najde), *8, 10 a 11 rozhodnout po pilotu* a *6 spojit s 51*.

## 53 — pilot před vydáním 1.0.0

**Zadáno:** 2026-11-29 (zatřídění; recenze 1.0.0 bod 7, nápady bod 9). **Stav:** čeká, otázky 53.1 a 53.2.

- V RBAD není záznam o žádném sprintu se subagentem nad 1.0.0. [MERENI.md](MERENI.md) drží jen data z platformeru.
- Položka 39 nechala na zkušební sprint: že subagent zastaví a nevymýšlí, a zda číslo tokenů zahrnuje
  i běhy po obnovení. Klíč `effort` podle recenze harness čte; neověřoval jsem to.
- Instalaci rozpracované 1.0.0 mají podle položek 42 a 43 `susceptor-rbad` (zkouška řezu) a `jira-desktop-client`.
  Jestli v nich sprinty běžely, nevím — do těch projektů jsem se nedíval.

Otázky na autora — s doporučením:

- **53.1 Kde pilot:** klon symbolonu se dvěma až třemi skutečnými zadáními (návrh recenze), nebo vzít data
  z projektu, který už na 1.0.0 jede? *Doporučuji nejdřív zjistit, jestli v `jira-desktop-client` sprinty
  běžely* — pokud ano, pilot už proběhl a stačí z něj opsat měření a nálezy.
- **53.2 Je pilot podmínkou vydání?** Nápad 9 z něj dělá pravidlo pro každou verzi RBAD. *Doporučuji ano
  pro major a minor, ne pro patch.*

## 52 — drobné rozpory v šablonách 1.0.0

**Zadáno:** 2026-11-29 (zatřídění; recenze 1.0.0 § *Drobnosti*). **Stav:** čeká na „zapracuj změny“; bez otázek.

1. **Seed `dev/zadani/FRONTA.md`** ř. 8 říká „Jeden řádek = jeden sprint = jeden cíl“ a ř. 17 má sloupec
   „Zdroj jednoho zadání“. Odporuje sprintu jako dávce (41).
2. **Kdo commituje záznam revize.** `.claude/agents/rbad-rev.md` ř. 24: „Záznam commitni sám a jen jeho“;
   `dev/revize/README.md` ř. 33 má ve sloupci *Nesmí* „commitovat nebo pushovat“. Platit má první —
   je to odpověď na žádost ze symbolonu (2026-10-05, problém 3); README se má zúžit na „commitovat kód“.
3. **Migrace a `dev/OTEVRENE.md`.** `install.ps1` ř. 1065 hlásí jen „přenes, co platí, a smaž ho“.
   Recenze navrhuje říct kam: vyřešené body do architektury § *Trvalá rozhodnutí*, otevřené do `P-NNN`.
4. **`CHANGELOG.md` § Nevydáno** končí větou „Zbývá z rozhodnutého: BACKLOG 31“, ale 31 je od 2026-10-16
   hotová a ve stejném oddíle popsaná pod *Opraveno*.
5. **Při vydání:** úvod `CHANGELOG.md` mluví o „SemVer 0.x“ a o tom, co nastane „po vydání 1.0.0“; s vydáním se přepíše.

Duplicitu cyklu sprintu (`AGENTS.md` § *Sprint* × `rbad-dev.md` § *Jak pracuješ*) a větu `rbad-dev.md` ř. 19
o pravidlech v `AGENTS.md` řeší položka 50, sem nepatří.

## 48 až 51 — čtyři zadání z října

**Zadáno:** 2026-11-29 (zatřídění). **Stav:** podle hlaviček zadání rozhodl autor 2026-10-07 a 2026-10-08;
čekají na „pusť sprint“.

Zadání jsou napsaná v `docs/` (necommitnutá) a v BACKLOGu neměla číslo. Pořadí podle jejich vlastních hlaviček:

| # | Zadání | Pořadí a závislost | Co navíc vyřeší |
|---|---|---|---|
| 48 | `docs/zadani-worktree-izolace.md` — subagent ve vlastním worktree | **první**: mění, jak se ostatní ověřují | souběh revize s vývojem (REQUESTS 2026-10-05, problém 1); test souběhu A01 (26) přestane být kritický |
| 49 | `docs/zadani-invarianty-kodu.md` — `check-kod.ps1` a slot `-Lint` | nezávislé | podklad pro nápad 11 (54) |
| 50 | `docs/zadani-agents-jako-mapa.md` — `AGENTS.md` do 100 řádků | po 49, ať se nový text píše do zkráceného souboru | duplicitu cyklu sprintu `AGENTS.md` × `rbad-dev.md` |
| 51 | `docs/zadani-rev-udrzba.md` — revize v rozsahu údržba | nezávislé; s 49 se mechanická část zúží | nápad 6 (54) |

**Před GO zkontrolovat:** zadání vznikla 2026-10-07 a 2026-10-08, tedy před úpravami z 2026-10-16 (31, 42, 43)
a před tímhle zatříděním. Pole *Podklady* a „Hotovo, když“ projít proti dnešnímu stavu `v1.0.0/`.

Položka 48 **neřeší** hook (44): ARCH commituje projektovou část i tabulku *Zařazení* ve vlastním stromu
a hook se spustí stejně.

## 47 — změna zadání za běhu subagenta

**Zadáno:** 2026-11-29 z [REQUESTS.md](REQUESTS.md) (ARCH symbolonu, 2026-10-18: „zprávy mezi session se míjejí“).
**Stav:** čeká, otázka 47.1.

Žádost popisuje 0.14.3 se stálou DEV session: zpráva čeká ve frontě, ARCH mezitím píše další k neplatnému
stavu a DEV dostává pokyny v jiném pořadí. Proti 1.0.0:

- **Odpadá konstrukčně:** stálá DEV session není. ARCH mluví se subagentem při GO a při obnovení po eskalaci,
  kdy subagent stojí; fronta zpráv za rozdělaným krokem nevznikne.
- **Pokryto:** bod (c) žádosti — `dev/zadani/README.md` § *Změna zadání za běhu*: ARCH zadání upraví, zvýší
  `Revize` a subagentovi při obnovení řekne, co se změnilo. Bod (b) — ARCH přebírá až po závěrečné zprávě.
- **Zbývá:** pravidlo počítá jen se změnou **po eskalaci**. Subagent běží na pozadí a autor dál mluví s ARCH;
  když autor změní názor na zadání, které je ve sprintu, není řečeno, co ARCH smí. Bod (a) — zpráva nese revizi
  zadání a commit — v 1.0.0 není.

*Návrh:* subagent čte zadání až ve chvíli, kdy na něm začíná (`rbad-dev.md` ř. 25). Zadání, které je v tabulce
*Průběh zadání* ještě nezačaté, tedy ARCH změnit smí (`Revize` +1) a subagent ho přečte už nové. Zadání rozdělané
nebo hotové se za běhu nemění: ARCH počká na konec a vrátí ho při převzetí. Běžícímu subagentovi se zprávy
o změně neposílají vůbec.

- **47.1 Smí ARCH běžícího subagenta kvůli změně zastavit?** *Doporučuji ne, jen na výslovný pokyn autora* —
  zastavení uprostřed zadání nechá rozdělanou práci mimo commit a navázání stojí víc než dokončené zadání,
  které se vrátí.

Symbolon na 0.14.3 se tím neopraví; vydaná verze se nemění a žádost vyřeší až migrace.

## 46 — obnova po kompresi kontextu a jazyk komunikace

**Zadáno:** 2026-11-29 z [REQUESTS.md](REQUESTS.md) (ARCH symbolonu, 2026-09-27). **Stav:** čeká, otázka 46.1.

Proti 1.0.0:

- **Pokryto:** „Nejdřív zápis, pak odpověď“; status `dev/agent-architekt.md` má oddíly *Rozpracovaná debata*
  (s polem „Další otázka na autora“) a *Otevřené otázky na autora*; „Start po vyčištění“ ze tří souborů.
- **Nepokryto — komprese.** Pravidla mluví o vyčištění, které navrhuje ARCH a rozhoduje autor. Automatická
  komprese přijde bez varování a „Start po vyčištění“ se po ní nespustí; `AGENTS.md` ji zmiňuje jen větou
  „Uprostřed debaty se nečistí, ale kompaktuje“.
- **Nepokryto — jazyk.** Kterým jazykem se mluví s autorem, není nikde. Seed *Zásad projektu* říká jen
  „Dokumentace a komentáře v kódu česky“.

*Návrh:* start ze souborů platí „po vyčištění **i po kompresi**“ (pozná se podle toho, že kontext začíná
shrnutím); jazyk komunikace jako jedna věta v pravidlech.

- **46.1 Kam s jazykem:** řádek v seedu *Zásad projektu* (stávající projekty si ho doplní ručně), nebo parametr
  instalátoru `-Jazyk` propsaný do generované části? *Doporučuji parametr s výchozí hodnotou `česky`* —
  do symbolonu a dalších se dostane přes `-Update`, seed se při aktualizaci nepřepisuje.

## 45 — `close-sprint.ps1` počítá s místním časem bez posunu

**Zadáno:** 2026-11-29 z [REQUESTS.md](REQUESTS.md) (DEV symbolonu, 2026-10-25). **Stav:** čeká, otázka 45.1.

Symbolon (0.14.3): sprint 185 začal v 02:46 letního času a skončil v 02:26 zimního; skript vyhodnotil konec
před začátkem a uzávěrku odmítl.

**V 1.0.0 beze změny** (čtením, bez spuštění): `new-sprint.ps1` ř. 133 zapíše začátek jako `yyyy-MM-dd HH:mm`
bez posunu; `close-sprint.ps1` ř. 113–117 oba časy čte jako místní, při `konec < začátek` končí chybou
a z rozdílu počítá *Délku*. Rozsah je širší než hlášený pád:

- pád nastane jen na podzim a jen u sprintu kratšího než hodina přes přechod,
- **délka vyjde o hodinu špatně při každém přechodu**, na podzim kratší, na jaře delší — bez hlášky,
  a z délky se počítá měření.

Ostatní místa ze žádosti: `claim-role.ps1` v 1.0.0 není; `check-dev.ps1` s časy nepočítá. Další přechod je 2027-03-28.

*Návrh:* zapisovat čas s posunem, porovnávat jako okamžiky; záznam bez posunu (starší sprinty) číst jako místní čas.
Test: uzávěrka sprintu se začátkem před přechodem a koncem po něm.

- **45.1 Tvar času v záznamu:** místní čas s posunem (`2026-10-25 02:46 +02:00`), nebo UTC?
  *Doporučuji místní s posunem* — záznam čte i člověk a porovnání je stejně přesné.

## 44 — hook vlastnictví posuzuje soubor celý

**Zadáno:** 2026-11-29 z [REQUESTS.md](REQUESTS.md) (ARCH symbolonu, 2026-09-23 a 2026-10-05 problém 2).
**Stav:** čeká, otázka 44.1.

Tabulka vlastnictví v `AGENTS.md` dává ARCH dvě části cizích souborů: řádek 2 (`AGENTS.md` za značkou
`RBAD:PROJEKTOVA-CAST`) a řádek 5 (tabulka *Zařazení* v `dev/revize/**`). `check-vlastnictvi.ps1` rozhoduje
jen podle cesty (ř. 62: `AGENTS.md` → `rbad`; ř. 71: `dev/revize/` → `rev`), takže v 1.0.0 platí totéž co v 0.14.3:

- `git -c rbad.role=arch commit` s `AGENTS.md` nebo se záznamem revize hook odmítne jako cizí soubor,
- bez udání role projde jen commit, který nemíchá vlastníky — tedy `AGENTS.md` sám, nebo záznam revize sám.
  Tak to dnes ARCH symbolonu obchází; recenze uvádí i `--no-verify`.

Domněnka žádosti, že totéž platí pro `dev/zadani/README.md`, v 1.0.0 neplatí: registr je sdílený soubor (ř. 67).

*Návrh:* u `AGENTS.md` posoudit staged diff podle řádků — změny jen pod značkou patří ARCH, změna nad značkou
zůstává generovaná. Test: commit ARCH s rolí, který mění jen projektovou část, projde; změna nad značkou ne.

- **44.1 Tabulka *Zařazení*:** hranice podle nadpisu `## Zařazení` v hooku (změny pod ním patří ARCH), nebo
  zařazení nálezů přesunout mimo `dev/revize/**`, jak navrhuje žádost? *Doporučuji hranici podle nadpisu* —
  záznam revize zůstane celý na jednom místě a pravidlo je stejné jako u značky v `AGENTS.md`.

---

## 42 — adopce existujícího repozitáře (převod na RBAD)

**Zadáno:** 2026-10-07 (autor). **Stav:** rozbor, kód se nemění.

*„Ano, zkus [instalaci nanečisto na kopii susceptoru]; pak bych klidně do RBAD udělal úpravy,
které umí inicializovat i takovýto repo, tj. převést ho na něj.“*

### Výchozí stav susceptoru (ověřeno 2026-10-07)

Bez RBAD: chybí `dev/.rbad.json`, `CLAUDE.md`, `.claude/` i procesní nástroje. Jede ručně vedený
předchůdce procesu: vlastní `AGENTS.md` (132 ř., z toho ~90 ř. zásad projektu, které nejsou nikde jinde),
`CHANGES.md` (42 položek), `BUGS.md` (10), `CONCEPT.md`, `CHANGELOG.md`, `dev/SPRINTY.md` a 13 uzavřených
sprintů **v kořeni `dev/`**. Vlastní vydávání `tools/release.ps1` (verze v `.csproj`, sloučení `dev` → `main`, tag).

### Zkouška na kopii (klon do dočasné složky, RBAD 1.0.0 rozpracovaná)

| Krok | Výsledek |
|---|---|
| `install.ps1 -Target …` | **odmítne**: `AGENTS.md` a `dev/README.md` „už existují a RBAD je neeviduje“. Nic nezapíše. |
| totéž s `-Force` | projde. Původní `AGENTS.md` celý **zachová pod značkou projektové části**; `dev/README.md` přepíše bez náhrady. Evidence (`CHANGES.md`, `BUGS.md`) se nedotkne. |
| `check-dev.ps1` | **14 chyb**: 13 uzavřených sprintů leží v kořeni `dev/` a bere je jako otevřené. |
| commit + `install.ps1 -Update` | migrace 1.0.0 se spustí až tady: `CHANGES.md` → 42× `P-NNN` (39 realizováno, 3 zamítnuto), `BUGS.md` → 10× `B-NNN`, čísla i stavy zachované. **Funguje bez úprav.** |
| ruční `git mv dev/sprint-*.md dev/sprinty/` + přepis odkazů v `SPRINTY.md` | `check-dev.ps1`: v pořádku (13 v archivu). |

Převod tedy jde už dnes, ale na dvakrát, s `-Force` a s ručními kroky, které nikde nejsou popsané.

### Co chybí

1. **Režim adopce.** Čistá instalace existující soubory odmítne a `-Force` je kladivo: říká „zahoď
   projektovou úpravu“, i když ve skutečnosti obsah zachová. Chybí pojmenovaná cesta „převezmi
   existující projekt“ s hlášením předem, co se stane s každým souborem.
2. **Migrace evidence jen při `-Update`.** Rozdělení `CHANGES.md`/`BACKLOG.md`/`BUGS.md` je pod
   `if ($Update)`, takže první instalace ho nespustí a je potřeba commit a druhý běh.
3. **Archiv sprintů.** Uzavřené záznamy v kořeni `dev/` se nepřesouvají do `dev/sprinty/` a odkazy
   v `SPRINTY.md` se nepřepisují. Otevřený (stav `běží`) má zůstat v kořeni.
4. **Zdvojená pravidla.** Zachovaný původní `AGENTS.md` nese oddíly, které generovaná část už má
   a říká je jinak (*Sprinty*, *CHANGELOG a verze*, *Větve*, *Chyby a připomínky*, *Stavba a ověřování*,
   druhé *Zásady projektu*). Agent pak čte dvě protichůdná pravidla; rozhodnout, co z původního platí,
   umí jen člověk nebo ARCH — instalátor má aspoň vyjmenovat kolidující nadpisy.
5. **Zastaralé odkazy.** Po rozdělení zůstávají v textech odkazy na `CHANGES.md`, `BUGS.md`,
   „CHANGES 42“ (susceptor: `SPRINTY.md` 13×, `AGENTS.md` 5×, `README.md` 1×). Čísla se zachovala
   (`CHANGES 42` = `P-042`, `B008` = `B-008`), takže jde o vysvětlivku, ne o přepis historie.
6. **Dva způsoby vydání.** Projekt má `tools/release.ps1` a píše změny rovnou do `CHANGELOG.md`
   pod `[Nevydáno]`; RBAD zapisuje úlomky a skládá je `vydani.ps1`. `CHANGELOG.md` navíc nemá značku
   projektové části, takže jeho hlavičku RBAD neřídí (instalátor to hlásí).
7. **Rozpoznání hodnot.** `-Koncept CONCEPT.md` (jediný soubor) položí `citace/` a `otevrene-otazky.md`
   do kořene repa; architektura je v `README.md`, ale vznikne prázdný `ARCHITEKTURA.md`; build, test
   a popis jsou v původním `AGENTS.md`, instalátor je odtud nepřevezme.
8. **Hlášení nanečisto.** Chybí běh, který nic nezapíše a vypíše plán převodu (dnes to supluje klon).

### Návrh

Přepínač **`-Adopce`** (pracovní název), jeden běh, jedna transakce:

1. **Plán** (`-Adopce -WhatIf`): co je rozpoznáno (ruční `AGENTS.md`, evidence, sprinty, koncept,
   vlastní vydávání), co se s čím stane, které nadpisy kolidují, co zbyde na ruční práci.
2. **Podmínky:** git repozitář bez necommitnutých změn v dotčených souborech (git je záloha — stejně
   jako u migrace 1.0.0); jinak odmítne.
3. **Převod:** generované soubory; původní `AGENTS.md` pod značku s nadpisem `## Převzato z původního
   AGENTS.md — projít` a seznamem kolizí; rozdělení evidence hned (stávající `Split-Evidence`);
   přesun uzavřených sprintů do `dev/sprinty/` přes `git mv` a přepis odkazů; značka do `CHANGELOG.md`.
4. **Zpráva pro ARCH** `dev/ADOPCE.md`: co udělal stroj a očíslovaný seznam toho, co musí rozhodnout
   člověk (kolize pravidel, vydávání, hodnoty). První úkol ARCH v projektu je ten seznam projít s autorem
   a soubor pak smazat.

### Varianta autora: čistá složka a migrace do ní (2026-10-07)

*„A co vytvořit čistou novou složku, tu inicializovat a pak do ní migrovat původní repo? S tím, že
se věci logicky změní a repo bude fungovat po novu?“*

Obrací pořadí: místo aby instalátor obcházel existující soubory, **nová pravidla jsou první**
a starý obsah je *zdroj*, ze kterého se vědomě přenáší. Proti návrhu výš to řeší nález 4 (zdvojená
pravidla) u kořene — původní `AGENTS.md` se nevysype pod značku, ale projde se po oddílech.

Doslovná nová složka s novým gitem by ale ztratila historii, tagy verzí (`release.ps1` na ně navazuje),
remote i `git blame`. Stejný účinek bez té ztráty: **nová složka = klon** (původní zůstane netknutý
jako pojistka), v něm větev převodu. Postup:

1. **Odložení** (stroj): původní procesní soubory, které kolidují s generovanými, přes `git mv`
   do `dev/puvodni/` (`AGENTS.md`, `dev/README.md`). Nic se nemaže.
2. **Čistá instalace** (stroj): běžná, bez `-Force` — kolize už nejsou.
3. **Mechanický převod** (stroj): rozdělení evidence, přesun uzavřených sprintů do archivu, značka
   do `CHANGELOG.md`. Všechno deterministické a ověřené zkouškou výš.
4. **Obsahový převod** (ARCH s autorem, ne skript): `dev/puvodni/AGENTS.md` oddíl po oddílu —
   pokrývá to RBAD → vypustit; pravidlo projektu → *Zásady projektu*; rozpor → rozhodnutí autora
   (typicky vydávání). Koncept do `koncept/`, popis architektury z `README.md` do `ARCHITEKTURA.md`.
   Vede se jako první zadání projektu, takže je vidět, co se kam přeneslo a co se vypustilo.
5. **Úklid:** `dev/puvodni/` se smaže, až je seznam prázdný; větev se sloučí.

`-Adopce` se tím zjednodušuje na kroky 1–3 a vygenerování seznamu pro krok 4 (`dev/ADOPCE.md`).
*Doporučuji tuhle variantu místo původního návrhu*; mění odpověď na 42.1 (původní `AGENTS.md`
se odkládá jako zdroj, nezachovává se pod značkou).

### Rozhodnutí autora: řez, ne fúze (2026-10-07)

*„Já nechci přece původní artefakty přebírat, nejde mi o dodržení starých pravidel; chci prostě starý
způsob ukončit a začít dál aplikaci vyvíjet po novu. Chci převzít jenom to, co má smysl. Ty se
snažíš fúzovat, já ne.“*

Oba návrhy výš (`-Adopce` i odkládání do `dev/puvodni/`) tím **padají**: převáděly starou evidenci
a pravidla do nové struktury. Platí řez:

- starý proces končí jedním commitem, bod řezu nese tag; stará evidence a záznamy zůstávají
  **jen v historii gitu**, do nové struktury se nepřevádějí,
- nový proces začíná čistou instalací a prázdnou evidencí (čísla od 001),
- přebírá se jen to, co není proces, ale **znalost o produktu** — a jen to, co autor potvrdí.

U susceptoru to vychází čistě: všech 42 položek `CHANGES.md` a všech 10 chyb je uzavřených, takže
žádná otevřená práce se neztrácí.

Dopad na RBAD: nástroj pro převod evidence při první instalaci není potřeba. Zbývá rozhodnout,
jestli řez popsat jen jako postup v `README.md`, nebo dát instalátoru přepínač, který smí nahradit
ručně psaný `AGENTS.md` a `dev/README.md` bez `-Force` (otázka 42.6). Otázky 42.1–42.4 odpadají.

**Zkouška řezu na susceptoru (2026-10-07):** provedeno v samostatné složce `susceptor-rbad`
(git worktree, větev `rbad-rez`; původní `dev` netknutý, nic necommitnuto).
- `git rm` starého procesu (`AGENTS.md`, `CHANGES.md`, `BUGS.md`, celé `dev/`) → **běžná instalace
  prošla bez `-Force` a bez kolizí**, `check-dev.ps1` čistý, následný `-Update` beze změn.
- Parametry, které se osvědčily: `-Koncept CONCEPT.md -Architektura README.md -Citace dev/citace
  -Otazky dev/otevrene-otazky.md` (evidence nezůstane v kořeni repa).
- Ručně, s rozhodováním: z původního `AGENTS.md` (132 ř.) převzato do *Zásad projektu* jen to, co je
  znalost o produktu (ochrana běžící aplikace autora, zkoušky, architektura, vzhled, nástroje vydání);
  procesní oddíly vypuštěny. Do `CHANGELOG.md` doplněna hlavička se značkou, v `README.md` opraven odkaz.
- Co řez nevyřeší a patří novému procesu: kolize `release.ps1` × úlomky změn (založeno jako `P-001`
  projektu) a odkazy na stará čísla v kódu (`CHANGES 17`, `B008` — v *Zásadách projektu* je věta, kam míří).
- Postřeh pro RBAD: instalátor po řezu **nic o řezu neví** — nenabídne parametry pro koncept
  v jednom souboru ani nepřipomene značku v `CHANGELOG.md` dřív než varováním při `-Update`.

**Zapracováno 2026-10-16** (pokyn autora „proveď opravy dle backlogu“): 42.6 podle doporučení —
postup řezu je v [README.md](README.md) § *Převod existujícího projektu*, bez přepínače instalátoru.

- **42.6 Podpora řezu v instalátoru:** *doporučuji jen postup v `README.md`* a vyzkoušet ho na
  susceptoru; přepínač až když se řez bude opakovat u dalšího projektu.

### Otázky na autora — s doporučením

- **42.1 Původní pravidla:** zachovat celý původní `AGENTS.md` pod značkou a nechat ARCH kolize
  projít, nebo kolidující oddíly rovnou vyřadit? *Doporučuji zachovat a označit* — v susceptoru je
  v oddíle *Stavba a ověřování* ~30 řádků tvrdě získaných pravidel zkoušení, která by automatické
  vyřazení podle nadpisu smazalo.
- **42.2 Vydávání:** má adopce sáhnout na vlastní `release.ps1` projektu? *Doporučuji ne* — jen
  ohlásit kolizi; propojení (`release.ps1` zavolá `vydani.ps1`) je zadání pro projekt, ne práce instalátoru.
- **42.3 Citace a otázky u konceptu v jednom souboru:** kam? *Doporučuji `dev/citace/`
  a `dev/otevrene-otazky.md`* místo kořene repa; týká se i čisté instalace (dnes kořen, nález F06).
- **42.4 Odkazy „CHANGES 42“ v historii:** přepisovat? *Doporučuji ne* — archiv se zpětně neopravuje;
  stačí věta v `dev/pozadavky/obecne.md`, že `CHANGES N` = `P-00N`.
- **42.5 Verze:** aditivní režim → *doporučuji přidat do rozpracované 1.0.0*.

---

## 41 — sprint jako dávka zadání, plné e2e jednou na konci

**Zadáno:** 2026-10-01 (autor, nad symbolonem). **Stav:** hotovo (1.0.0, nevydáno) — [CHANGELOG.md](CHANGELOG.md) § Nevydáno.

**Zapracováno 2026-10-02** na pokyn autora („zapracuj změny, go“). Proti tabulce *Co se musí změnit* níž:
- Zadání uvnitř sprintu uzavírá **nový nástroj `set-zadani.ps1`** (ne `close-sprint.ps1`); vede
  i tabulku *Průběh zadání* v záznamu sprintu.
- **Nový stav ani přechod zadání nevznikl.** Nedokončené zadání se nevrací do `čeká` automaticky:
  uvnitř sprintu skončí `hotovo`, nebo `blokováno` (eskalace), a vrácení dělá ARCH při převzetí
  dosavadním přechodem `hotovo → v práci`. `close-sprint.ps1` hotový sprint se zadáním `v práci` odmítne.
- Rozejití hlavičky zadání a tabulky *Průběh zadání* hlásí `check-dev.ps1` jen jako **varování**:
  ARCH smí zadání po eskalaci vrátit z `blokováno` do `v práci` přímo v hlavičce.
- Strop kol oprav `close-sprint.ps1` **nevynucuje**, jen na překročení upozorní; vynucuje ho pravidlo
  v `AGENTS.md` a v definici subagenta.
- `set-mereni.ps1` a `MERENI.md` beze změny: počet běhů plného ověření zapisuje `close-sprint.ps1`
  do záznamu sprintu. Měření po zadáních zatím není — prostředí hlásí čísla za běh subagenta, ne za zadání.
- Testy: šest nových scénářů v `tests/test-konzistence.ps1` (dávka, `-Jedine`, pole Ověření, strop,
  regrese, hranice sprintu).

**Nezapracováno a proč:** zkušenost z dávkového sprintu v symbolonu (41.3) jsem neměl k dispozici;
strop 5 a zacházení s nestabilními scénáři jsou podle dohody, ne podle měření.

**Rozhodnutí autora 2026-10-01:** *„Souhlasím se vším, 41.3 už jsem provedl přímým příkazem DEV.“*
- **41.1** → změna jde do rozpracované 1.0.0; symbolon ji dostane migrací.
- **41.2** → strop 3 neúspěšná plná e2e, pak DEV eskaluje; nastavitelné parametrem instalátoru.
- **41.3** → provedeno autorem: symbolon už jede dávkový sprint na přímý pokyn DEV. Zkušenost z něj
  (chování `close-sprint.ps1` a `check-dev.ps1` nad víc zadáními, počet běhů plného e2e, doba)
  je vstup pro zapracování — doplnit sem, než se začne.

*„1 sprint != 1 úkol, typicky sprinty mají i více úkolů, proto se plánují; pokud by platilo 1 = 1,
není to žádný sprint, ale prostý kanban. […] má to dopad na čas dodání, protože se pouští kompletní
e2e testy po každém sprintu/úkolu; já chci na každý úkol pouštět pouze lokální e2e testy dotčené
části a plné e2e na konci sprintu. Zároveň chci zařazovat do sprintu více změn, nevidím důvod, proč
tam nedávat klidně všechny, které má ARCH ve změnách, třeba 4–5. Sprint pro 1 Z-xxx bych pouštěl
pouze na výslovné přání operátora.“*

### Stav v symbolonu (ověřeno 2026-10-01, RBAD 0.14.3)

- `AGENTS.md` ř. 338 (generovaná část): *„Jeden souvislý cíl z jednoho zadání = jeden otevřený sprint.“*
- `dev/SPRINTY.md`: sprinty 091–097 nesou každý **jedno** zadání, trvají 55 min až 3 h a v záznamu
  každého je plný e2e (např. 095: *„Plný e2e 215 OK / 7 SKIP / 0 FAIL“*). Dne 2026-10-01 jich bylo sedm.
- Plné e2e = `npm run test:e2e` (`scripts/regression.mjs`, ≈ 222 scénářů ve skutečném Electronu,
  před nimi audit licencí a `electron-vite build`). **Dílčí běh už existuje:**
  `npm run test:e2e -- "část názvu"`; filtr, který nic nevybere, končí chybou.
- Plné e2e není stabilní: zadání Z-074 „nestabilní e2e“, sprint 096 skončil s 1 FAIL, který izolovaně prošel (B041).
- 1.0.0 (nevydáno) říká totéž jinak: *„Sprint = jeden cíl… převzít nebo vrátit jako celek“*,
  *„Jeden subagent na sprint“*.

### Dohodnutý model (autor potvrdil 2026-10-01)

1. **Plánování.** Na „pusť sprint“ ARCH zařadí všechna zadání `čeká`, která prošla kontrolou před GO,
   do stropu (výchozí 5), a určí pořadí. Sprint s jediným zadáním jen na výslovný pokyn autora.
   Cíl jednou větou odpadá; sprint má seznam zadání, volitelně téma.
2. **Jeden DEV na celý sprint**, zadání dělá postupně. Po každém: unit testy + **dílčí e2e dotčené
   části** → commit → zadání `hotovo`.
3. **Po posledním zadání plné e2e, jednou.**
4. **Regrese:** DEV opraví všechny nálezy, po opravách pouští **jen dotčené dílčí e2e**, dokud
   neprojdou, a pak plné e2e znovu — jednou na celou dávku oprav. Opakuje se do zelené.
   Plné e2e tedy běží 1×, při regresi 2× a víc, nikdy po jednotlivé opravě.
5. **Převzetí po zadáních**, ne po sprintu: nepovedené zadání neblokuje ostatní a vrací se do `čeká`.

### Co se musí změnit

| Místo | Změna |
|---|---|
| `generovane/AGENTS.md` § Sprint | pravidlo „jeden cíl / převzít celý“ → dávka zadání, převzetí po zadáních, průběh ověřování z bodů 2–4 |
| šablona zadání (`dev/zadani/README.md`) | nové povinné pole **Ověření**: příkaz dílčího e2e (filtr); bez něj zadání neprojde kontrolou před GO |
| `new-sprint.ps1` | víc zadání je běžný případ; strop; jediné zadání jen s přepínačem (`-Jedine`), ať je výslovné |
| `close-sprint.ps1` | uzavření po zadáních: stav každého zvlášť, výsledek plného e2e a počet kol oprav do záznamu sprintu |
| `check-dev.ps1` | invarianty „sprint ↔ zadání“ pro N zadání; zadání `v práci` mimo otevřený sprint |
| definice DEV (`rbad-dev.md`) | smyčka ověřování; **průběh po zadáních do záznamu sprintu**, aby po pádu nebo vyčerpání kontextu šlo navázat |
| `set-mereni.ps1`, `MERENI.md` | měření na sprint i na zadání; počet běhů plného e2e |
| projektová část (`{{…}}` nebo § Testy) | příkaz plného a dílčího ověření patří projektu, ne šabloně: `{{TEST_PLNY}}`, `{{TEST_DILCI}}` |

### Rizika

- **Kontext jednoho DEV.** Pět zadání v jednom kontextu je hlavní cena modelu; páté se dělá se zbytky
  prvních čtyř. Zmírnění: průběh po zadáních v záznamu sprintu (navázání novým DEV) a commit po každém zadání.
- **Hledání viníka.** Plné e2e na konci selže nad pěti změnami najednou. Proto commit na zadání
  a v záznamu sprintu mapa zadání → commity.
- **Nestabilní e2e** (Z-074, B041) smyčku z bodu 4 prodlužuje falešnými nálezy. Pravidlo: scénář,
  který při plném běhu selže, se nejdřív zopakuje izolovaně; prošel-li, je to nestabilita (zapsat), ne regrese.
- **Nekonečná smyčka.** „Dokud neprojde“ potřebuje strop kol (41.2).

### Paralelní workeři — samostatný druhý krok

Autor: *„já bych jich pustil i více, ale musel by asi každý běžet nad svou větví“*. Větev nestačí,
je potřeba `git worktree` na workera + finalizační krok (přenesení větví do větve vývoje, build,
plné e2e, smyčka oprav). Pro symbolon konkrétně: každý worktree potřebuje vlastní `node_modules`
a `out/`; e2e běží ve skutečném Electronu a už dnes je citlivé na časování, souběh ho zhorší.
Návrh: nejdřív dávkový sprint, změřit podíl vývoje a testů, pak teprve rozhodnout (samostatná položka).

### Otázky na autora — s doporučením

- **41.1 Do které verze.** Symbolon běží na 0.14.3; ta je vydaná a nemění se. Změna tedy jde do
  rozpracované 1.0.0 a symbolon ji dostane migrací na 1.0.0 (ta zároveň mění DEV ze stálé session
  na subagenta). *Doporučuji 1.0.0* — větvit 0.14.4 ze zmrazené verze by porušilo „pracuje se
  v nejvyšší složce“. Dokud migrace neproběhne, může symbolon jet podle bodu 41.3.
- **41.2 Strop kol oprav.** Kolikrát smí plné e2e selhat, než DEV přestane opravovat a eskaluje?
  *Doporučuji 3*, nastavitelné parametrem instalátoru.
- **41.3 Přechodné řešení pro symbolon hned.** Pravidlo je v generované části, ARCH symbolonu ho
  přepsat nesmí. Autor ale může dát výslovný pokyn „sprint nad Z-079, Z-080, … dohromady“ a ARCH
  to zapíše jako výjimku do záznamu sprintu. V 0.14.3 jsou `-Scope` a `-Assignment` u `new-sprint.ps1`
  volný text, takže víc zadání zapsat jde; **neověřeno**, jak se k tomu postaví `close-sprint.ps1`
  a `check-dev.ps1` (párování sprintu se zadáním) — ověřit před prvním takovým sprintem.
  *Doporučuji to tak dělat do migrace*, ať se model ověří v provozu dřív, než se zapíše do šablon.

---

## 40 — vložená instalace: celé RBAD v jedné ignorované složce

**Zadáno:** 2026-09-27 (autor). **Stav:** zamítnuto pro RBAD 1.x.

**Rozhodnutí autora 2026-09-27:** *„Zapomeň na změnu aktuální verze RBAD, vem to jako inspiraci pro
vznik nového použití, řekněme pracovně RBAD-SE (second edition). MVP vznikne teď v té složce,
kterou jsem poslal. Verzi 1.0.0 neměň.“* Otázky 40.1–40.5 tím odpadají; RBAD-SE je na RBAD
nezávislé a žije v `c:\Work\_pking\pking-source-all\pki-ng\_dev\`.

*„Udělat variantu RBAD, která bude kompletně uložená v jedné složce, a to kdekoliv v `_dev`,
konkrétně teď `c:\Work\_pking\pking-source-all\pki-ng\_dev\` — aby artefakty a záznamy z této
složky nepřetekly ven; je v `.gitignore`, a tím pádem se neposílá na server.“*

### Výchozí stav cíle (ověřeno 2026-09-27)

- `pki-ng` je týmové repo; `AGENTS.md`, `CLAUDE.md`, `CHANGELOG.md`, `README.md` v kořeni jsou
  **sledované a patří týmu** — RBAD do nich psát nesmí.
- `.gitignore` ř. 14 `_dev` (bez lomítka → ignoruje složku `_dev` v jakékoli hloubce),
  ř. 383 `/.claude/`. `git check-ignore` potvrzuje `_dev/x` i `.claude/settings.json`.
- `_dev/` je dnes prázdná; práce běží na větvích `feature/*`, týmový `AGENTS.md` na `dev`/`main` zastaví.

### Co dnes míří ven ze složky

Nástroje jsou na tom lépe, než by se čekalo: všechny počítají kořen jako `$PSScriptRoot/..`,
takže instalace do `_dev/rbad/` by `dev/`, `tools/`, `koncept/`, manifest i seed držela uvnitř.
Ven míří jen tohle:

| Místo | Proč vadí | Návrh |
|---|---|---|
| `AGENTS.md`, `CLAUDE.md` v kořeni cíle | patří týmu, sledované | ve vložené instalaci vznikají **uvnitř složky** |
| `.claude/agents/rbad-*.md` v kořeni | kořenové `.claude/` je sice ignorované, ale sdílí ho s ostatní prací v repu | uvnitř složky (`_dev/rbad/.claude/`) |
| `install-hooks.ps1` → `.git/hooks` týmového repa | hook by kontroloval **týmové** commity podle tabulky RBAD | na týmové repo se hook neinstaluje; jen na repo záznamů (viz níž) |
| `new-sprint` / `check-vlastnictvi` / `set-stav` / `vydani` volají `git -C $repoRoot` | v ignorované složce git nic nevidí: `git mv` spadne na obyčejný přesun, `diff --cached` je prázdný, `git log` ukazuje týmové commity | dva kořeny: **záznamy** (složka) a **kód** (týmové repo) |
| `vydani.ps1` skládá úlomky do `CHANGELOG.md` v kořeni | týmový changelog | vydání cílí na `_dev/rbad/CHANGELOG.md`, nebo se ve vložené instalaci vypne |
| commit zprávy `Z-012: …`, komentáře v kódu s cestami `dev/zadani/…` | ID a cesty záznamů by odešly na server v historii týmového repa | pravidlo: v týmovém repu se na záznamy RBAD **neodkazuje**; konvence zpráv je týmová |

### Návrh

**1. Parametr instalátoru `-Vlozeny` (pracovní název).** `-Target` míří na složku záznamů
(`…\pki-ng\_dev\rbad`), nový `-Kod` na kořen týmového repa (výchozí: nejbližší nadřazený git
kořen). Instalátor před zápisem **ověří `git -C <Kod> check-ignore <Target>`** a když složka
ignorovaná není, odmítne — to je jediná pojistka, na které celá varianta stojí. Kontrolu zopakuje
`check-dev.ps1` při každém běhu (`.gitignore` se může změnit pod rukama).

**2. Vlastní git repo uvnitř složky.** `git init` v `_dev/rbad/`. Důvody:
- nástroje dál mají `git mv`, historii záznamů, index pro kontrolu vlastnictví a zálohu stavu před migrací;
- vnější repo ignorovanou složku nevidí, takže vnořené repo **není submodul ani embedded repo** a nic se nepropíše;
- `git clean -fdx` ve vnějším repu vnořené repo bez druhého `-f` nesmaže — nejčastější způsob,
  jak se ignorované soubory ztratí, je tím odražený;
- volitelně soukromý remote (osobní záloha), nikdy týmový server.

Nástroje dostanou z manifestu `koren_kodu`; git operace nad záznamy jdou do složky, čtení
commitů kódu (okno sprintu, `MERENI`) do týmového repa.

**3. Načtení pravidel bez zásahu do týmových souborů.** ARCH session se spouští **s pracovní
složkou `_dev/rbad/`**. Claude Code pak načte `_dev/rbad/CLAUDE.md` (→ `@AGENTS.md` RBAD) *a*
při chůzi nahoru i týmový `pki-ng/CLAUDE.md` — týmová pravidla tedy platí dál, RBAD se přidá.
Přístup ke kódu dá `_dev/rbad/.claude/settings.json` s `permissions.additionalDirectories: ["../.."]`;
subagenti `rbad-dev`/`rbad-rev` se berou z `_dev/rbad/.claude/agents/`.
Záložní cesta, kdyby session musela běžet z kořene repa: `CLAUDE.local.md` s `@_dev/rbad/AGENTS.md`
a zápis do `.git/info/exclude` (lokální, nepushuje se) — ale to už je soubor mimo složku.

**4. Šablony.** `{{KOD}}` pro cesty ke kódu v `AGENTS.md` a v subagentech (build/test příkazy
se spouštějí nad `{{KOD}}`), tabulka vlastnictví ve vložené instalaci neobsahuje řádek `.` → dev
pro kód — kód hlídá týmový proces, ne RBAD.

### Rizika

- **Worktree.** Git worktree obsahuje jen sledované soubory — subagent v izolovaném worktree
  týmového repa záznamy neuvidí; a desktop aplikace spuštěná v `_dev/rbad/` by worktree dělala
  z repa *záznamů*, ne kódu. Vložená instalace proto předpokládá práci bez worktree, nebo
  absolutní cestu k záznamům v šablonách.
- **Únik jinou cestou než gitem**: `git add -f`, kopírování do PR popisu, odkazy v commit zprávách.
  Kontrolovat jde jen první (hook `pre-commit` nad týmovým repem by byl zase zásah ven) — zbytek
  je pravidlo v `AGENTS.md`.
- **Dvě sady pravidel** (týmová + RBAD) se mohou přít — např. týmové „na `dev`/`main` stop“.
  Přednost musí `AGENTS.md` vložené instalace říct výslovně: týmová pravidla o kódu mají přednost.

### Otázky na autora — s doporučením

- **40.1 Umístění:** `_dev/rbad/` jako podsložka, nebo přímo `_dev/`? *Doporučuji podsložku* —
  `_dev` pak zůstane použitelná i na jiné věci a vnořené repo má jasnou hranici.
- **40.2 Vnořené git repo:** ano/ne? *Doporučuji ano* (důvody v bodě 2). Bez něj by musela
  vzniknout druhá, negitová implementace `set-stav`, `vydani` a kontroly vlastnictví.
- **40.3 Soukromý remote pro záznamy:** chceš zálohu mimo stroj? *Doporučuji zatím ne*, rozhodnout
  po měsíci provozu; instalátor ho nezakládá.
- **40.4 Vydání a `CHANGELOG`:** ve vložené instalaci *doporučuji `vydani.ps1` vypnout* —
  verzování a changelog pki-ng řídí tým; úlomky zůstanou jako osobní záznam sprintů.
- **40.5 Verze:** nový režim je aditivní, samostatně by to byla **minor** (1.1.0). Protože 1.0.0
  ještě není vydaná (`[Nevydáno]`), *doporučuji ho přidat rovnou do rozpracované 1.0.0*.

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

**Zadáno:** 2026-09-23. **Stav:** hotovo (1.0.0, nevydáno) — zapracováno 2026-10-16 na pokyn autora („proveď opravy dle backlogu“).

**Jak, a proč jinak než návrh:** otisky šablon starých verzí se přepočítat nedají — hlavička nese
datum instalace a hodnoty projektu. Manifest si proto pamatuje **dřívější otisky, které instalátor
pro projekt sám vygeneroval** (`predchozi.generovane`, `predchozi.hlavicky`, nejvýš 20 na soubor).
Soubor nebo hlavička, která sedí na kterýkoli z nich, se přepíše bez `-Force` a výstup to ohlásí.
U projektů instalovaných dřív začne historie prvním `-Update` s touhle verzí. Test: `tests/test-instalace.ps1`,
scénář 31.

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

**Doplněno 2026-10-16 — zopakovalo se a je změřené.** Při ověřování oprav 31, 42, 43 padá A01 opakovaně
(citací 6 z 8, požadavků 5–6 z 8) ve čtyřech bězích po sobě; nástroje se přitom neměnily. Ruční
reprodukce s výstupem každého procesu: všech 8 citací se zapsalo, ale **jeden zápis pod zámkem trvá
kolem 4 s** a poslední proces čekal 32 s — těsně přes limit 30 s. Hypotéza z 2026-09-22 (vyčerpání
čekání na zámek) se tím potvrzuje; chybu nedělá zámek, ale **pomalý kritický úsek**, který limit
na zatíženém stroji přeleze. Návrh: (1) změřit, co v kritickém úseku trvá sekundy (přegenerování
přehledu, `Invoke-SOpakovanim`, antivir nad novými soubory), (2) limit čekání odvodit od toho, ne
zvedat naslepo.

**Doplněno 2026-11-29 — vztah k recenzi a k položce 48.** `docs/recenze-1.0.0-harness.md` (2026-10-07) čte
stejné pády jako „zámek nedrží“ a žádá P1 před vydáním; měření z 2026-10-16 výš je novější a říká, že zápisy
se neztrácejí, jen poslední proces nestihne limit. Worktree pro subagenta (48) sníží počet současných
zapisovatelů, test ale zůstane červený, dokud se nerozhodne tady. Dnes nespuštěno.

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
