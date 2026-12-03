# R-002 — návrh: evidence čtyř druhů a revize po každém sprintu

| | |
|---|---|
| **Datum** | 2026-11-30 |
| **Rozsah** | návrh: `docs/spec-evidence-a-revize-po-sprintu.md` verze 0.2 (SHA-256 začíná `1E0F9C1DB39D275B`), nad HEAD `c4b836d` s necommitnutými změnami |
| **Cesta** | codex |
| **Model** | GPT-6 (Codex); přesnou variantu modelu a nastavení úsilí neznám |
| **Nezávislost** | jiný dodavatel |
| **Nálezy** | 13 (P1: 1, P2: 12, P3: 0) |

## Shrnutí

Návrh zachovává sebestačnost zadání, rozlišuje evidenci od dokladů a popisuje hlavní průchod revizí včetně rozhodování o P1. Nedotažené jsou zejména migrace existujícího provozního stavu, vazba revize na skutečně kontrolovaný předmět a opakování opravných kol. Jeden nález se týká obnovy git indexu po selhání migrace; ostatní vyžadují doplnit pravidlo nebo ověřovací podmínku před implementací.

## Nálezy

### [P1] N1 — Transakce migrace neobnovuje git index po `git mv`

**Místo:** kapitola 5.10: „Běží při `install.ps1 -Update` ve stejné transakci jako dnešní migrace“; řádky tabulky pro rozpracovanou 1.0.0 požadují přesun „přes `git mv`“. Dnešní obnova: `v1.0.0/install.ps1:250`, `v1.0.0/install.ps1:269`; zápis žurnálu: `v1.0.0/install.ps1:1129`; existující přesun přes git: `v1.0.0/generovane/tools/rbad-lib.ps1:298`.

Dnešní transakce obnovuje soubory, nikoli git index. Ani větev obnovy s `presunutoZ` nepoužívá git: přesouvá soubor zpět pomocí `IO.File.Move`. Nově požadovaný `git mv` přitom mění pracovní strom i index. Jestliže po úspěšném přesunu selže další operace, dnešní obnova nevrátí celou migraci do původního stavu.

**Dopad:** Pracovní soubory mohou být obnovené, zatímco index dál obsahuje odstranění původních cest a přidání nových. Následující commit může zachytit část odmítnuté migrace.

**Doporučení:** Rozšířit migrační žurnál o obnovu dotčených položek git indexu a ověřit selhání až po úspěšném `git mv`, včetně zachování původních staged změn.

### [P2] N2 — Migrace neřeší už otevřený sprint bez výchozího commitu

**Místo:** kapitola 5.10: migrace přepisuje zdroje zadání ve stavech „`čeká`, `v práci` a `blokováno`“; kapitola 5.13: „rozsah: commity `<Výchozí commit sprintu>..HEAD`“. Dnešní záznam sprintu: `v1.0.0/generovane/tools/new-sprint.ps1:143`.

Migrace připouští rozpracovaná zadání, ale neurčuje postup pro aktivní sprint založený starým nástrojem. Ten nemá **Výchozí commit**, jak správně konstatuje i kapitola 2. Doplnění tohoto pole do budoucího `new-sprint.ps1` existující sprint neopraví.

**Dopad:** Po aktualizaci může projekt dojít k povinné revizi sprintu, jejíž rozsah nástroj nedokáže sestavit. Implementátor musí začátek sprintu odhadnout nebo přidat nepopsanou výjimku.

**Doporučení:** Doplnit preflight, který migraci odmítne při existenci otevřeného sprintu a vyžádá jeho dokončení původními nástroji.

### [P2] N3 — Migrace zapomíná na existující obecné poznámky

**Místo:** kapitola 5.3: „Dnešní `dev/pozadavky/` a `dev/chyby/` zanikají“; kapitola 5.10, migrační tabulka. Vytváření poznámek: `v1.0.0/install.ps1:1052`; jejich význam: `v1.0.0/generovane/dev/pozadavky/README.md:36`; existující test zachování: `tests/test-instalace.ps1:516`.

Dnešní migrace ukládá text mimo jednotlivé položky do `dev/pozadavky/obecne.md` a obdobně pro chyby. Nová migrační tabulka převádí položky a ruší README a indexy, ale pro `obecne.md` neurčuje cílové umístění. Tento obsah přitom může existovat v rozpracované 1.0.0 i nově vzniknout při přímé migraci z 0.14.x.

**Dopad:** Převod podle tabulky nechá část projektové evidence mimo novou strukturu, bez určeného místa a odkazu.

**Doporučení:** Doplnit explicitní převod obecných poznámek do nové evidence se zachováním celého textu a dohledatelného původu.

### [P2] N4 — Pro zodpovězené řádky tabulky otázek chybí převodní pravidlo

**Místo:** kapitola 5.10: „Migrace umí oba“ tvary souboru otázek; dále „Bod s přeškrtnutím nebo se značkou ✔ jde do `realizovano/` a text za šipkou do oddílu *Rozhodnutí*; ostatní do `rozpracovano/`.“ Skutečná tabulka: `v1.0.0/seed/koncept/otevrene-otazky.md:6`.

Tabulka ze seedu má samostatné sloupce **Návrh agenta** a **Odpověď**. Platný zodpovězený řádek proto nemusí obsahovat přeškrtnutí, ✔ ani šipku. Popsané pravidlo určuje převod číslovaného seznamu, ale neříká, jak ze sloupců tabulky určit stav a obsah rozhodnutí.

**Dopad:** Implementátor musí rozhodnout, zda se vyplněná odpověď považuje za uzavření otázky a kam se přenese návrh agenta. Různé implementace mohou zodpovězené otázky znovu otevřít.

**Doporučení:** Předepsat mapování všech pěti sloupců tabulky do `GAP`, včetně uzavřeného stavu při vyplněné autorově odpovědi.

### [P2] N5 — Neúspěšně převedený soubor otázek ztratí uloženou cestu

**Místo:** kapitola 5.10: neznámý formát „zůstane na místě a instalátor ho ohlásí k ručnímu převodu“; současně „Hodnota `OTAZKY` z manifestu `dev/.rbad.json` zmizí.“ Kapitola 5.9: po vyčištění kontextu ARCH používá `get-otazky.ps1` místo původního souboru. Ukládání vlastní cesty dnes: `v1.0.0/install.ps1:419`, `v1.0.0/install.ps1:1089`.

Při neznámém formátu se data nepřevedou, ale jejich konfigurovaná cesta se přesto odstraní. Specifikace neurčuje žádný trvalý záznam nedokončeného převodu. Jednorázový výpis instalátoru nenahradí cestu uloženou v manifestu.

**Dopad:** Po vyčištění kontextu nebo opakovaném `-Update` nemusí být vlastní soubor otázek dohledatelný procesními nástroji. Jeho otevřené body se neobjeví ve výpisu nové evidence.

**Doporučení:** Uchovat v manifestu stav nedokončené migrace s původní cestou až do potvrzeného dokončení ručního převodu.

### [P2] N6 — Povinné citace nemají řešení pro projekty s vypnutou evidencí citací

**Místo:** kapitola 5.2: „Citace autora (`C-NNN`) zůstávají, jak jsou“; kapitola 5.7: schválení nástroj nenastaví „bez `-Citace` s existující citací“. Podporované vypnutí: `v1.0.0/install.ps1:44`, `v1.0.0/install.ps1:583`; odpovídající test: `tests/test-instalace.ps1:248`.

Instalátor dnes podporuje `-Citace vypnuto`; nezaloží evidenci ani nenainstaluje nástroj citací. Návrh ruší parametr `-Otazky`, ale podporu vypnutých citací nemění a pro tuto konfiguraci neurčuje migrační ani schvalovací postup.

**Dopad:** Podporovaně nainstalovaný projekt nemůže předepsanými nástroji schválit `SPEC` ani strukturovaný `REQ`. Stejný problém nastane při požadavku doložit zamítnutí P1 citací.

**Doporučení:** Zařadit do migrace povinné zprovoznění evidence citací také u projektů s dosavadní hodnotou `CITACE=vypnuto`.

### [P2] N7 — Revize návrhu není ověřitelně svázaná s konkrétní specifikací

**Místo:** kapitola 5.7: „`-Revize R-NNN` s existujícím záznamem v rozsahu *návrh*“; kapitola 5.4: změna obsahu schválené specifikace ji vrací „do stavu `k připomínkám` a čeká na nové schválení“.

Podmínka ověřuje existenci záznamu a druh rozsahu. Nevyžaduje shodu ID specifikace ani její revidované verze či obsahu. Záznam revize jiné specifikace nebo staršího znění tedy splňuje výslovně uvedenou kontrolu.

**Dopad:** Nástroj může přijmout schválení návrhu, jehož předložený obsah nezávislou revizí neprošel.

**Doporučení:** Svázat záznam revize návrhu s ID a otiskem revidovaného obsahu `SPEC` a tuto shodu ověřovat při schválení.

### [P2] N8 — Podmínky uzavření nevyžadují platnou revizi daného sprintu

**Místo:** kapitola 5.15: „záznam sprintu má řádek **Revize** s číslem existujícího záznamu“; kapitola 5.13: při změně mimo povolenou složku „je revize neplatná“.

Výčet podmínek uzavření nekontroluje, že odkazovaná revize patří danému sprintu a úspěšně prošla krokem `-Zaver`. Odmítnutý záznam podle 5.13 nadále existuje. Existující revize jiného sprintu bez nálezů také splní uvedené podmínky existence a zařazení.

**Dopad:** Uzavření může projít s nesouvisející nebo výslovně neplatnou revizí.

**Doporučení:** Podmínit uzavření uloženým výsledkem úspěšného `-Zaver` navázaným na konkrétní odevzdání daného sprintu.

### [P2] N9 — Samotný `git status` neprokazuje, co změnil revizor

**Místo:** kapitola 5.13: „`git status` nesmí ukázat změnu mimo `dev/revize/`“; kapitola 5.12: „Že revizor nic nezměnil, ověří nástroj po běhu.“ Dnešní souběžná práce: `v1.0.0/generovane/AGENTS.md:73`, `v1.0.0/generovane/AGENTS.md:180`.

Návrh nevyžaduje čistý strom před `-Priprav` ani neukládá výchozí stav souborů. Dnešní proces připouští souběžné zápisy ARCH například do konceptu a citací. Jejich již existující necommitnuté změny závěrečný `git status` označí stejně jako zásah revizora. Naopak samotný status neodhalí změnu, která byla mezitím commitnuta.

**Dopad:** Kontrola může odmítnout řádnou revizi kvůli předchozí práci a nedokládá deklarovanou nezměněnost stromu během běhu.

**Doporučení:** Při `-Priprav` uložit výchozí otisky kontrolovaných souborů, stav indexu a HEAD a při `-Zaver` porovnávat změny vůči tomuto snímku.

### [P2] N10 — Opravy z konce sprintu nespadají do rozsahu následující revize

**Místo:** kapitola 5.14: „opravy uvidí revizor příštího sprintu, protože spadnou do jeho rozsahu“; kapitola 5.13: rozsah je `<Výchozí commit sprintu>..HEAD`; kapitola 5.9: výchozí commit zapisuje `new-sprint.ps1`.

Opravné commity vzniknou ještě v aktuálním sprintu, před založením následujícího. Jsou tedy před jeho výchozím commitem a interval následujícího sprintu je neobsahuje. Revizor může opravený kód potkat při čtení okolí, ale nedostane opravy jako součást deklarovaného rozsahu změn.

**Dopad:** Opravy nejsou znovu revidované v aktuálním sprintu a navzdory uvedenému příslibu ani systematicky v následujícím.

**Doporučení:** Rozsah následující revize odvozovat od posledního skutečně revidovaného commitu, aby zahrnul i pozdější opravné commity.

### [P2] N11 — Opakované odevzdání nemá pravidlo pro existující úlomek changelogu

**Místo:** kapitola 5.15, fáze `odevzdani`: zapisuje „výsledek, commit, plné ověření, úlomek změn“; kapitola 5.14: po opravách DEV „znovu odevzdá“. Dnešní vytvoření úlomku: `v1.0.0/generovane/tools/close-sprint.ps1:203`, `v1.0.0/generovane/tools/close-sprint.ps1:229`; výhradní zápis: `v1.0.0/generovane/tools/rbad-lib.ps1:138`.

Úlomek má jedinou cestu podle čísla sprintu a dnešní nástroj jej vytváří výhradně jako nový soubor. Při druhém odevzdání už existuje. Specifikace neurčuje, jak zachovat původní změny a připojit změny z opravných zadání.

**Dopad:** Převzetí dnešního zápisu způsobí selhání druhého odevzdání s `-Zmena`. Chování existujícího úlomku musí implementátor nově domyslet.

**Doporučení:** Předepsat atomické sloučení nových položek do existujícího úlomku se zachováním původního obsahu a bez duplikace při opakovaném volání.

### [P2] N12 — Chybí přechod při neúspěšném ověření již odevzdané opravy

**Místo:** kapitola 5.14: „Když reprodukce projde i po opravě, vrací se zadání DEV“; jediný popsaný návrat sprintu do `běží` je `new-sprint.ps1 -Pridat Z-…`, který přidává opravné zadání do sprintu `odevzdáno`.

Po opětovném odevzdání opravy je sprint `odevzdáno` a opravné zadání zpravidla `hotovo`. Při neúspěšné reprodukci se vrací stejné zadání, nikoli nové. Návrh neurčuje, kdo a jak vrátí sprint do `běží`, srovná stav zadání s tabulkou průběhu a umožní další odevzdání. Dnešní omezení stavů při zápisu zadání je v `v1.0.0/generovane/tools/set-zadani.ps1:79`.

**Dopad:** Druhé opravné kolo nemá úplně definovaný přechod stavů. Implementátor musí rozšířit význam `-Pridat` nebo zavést nepopsaný postup.

**Doporučení:** Doplnit explicitní operaci vrácení existujícího zadání, která současně nastaví zadání na `v práci`, sprint na `běží` a aktualizuje tabulku průběhu.

### [P2] N13 — Nová testovací sada není zapojená do hlavního spouštěče

**Místo:** kapitola 8 zavádí `test-revize.ps1`; kapitola 11: „Testy z kapitoly 8 vznikají s úkolem, kterého se týkají, ne na konci.“ Pevný seznam spouštěných sad: `tests/run.ps1:14`.

Hlavní spouštěč testy neobjevuje automaticky. Obsahuje výslovný seznam pěti sad, mezi nimiž nová sada není. Doplnění spouštěče není uvedené v testovacím plánu ani přidělené některému úkolu.

**Dopad:** Standardní `tests/run.ps1` může hlásit úspěch bez spuštění nových kontrol revize, uzavírání sprintu a opravných zadání.

**Doporučení:** Přiřadit úkolu 6 doplnění `test-revize.ps1` do `tests/run.ps1`.

## Prověřeno

- Přečtena celá specifikace verze 0.2; ověřen její SHA-256 a HEAD `c4b836d`.
- Přečteny pouze povolené oddíly 55 a 56 z `BACKLOG.md`; porovnána zaznamenaná rozhodnutí s návrhem.
- Porovnány kořenové `AGENTS.md` a `README.md`, generovaná pravidla, definice DEV a REV a README evidence, zadání, sprintů a revizí.
- Prostudovány nástroje evidence a sprintu, kontrola konzistence, kontrola vlastnictví, nástroj vydání a relevantní části instalátoru včetně žurnálu a obnovy.
- Porovnány relevantní seed soubory a existující testovací scénáře migrace, vypnutých citací, dávkového sprintu, obnovy po chybě a hlavní spouštěč testů.
- Výchozí stav správně popisuje chybějící výchozí commit sprintu, omezení třímístných čísel, dnešní okamžitou archivaci při uzavření a rozpor v pokynech ke commitování revize.
- Zachování sebestačnosti zadání a ponechání citací jako samostatných dokladů je mezi příslušnými kapitolami konzistentní.
- Testy ani instalátor nebyly spuštěny: vytvářejí soubory a tato revize byla pouze pro čtení. Codex CLI, susceptor ani tvrzení o jiných projektech nebyly ověřovány mimo povolené podklady.
- Nebyly čteny ostatní dokumenty v `docs/`, záznamy v `revize/`, `arch-review.md`, jiné oddíly backlogu ani soubory mimo repozitář. Nic nebylo změněno ani zapsáno.

## Zařazení

| Nález | Rozhodnutí | Záznam | Stav |
|---|---|---|---|