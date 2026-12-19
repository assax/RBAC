# R-005 — sprint: víc autorů a prefix autora v čísle

| | |
|---|---|
| **Datum** | 2026-12-18 |
| **Rozsah** | sprint BACKLOG 60 ve `v1.0.0/`, nad HEAD `4dda966` s necommitnutými změnami |
| **Cesta** | codex |
| **Model** | `gpt-6.2-sol`, úsilí high (z výpisu běhu Codex CLI; doplnil architekt), běh asi 8 min, jen pro čtení |
| **Nezávislost** | jiný dodavatel |
| **Nálezy** | 14 (P1: 7, P2: 6, P3: 1) |

## Shrnutí

Před převzetím sprintu je potřeba opravit migraci pravidel pro merge, ověření pracovní větve a kontroly před MR. Parser všech 17 skriptů prošel v PowerShellu 7 i Windows PowerShellu 5.1. Prošla také kontrola textů a `git diff --check HEAD`. Sondy bez zápisu ověřily přijetí čísla pouze z indexu, rozbor zpráv commitů, kulturně závislé řazení a převod ISO času v `cs-CZ` v obou verzích PowerShellu. Pět funkčních sad zastavil zákaz zápisu do TEMP a žádost o spuštění mimo sandbox byla zamítnuta. Scénáře instalace, merge, migrace a hooku jsem proto vyhodnotil čtením kódu a testů. Do repozitáře jsem nic nezapsal.

## Nálezy

### [P1] N1 — Projekt po `-Update` nedostane pravidla pro sloučení přehledů

**Místo:** `v1.0.0/install.ps1:837`, `v1.0.0/install.ps1:873`, `v1.0.0/seed/.gitattributes:8`, `tests/test-autori.ps1:715`

Pravidla `merge=union` se zapisují výhradně při kopírování seedu. `-Update` seed vynechá. Čistá instalace je přeskočí také, pokud už cíl má svůj `.gitattributes`. Test pokrývá nový prázdný cíl.

**Reprodukce:** Aktualizuj projekt z `v0.14.3` a spusť `git check-attr merge -- dev/SPRINTY.md dev/evidence/INDEX.md dev/zadani/README.md`. Původní `.gitattributes` ze seedu má jen pravidlo pro konce řádků. Pak nech dva autory doplnit z téhož základu každý svůj řádek do stejného přehledu a sluč jejich větve.

**Dopad:** Běžný merge může skončit konfliktem v přehledu, který má podle pravidla 12 jít sloučit a následně přegenerovat.

**Doporučení:** Při instalaci i aktualizaci doplň do existujícího `.gitattributes` pravidla pro všechny čtyři přehledy včetně nakonfigurované cesty citací. Ověř `git check-attr` a běžný merge i na aktualizovaném projektu.

### [P1] N2 — `-Autor -Force` přidělí obsazený prefix cizímu klonu

**Místo:** `v1.0.0/install.ps1:581`, `v1.0.0/install.ps1:588`, `tests/test-autori.ps1:532`

Při kolizi instalátor sám nabídne `-Force`. Stačí potvrdit parametr a klon bez identity dostane již obsazený prefix. Sdílený manifest přitom dál obsahuje jediný řádek s tímto prefixem, takže kontrola jeho jedinečnosti zůstane zelená. Test přijetí této kombinace výslovně vyžaduje.

**Reprodukce:** Naklonuj projekt s registrovaným `RL`. V novém klonu bez identity spusť `install.ps1 -Target . -Autor -Prefix RL -Force`. Založ novou citaci v obou klonech ze stejného základu.

**Dopad:** Oba klony přidělí stejné číslo a mohou zapsat dva různé výroky do stejné cesty. Tím se vrací kolize, kterou má sprint odstranit.

**Doporučení:** Obsazený prefix odmítni i s `-Force`, pokud klon už nemá odpovídající identitu. Otestuj odmítnutí i opakované spuštění ve vlastním klonu.

### [P1] N3 — `git add` promění nové číslo bez prefixu ve „staré“

**Místo:** `v1.0.0/generovane/tools/rbad-lib.ps1:1316`, `v1.0.0/generovane/tools/check-dev.ps1:668`, `v1.0.0/install.ps1:2118`, `tests/test-autori.ps1:359`

Výjimka pro původní čísla se odvozuje ze sjednocení Git indexu a HEAD. Samotné zařazení nového souboru do indexu tedy stačí, aby kontrola jeho číslo uznala. Sonda se simulovaným výstupem Gitu potvrdila, že knihovna přijme `Z-007` přítomné pouze v indexu. Test ověřuje chybu jen před `git add`.

**Reprodukce:** V projektu s registrovaným autorem založ jinak platné `Z-007` a synchronizuj registr. Spusť `check-dev`, přidej zadání do indexu a spusť stejnou kontrolu znovu.

**Dopad:** Porušení pravidla 4 projde před commitem i před MR. Stejné nové číslo bez prefixu mohou použít dva autoři.

**Doporučení:** Odliš historická ID podle důvěryhodného výchozího stavu. Pro převody schválené v 60.B eviduj konkrétní migrovaná ID. Otestuj nové číslo před zařazením do indexu, po něm i po commitu ve větvi autora.

### [P1] N4 — Selhání hooku nechá instalaci autora napůl hotovou

**Místo:** `v1.0.0/install.ps1:1986`, `v1.0.0/install.ps1:2008`, `v1.0.0/install.ps1:2024`, `v1.0.0/install.ps1:2034`, `v1.0.0/generovane/tools/install-hooks.ps1:83`

Instalátor uzavře transakci a odstraní zálohy před regenerací indexu a instalací hooku. Chyba v těchto krocích tak nastane až po zápisu identity, manifestu a souborů autora. Windows PowerShell 5.1 navíc při `StrictMode` vyhodí chybu na `$IsLinux` po zápisu hooku. Chybu této podmínky jsem potvrdil přímo v 5.1.

**Reprodukce:** Spusť `-Autor` ve Windows PowerShellu 5.1 v klonu s běžnou `.git`. Druhá varianta je běh v PowerShellu 7 s nepřístupným cílovým souborem `pre-commit`.

**Dopad:** Instalátor může skončit chybou poté, co změnil identitu a sdílený manifest. Vlastní hook může zůstat bez kontroly RBAD, přestože instalátor registraci autora dokončí.

**Doporučení:** Ověř proveditelnost instalace hooku před zápisem, zahrň jeho zápis a nutné přehledy do obnovitelného plánu a oprav detekci platformy pro 5.1. Přidej test selhání hooku po zahájení operace.

### [P1] N5 — `-PredMR` připustí změnu kódu bez revize

**Místo:** `v1.0.0/generovane/tools/close-sprint.ps1:574`, `v1.0.0/generovane/tools/close-sprint.ps1:592`, `v1.0.0/generovane/tools/check-dev.ps1:154`, `tests/test-autori.ps1:441`

`close-sprint -BezRevize` při změně kódu vypíše varování a sprint archivuje. `check-dev -PredMR` pak zjišťuje pouze přítomnost otevřeného sprintu daného autora. Integrační test skutečně commituje soubor do `src/` a touto cestou uzavírá sprint obou autorů.

**Reprodukce:** Dokonči sprint s commitem v `src/`, odevzdej ho a uzavři přes `-BezRevize 'test bez revize'`. Po commitu uzávěrky a pushi spusť `check-dev -PredMR`.

**Dopad:** Větev splní kontrolu před MR i s nerevidovanou změnou kódu, v rozporu s pravidly 8 a 11.

**Doporučení:** Vynucuj podmínku pro výjimku bez revize a před MR ověř revizní stav sprintů, jejichž změny větev přináší. Integrační test ve dvou klonech ať provede revizi, kladnou kontrolu před MR a merge.

### [P1] N6 — Uzávěrka může zůstat na jiné větvi, než kterou nástroj pushuje

**Místo:** `v1.0.0/install.ps1:572`, `v1.0.0/generovane/tools/new-sprint.ps1:459`, `v1.0.0/generovane/tools/check-dev.ps1:174`, `v1.0.0/generovane/tools/close-sprint.ps1:719`

Sprint zaznamená výchozí commit z aktuálního HEAD. Uzávěrka se také vytvoří na aktuální větvi, zatímco příkaz pro push míří na větev z identity. `check-dev` porovnává lokální a vzdálenou referenci této konfigurované větve bez ověření, že je právě vybraná. Kromě toho instalátor používá při změně větve `-ne`, které považuje `feature/kk` a `Feature/KK` za stejný řetězec.

**Reprodukce:** V klonu s identitou `feature/kk` a existující stejnojmennou větví založ a dokonči sprint na jiné lokální větvi. Proveď vypsaný commit uzávěrky a push. Pro druhou variantu změň identitu přes `-Update -Vetev Feature/KK`.

**Dopad:** Push může uspět, aniž odešle uzavřený sprint nebo jeho kód. Chybná větev může projít i kontrolou před MR.

**Doporučení:** Validuj jméno větve Gitem a porovnávej jej s aktuální větví ordinálně před založením sprintu, před uzávěrkou a při `-PredMR`.

### [P1] N7 — Merge cizí práce může zablokovat platné odevzdání

**Místo:** `v1.0.0/generovane/tools/close-sprint.ps1:237`, `v1.0.0/generovane/tools/close-sprint.ps1:240`, `v1.0.0/generovane/tools/close-sprint.ps1:295`

Kontrola čte všechny dosažitelné commity od výchozího commitu po HEAD, včetně commitů přinesených mergem. Každou nalezenou opravu posuzuje vůči rozsahu svého sprintu.

**Reprodukce:** Otevři sprint `KK-001`. Vlastník mezitím dokončí svůj sprint s platným commitem `Z-RL-001: oprava exportu` na `dev`. Připoj aktualizovaný `dev` běžným mergem do pracovní větve KK a odevzdej sprint KK.

**Dopad:** Odevzdání odmítne platný commit vlastníka jako opravu cizího zadání a navrhne jeho přejmenování. Přepsání zveřejněného commitu by poškodilo odkazy uložené v záznamech.

**Doporučení:** Odděl v kontrole commity vzniklé při práci na sprintu od historie přinesené mergem. Testuj aktualizaci pracovní větve uprostřed sprintu i odmítnutí chybné opravy vytvořené v samotném sprintu.

### [P2] N8 — Kompatibilita otevřeného sprintu je otestovaná jen na nové osnově

**Místo:** `v0.14.3/generovane/tools/new-sprint.ps1:112`, `v1.0.0/install.ps1:1789`, `v1.0.0/generovane/tools/close-sprint.ps1:213`, `tests/test-autori.ps1:291`

Test založí sprint aktuálním nástrojem a přepíše `RL-001` na `010`. Tím ověří starý tvar čísla se současnou osnovou. Skutečný záznam z `0.14.3` nemá například `Výchozí commit` ani tabulku `Průběh zadání`. Instalátor otevřený sprint odmítá při skutečném převodu evidence. Když převod evidence není potřeba, tato ochrana se neuplatní.

**Reprodukce:** Otevři sprint nástroji z `0.14.3` a použij cíl, ve kterém `-Update` nemusí převádět evidenci. Po aktualizaci zkus odevzdat sprint stavem `hotovo`.

**Dopad:** Projekt může přejít na nástroje, kterými skutečný starý otevřený sprint nejde dokončit. Při odmítnutí migrace je dostupný postup dokončit jej starým nástrojem.

**Doporučení:** Přidej test s reálnou osnovou předchozí verze. Buď ji podporuj, nebo odmítni aktualizaci před zápisem vždy, když otevřenému sprintu chybí povinná data pro nové nástroje.

### [P2] N9 — Chybějící `autori` vypne kontrolu prefixů

**Místo:** `v1.0.0/generovane/tools/rbad-lib.ps1:398`, `v1.0.0/generovane/tools/check-dev.ps1:63`, `v1.0.0/generovane/tools/check-dev.ps1:658`, `tests/pomocne-autor.ps1:56`

Chybějící nebo nulové `autori` se vyhodnotí stejně jako manifest před migrací. I při existující identitě se tím vypne kontrola registrovaných prefixů a vlastníka. Pomocný skript tento stav záměrně vytváří v částech tří stávajících sad, takže tyto scénáře už neověřují chování nad běžným manifestem nového projektu.

**Reprodukce:** Z platného manifestu odeber `autori`, identitu ponech a přidej jinak platné `Z-XY-001`. Srovnej registr a spusť `check-dev`.

**Dopad:** Po chybě při slučování manifestu mohou projít cizí prefixy i projekt bez vlastníka.

**Doporučení:** Při existující identitě vyžaduj platné `autori`. Pro kompatibilitu použij skutečnou starou fixture a běžné scénáře provozuj s úplným manifestem.

### [P2] N10 — Instalátor ověří text `.gitignore`, nikoli účinek pravidla

**Místo:** `v1.0.0/install.ps1:923`, `v1.0.0/install.ps1:932`, `v1.0.0/generovane/tools/check-vlastnictvi.ps1:82`

Stačí výskyt kladného řádku pro identitu kdekoli v kořenovém `.gitignore`. Pozdější negace nebo pravidlo ve vnořeném `dev/.gitignore` může jeho účinek zrušit. Už sledovanou identitu přidání pravidla z indexu nevyřadí. Kontrola vlastnictví ji klasifikuje jako běžný soubor DEV.

**Reprodukce:** Do kořenového `.gitignore` vlož `dev/.rbad.local.json` a pod něj `!dev/.rbad.local.json`. Proveď instalaci nebo aktualizaci a ověř `git check-ignore -- dev/.rbad.local.json`.

**Dopad:** Identita může vstoupit do commitu. Další klon ji pak přečte jako vlastní a může převzít stejný prefix i pracovní větev.

**Doporučení:** Ověř skutečný výsledek ignorování i to, zda identitu Git už sleduje. Ve staged kontrole odmítni cestu identity bez ohledu na roli.

### [P2] N11 — Neplatná zpráva commitu může zmizet z kontroly odevzdání

**Místo:** `v1.0.0/generovane/tools/rbad-lib.ps1:1015`, `v1.0.0/generovane/tools/close-sprint.ps1:244`, `v1.0.0/generovane/tools/close-sprint.ps1:291`

Rozbor vrací `$null` pro neutrální zprávy i pro zprávy, které začínají identifikátorem zadání v neplatném tvaru. Odevzdání obě skupiny vynechá. Sonda potvrdila, že `Z-rl-001: oprava x` a `Z-RL-001:oprava x` se nerozpoznají.

**Reprodukce:** Zapiš hotové `Z-RL-001` s platným hlavním commitem. Potom přidej další commit ke stejnému zadání se zprávou `Z-rl-001: druhá změna` a při odevzdání odkazuj jen na platný hlavní commit.

**Dopad:** Kontrola jednoho commitu za zadání může minout další commit, který se ke stejnému zadání hlásí neplatnou syntaxí.

**Doporučení:** Rozliš neutrální zprávu, platný odkaz a chybný pokus označit zadání. Poslední případ při odevzdání vypiš jako chybu s hashem.

### [P2] N12 — Přegenerování může odstranit rozsah z historického sprintu

**Místo:** `v0.14.3/generovane/tools/new-sprint.ps1:134`, `v0.14.3/generovane/tools/new-sprint.ps1:159`, `v1.0.0/generovane/tools/rbad-lib.ps1:1159`, `v1.0.0/generovane/tools/rbad-lib.ps1:1172`, `v1.0.0/generovane/tools/rbad-lib.ps1:1227`

Starší záznam má nadpis, `Začátek` a `Stav`, což generátoru stačí k přepsání historického řádku. Rozsah přitom odvodí výhradně z odkazů na zadání v oddílu `Zadání`. Starý rozsah typu `BACKLOG 12` mohl být uložen jen ve sloupci přehledu a v popisu výsledku.

**Reprodukce:** Po migraci zachovej archivní sprint z `0.14.3` s rozsahem `BACKLOG 12` v `SPRINTY.md`. Spusť `sync-prehledy.ps1`.

**Dopad:** Rozsah v přehledu se vyprázdní. Po zapsání výsledku může `-Check` potvrdit už ochuzený přehled.

**Doporučení:** Před přepsáním ověř, že má archivní záznam současnou osnovu a nese potřebná data. Pro starou osnovu zachovej historický řádek a zahrň ji do migračního testu.

### [P2] N13 — Kultura mění pořadí prefixů i uložená data sprintů

**Místo:** `v1.0.0/generovane/tools/rbad-lib.ps1:331`, `v1.0.0/generovane/tools/rbad-lib.ps1:744`, `v1.0.0/generovane/tools/rbad-lib.ps1:1561`, `v1.0.0/generovane/tools/sync-zadani.ps1:59`, `v1.0.0/generovane/tools/new-sprint.ps1:500`, `v1.0.0/generovane/tools/close-sprint.ps1:105`

`Sort-Object` porovnává klíče podle kultury. Sonda se stejnými vstupy seřadila prefixy v `en-US` jako `CH, CZ, HA` a v `cs-CZ` jako `CZ, HA, CH`. Formátování časů sprintu navíc používá aktuální kalendář, zatímco uzávěrka čte časy invariantně. Sonda pro datum 18. prosince 2026 v `th-TH` vypsala rok `2569`.

**Reprodukce:** Přegeneruj registr s uvedenými prefixy pod `cs-CZ` a `en-US`. Založ sprint pod `th-TH` a zkus jej uzavřít pod `cs-CZ`.

**Dopad:** Autoři mohou střídavě přepisovat pořadí stejných záznamů. Uzávěrka otevřená v jiné kultuře může chybně vyhodnotit konec jako čas před začátkem.

**Doporučení:** Řaď ordinálně a všechny strojově čtené časy formátuj s `InvariantCulture`. Přidej mezikulturní testy pro přehled i uzávěrku.

### [P3] N14 — Migrace ARCH a fronty se odchyluje od požadovaného `git mv`

**Místo:** `docs/zadani-vice-autoru.md:99`, `v1.0.0/install.ps1:885`, `v1.0.0/install.ps1:1068`, `tests/test-autori.ps1:615`

Instalátor zapíše nový soubor a odstraní starý v rámci žurnálu. Test ověřuje rozpoznání přejmenování až po ručním zařazení změn do indexu, navíc jen u stavu ARCH. Aktualizaci hlavičky fronty může Git po zařazení vyhodnotit jako odstranění a přidání podle míry podobnosti.

**Reprodukce:** Aktualizuj sledovaný stav ARCH a frontu a hned poté zkontroluj `git diff --cached --name-status`. Přejmenování v indexu ještě není.

**Dopad:** Migrace zachová obsah, ale nesplní sjednaný postup a při přejmenování fronty se může hůř sledovat historie.

**Doporučení:** Sjednoť zadání s požadavkem na zachování indexu. Pokud má platit `git mv`, zahrň do testu přejmenování obou cest i obnovu indexu při chybě.