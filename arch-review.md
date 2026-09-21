# Architektonická revize RBAD

Datum: 2026-09-21  
Verze: 0.10.1  
Revidovaný commit: 48264f650c3d860935dc58c841b82a3ff887a963  
Umístění: C:\MyWork\_project\_role-based-agent-development  
Revizor: Codex / GPT-6; přesné modelové označení původního autora nebylo ověřeno, splnění požadavku RBAD na jiný model proto nelze potvrdit.

## Závěr

RBAD je smysluplná metodika pro spolupráci jednoho architekta a jednoho vývojáře. Dobře odděluje produktové rozhodování od implementace, zkracuje předávání práce a ukládá výsledky mimo chat. Referenční implementace však zatím neposkytuje spolehlivost, kterou některá pravidla slibují. Aktuální čistá instalace vynechá tři ze čtyř souborů konceptu, neúspěšný update může rozdělit projekt mezi starý manifest a nové soubory a kontrola cest propouští zápis přes adresářový junction mimo cíl.

Doporučuji nejprve opravit integritu instalace a aktualizací, potom předávání rolí a kontroly stavů. Přidávání dalších rolí nebo další administrativy by nynější problémy nevyřešilo. Pro důvěryhodné používání ve sdíleném pracovním stromu chybí především serializace zápisů, přesně definované vlastnictví výjimek a regresní testy.

Nalezeno **9 skupin konkrétních závad: 3× P1, 5× P2, 1× P3**. Vedle nich jsou níže samostatně uvedena architektonická rizika a návrhy zlepšení; nejde o další běhově potvrzené závady.

## Rozsah a metoda

- Přečteny instalační a procesní skripty, generované pokyny, všechny seed soubory, README, BACKLOG, VERZE a předchozí revize R-001.
- Na začátku byl vlastní Git repozitář čistý. Oproti staré revizi R-001 už adresář Git repozitářem je.
- Běhové ověření proběhlo na Windows v PowerShellu 7.6.6, v oddělených dočasných projektech. Zdrojové skripty frameworku nebyly upravovány.
- Nálezy rozlišují **běhově potvrzeno**, **staticky potvrzeno** a **riziko bez reprodukce souběhu**.
- P1: poškození integrity instalace, nefunkční hlavní cesta nebo zápis mimo cílový projekt. P2: chybný stav, procesní rozpor či nesplněný deklarovaný kontrakt. P3: dokumentace a menší nekonzistence.
- Jde o revizi lokálního frameworku, nikoli audit skutečných projektů, historie komunikace agentů nebo srovnání dodavatelů modelů. Nebyl prováděn internetový průzkum.
- Výstup je podle zadání v kořenovém arch-review.md. Nálezy nebyly zapisovány do backlogu ani opravovány.

## Co je navrženo dobře

1. **Oddělení generovaných souborů a seedu.** Projektový obsah má zůstat projektu; proces lze centrálně aktualizovat. Manifest a kontrola otisků jsou dobrý základ.
2. **Sebestačné zadání s kritérii dokončení a vymezením rozsahu.** Omezuje dohledávání kontextu a nahodilé rozšiřování implementace.
3. **Trvalý výsledek před oznámením.** Chat slouží k upozornění, výsledek žije v souboru a Gitu.
4. **Status jako aktuální změna, nikoli deník.** Snižuje náklady na obnovení kontextu.
5. **Skriptování deterministických úkonů.** Zakládání sprintů, číslování a kontroly mají být nástroje.
6. **Revizor neprovádí opravy.** Oddělení nálezu a implementace pomáhá přezkoumatelnosti.
7. **Předběžná kontrola konfliktů při aktualizaci.** Oprava z verze 0.4.0 skutečně řeší známé konflikty obsahu; potřebuje rozšířit o selhání během zápisu.

## Konkrétní nálezy

### F01 — [P1] Čistá instalace vytvoří jen první soubor konceptu

**Místo:** install.ps1:250–264.  
**Stav:** běhově potvrzeno.

Kontrola, zda je složka konceptu již obsazená, probíhá uvnitř smyčky jednotlivých seed souborů. První soubor ji naplní a všechny následující soubory jsou vyhodnoceny jako obsah již existujícího projektu.

**Reprodukce:**

    pwsh -NoProfile -File <RBAD>/install.ps1 -Target <prázdný-dočasný-projekt>
    Get-ChildItem <prázdný-dočasný-projekt>/koncept -File

Instalace skončila kódem 0, ale vytvořila pouze 01-cile.md. Chyběly README.md, otevrene-otazky.md a citace-autora.md. Následné spuštění tools/new-citace.ps1 -Text 'test' skončilo kódem 1 kvůli chybějícímu souboru. check-dev.ps1 přitom hlásil, že je projekt v pořádku.

**Dopad:** základní instalace není kompletní a nejméně jeden dodaný nástroj není použitelný. Jde o regresi zavedenou kontrolou popsanou ve verzi 0.10.1.

**Doporučení:** stav konceptu zjistit jednou před jakýmkoli zápisem a použít jej pro celý instalační plán. Zohlednit také existující podadresáře a skryté položky; aktuální Get-ChildItem -File bez rekurze a -Force je nerozpozná jako obsazený koncept.

**Akceptace opravy:** nový či původně prázdný koncept dostane všechny čtyři soubory; již existující obsahový strom se nerozšíří o cizí šablonu; opakovaný běh nezmění uživatelský obsah.

### F02 — [P1] Aktualizace není transakční a po chybě blokuje vlastní opakování

**Místo:** install.ps1:239–245, 287–301; Write-TextFile na řádku 115.  
**Stav:** běhově potvrzeno.

Preflight kontroluje existující obsah, ale zápisy probíhají postupně přes WriteAllText bez obnovy původních souborů. Manifest se zapisuje až nakonec. Selže-li pozdější soubor, dřívější soubory už obsahují novou podobu a manifest stále jejich původní otisky.

**Reprodukce:**

1. Čistá instalace do dočasného projektu.
2. Otevření tools/check-dev.ps1 pro čtení s FileShare.Read: čtení pro preflight je možné, zápis nikoli.
3. Spuštění install.ps1 -Target <projekt> -Update -Popis 'changed by failed update'.
4. Uvolnění souboru a opakování běžného -Update.

První update skončil kódem 1. Otisk AGENTS.md se změnil, otisk dev/.rbad.json zůstal stejný. Druhý update skončil opět kódem 1 a označil vlastní předchozí zápis AGENTS.md za ruční změnu.

**Dopad:** projekt zůstane v částečně aktualizovaném stavu a běžný opravný pokus selže. Obecné doporučení použít -Force může při skutečně smíšených změnách zahodit legitimní úpravy. Stejné schéma chybí i pro selhání během instalace seedu.

**Doporučení:** připravit kompletní plán, nové obsahy i zálohy před prvním zápisem; aktualizaci serializovat; použít atomické nahrazení jednotlivých souborů a obnovovací záznam celé operace. Při pádu musí další běh poznat přerušenou aktualizaci a umět ji obnovit. Pouhý preflight ani samotný rename jednoho souboru nedělají z více souborů transakci.

**Akceptace opravy:** vynucená chyba u každého pořadového zápisu ponechá původní konzistentní stav nebo explicitní obnovitelný stav; opakování nevyžaduje slepé -Force.

### F03 — [P1] Kontrola hranice cíle propouští adresářové junctiony

**Místo:** install.ps1:95–115.  
**Stav:** běhově potvrzeno.

Assert-InsideTarget ověřuje lexikálně normalizovanou cestu. Neověřuje, kam vedou existující reparse pointy. Cesta <Target>/dev tak může vypadat jako vnitřní a fyzicky ukazovat do jiné složky.

**Reprodukce:** pouze uvnitř dočasného prostoru vznikly dvě složky project a outside; project/dev byl vytvořen jako Junction na outside. Po install.ps1 -Target project byl návratový kód 0 a v outside vznikl mimo jiné .rbad.json a procesní dokumentace.

**Dopad:** instalátor zapisuje mimo fyzický cíl. Pokud je cílová složka takto uspořádána omylem nebo záměrně, může instalace či aktualizace zasáhnout jiný projekt v rozsahu oprávnění uživatele. Nejde o zvýšení oprávnění.

**Doporučení:** definovat fyzickou hranici cíle a před zápisem odmítat neočekávané reparse pointy v zapisovaných cestách. Pokud má být přesměrování podporováno, explicitně vyhodnocovat skutečné cíle všech komponent. Pro první bezpečnou implementaci postačuje jasné odmítnutí.

**Akceptace opravy:** scénář s dev junctionem skončí před prvním zápisem; v outside nic nevznikne. Běžný zákaz '..\escaped' zachovat — ten už funguje.

### F04 — [P2] Uvolnění role neověřuje držitele; identita není stabilní

**Místo:** generovane/tools/claim-role.ps1:135–149, 166–173; generovane/AGENTS.md:55–58.  
**Stav:** uvolnění běhově potvrzeno, ostatní vlastnosti staticky potvrzeny.

Větev -Release předchází kontrole Session a bezpodmínečně nastaví roli na volnou. Proces, který roli nevlastní, ji může uvolnit bez -Force a bez zaznamenání předchozího držitele.

**Reprodukce:**

    claim-role.ps1 -Role dev -Session A -Model Test
    claim-role.ps1 -Role dev -Session B -Model Test
    claim-role.ps1 -Role dev -Release
    claim-role.ps1 -Role dev -Session B -Model Test

Přímé převzetí B bylo správně odmítnuto kódem 1. Uvolnění bez identity a následné převzetí B však uspělo, obojí kódem 0.

Další slabiny: identita je složená z názvu session a modelu, nikoli z neměnného ID. Dvě session se stejným názvem a modelem se nerozliší; změna modelu stejné session naopak působí jako nový držitel. Informace o převzetí se vypíše jen do konzole, v souboru nezůstává historie po kom a proč. Pro oživování není v pravidlech určen spolehlivý interval; -Show čas neobnovuje.

**Doporučení:** použít stabilní SessionId a unikátní token konkrétního držení. Release i obnovení musí ověřit token; vynucené převzetí má vytvořit nový token a trvalý záznam. Kontrolovat oprávnění před každou mutací, nikoli jen před zápisem do cizího registru. Jde o ochranu před omylem spolupracujících session, nikoli bezpečnostní izolaci před útočníkem.

**Akceptace opravy:** stará session nemůže uvolnit ani obnovit novější držení; dvě stejně pojmenované session jsou odlišné; převzetí je dohledatelné.

### F05 — [P2] check-dev přijímá duplicitní tasky a rozporné stavy

**Místo:** generovane/tools/check-dev.ps1:123–155 a 103–115.  
**Stav:** běhově potvrzeno.

Kontrola tasků ověřuje platný stav jednotlivého souboru a výskyt ID v registru. Neověřuje jedinečnost ID, shodu stavů, skutečný odkaz registru ani frontu. Kontrola sprintů neověřuje obecnou platnost stavů uzavřených sprintů ani shodu jejich hlaviček s indexem.

**Reprodukce:**

- V dočasném projektu vznikly Z-001-a.md a Z-001-b.md, oba s polem Stav = hotovo. Registr obsahoval jediný odkaz na Z-001-a.md se stavem čeká.
- check-dev.ps1 skončil kódem 0 a textem „dev/ je v pořádku“.
- U již uzavřeného sprintu byl stav v SPRINTY.md změněn z hotovo na nesmysl. Kontrola opět skončila kódem 0.

**Dopad:** nástroj neposkytuje dostatečnou pojistku kanonického registru. Odběratel může číst stav čeká, přestože soubor říká hotovo; duplicitní zadání není jednoznačně adresovatelné.

**Doporučení:** ověřovat obousměrný vztah ID ↔ právě jeden soubor ↔ právě jeden řádek. Kontrolovat stavy, cíle odkazů a soulad fronty. U hotového tasku ověřit alespoň neprázdný výsledek a odkaz na důkaz. Rozlišit chyby od upozornění; delta limit dnes pouze varuje a vrací 0, přestože popis slibuje při nálezu kód 1.

**Akceptace opravy:** oba výše uvedené scénáře vracejí nenulový kód s konkrétním vysvětlením; platný celý cyklus zůstává zelený.

### F06 — [P2] Podpora konceptu jako souboru a vlastní architektury je neúplná

**Místo:** install.ps1:33–39; generovane/tools/new-citace.ps1:28; seed/dev/OTEVRENE.md:8; seed/dev/agent-vyvojar.md:13; generovane/dev/README.md:49.  
**Stav:** koncept běhově potvrzen, odkazy staticky potvrzeny.

Instalátor deklaruje, že -Koncept může odkazovat na jediný soubor. Nástroj pro citace však vždy připojí /citace-autora.md a seed otevřených bodů odkazuje na /otevrene-otazky.md. Nejde o platné cesty, pokud koncept je soubor. U neprázdného vlastního konceptu nemusí tyto soubory existovat ani tehdy, když jde o složku.

**Reprodukce:** dočasný projekt obsahoval SPEC.md. Instalace s -Koncept SPEC.md -Architektura architecture uspěla, ale new-citace.ps1 bez -File hledal SPEC.md/citace-autora.md a skončil kódem 1.

Parametr -File představuje ruční obejití, instalovaný výchozí postup ale nefunguje. Parametr -Architektura se také nepromítá do všech pokynů: generovane/dev/README.md a seed statusu vývojáře stále odkazují na ARCHITEKTURA.md.

**Doporučení:** oddělit cestu ke konceptu od cest k evidenci citací a otázek; tyto schopnosti konfigurovat zvlášť nebo výslovně vypnout. Všechny odkazy na architekturu odvozovat ze stejné konfigurace. Při instalaci validovat zvolenou kombinaci.

**Akceptace opravy:** pokrýt výchozí koncept, vlastní neprázdnou složku, koncept v jediném souboru a vlastní soubor/složku architektury; nikde nevznikne odkaz na neexistující povinný zdroj.

### F07 — [P2] Pravidla vlastnictví mají navzájem neslučitelné výjimky

**Místo:** generovane/AGENTS.md:35, 40–42, 77–85, 99–101, 178–188; generovane/dev/zadani/README.md:5–6, 47; generovane/dev/revize/README.md:34, 92.  
**Stav:** staticky potvrzeno porovnáním pravidel.

Konkrétní rozpory:

| Pravidlo | Protichůdný pokyn |
|---|---|
| DEV vlastní dev/** kromě statusu ARCH a s omezením zadání. | REV výhradně vlastní dev/revize/**; generované soubory uvnitř dev/** nesmí editovat ani DEV. Široký výčet tyto výjimky nevyjmenovává. |
| Generovaný dev/zadani/README.md nesmí editovat žádná role. | ARCH a DEV mají upravovat jeho projektový seznam. Technicky to marker umožňuje, zákaz není omezen na generovanou část. |
| DEV v zadání mění jen Stav a Výsledek. | Šablona požaduje, aby DEV doplnil pole Vazba. |
| REV výhradně vlastní revize. | Poslední tabulku revize doplňuje ARCH. |
| BUGS.md vlastní DEV. | Nálezy revize má ARCH zařazovat jako položku BUGS; cesta přes žádost zde není uvedena. |
| Do cizích souborů se nepíše, požaduje se změna od vlastníka. | Protokol zápisu bod 5 říká rozpor způsobený druhým agentem rovnou opravit, bez omezení na vlastní soubory. |

**Dopad:** dva poctivě postupující agenti mohou z textu odvodit různé oprávnění. Vzniká buď přepisování, nebo zbytečné blokování.

**Doporučení:** zavést jednu tabulku vlastnictví s pravidlem přednosti konkrétní cesty/sekce před obecným vzorem. Oddělit vlastnictví souboru, sekce a operace; výjimky explicitně uvést jednou a ostatní dokumenty na ně odkázat. U oprav cizích chyb přidat „ve vlastním rozsahu, jinak žádost“.

**Akceptace opravy:** pro každou mutaci v běžném cyklu i zařazení revize existuje jediná nezpochybnitelná odpověď, kdo ji provádí.

### F08 — [P2] Seed obsahuje procesní pravidla, která se už neaktualizují

**Místo:** install.ps1:247–248; seed/CHANGES.md, seed/BUGS.md, seed/dev/zadani/FRONTA.md, seed/dev/agent-*.md, seed/koncept/README.md.  
**Stav:** staticky potvrzeno.

Pravidla mají podle generovane/AGENTS.md:87–105 jediný zdroj a centrální distribuci. Seed však obsahuje dlouhodobé procesní pokyny, například spouštěcí podmínky implementace, pravidla fronty a kopie vlastnictví. -Update seed vůbec neprochází. Změna těchto pravidel v RBAD tedy nedorazí do již založených projektů, ačkoli manifest hlásí novou verzi.

To je jiný problém než žádoucí zachování projektových dat: procesní hlavička a projektová evidence dnes sdílejí soubor bez migračního kontraktu.

**Dopad:** pravidla driftují mezi projekty i mezi novými a starými instalacemi, přesně proti hlavnímu slibu frameworku.

**Doporučení:** v seedu ponechat projektová data a odkazy na proces. Měnitelné procesní hlavičky buď generovat se zachovanou datovou částí, nebo odstranit jejich duplicity. Zavést verzi schématu a explicitní migrace pro změny struktury existujících statusů a registrů. Přepsání celého seedu při updatu není řešení.

**Akceptace opravy:** update staršího projektu přinese nová procesní pravidla a zachová jeho tasky, citace, frontu i status.

### F09 — [P3] Kopírovatelné příkazy obsahují řídicí znaky a rozpadlé cesty

**Místo:** README.md:30–48; seed/koncept/citace-autora.md:10–11.  
**Stav:** staticky potvrzeno při čtení skutečného obsahu souborů.

V README se cesta k instalátoru rozpadá za _project na další řádek začínající ole-based-agent-development; chybí aktuální úplný název složky. Příkaz pro citace v seedu obsahuje skutečný tabulátor před „ools“ a zalomení před „ew-citace.ps1“. Nejde jen o vykreslení správné cesty.

**Dopad:** uživatel nemůže příklady přímo zkopírovat a spustit. Dřívější oprava obdobného příkazu claim-role nepostihla všechny výskyty.

**Doporučení:** přepsat příklady na doslovné platné cesty, přednostně relativní .\install.ps1 a .\tools\new-citace.ps1. Přidat kontrolu nečekaných řídicích znaků v dokumentaci. Nízkou prioritou uklidit také staré označení _dev v seedu changelogu a v identifikátoru manifestu.

## Architektonická rizika a slabá místa

### A01 — Sdílený pracovní strom nemá serializaci společných operací

**Podklad:** generovane/tools/new-citace.ps1:39–79; new-sprint.ps1:173–179; close-sprint.ps1:104–115; claim-role.ps1:130–171.

Přečtení souboru těsně před zápisem neudělá z dvojice operací atomickou operaci. U citací mohou oba procesy přečíst stejný původní obsah a přidělit stejné číslo. Jeden potom přepíše druhého celým svým obsahem; kontrola duplicit může v obou případech projít, protože ve výsledku zbude jen jedna citace. Rollback obnovou celého původního textu může zahodit cizí mezitím zapsaný obsah.

U sprintů kontrola původního indexu a následný zápis rovněž nemají společný zámek. CreateNew chrání konkrétní název souboru, nikoli celé číslo sprintu a index: dvě různá jména mohou obsahovat stejné číslo. Při chybě zápisu se navíc některé příznaky úspěchu nastavují až po WriteAllText; nelze z toho dovodit obecnou ochranu před částečným I/O.

**Úroveň důkazu:** staticky odvozené možné proložení operací. Souběžná ztráta dat nebyla v této revizi běhově reprodukována; nejde o tvrzení, že už nastala.

**Doporučení:** krátký společný zámek kolem procesních mutací, čtení až pod zámkem, atomické nahrazení jednotlivých souborů a bezpečný obnovovací protokol. Dlouhodobé držení role je jiná věc než krátkodobý zámek souborové operace. -Force pro převzetí role nenahrazuje uzamčení.

### A02 — Vlastnictví souborů neřeší společný Git index a přepínání větví

ARCH i DEV mají commitovat nad jedním stromem. Git index je společný; při širokém přidávání souborů nebo při proložení stage/commit operací může jeden commit obsahovat práci druhého. Přepnutí větve při vydání mění pracovní strom oběma. File ownership samo tuto vrstvu neřeší.

**Úroveň důkazu:** architektonické riziko, nebyl proveden destruktivní scénář souběžných commitů.

**Doporučení pro současný rozsah:** jedna serializovaná cesta pro stage/commit, explicitní seznam souborů a kontrola staged diffu, domluvené zastavení zápisů při vydání. Nekombinovat to s automatickým odstraňováním cizích staged změn. Pokud má přibýt více vývojářů, zvolit izolované worktrees a integračního vlastníka; současná pravidla pro jeden otevřený sprint by se pak musela změnit.

### A03 — Stavový model nepokrývá blokaci, převzetí a změnu zadání

Task podporuje čeká / v práci / hotovo / zrušeno. Fronta navíc podporuje blokováno a sprint blokováno / přerušeno. Uzavřený sprint se nesmí znovu otevřít; není popsáno, jak pokračovat v témže blokovaném cíli po dodání odpovědi. Task přitom nemusí mít jednoznačný blokovaný stav.

Chybí také rozlišení „implementováno vývojářem“ a „převzato proti kritériím“. ARCH může vrátit chybu, ale přechod zpět z hotovo a jeho vlastník nejsou definovány. Opsané hodnoty sebestačného zadání nemají verzi zdrojového rozhodnutí ani pravidlo změn zadání během implementace.

**Doporučení:** popsat jediný životní cyklus s přechody, odpovědnou rolí a důkazem pro přechod. Přidat revizi zadání, identifikátor zdrojového rozhodnutí a krátký výsledek převzetí. Při změně rozsahu explicitně zastavit nebo znovu potvrdit dotčenou práci. Zachovat stručnost; není nutné přidávat mnoho nových souborů.

### A04 — Jeden výsledek má stále více ručně udržovaných kopií stavu

Stav se objevuje v tasku, seznamu zadání, frontě, někdy CHANGES/BUGS a sprintovém indexu. Omezení kopírování prózy je správné, ale duplicitu stavů neodstraňuje. Statusy a notifikace pak čtou různé pohledy.

**Doporučení:** určit kanonický stav každého typu položky; seznamy a frontu generovat nebo aktualizovat jediným nástrojem s kontrolou konzistence. Identifikátor práce přenášet do sprintu, commitu a revize. Pro takto malý framework není nutná databáze; stačí strukturovaná metadata a spolehlivý parser.

### A05 — Migrace existujícího projektu nemá úplný kontrakt

Konflikt existujících generovaných souborů se správně odmítá, ale doporučení použít -Force je příliš široké: původní AGENTS.md bez markeru nemá zachovanou projektovou část. Existující CLAUDE.md zůstane jako seed nedotčený i tehdy, když neodkazuje na AGENTS.md; tuto mezeru již uvádí BACKLOG.

Chybí také jasné chování při odstranění či přejmenování generovaného souboru v nové verzi, downgradu a změně parametrů, které jsou propsány do seedu. Například změna build příkazu při -Update nemusí aktualizovat příklad v původním projektovém README.

**Doporučení:** oddělit první instalaci, adopci existujícího projektu a upgrade; před adopcí ukázat konkrétní plán zachování instrukcí. Definovat migrace konfigurace, podporované verze a detekci zastaralých procesních souborů. Nevydávat obecné -Force za migrační strategii.

### A06 — Některé zásady jsou příliš absolutní pro obecný framework

- Zákaz čtení konceptu vývojářem šetří kontext, ale může znemožnit cílené ověření rozporu. Sebestačné zadání ponechat jako standard, případnou výjimku pro cílené čtení popsat bez rozšíření práva zápisu.
- Odhad „prakticky jistý ~99 %“ není měřitelná podmínka. Nahradit ho konkrétními třídami rozhodnutí: vratné technické rozhodnutí uvnitř zadání versus změna chování, datového formátu nebo rozsahu.
- „Na CI se nečeká“ je přijatelné pro pokračování lokální práce, ale nemá znamenat dokončení vydání bez předepsaných integračních kontrol. Oddělit možnost lokálně commitovat od podmínek převzetí a vydání.
- Doménově obecný framework napevno předepisuje SemVer 0.x, české texty a určité rozložení složek. Udělat z nich explicitní výchozí profil, pokud mají sloužit i projektům s jinými potřebami.
- Jiný model může být užitečná forma diverzity, ale kvalitu revize je vhodnější dokládat čerstvým kontextem, jasným rozsahem, konkrétními reprodukcemi a ověřením oprav. Neměřit ji jen rozdílem názvu modelu.

Jde o doporučení k návrhu, nikoli o běhové chyby.

## Doporučený postup zlepšení

| Pořadí | Rozsah | Výstup a podmínka dokončení |
|---|---|---|
| 1 | F01–F03: instalace, bezpečné cesty, obnovitelný update | Opravené hlavní scénáře a automatické testy selhání; projekt po chybě není odkázán na -Force. |
| 2 | F04 + A01–A02: vlastnictví role a serializace | SessionId, token držení, ověřovaný release/obnova, zámek procesních zápisů a pravidla Git operací. |
| 3 | F05 + A03–A04: konzistence evidence | Jednoznačné ID, stavový model a nástroj pro aktualizaci kanonického stavu a odvozených přehledů. |
| 4 | F06–F08 + A05: konfigurace a migrace | Platné konfigurované cesty, jediná tabulka vlastnictví, minimum procesního textu v seedu, otestovaný upgrade starého projektu. |
| 5 | F09 + A06: dokumentace a provozní profil | Kopírovatelné příklady, jasné podmínky převzetí a vydání, popsané požadavky na runtime. |

V prvním kroku bych nepřidával další role, serverovou koordinaci ani databázi. Současný rozsah lze výrazně zpevnit několika společnými funkcemi pro validaci, zámky, bezpečné zápisy a čtení metadat. Hook na vlastnictví z backlogu může pomoci, ale sám neopraví kolize před commitem ani společný index.

## Minimální regresní sada

V repozitáři nebyla nalezena vlastní automatická testovací sada ani konfigurace CI pro referenční skripty. Testy by měly běžet v dočasných projektech a ověřovat výsledný stav souborů, nejen návratový kód.

1. Čistá instalace: kompletní obsah, správné placeholdery, citace a celý sprintový cyklus.
2. WhatIf: žádné soubory ani složky; porovnání plánovaného a skutečného seznamu operací.
3. Upgrade: zachování projektových částí a seed dat, rozpoznání skutečné ruční změny, běžné opakování.
4. Selhání: výpadek každého pořadového zápisu, uzamčený soubor a přerušená operace; obnova bez ztráty dat.
5. Cesty: '..', absolutní vstupy, junctiony/symlinky, kolidující nakonfigurované cesty a existující soubor místo složky.
6. Role: dva různí držitelé, stejné zobrazované jméno, změna modelu, cizí release, zastaralý token po převzetí, neplatný čas.
7. Souběh: vynucené proložení dvou zápisů citací, dvou sprintů s různými názvy a změny indexu. Test musí mít synchronizační body; náhodné paralelní spuštění není spolehlivý důkaz.
8. Konzistence: duplicitní ID, různé stavy, chybějící nebo chybný odkaz, neplatný stav, blokace a následné pokračování.
9. Konfigurace: koncept jako soubor i složka, vlastní architektura, upgrade starších statusů, existující instrukce projektu.

Uvést minimální podporovanou verzi PowerShellu a Gitu. Tato revize ověřila jen PowerShell 7.6.6; kompatibilita s Windows PowerShell 5.1 nebyla testována.

## Skutečně provedená ověření

| Scénář | Pozorovaný výsledek |
|---|---|
| Parser všech šesti .ps1 souborů | 0 syntaktických chyb |
| Čistá instalace | Kód 0; koncept má jen 01-cile.md — chyba F01 |
| check-dev nad čistou instalací | Kód 0, chybějící konceptové soubory nezachyceny |
| Citace po čisté instalaci | Kód 1, chybí soubor citací |
| Založení sprintu v Git repozitáři bez commitu | Kód 0 |
| Uzavření sprintu a následný check-dev | Oba kód 0 |
| Update beze změn se značkou v projektové části AGENTS.md | Kód 0, projektová značka zachována |
| Update s uzamčeným pozdějším souborem | Kód 1, AGENTS změněn, manifest nezměněn |
| Opakování po uvolnění souboru | Kód 1, vlastní předchozí zápis označen za ruční konflikt |
| Přímé převzetí čerstvě držené role jinou identitou | Správně odmítnuto, kód 1 |
| Release bez identity a nové převzetí | Obojí kód 0 — chyba F04 |
| Duplicitní tasky a nesouhlasící stav registru | check-dev kód 0 — chyba F05 |
| Neplatný stav archivovaného sprintu v indexu | check-dev kód 0 — chyba F05 |
| Instalace s dev junctionem mimo cíl | Kód 0, zápis do outside — chyba F03 |
| Instalace s existujícím SPEC.md jako konceptem | Kód 0, výchozí citace následně kód 1 |
| WhatIf do nového cíle | Kód 0, cílová složka nevznikla |
| Koncept '..\escaped' | Kód 1, cílová složka nevznikla |

Starší nálezy R-001 nebyly automaticky převzaty jako stále platné: běžný průchod přes '..' je odmítnut, první sprint bez commitu funguje a kořenový README se vytváří. U rollbacku sprintů je vidět oprava původního bezpodmínečného mazání, ale plná odolnost proti souběhu z ní neplyne.

## Měření přínosu změn

BACKLOG obsahuje užitečná počáteční měření z jednoho projektu. Bez velikosti vzorku a srovnatelnosti úloh ale nelze pokles rozptylu nebo tokenů přisoudit jednotlivému pravidlu.

Pro další iterace doporučuji vedle tokenů a času sledovat:

- podíl tasků převzatých napoprvé a počet vrácení,
- čas blokace čekáním na doplnění zadání,
- počet kolizí, chybných stavů a ručních oprav registrů,
- počet nálezů revize, které byly reprodukovány a opraveny,
- celkové náklady na převzatý výsledek včetně revize a oprav.

Tokeny na vložený řádek ponechat pouze jako pomocnou metriku: znevýhodňuje odstranění kódu, refaktoring i úlohy bez implementace. Cílem RBAD má být levnější spolehlivě převzatá změna, ne větší objem zápisů.

## Zachování původních souborů

Reprodukce probíhaly mimo revidovaný adresář. Před uložením zprávy byly SHA-256 otisky všech původních souborů porovnány s výchozím stavem: žádná změna. Jediným zamýšleným novým souborem v tomto repozitáři je arch-review.md. Nebyl proveden commit, push ani oprava frameworku.