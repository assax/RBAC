# Žádosti do RBAD

Příchozí požadavky **z jiných projektů** na změnu frameworku. Sem se jen zapisují; co se má
opravdu udělat, se přetřídí do [BACKLOG.md](BACKLOG.md) a zařazená žádost dostane odkaz.
Kód se nemění, dokud autor neřekne „pusť sprint“ / „zapracuj změny“.

## symbolon → tools/claim-role.ps1 padá ve Windows PowerShell 5

- **Zdroj:** DEV symbolonu, 2026-09-21, potvrzeno autorem.
- **Problém:** skript hlásí parse chybu kódování v PowerShell 5; v pwsh 7 běží.
- **Žádost:** opravit (UTF-8 s BOM nebo jen ASCII v kódu), aby běžel v obou, a přegenerovat do projektů.
- **Stav:** vyřízeno — [BACKLOG.md](BACKLOG.md) č. 22, opraveno ve `v0.11.0`. **Doručeno 2026-09-23:** symbolon zmigrován z 0.10.1 na 0.14.1; všech devět nástrojů projde parserem PS 5.1.
- **Ověřeno 2026-09-21:** potvrzeno, ale rozsah je větší — pod PS 5.1 neprojdou parserem
  `new-sprint.ps1` (14 chyb), `check-dev.ps1` (13), `install.ps1` (8) ani `claim-role.ps1` (1).
  `close-sprint.ps1` a `new-citace.ps1` projdou náhodou, jejich výpisy se ale stejně rozsypou.

## symbolon → tools/check-vlastnictvi.ps1 (pre-commit) padá při dvou držených rolích
- **Zdroj:** ARCH symbolonu, 2026-09-23 (RBAD 0.14.2).
- **Problém:** když drží roli ARCH i DEV současně (běžný stav), `Get-DrzenaRole` vrátí `$null`
  a `$Role = Get-DrzenaRole` vyhodí chybu validace parametru („hodnota není platná hodnota
  pro proměnnou Role“) místo varování a `exit 0`. Hook tím zablokuje commit oběma session.
- **Žádost:** přiřazovat do pomocné proměnné bez `ValidateSet`, nebo rozlišit, která session
  commituje (např. podle tokenu v prostředí), aby hook v tomhle stavu opravdu kontroloval.
- **Stav:** vyřízeno — [BACKLOG.md](BACKLOG.md) č. 32, opraveno ve `v0.14.3`.
- **Ověřeno 2026-09-23:** pád potvrzen na čisté instalaci 0.14.2. Rozsah je větší: ani po opravě
  pádu by hook při dvou držených rolích nevěděl, kdo commituje, a nekontroloval by nic.

## symbolon → adresování zpráv ARCH→DEV je křehké (duplicitní jména session)
- **Zdroj:** ARCH symbolonu, 2026-09-23.
- **Problém:** pod jménem „Symbolon DEV“ je vidět víc session (živá lokální + staré Remote Control),
  bez `[ref]` zpráva selže, a `[ref]` živé DEV se mezi restarty mění (d5e4c8 → 6195d6 → 6a9f73).
  Zpráva „pauza zápisů / vydání hotovo“ tak dvakrát napoprvé nedorazila. Status soubor držitele
  role neuvádí, jak session oslovit.
- **Žádost:** zapisovat do hlavičky status souboru (`claim-role.ps1`) i adresu session pro zprávy,
  nebo postup „před zprávou ověř ref přes ListAgents / claim-role -Show“; zvážit, jak starým
  Remote Control session odebrat jméno role.
- **Stav:** zařazeno jako [BACKLOG.md](BACKLOG.md) č. 37.
- **Ověřeno 2026-09-23:** odpovídá tomu, co vidí i session RBAD — `ListAgents` ukazuje pod
  jménem „Symbolon DEV“ živou session a dvě offline Remote Control; zprávu šlo doručit jen s `[ref]`.

## symbolon → hook vlastnictví nezná projektovou část AGENTS.md
- **Zdroj:** ARCH symbolonu, 2026-09-23 (RBAD 0.14.3).
- **Problém:** `check-vlastnictvi.ps1` hodnotí `AGENTS.md` celý jako generovaný („opravuje se v RBAD“)
  a zastaví commit ARCH, i když změna je jen **za značkou `RBAD:PROJEKTOVA-CAST`**, kam podle řádku 2
  tabulky vlastnictví ARCH psát smí (případ: zrušení kopírování na síť v § Vydání).
  Pravděpodobně totéž u `dev/zadani/README.md` (řádek 3).
- **Žádost:** u souborů s projektovou částí posuzovat diff podle řádků – změny jen za značkou patří
  vlastníkovi projektové části; změna nad značkou zůstává „nikdo“.
- **Stav:** zařazeno jako [BACKLOG.md](BACKLOG.md) č. 44.
- **Ověřeno 2026-11-29:** sedí i pro rozpracovanou 1.0.0 – `check-vlastnictvi.ps1` rozhoduje jen podle cesty
  (`AGENTS.md` → generovaný). Pro `dev/zadani/README.md` to v 1.0.0 neplatí, registr je sdílený soubor.
  Ověřeno čtením skriptu, bez spuštění.

## symbolon → ztráta kontextu po kompresi (jazyk, rozdělaná rozhodnutí)
- **Zdroj:** ARCH symbolonu, 2026-09-27; podnět autora.
- **Problém:** po automatické kompresi kontextu session zapomíná mluvit jazykem autora (čeština) a ztrácí
  rozdělané věci, které stály jen v chatu (otázky čekající na odpověď, dohody s druhou rolí).
- **Žádost:** do AGENTS.md (obecná část) pravidlo „po kompresi / na začátku práce si obnov stav ze souborů:
  vlastní status, fronta, `git log`, status druhé role, poslední citace – teprve pak odpovídej; jazyk komunikace
  s autorem je zapsaný v Zásadách projektu“. A u statusu sekci „Čeká na autora“, kam se okamžitě zapisuje každá
  otevřená otázka z chatu.
- **Stav:** zařazeno jako [BACKLOG.md](BACKLOG.md) č. 46.
- **Ověřeno 2026-11-29:** rozpracovaná 1.0.0 má zápis před odpovědí, status s oddíly *Rozpracovaná debata*
  a *Otevřené otázky na autora* a start po vyčištění ze tří souborů. Chybí pravidlo pro automatickou kompresi
  a jazyk komunikace s autorem není zapsaný nikde.

## symbolon → „sprint“ je dnes jeden úkol, ne časový úsek s více úkoly
- **Zdroj:** ARCH symbolonu, 2026-10-01; podnět autora („to není sprint, obecně sprint bývá časový úsek a má
  více úkolů“).
- **Problém:** pravidlo „jeden souvislý cíl z jednoho zadání = jeden otevřený sprint“ dělá ze sprintu obal
  jednoho tasku `Z-NNN`: v symbolonu 96 sprintů za ~3 týdny, každý se založením, uzávěrkou, archivním souborem
  a vlastním plným e2e (25–30 min). Slovo „sprint“ tak neodpovídá běžnému významu (časový úsek, víc úkolů,
  společný cíl a vydání) a režie se platí u každého úkolu: zakládací a uzavírací commity, čekání na plný e2e,
  převzetí po jednom.
- **Žádost (návrh):** oddělit dvě úrovně –
  1. **úkol** (`Z-NNN`): kód, unit testy a cílené e2e, commit, `Stav` / `Výsledek` v zadání; bez vlastního
     sprintového souboru;
  2. **sprint** = dávka úkolů se společným cílem (typicky jedno vydání): jeden záznam se seznamem úkolů, začátkem
     a koncem; na konci **plná integrační kontrola** (plný e2e), převzetí architektem a případně vydání.
  Upravit `new-sprint.ps1` / `close-sprint.ps1` (sprint drží seznam `Z-NNN`), `dev/README.md`, § Sprinty
  a § Krátký pracovní cyklus v `AGENTS.md`, pravidlo o převzetí („integrační kontroly“ na konci sprintu, ne
  po každém úkolu) a `check-dev.ps1`.
- **Dopad do doby opravy:** symbolon může dávkovat dohodou ARCH↔DEV (plný e2e jednou na konci dávky), ale
  procesní soubory to nepopisují.
- **Stav:** zařazeno jako [BACKLOG.md](BACKLOG.md) č. 41, zapracováno do rozpracované 1.0.0 (2026-10-02).
- **Ověřeno 2026-10-01:** sedí — `AGENTS.md` symbolonu ř. 338 (generovaná část 0.14.3) a `dev/SPRINTY.md`
  (sprinty 091–097 po jednom zadání, v záznamech plný e2e). Proti návrhu žádosti: zadání uvnitř sprintu
  uzavírá samostatný nástroj `set-zadani.ps1`, cíl sprintu je volitelné téma a sprint nad jediným zadáním
  zůstává možný na výslovný pokyn autora.

## symbolon → revize před vydáním běží nad živým stromem; hook nezná řádek 5 a REV necommituje
- **Zdroj:** ARCH symbolonu, 2026-10-05, při zařazení revize `R-001` (REV = Codex GPT-6).
- **Problém 1 – souběh:** REV spustil plný e2e, zatímco DEV pracoval ve stejném stromu; sdílený `out/` se
  během běhu přestavěl (build 00:13, `out/main/index.js` přepsán 00:22), REV běh ukončil po 121 OK a e2e tak
  neověřil jeden neměnný vstup. Pravidlo „při vydání se zastavují zápisy“ (§ Společný git index, bod 5)
  revizi před vydáním nepokrývá.
- **Problém 2 – hook:** `pre-commit` bere celý `dev/revize/**` jako REV, i poslední tabulku *Zařazení nálezů*,
  kterou podle řádku 5 tabulky vlastnictví píše ARCH. `git -c rbad.role=arch commit` ji odmítne jako cizí.
  Obejito commitem bez udání role (hook pak jen kontroluje míchání vlastníků).
- **Problém 3 – revize mimo git:** REV záznam ani sondy necommitoval (není to v jeho pravidlech), ARCH ale potřebuje
  záznam v gitu kvůli tabulce *Zařazení* a DEV sondy jako podklad regresních testů. V symbolonu commitnul ARCH
  výjimkou na pokyn autora.
- **Žádost (návrh):** (1) revize před vydáním = zmrazení zápisů jako u vydání, nebo REV pracuje ve vlastním
  worktree nad pevným commitem; (2) hook rozlišit podle sekce, nebo tabulku *Zařazení* přesunout mimo
  `dev/revize/**` (např. do registru zadání); (3) určit, kdo commituje výstup revize – nejspíš REV sám
  (vlastní jen `dev/revize/**`, takže commit nic cizího nepřibalí).
- **Stav:** zařazeno do [BACKLOG.md](BACKLOG.md) – problém 1 č. 48 (subagent ve vlastním worktree), problém 2
  č. 44, problém 3 č. 52 bod 2.
- **Ověřeno 2026-11-29:** (1) rozpracovaná 1.0.0 revizi od běžícího vývoje neodděluje, zmrazení zápisů popisuje
  jen u vydání; (2) hook bere `dev/revize/**` celé jako REV i v 1.0.0; (3) `rbad-rev.md` už říká, že záznam
  commituje REV sám, ale `dev/revize/README.md` mu commit zakazuje – rozpor v šablonách.

## symbolon → zprávy mezi session se míjejí a vedou ke zbytečné práci
- **Zdroj:** ARCH symbolonu, 2026-10-18.
- **Problém:** zpráva ARCH→DEV čeká ve frontě, dokud DEV nedokončí rozdělaný krok. ARCH mezitím píše další zprávu
  k již neplatnému stavu a DEV dostává pokyny v jiném pořadí, než jak vznikly. Během dvou hodin třikrát: DEV dokončil
  úkol, který mu ARCH už zastavil (Z-137); DEV dělal starší revizi zadání (Z-136 rev. 3 místo 4); tempo animace se
  dvakrát přepnulo tam a zpátky; ARCH vrátil kolo podle starého snímku (DEV musel ohradit).
- **Žádost:** do pravidel (a) každá zpráva ARCH→DEV nese **revizi zadání a commit, ke kterému se vztahuje**
  („Z-136 rev. 4, k 32c2e0a“), DEV starší pokyn proti novější revizi ignoruje a ohlásí; (b) ARCH posuzuje výstup jen
  podle souborů s časem po posledním hlášení DEV; (c) pokyn ke změně rozpracovaného úkolu jde **do zadání**, zpráva je
  jen budíček („přečti Z-NNN znovu“).
- **Stav:** zařazeno jako [BACKLOG.md](BACKLOG.md) č. 47.
- **Ověřeno 2026-11-29:** popsaný stav se týká 0.14.3 se stálou DEV session. V rozpracované 1.0.0 stálá DEV
  session není a fronta zpráv za rozdělaným krokem nevznikne; bod (c) pokrývá `dev/zadani/README.md` § *Změna
  zadání za běhu*. Zbývá změna zadání, kterou autor přinese uprostřed běhu subagenta. Symbolon na 0.14.3
  vyřeší až migrace.

## symbolon → tools/close-sprint.ps1 padá při přechodu na zimní čas
- **Zdroj:** DEV symbolonu (sprint 185), předal ARCH, 2026-10-25.
- **Problém:** v noci přechodu na zimní čas 2026-10-25 skončil sprint v 02:26 CET, ale začal v 02:46 CEST; skript porovnává místní časy bez posunu, vyhodnotil konec před začátkem a uzávěrku odmítl. DEV musel začátek ručně přepsat na CET a zapsat odchylku.
- **Žádost:** časy v záznamu sprintu zapisovat s posunem (ISO 8601 `+01:00` / `+02:00`) nebo v UTC a porovnávat jako okamžiky; totéž zkontrolovat v `new-sprint.ps1`, `claim-role.ps1` (stárnutí 12 h) a `check-dev.ps1`.
- **Stav:** zařazeno jako [BACKLOG.md](BACKLOG.md) č. 45.
- **Ověřeno 2026-11-29:** v rozpracované 1.0.0 beze změny – `new-sprint.ps1` zapisuje začátek bez posunu
  a `close-sprint.ps1` porovnává místní časy. Rozsah je širší: délka sprintu vyjde o hodinu špatně při každém
  přechodu času, i když skript nespadne. `claim-role.ps1` v 1.0.0 není, `check-dev.ps1` s časy nepočítá.
  Ověřeno čtením skriptů, bez spuštění.

## symbolon → `dev` se pushuje po převzetí otestované práce (rozhodnutí autora)
- **Zdroj:** autor (Richard) 2026-12-03 v session ARCH symbolonu. Nejdřív navrhl větev na sprint, pak to vzal zpět
  (*„to s těmi branchemi bylo unáhlené … dev + main, tedy jak to je, ale commity do dev automaticky pro převzetí
  otestované práce“*).
- **Podnět:** v symbolonu 2026-11-29 kolem 17:25 zmizela část `.git/objects` (příčina neznámá). `dev` byl na GitHubu
  naposledy u 0.74.0, protože pravidlo „nepushovat bez výslovného pokynu – ani na dev“ způsobilo, že tři týdny
  historie (0.75.0, Z-193 až Z-203) existovaly jen na jednom disku a ztratily se. Soubory přežily v pracovním stromu.
- **Žádost:**
  1. Větve zůstávají: `dev` pro průběžnou práci, `main` jen vydané verze se značkami. Žádné větve na sprint
     (sdílený strom by vyžadoval worktree pro každou roli).
  2. V `AGENTS.md` § *Větve* nahradit „nepushovat bez výslovného pokynu autora – ani na `dev`“ pravidlem:
     **jedno předání = jeden push `dev`** (autor 2026-12-03: *„ano, 1 předání 1 push“*). Předání je dávka zadání,
     kterou ARCH pošle DEV najednou. Jakmile ARCH převezme poslední zadání dávky (vše `převzato`, fronta prázdná),
     pushne `dev` na `origin`. Commity během práce zůstávají průběžné, malé a lokální (pojistka proti přepsání
     ve sdíleném stromu). Push `main` a značek dál jen při vydání na pokyn autora.
  2a. **Jedno `Z-NNN` = jeden commit v historii** (autor 2026-12-03: *„já bych očekával 1 commit za jednu Z-xxx“*).
     `new-sprint.ps1` si zapamatuje výchozí commit; `close-sprint.ps1` (ještě nepushnuté) průběžné commity sprintu
     sloučí do jednoho commitu `Z-NNN: <název>` (`git reset --soft <výchozí>` + commit, popis = shrnutí z CHANGELOGu).
     Podmínka: během otevřeného sprintu commituje jen DEV – ARCH commituje zadání před předáním a převzetí až po
     uzávěrce. Skript odmítne slučovat, když mezi commity sprintu najde cizí commit nebo když je některý už na `origin`.
  3. Nepushuje se, když lokální ověření (build, unit testy) není zelené nebo když strom obsahuje cizí rozdělanou
     práci ve stage.
  4. Kdo pushuje: návrh ARCH při převzetí (je poslední v řetězu a ví, že práce prošla); alternativně
     `close-sprint.ps1` u DEV. Vybrat v RBAD; skript by měl ověřit, že `origin/dev` je po převzetí aktuální.
- **Stav:** zařazeno jako [BACKLOG.md](BACKLOG.md) č. 57; rozhodnuto autorem 2026-12-03; **hotovo 2026-12-03 v rozpracované 1.0.0**
  (revize R-004, nálezy opravené). Symbolon to dostane migrací na 1.0.0; do té doby platí bod 57.4.
- **Ověřeno 2026-12-03 proti rozpracované 1.0.0** (čtením `generovane/AGENTS.md`, `set-zadani.ps1`,
  `close-sprint.ps1`, `new-revize.ps1`, bez spuštění):
  - Body 1 a 3 platí beze změny. Větve `dev` + `main` 1.0.0 má, větve na sprint nezavádí.
  - Bod 2 platí. 1.0.0 má pořád „Nepushovat bez výslovného pokynu autora“ (`AGENTS.md` § *Větve*)
    a `rbad-dev.md` „Nepushuj“. Pojem „předání“ z 0.14.3 v 1.0.0 není: DEV je subagent, sprint je dávka
    zadání, kterou DEV odevzdá a ARCH po revizi uzavře. Odpovídá mu **uzavření sprintu**.
  - **Bod 2a v navržené podobě s 1.0.0 nejde.** Hash commitu zapisuje `set-zadani.ps1` do zadání
    a do tabulky *Průběh zadání*, revize si drží revidovaný commit (pole **Ověřeno**, řádek **Revize**)
    a `close-sprint.ps1 -Faze uzavreni` kontroluje `git merge-base --is-ancestor` mezi revidovaným
    a odevzdaným commitem. Sloučení přes `git reset --soft` po revizi tyhle hashe zneplatní a uzavření
    selže. Navíc podmínka „během sprintu commituje jen DEV“ v 1.0.0 neplatí: ARCH je jediná stálá
    session a během otevřeného sprintu commituje evidenci, záznam revize a zařazení nálezů. Rozbor
    a náhrada jsou v BACKLOG 57.
  - Bod 4: v 1.0.0 zbývá jen ARCH. DEV je subagent s čistým kontextem a skončí odevzdáním.
