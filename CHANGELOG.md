# Changelog RBAD

Formát podle [Keep a Changelog](https://keepachangelog.com/cs/1.1.0/), verzování **SemVer 0.x**.
Česky. Každá změna, kterou uživatel uvidí, jde sem pod `[Nevydáno]` ve stejném commitu jako kód.

Semver pro RBAD, dokud je ve verzi `0.x`: **minor** = nové pravidlo, nový soubor i změna, která
rozbije existující projekt (přejmenování rolí či souborů), **patch** = formulace a opravy.
Rozbíjející změna musí mít v záznamu oddíl **Migrace**. Po vydání `1.0.0` se přejmenování
přesune do **major**; do té doby by jednička signalizovala stabilitu, kterou RBAD nemá.

Každá verze frameworku má v repu vlastní složku `vX.Y.Z/` (install.ps1, generovane/, seed/).
Vydané složky se už nemění; pracuje se vždy v té nejvyšší. Po změně zvyš `$RBADVerze`
v `install.ps1` rozpracované verze a přidej řádek sem.

## [Nevydáno]

Rozpracovaná verze **1.0.0** (`v1.0.0/`): zásadní koncepční změna podle návrhu procesu v2
([docs/new-dev-proces-v2.puml](docs/new-dev-proces-v2.puml), BACKLOG 36, 38, 39) a evidence a revize
podle [docs/spec-evidence-a-revize-po-sprintu.md](docs/spec-evidence-a-revize-po-sprintu.md)
(BACKLOG 55, 56). Major nejen proto,
že rozbíjí projekty, ale hlavně proto, že mění, kdo co dělá.

### Změněno

- **ARCH je jediná stálá session, DEV a REV jsou subagenti.** ARCH mluví s autorem, zapisuje,
  rozebírá, píše zadání a pro každý sprint spouští čerstvého subagenta `rbad-dev`; revizi dělá
  `rbad-rev`. Stálá DEV session, její status a držení rolí zanikají — čištění DEV zvenku nešlo
  a subagent začíná s čistým kontextem sám. BACKLOG 36.23, 39.1, 39.2.
- **Jeden průběh pro každý vstup, vždy zadání.** Autor dává obsah (~90 % rozhodnutí), ARCH formu
  a kriticky se doptává; zadání se před GO kontroluje; subagent sám rozhoduje jen vratné volby
  v mezích zadání, jinak eskaluje. BACKLOG 36.1–36.25.
- **Sprint je dávka zadání, plné ověření běží jednou na konci.** Pravidlo „sprint = jeden cíl“
  (36.24) neplatí: jedno zadání na sprint je fronta, ne sprint, a plné ověření pak běželo po každém
  úkolu. ARCH řadí všechna připravená zadání do stropu (výchozí 5); subagent je dělá postupně,
  po každém pustí jen **dílčí ověření dotčené části** a zapíše ho, po posledním **plné ověření jednou**.
  Při regresi opraví všechny nálezy, pouští jen dotčená dílčí ověření a plné znovu jednou na celou
  dávku oprav; po třech neúspěšných bězích eskaluje. Selhaný scénář se nejdřív opakuje izolovaně —
  nestabilita testu není regrese. Převzetí je po zadáních a eskalace nad jedním zadáním sprint
  nezastaví. Sprint nad jediným zadáním jen na výslovný pokyn autora. BACKLOG 41.
- **ARCH pracuje s vědomím, že kontext skončí.** Nejdřív zápis, pak odpověď; rozpracovaná debata
  ve statusu; „zapiš → zkontroluj kontext“ v šesti bodech procesu; vyčištění jen navrhuje. BACKLOG 36.26.
- **Co roste s časem, je složka malých souborů.** Evidence `dev/evidence/<druh>/<stav>/` (dřív
  `dev/pozadavky/` a `dev/chyby/`, viz níž BACKLOG 55), citace `<citace>/C-NNN.md`; stav je složka,
  přehled generovaný `INDEX.md`. Symbolonu to z 375 KB jednoho BACKLOGu udělalo 94 souborů. BACKLOG 38.
- **Evidence má čtyři druhy záznamů: `REQ`, `BUG`, `GAP`, `SPEC`.** Požadavek říká co a proč,
  specifikace jak, `GAP` je otevřené rozhodnutí nebo dluh a nahrazuje soubor otevřených otázek; chyba
  zůstává chybou. Leží v jedné složce `dev/evidence/<druh>/<stav>/`, číslo má pět číslic a vlastní řadu
  pro každý druh (`REQ-00083`), přiděluje ho nástroj. Vedle složky stavu nese záznam pole **Stav**
  (`schválený`, `řeší se` …); obojí zapisuje `set-stav.ps1` a `check-dev` hlídá, že si neodporují.
  Pravidla a šablony jsou v `dev/evidence/README.md`. Převzato z CLM bez mechaniky pro souběh lidí. BACKLOG 55.
- **Otázky stojí u textu, kterého se týkají** (`Qn`, odkaz `REQ-00083 Q2`). ARCH smí odpověď jen
  navrhnout se značkou `(návrh, AI)`; návrh se za odpověď nepočítá. Otázky `N.M` se nově nepoužívají:
  se čtyřmi řadami čísel by `83.2` znamenalo dva záznamy. Soubor otevřených otázek (`-Otazky`) zaniká. BACKLOG 55.4, Q4.
- **Schvaluje autor, ARCH to jen zapisuje.** `REQ` s `FR-n` a `SPEC` jdou do stavu schválený jen
  s citací autora (`set-stav.ps1 -Citace`; projekt s vypnutými citacemi `-Vyrok 'doslovný text'`)
  a bez otevřené otázky; `SPEC` navíc jen po platné revizi návrhu, jejíž záznam nese otisk jejího
  textu. `new-sprint` nezaloží sprint nad zadáním, jehož zdroj podmínku nesplní; `BUG` a malý `REQ`
  schvaluje pokyn „pusť sprint“. BACKLOG 55.6, 56.4.
- **Revize běží po každém sprintu, který změnil kód**, ne „na hranicích“: v symbolonu tak proběhly
  tři revize na 234 sprintů a každá našla P1. Revizora bere ARCH v pořadí projektu — Codex, pracant
  jiného dodavatele přes susceptor, subagent `rbad-rev` — a všem dává tentýž vstupní soubor: kód,
  zadání a architekturu, ne záznam sprintu, evidenci ani koncept. Revizor necommituje; záznam commitne
  ARCH za něj s `rbad.role=rev` (BACKLOG 52.2). BACKLOG 56.
- **Sprint odevzdává DEV, uzavírá ARCH po revizi.** `close-sprint.ps1` má dvě fáze: `-Faze odevzdani`
  (DEV) nechá záznam otevřený ve stavu `odevzdáno`, `-Faze uzavreni` (ARCH) ho uzavře, až má každý
  nález zařazení a každé P1 je opravené, nebo ho zamítl autor. Sprint bez změny kódu se uzavře
  s `-BezRevize 'důvod'`. P1 se opravuje v témže sprintu opravným zadáním; opravu ověří ARCH
  reprodukcí, nová revize se nespouští. BACKLOG 56.6–56.9.
- **CHANGELOG se při práci nečte.** Sprint zapíše úlomek `dev/changelog/nevydano/`, vydání ho složí.
  BACKLOG 38.4.
- **Jedno uzavření sprintu = jeden push vývojové větve.** Pravidlo „nepushovat bez výslovného pokynu“
  zaniká: v symbolonu kvůli němu zmizely tři týdny historie, která byla jen na jednom disku. Po
  úspěšném `close-sprint.ps1 -Faze uzavreni` ARCH commitne uzávěrku (`Sprint NNN: uzavřeno`) a pushne;
  oba příkazy nástroj vypíše (název větve z manifestu v jednoduchých uvozovkách, ať ho PowerShell
  nerozvine), sám nic necommituje ani neodesílá. Subagenti nepushují nikdy, větev
  vydání a značky jen při vydání. `check-dev.ps1` bez otevřeného sprintu upozorní na commity, které
  nejsou na `origin` (nic nestahuje). BACKLOG 57.
- **Jeden commit za zadání.** Po zadání vznikne právě jeden commit `Z-NNN: <název zadání>`, procesní
  zápisy jdou do `Sprint NNN: odevzdáno`, opravy do vlastních commitů `Z-NNN: oprava <co>`
  (`Z-NNN: oprava R-NNN Nk`). `set-zadani.ps1` ověří jméno commitu dřív, než hash zapíše;
  `close-sprint.ps1 -Faze odevzdani` odmítne zadání bez commitu nebo se dvěma, hash v *Průběhu zadání*,
  který není commit zadání, opravu cizího zadání (i ve sprintu bez hotových zadání) a commit, který
  jmenuje víc zadání bez slova oprava. Rozsah sprintu začíná Výchozím commitem, který musí existovat
  a být předkem HEAD; celá historie platí jen u sprintu založeného v repozitáři bez commitu. Zkratka
  jediného zadání zapíše jeho commit do *Průběhu zadání* i do Výsledku. Commity zpětně slučovat
  nejde, protože na hash odkazují zadání i revize. BACKLOG 57, revize R-004.
- **Víc autorů, každý se svým ARCH: nové číslo nese prefix autora.** Zadání `Z-RL-031`,
  evidence `REQ-RL-00083`, citace `C-RL-057`, revize `R-RL-004`, sprint `RL-012`
  (`Sprint RL-012: odevzdáno`); každý autor čísluje svou řadu od 1, takže se čísla klonů nepotkají.
  Stará čísla bez prefixu platí dál a nepřejmenovávají se; nové číslo bez prefixu nevznikne.
  Identita klonu (prefix a pracovní větev) je v necommitovaném `dev/.rbad.local.json`, seznam
  autorů a vlastník v manifestu (`autori`). Každý autor má svůj stav ARCH
  `dev/agent-architekt-<PREFIX>.md` a svůj plán `dev/zadani/FRONTA-<PREFIX>.md`; nejvýš jeden
  otevřený sprint na autora. Uzávěrka pushuje pracovní větev z identity; další autor otevírá MR
  do vývojové větve bez otevřeného sprintu, vlastník slučuje běžným merge a přehledy srovná
  `sync-prehledy.ps1`. `AGENTS.md` má novou sekci *Autoři a prefixy*. BACKLOG 60.
- **Instalace a `-Update` chtějí v klonu bez identity `-Prefix XX`** (volitelně `-Vetev`); bez něj
  odmítnou s návodem a nic nezapíšou. Instalátor zapíše identitu, přidá ji do `.gitignore` a autora
  do `autori` (první je vlastník). BACKLOG 60.

### Přidáno

- **Nástroje** `set-stav`, `set-mereni` (tokeny, volání, doba a eskalace subagenta —
  BACKLOG 34), `vydani`; definice subagentů `.claude/agents/rbad-dev.md` a `rbad-rev.md` s modelem
  a úsilím z parametrů `-DevModel`, `-DevEffort`, `-RevModel`, `-RevEffort` (BACKLOG 39.3).
- `new-sprint` přijme jen `Z-NNN` a sám srovná registr zadání (BACKLOG 33, 36.6); `close-sprint`
  zapíše úlomek změn; průběh sprintu je uložený průběh subagenta (BACKLOG 35).
- **Nástroj `set-zadani`** uzavírá jedno zadání uvnitř sprintu (`hotovo` s commitem a výsledkem
  dílčího ověření, nebo `blokováno`) a vede v záznamu sprintu tabulku *Průběh zadání*, podle které
  naváže nový subagent po přerušeném běhu. `new-sprint` odmítne zadání bez pole **Ověření**, dávku
  nad stropem a jediné zadání bez `-Jedine`; `-Cil` je volitelné téma. `close-sprint` vyžaduje
  `-PlneOvereni`, zapisuje počet běhů (`-BehuPlneho`) a odmítne hotový sprint, ve kterém zůstalo
  zadání `v práci`. `check-dev` hlídá zadání `čeká` uvnitř otevřeného sprintu. BACKLOG 41.
- **Parametry instalátoru** `-TestDilci`, `-TestPlny` (bez něj se bere `-Test`), `-SprintMax` (5)
  a `-KolOprav` (3); šablona zadání má nové pole `Ověření`. BACKLOG 41.
- **Postup převodu existujícího projektu** v `README.md`: řez, ne fúze — starý proces skončí v historii
  gitu, nový začne čistou instalací a převezme se jen znalost o produktu. Ověřeno na susceptoru. BACKLOG 42.
- **Nástroj `new-zaznam`** zakládá záznam `REQ`, `BUG`, `GAP` nebo `SPEC` ze šablony v
  `dev/evidence/sablony/` s číslem pod zámkem a přegeneruje jeden `INDEX.md` (sloupce druh, číslo,
  název, stav, priorita, zadání, otevřené otázky). Nahrazuje `new-polozka`. BACKLOG 55.
- **Nástroj `get-otazky`** vypíše otevřené otázky `Qn` a otevřené `GAP` napříč evidencí, s příznakem,
  jestli má otázka návrh ARCH. ARCH ho pouští po vyčištění kontextu místo čtení souboru otázek. BACKLOG 55.
- **`set-stav`** bere stavy druhu (`-Stav schvaleny`, `k-pripominkam`, `opraveno` …) a podle nich
  určí složku; vynucuje podmínky schválení (`-Citace` nebo `-Vyrok`, u `SPEC` `-Revize`) a konce
  (převzaté zadání, u `GAP` vyplněné *Rozhodnutí*). Přijme i původní číslo (`-Id P-083`) a přeloží ho
  přes pole **Původní ID**. BACKLOG 55.
- **Nástroj `new-revize`** ve třech krocích: `-Priprav` přidělí `R-NNN`, určí rozsah (commity od
  poslední platné revize), uloží snímek stromu a zapíše vstupní soubor; `-Spust` pustí Codex
  (`codex exec`) nad projektem; `-Zaver` ověří záznam a že revizor nezměnil nic mimo `dev/revize/`,
  a jen při úspěchu zapíše do záznamu sprintu řádky **Revize**, **Doba revize** a **Nálezy revize**.
  `-Rozsah navrh -Spec SPEC-…` je revize návrhu s polem **Předmět** (otisk textu specifikace). BACKLOG 56.
- **`new-sprint -Pridat` a `-Vratit`** pro opravy po revizi: přidají opravné zadání do odevzdaného
  sprintu (strop se na ně nevztahuje) jen s vazbou na existující nález platné revize tohoto sprintu
  (`-Nalez R-NNN Nk`), nebo vrátí zadání, jehož oprava neprošla reprodukcí, a sprint vrátí do `běží`.
  Po revizi chce vazbu na nález i `-Vratit`; bez ní by se do sprintu dostal nerevidovaný kód (R-003 N8).
  Záznam sprintu má nová pole **Výchozí commit**, **Revize**, **Doba revize**,
  **Nálezy revize** a oddíly *Odevzdání* a *Opravy po revizi*; `new-sprint` přepne zdrojové záznamy
  zadání na `realizuje se` / `řeší se`. BACKLOG 56.
- **Parametr instalátoru `-RevCesty`** (výchozí `codex,susceptor,subagent`): pořadí cest k revizorovi.
  Cesta jiného dodavatele posílá kód projektu ven, proto se použije jen ta, kterou projekt má.
  Instalátor odmítne `-RevModel` shodný s `-DevModel` (obejít jde `-Force`). BACKLOG 56.
- **`check-dev`** hlídá nové invarianty evidence (složka × pole Stav, schválený záznam bez citace nebo
  s otevřenou otázkou, duplicitní číslo i `Qn`, `INDEX.md` proti souborům, zdroj zadání `čeká`)
  a pracovní data revizí (`dev/revize/.gitignore` s `prace/`, nesledované soubory a soubory nad 1 MB).
  BACKLOG 55, 56.
- Testovací sada `tests/test-revize.ps1` (revize, snímek stromu, rozsah po opravách, dvě fáze
  uzavření, `-Pridat` a `-Vratit`), zapojená do `tests/run.ps1`.
- **Další autor existujícího projektu:** `install.ps1 -Target . -Autor -Prefix KK -Vetev feature/kk`
  zapíše jen identitu, řádek v `autori`, stav ARCH a frontu autora a nainstaluje hook; generované
  soubory nepřepisuje. Prefix jiného autora odmítne, ve vlastním klonu jen doplní chybějící soubory.
  Vypíše commity rozdělené podle vlastníka. BACKLOG 60.
- **`sync-prehledy.ps1`** po sloučení větví autorů přegeneruje oba `INDEX.md`, registr zadání
  a `SPRINTY.md` ze záznamů; `-Check` jen ohlásí rozejití. **`check-dev`** hlídá prefixy (neznámý
  prefix, nové číslo bez prefixu, chybějící stav ARCH a fronta autora) a s `-PredMR` odmítne MR
  s otevřeným sprintem autora. BACKLOG 60.
- Testovací sada `tests/test-autori.ps1` (tvar čísel, identita, dva klony, přehledy po sloučení,
  instalátor s `-Prefix`, migrace, `-Autor`), zapojená do `tests/run.ps1`. BACKLOG 60.

### Opraveno

- **Soubor vrácený na dřívější podobu z RBAD už není „ruční úprava“.** Manifest si pamatuje dřívější
  otisky generovaných souborů a řízených hlaviček (`predchozi`); soubor, který na některý sedí — typicky
  obnovený z gitu —, `-Update` přepíše bez `-Force`. Dřív zbýval jen `-Force` po ručním ověření otisku. BACKLOG 31.
- **Koncept jen s podsložkou se zakládá celý.** Složka `koncept/` obsahující jen `podklady/` s původními
  dokumenty se brala jako cizí koncept: nevznikla kostra konceptu a citace s otázkami skončily v kořeni
  repa. Cizí je teď jen složka se soubory přímo v ní. BACKLOG 43.
- Lint hlídá ve skriptech znaky z azbuky a řečtiny — podvržené písmeno dělá z proměnné jinou proměnnou.
- **Čísla zadání a sprintů přes 999.** Nástroje sprintu hledaly `Z-\d{3}` a `sprint-(\d{3})-`, takže
  z `Z-1000` vzaly `Z-100`; symbolon má dnes zadání Z-203 a sprint 234. Teď berou tři a víc číslic
  a řadí podle hodnoty. Tvar čísel se nemění. BACKLOG 55, Q3.
- **Nálezy revize sprintu R-003** (Codex, 13 nálezů, 10 P1), opravené před vydáním: obnova po přerušeném
  úklidu žurnálu už nemaže převedenou evidenci (N1); migrace nebere tabulku uvnitř položky za registr
  (N2) a escapovaná svislice nedělí buňku (N3); zdroj jen v závorce a prázdné `**A:**` neprojdou (N5, N6);
  výjimka z otisku `SPEC` chce řádek historie s konkrétním nálezem (N7); `-Pridat` a `-Vratit` po revizi
  chtějí nález (N8); kontrola zdroje pod zámkem čte aktuální hlavičku (N9); Windows PowerShell 5.1 čte
  manifest a žurnál jako UTF-8 (N10); `-Zaver` odmítne nevyplněnou šablonu (N11); `rbad-rev` smí u revize
  návrhu číst evidenci (N12). N4 (ručně vyrobené pole **Ověřeno**) autor zamítl: úmyslný podvrh je mimo
  model hrozeb. BACKLOG 56.
- **`dev/revize/.gitignore` vlastní ARCH.** Instalátor říkal, že soubor není generovaný a projekt si do
  něj smí připsat pravidla, `check-vlastnictvi.ps1` ho ale bral jako generovaný (nikdo nepíše). Teď
  je to soubor ARCH ve skriptu i v tabulce vlastnictví; řádek `prace/` dál hlídá instalátor. Když ho
  `-Update` založí nebo doplní, vypíše dva commity: generované soubory zvlášť a `.gitignore` zvlášť
  s `rbad.role=arch`; hook tak projde bez výjimky. BACKLOG 57, revize R-004.
- **Trvání revize přes Codex nezávisí na kultuře.** `new-revize.ps1 -Zaver` četl začátek a konec
  běhu z JSON jako text v invariantním tvaru a v kultuře cs-CZ pro den po 12. v měsíci selhal
  („String '12/18/2026 …' was not recognized“). Čas se teď čte bez ohledu na kulturu
  (`ConvertTo-RbadCas`). BACKLOG 60.
- **Nálezy revize sprintu víc autorů R-005** (13 opraveno, N14 zamítnut), opravené před vydáním:
  instalace i `-Update` doplní do existujícího `.gitattributes` pravidla `merge=union` pro čtyři
  přehledy (N1); obsazený prefix se odmítne i s `-Force`, vlastní klon jen doplní soubory (N2);
  starý záznam bez prefixu je jen ten z commitu nebo převedený migrací (manifest `prevedena`),
  index nestačí a nové číslo bez prefixu nepustí ani hook (N3); hook a přehledy nového autora jsou
  v transakci instalace a `install-hooks.ps1` běží ve Windows PowerShellu 5.1 (N4); `check-dev
  -PredMR` odmítne větev se sprintem uzavřeným bez revize, který změnil kód (N5); nástroje sprintu
  a `-PredMR` chtějí pracovní větev z identity, instalátor ji ověří gitem a porovná ordinálně (N6);
  odevzdání posuzuje jen první rodičovskou linii, merge vývojové větve ho nezablokuje (N7);
  `-Update` odmítne otevřený sprint bez Výchozího commitu a Průběhu zadání (N8); klon s identitou
  bez `autori` v manifestu je chyba `check-dev` (N9); identitu, kterou git neignoruje nebo sleduje,
  instalátor odmítne a hook ji nepustí do commitu (N10); chybný pokus o odkaz na zadání
  (`Z-rl-001: …`, `Z-RL-001:x`) odevzdání ohlásí s hashem (N11); `sync-prehledy` nepřepíše řádek
  historického sprintu ze 0.14.x (N12); řazení čísel a prefixů je ordinální a časy invariantní,
  nezávisle na kultuře (N13). BACKLOG 60.

### Migrace

`.\v1.0.0\install.ps1 -Target <projekt> -Update` rozseká `BACKLOG.md`, `BUGS.md` a `citace-autora.md`
na soubory se zachovanými čísly a stavem podle původního textu, v jedné transakci. Odmítne soubory
s necommitnutými změnami a projekt mimo git (bez `-Force`); vypíše commit, kde jsou původní soubory
naposledy. `dev/agent-vyvojar.md` a `dev/OTEVRENE.md` jen ohlásí k ručnímu přenesení a smazání;
`tools/claim-role.ps1` odstraní. Ověřeno na klonu symbolonu.

Po migraci **doplň do zadání ve stavu `čeká` pole `Ověření`** (příkaz dílčího ověření dotčené části);
bez něj `new-sprint.ps1` sprint nezaloží. Příkazy projektu nastav při migraci parametry `-TestDilci`
a `-TestPlny`; bez `-TestPlny` se jako plné ověření vezme dosavadní `-Test`.

**Evidence a revize (BACKLOG 55, 56)** — týká se projektů na 0.14.x i na rozpracované 1.0.0
(`jira-desktop-client`, `susceptor-rbad`). Tatáž migrace převede `BACKLOG.md` / `CHANGES.md` a `BUGS.md`
z 0.14.x, nebo `dev/pozadavky/` a `dev/chyby/` z rozpracované 1.0.0, do `dev/evidence/` na `REQ-000NN`
a `BUG-000NN` se zachovaným číslem a polem **Původní ID**; soubor otevřených otázek převede na `GAP`.
Soubory přesouvá jen v pracovním stromu, bez `git mv` a beze změny indexu.

1. **Před `-Update` uzavři otevřený sprint** starými nástroji (`close-sprint.ps1` dosavadní verze)
   a commitni. Nad otevřeným sprintem migraci instalátor odmítne: bez Výchozího commitu by nešel
   sestavit rozsah revize.
2. **Nastav cesty k revizorovi:** `-RevCesty codex,susceptor,subagent` je výchozí. Projekt, jehož kód
   nesmí k jinému dodavateli, spusť s `-RevCesty subagent`. `-RevModel` musí být jiný než `-DevModel`.
   Parametr `-Otazky` vynech; instalátor ho jen ohlásí.
3. **Projdi výpis instalátoru:** počty podle druhu a seznam *K ručnímu dořešení*. Soubor otázek
   v neznámém tvaru zůstal na místě a manifest ho drží pod `OTAZKY_NEPREVEDENO`: převeď otázky ručně
   (`tools/new-zaznam.ps1 -Druh gap`) a soubor smaž; dokud existuje, `check-dev.ps1` varuje a
   `get-otazky.ps1` ho vypisuje.
4. **Zkontroluj pole Zdroj u zadání `čeká`:** migrace přepíše `P-NNN` / `B-NNN` na nové číslo; co
   nenašla, ohlásí. Zadání `čeká` bez zdroje v evidenci `check-dev.ps1` odmítne a `new-sprint.ps1` u něj
   kontroluje podmínky schválení (schválený `REQ` s `FR-n`, schválená `SPEC`, `GAP` s *Rozhodnutím*).
5. Přidej převod do gitu, pusť `tools/check-dev.ps1` a commitni převod jedním commitem (instalátor
   vypíše doporučený). Převedené záznamy a citace mají starý tvar čísla bez prefixu; manifest je
   vede v poli `prevedena`, takže je `check-dev` i hook berou za stará hned, bez `git add`.
   Do `.gitattributes` instalátor doplní pravidla `merge=union` pro přehledy; commitni je s DEV.
6. **Prefix autora:** `-Update` v klonu bez identity chce `-Prefix XX`. Přejmenuje jen
   `dev/agent-architekt.md` → `dev/agent-architekt-<PREFIX>.md` a `dev/zadani/FRONTA.md` →
   `FRONTA-<PREFIX>.md`; nic se nepřečísluje. BACKLOG 60.
7. Vlastní skripty projektu, které volají `new-polozka.ps1`, přepiš na `new-zaznam.ps1`.

Zbývá z rozhodnutého: BACKLOG 31 (instalátor má znát otisky všech vydaných šablon).

## [0.14.3] – 2026-09-23

Hook na vlastnictví v běžném provozu nefungoval. Nahlásil ARCH symbolonu ([REQUESTS.md](REQUESTS.md)),
opraveno mimo režim BACKLOG na pokyn autora — session se učily pojistku vypínat přes `--no-verify`.

### Opraveno

- **Hook nepadá, když drží roli obě session.** `check-vlastnictvi.ps1` přiřazoval `$null` do
  parametru s `ValidateSet` a PowerShell to odmítl, takže hook zablokoval každý commit ve stavu,
  pro který RBAD existuje. BACKLOG 32.

### Změněno

- **Hook kontroluje obsah stage, ne identitu.** I bez pádu by při dvou držených rolích nevěděl,
  kdo commituje, a nekontroloval by nic. Nově zastaví commit, který **míchá soubory různých
  vlastníků** — to je přesná stopa přibalené práce druhé session a pozná se bez identity.
  Sdílené soubory s úzkou výjimkou (registr, `Z-NNN`, fronta) se nepočítají; commit jen
  z generovaných souborů (přegenerování) projde. Plnou kontrolu proti roli dostane session,
  která se ohlásí: `git -c rbad.role=dev commit …`. Role se neodvozuje z držení, protože
  commitovat může i autor.

  *Ověřeno na historii symbolonu:* naivní pravidlo „jeden vlastník“ by zablokovalo 16 z 80
  commitů běžné práce; výsledné pravidlo na 200 commitech neblokuje nic legitimního a chytí
  čtyři skutečné zápisy DEV do cizích souborů (status ARCH, koncept, manifest).
- **Tabulka vlastnictví podle praxe.** Replay odhalil dvě chyby z 0.13.0: „cokoli dalšího
  v repu“ patřilo ARCH, ale `package.json`, `electron-builder.yml` nebo `scripts/` mění vývojář
  — nově DEV. A `dev/zadani/FRONTA.md` byla přiřazená DEV, přestože její hlavička říká, že
  zařazuje architekt a vývojář jen odškrtává — nově ARCH s úzkou výjimkou.
- **Hláška hooku neradí rozbíjet cizí stage.** Místo `git restore --staged` radí
  `git commit -- <tvoje cesty>`, který cizí změny ve stage nechá být.

### Změněno (nástroje repa)

- **Lint hlídá Markdown bez BOM.** Šablona `AGENTS.md` a registr zadání ho od 0.13.0 měly;
  do projektů se nedostal, protože ho instalátor zahodí, ale porušovalo to vlastní pravidlo.

## [0.14.2] – 2026-09-23

Dvě chyby z 0.13.0, které se ukázaly až v provozu symbolonu po migraci. Opraveno mimo
režim BACKLOG na pokyn autora, protože lámaly už zmigrovaný projekt.

### Opraveno

- **`sync-zadani.ps1` nemaže značku projektové části.** Registr přepisoval od nadpisu
  `## Seznam` dál, ale značka `RBAD:PROJEKTOVA-CAST` stojí právě pod ním. Po syncu chyběla
  a příští `-Update` odmítl celý registr jako ručně změněný. Nově se přepisuje jen obsah pod
  značkou; chybí-li značka (po syncu ze starší verze), nástroj ji vrátí zpátky a poškozený
  soubor tím sám opraví. BACKLOG 29.
- **Soubor zámku po sobě nezůstává.** `dev/.rbad.lock` se otevíral bez smazání a v projektu
  zůstával jako necommitnutý soubor. Nově se otevírá s `DeleteOnClose`, takže zmizí se
  zavřením handle i při pádu procesu, a pozůstatek ze starší verze zmizí při prvním použití.
  BACKLOG 30.

### Změněno (nástroje repa)

- **Test „sync a pak `-Update`“.** Díra byla v tom, že žádný test nespouštěl aktualizaci
  **po** použití nástroje v projektu. Nové tři scénáře na 0.14.1 padají, na 0.14.2 prochází.

## [0.14.1] – 2026-09-23

Opravy nalezené **zkušební migrací skutečného projektu** (symbolon, 0.10.1 → 0.14.0) na jeho
klonu. Testovací projekty se zakládaly čerstvě, takže žádná z těchto chyb v nich nebyla vidět.

### Opraveno

- **Konce řádků už nejsou ruční změna.** Otisk generovaného souboru se počítal z textu včetně
  CRLF. Git na Windows s `core.autocrlf=true` při čerstvém klonu převede LF na CRLF, takže
  projekt naklonovaný na jiném stroji hlásil všech pět nástrojů jako „ručně změněné“
  a `-Update` odmítl. Otisk se teď počítá z textu s normalizovanými konci řádků.
- **Existující evidence citací a otázek má přednost před odhadem.** Projekt založený před
  0.13.0 má `citace-autora.md` uvnitř vlastního konceptu a manifest o ní nic neví. Odvození
  z 0.13.0 („koncept je cizí neprázdná složka → evidence do kořene“) by ji přesměrovalo na
  neexistující soubor v kořeni a `new-citace.ps1` by po migraci přestal fungovat.
- **`check-dev` rozumí registru v oddílech.** Párování sprintu s položkou (položka 17) umělo
  jen tabulku ze seedu. Živé projekty vedou položky jako oddíly `## 83) Název` se řádkem
  `… · Stav: **hotovo**`; kontrola pak hlásila falešně „taková položka v BACKLOG.md není“.
- **`new-citace -WhatIf` nehlásí přidanou citaci.** Nic nezapsal, ale vypsal „Přidána citace 14“.

### Změněno (nástroje repa)

- **Lint hlídá, že kořenová dokumentace neposílá na starou složku verze.** Při vydání 0.14.0
  zůstaly příkazy v `README.md` na `v0.13.0` a kořenový `AGENTS.md` taky — kdo by je
  zkopíroval, nainstaloval by starou verzi.

## [0.14.0] – 2026-09-22

### Přidáno

- **`docs/jak-to-funguje.md` — souvislý výklad procesu pro lidi.** Popis RBAD byl dosud
  rozsekaný: `README.md` řešil instalaci a údržbu, kanonická pravidla ležela v šabloně
  `vX.Y.Z/generovane/AGENTS.md` a nic na ni nesměrovalo. Kdo chtěl pochopit, jak to funguje,
  neměl kde začít.

  Dokument **není autoritativní** a říká to hned v prvním odstavci: při rozporu platí
  `AGENTS.md`. Je to výklad, ne druhá kopie pravidel — proto vysvětluje *proč*, zatímco
  `AGENTS.md` říká *co*.

  **Jeden pro celý repozitář, ne po verzích.** Dokument, který se má udržovat, nemůže bydlet
  ve složce, o které vlastní pravidlo říká „vydaná se už nemění"; byly by z toho zmrazené
  kopie, které zastarají. V hlavičce nese, kterou verzi popisuje; historii drží `CHANGELOG.md`.

- **Rozcestník v `README.md`.** Tabulka „chci vědět X → jdi sem“ hned nahoře, včetně
  upozornění, že README je o instalaci a údržbě, ne o procesu.

- **Odkaz na dokumentaci v rozcestníku projektu.** `seed/README.md` nově míří na
  `{{RBAD_CESTA}}/docs/jak-to-funguje.md`, takže ho najde i ten, kdo vidí jen projekt.

### Změněno (nástroje repa)

- **`tests/test-texty.ps1` hlídá, že dokumentace nezastará potichu.** Prózu synchronizovat
  automaticky nejde, strukturu ano: dokument musí zmiňovat aktuální verzi a **každý** nástroj
  z `generovane/tools/`, a naopak nesmí zmiňovat nástroj, který už neexistuje. Kdo přidá
  nástroj a zapomene na dokumentaci, dozví se to od testu, ne od čtenáře za půl roku.
  Kontroluje se i platnost odkazů uvnitř `docs/`.

## [0.13.0] – 2026-09-22

Vyřízen zbytek nálezů architektonické revize 0.10.1 a dva nedodělky z backlogu.
Z dvacetičtyř původních položek zůstávají otevřené dvě, obě jsou rozhodnutí autora,
ne práce: 12 (zavést `převzato` do běžného cyklu) a 23.1–23.2 (tvar migračního kontraktu).

### Přidáno (dokumentace)

- **Čtyři diagramy v Mermaidu.** Popis RBAD byl dosud jen prózou a jediný diagram v repu byl
  ASCII graf přechodů. `README.md` má nově *Kdo píše do čeho* a *Co přežije aktualizaci*;
  generovaný `AGENTS.md` má sekvenční diagram *Jak jeden kus práce proteče* a
  `dev/zadani/README.md` stavový diagram životního cyklu zadání místo ASCII verze.
  Poslední dva se instalují do projektů, takže je vidí i agenti, kteří v nich pracují.

  Mermaid místo PlantUML proto, že se vykreslí sám v GitHubu, GitLabu i VS Code a zůstává
  textem — diff i lint fungují a nevzniká vygenerovaný obrázek, který se rozejde se zdrojem.

### Migrace

Rozbíjející není žádná změna souboru, ale přibyly **nové stavy a nová pole**:

```powershell
.\v0.13.0\install.ps1 -Target <projekt> -Update
```

- Statusy rolí dostanou pole `ID session` a `Token` až při prvním `claim-role.ps1`; nic
  se nemusí dělat ručně.
- `BACKLOG.md`, `BUGS.md`, `CHANGELOG.md` a `dev/zadani/FRONTA.md` z projektů založených
  před 0.13.0 **nemají značku projektové části**, takže se jejich procesní hlavička
  neaktualizuje. `-Update` je vypíše; značku vlož nad datovou část ručně.
- Hook na vlastnictví se neinstaluje sám: spusť `tools/install-hooks.ps1`.

### Změněno

- **Jedna tabulka vlastnictví souborů.** Pravidla byla roztroušená v `AGENTS.md`,
  `dev/zadani/README.md`, `dev/revize/README.md` a ve statusech rolí, a navzájem si odporovala:
  `DEV` měl vlastnit `dev/**`, ale `REV` výhradně `dev/revize/**`; generovaný registr zadání
  neměl editovat nikdo, ale oba do něj měli psát seznam; `DEV` směl měnit jen `Stav` a `Výsledek`,
  ale šablona po něm chtěla i `Vazba`. Nově je v `AGENTS.md` § *Vlastnictví souborů* jediná
  tabulka s pravidlem, že **konkrétnější řádek přebíjí obecnější**, a ostatní dokumenty na ni
  jen odkazují. Statusy rolí už vlastnictví nekopírují. Nález F07.
- **Nálezy revize do `BUGS.md` zapisuje vývojář, ne architekt.** Architekt je vlastníkem `Z-NNN`
  a o položku v `BUGS.md` nebo `BACKLOG.md` žádá; dosud si protiřečily dva dokumenty.
- **Oprava cizí chyby jen ve vlastním rozsahu.** Protokol zápisu říkal „rozpor způsobený druhým
  agentem rovnou oprav“ bez omezení na vlastní soubory, což bylo v přímém rozporu s pravidlem
  „do cizích souborů se nepíše“.

### Opraveno

- **Zbylé rozžrané cesty v příkazech.** `seed/koncept/citace-autora.md` měl v příkazu tabulátor
  a zalomení místo `.\tools\new-citace.ps1`; stejnou závadu měl i historický záznam v tomhle
  changelogu a příklad v `tests/test-parser.ps1`. Nález F09, potřetí — proto k němu přibyl lint.

### Změněno

- **Procesní zápisy jsou serializované.** Číst soubor těsně před zápisem z dvojice operací
  atomickou operaci nedělá: dvě session přečtou stejný původní obsah, přidělí stejné číslo
  a jedna druhou přepíše celým svým obsahem. Nový `tools/rbad-lib.ps1` nabízí krátký zámek
  (`dev/.rbad.lock` držený s výhradním sdílením, takže po pádu procesu ho zavře systém)
  a atomický zápis. Používají ho `new-citace.ps1`, `new-sprint.ps1`, `close-sprint.ps1`
  a `claim-role.ps1`; čte se až pod zámkem. U sprintů se zámek bere až po voláních gitu,
  aby se nedržel zbytečně dlouho. Nález A01.

  *Změřeno:* osm souběžných zápisů citace — stará verze ohlásila osm úspěchů a v souboru
  zůstalo šest, nová zapisuje všech osm s unikátními čísly.

- **Držení role má token a stabilní identitu.** `-Release` dřív běžel před kontrolou identity
  a roli uvolnil bezpodmínečně — cizí session ji mohla uvolnit bez `-Force` a bez záznamu.
  Nově se při obsazení vyrobí **token**, který se předkládá při uvolnění i oživení; bez něj
  jde role uvolnit jen s `-Force` a takové uvolnění se zapíše do sekce *Historie držení*.
  Přibyl parametr `-SessionId`: identita už není složená z názvu a modelu, takže dvě session
  se stejným jménem se rozliší a změna modelu téže session nepůsobí jako nový držitel.
  Převzetí vždy vyrobí nový token, takže starý držitel ztratí právo roli uvolnit.
  Status rolí má nová pole `ID session` a `Token`. Nález F04.

- **Nástroje vracejí výslovnou nulu.** `claim-role`, `new-citace`, `new-sprint`
  a `close-sprint` při úspěchu nenastavovaly návratový kód, takže `$LASTEXITCODE` zůstal
  z předchozího běhu.

### Změněno (proces)

- **Stavový model zadání je úplný.** Přibyly stavy `blokováno` a `převzato`. Task dosud neměl
  jak říct, že práce stoí na nezodpovězené otázce, a `hotovo` se nerozlišovalo od „ověřeno proti
  kritériím“ — architekt mohl práci vrátit, ale přechod zpět ani jeho vlastník nebyly popsané.
  `dev/zadani/README.md` nově nese tabulku stavů se sloupci *Zapisuje* a *Důkaz pro přechod*,
  diagram přechodů a pravidlo pro změnu zadání za běhu: architekt nejdřív přepne na `blokováno`,
  pak zadání upraví a zvýší pole `Revize`. Nález A03.

  **Pozor:** `převzato` je nový krok v běžném cyklu. Nechceš-li ho používat, stačí končit
  na `hotovo` — kontroly ho nevyžadují. Zprávu o tom čekají v `BACKLOG.md` položce 12.

- **Stav tasku má jeden kanonický zdroj.** Hlavička zadání je pravda, registr je odvozený
  přehled. Nový `tools/sync-zadani.ps1` seznam přegeneruje z hlaviček a `-Check` řekne, jestli
  se rozešly, aniž něco zapisuje. Dvě ručně udržované kopie téhož stavu se vždycky rozešly.
  Nález A04.

### Změněno (zásady)

- **Místo „prakticky jistý ~99 %“ třídy rozhodnutí.** Odhad jistoty v procentech se nedá
  ověřit ani rozporovat. Nově rozhoduje, **o jakou třídu rozhodnutí jde**: vratné technické
  rozhodnutí uvnitř zadání a trvalé technické rozhodnutí dělá agent sám, zatímco změna
  chování, datového formátu nebo rozsahu patří autorovi. Nález A06.
- **Úzká výjimka ze zákazu čtení konceptu.** Sebestáčné zadání zůstává standardem, ale
  má-li vývojář podezření na rozpor se zdrojem pravdy, smí cílené místo přečíst, aby ho doložil.
  Právo zápisu tím nevzniká a chybějící údaj se pořád řeší žádostí. Nález A06.
- **„Na CI se nečeká“ platí pro pokračování v práci, ne pro převzetí a vydání.** Lokální
  zelená je podmínka nutná, ne postačující. Nález A06.
- **SemVer 0.x, čeština a rozložení složek jsou výchozí profil**, ne vlastnost metodiky.
  Projekt, kterému nesedí, je změní v § *Zásady projektu*; role, vlastnictví a protokol zápisu
  platí dál. Nález A06.
- **Nezávislost revize se dokládá obsahem, ne jménem modelu.** Jiný dodavatel je forma
  diverzity; kvalitu dokládá čerstvý kontext, vymezený rozsah, konkrétní reprodukce
  a ověření oprav. Nález A06.

### Přidáno (git)

- **Pravidla pro společný git index.** Vlastnictví souborů neřeší, co skončí v commitu —
  index je nad sdíleným stromem společný. `AGENTS.md` § *Společný git index* nově zakazuje
  `git add -A`, žádá kontrolu staged diffu, zakazuje odstraňovat cizí staged změny a popisuje
  zastavení zápisů při vydání. Navíc říká, že pro víc než dva vývojáře to nestačí. Nález A02.
- **`tools/check-vlastnictvi.ps1`** — strojová podoba tabulky vlastnictví. Vyhodnotí staged
  soubory proti roli, kterou session drží, se stejným pravidlem přednosti.
- **`tools/install-hooks.ps1`** — nainstaluje `pre-commit`, který commit s cizími soubory
  zastaví. Hooky se neklonují, takže si ho musí nainstalovat každý; obejít jde `--no-verify`.
  Položka 16 backlogu, nedodělaná od 0.2.0.

### Změněno (konfigurace)

- **Evidence citací a otázek jsou samostatně konfigurovatelné.** Instalátor deklaroval, že
  `-Koncept` smí být jediný soubor, ale nástroj citací k němu vždy připojoval
  `/citace-autora.md` a seed otevřených bodů odkazoval na `/otevrene-otazky.md` — neplatné
  cesty, takže výchozí postup nefungoval a `-File` byl ruční obejití. Nově jsou to vlastní
  registry RBAD s parametry `-Citace` a `-Otazky`; hodnota `vypnuto` je nezaloží a nástroj
  citací se pak ani nenainstaluje. Výchozí cesta je uvnitř konceptu, jen když si ho zakládá
  RBAD — když je koncept cizí soubor nebo neprázdná složka, jdou registry do kořene, aby
  se do cizí složky nic nesypalo. Nález F06.
- **`-Architektura` se propisuje do všech odkazů.** `dev/README.md` a `koncept/README.md`
  měly `ARCHITEKTURA.md` natvrdo, takže při vlastní architektuře odkazovaly jinam.

### Změněno (kontroly)

- **`check-dev` kontroluje evidenci obousměrně.** Dřív ověřoval jen to, že se ID někde v textu
  registru vyskytuje. Prošly tak dva soubory se stejným ID i registr hlásící `čeká` u hotového
  tasku — obě situace revize reprodukovala s výsledkem „dev/ je v pořádku“. Nově platí
  **ID ↔ právě jeden soubor ↔ právě jeden řádek registru**, stavy se musí shodovat, odkaz
  z registru musí mířit na ten soubor, `hotovo` a `převzato` musí mít neprázdný `Výsledek`
  a fronta smí odkazovat jen na existující zadání. Kontroluje se také platnost stavu každého
  řádku indexu sprintů, včetně archivovaných; sloupec se hledá podle hlavičky, ne podle pevné
  pozice. Nález F05.
- **`check-dev` páruje uzavřený sprint s jeho položkou.** Sprint ve stavu `hotovo` nesmí
  odkazovat na položku `BACKLOG.md` nebo zadání, které pořád hlásí `čeká`. Párování vede
  přes sloupec *Rozsah* v indexu sprintů. Položka 17 backlogu, nedodělaná od 0.3.0.
- **`check-dev -Strict`.** Popis sliboval kód 1 při nálezu, ale delta limit statusu jen varoval
  a vracel nulu. Nově je v popisu výslovně, že upozornění návratový kód nemění, a `-Strict`
  je pro CI zpřísní na chyby.

### Opraveno (spolehlivost)

- **Nahrazení souboru se opakuje, když ho krátce drží jiný proces.** Na Windows drží soubor
  i antivir nebo indexer, takže `File.Replace` občas selhalo bez jakékoli kolize mezi session.
  Projevovalo se to jako test, který jednou za čas spadl a podruhé prošel — a takový test učí
  ignorovat červené. Instalátor i procesní nástroje to teď zkoušejí dvanáctkrát s prodlužující
  se pauzou.

### Přidáno

- **`.gitattributes` v seedu.** RBAD zapisuje soubory v LF, ale projektu žádné pravidlo
  neposlal, takže git na Windows při checkoutu převedl vše na CRLF a diffy hlásily změny,
  které nikdo neudělal. Našel to test souběhu, který si zakládá git repozitář.
- **`tools/rbad-lib.ps1`** — společná procesní knihovna (zámek, atomický zápis, token).
- **`tools/sync-zadani.ps1`** — přegeneruje seznam zadání z hlaviček `Z-NNN`.

### Přidáno (nástroje repa)

- **`tests/test-role-soubeh.ps1`** — osm scénářů držení rolí a souběhu. Souběh se testuje
  skutečným paralelním během osmi procesů a kontroluje se výsledný stav souboru, ne návratový
  kód; proti verzi bez zámku ten scénář spolehlivě ztrácel zápisy.
- **`tests/test-konzistence.ps1`** — jedenáct scénářů evidence; každý z nich v revidované
  verzi 0.10.1 končil kódem 0 a hlášením „dev/ je v pořádku“.
- **`tests/test-texty.ps1`** — hlídá řídicí znaky mimo LF, řádky začínající zbytkem rozpadlé
  cesty (`ools`, `ew-`), konce řádků a mrtvé relativní odkazy v kořenové dokumentaci.
  Hned při zavedení našel, že `README.md` odkazuje na `VERZE.md` přejmenovaný v 0.11.0.

## [0.12.0] – 2026-09-22

### Změněno

- **`CHANGES.md` přejmenován na `BACKLOG.md`.** Autor považuje „backlog“ za srozumitelnější název
  pro seznam plánovaných změn. Jméno se uvolnilo v 0.11.0, kdy se původní `BACKLOG.md` zúžil
  na naměřená data a přejmenoval na `MERENI.md`. Změna je v seedu i ve všech generovaných
  souborech; režim, který soubor popisuje, zůstává stejný.
- **`new-sprint.ps1` přijímá oba názvy rozsahu.** `-Scope 'CHANGES 12'` dál funguje, ať jdou
  opsat rozsahy z archivních sprintů, ale do záznamu se zapíše `BACKLOG 12`.

### Migrace

Rozbíjející změna. `install.ps1 -Update` ji provede sám:

```powershell
.\v0.12.0\install.ps1 -Target <projekt> -Update
```

- `CHANGES.md` se přejmenuje na `BACKLOG.md`; **obsah zůstává beze změny**. Běží to ve stejné
  transakci jako zbytek, takže při chybě se vrátí i přejmenování.
- Krok je idempotentní: když `BACKLOG.md` už existuje, neděje se nic.
- Odkazy na `CHANGES.md` v **projektových** souborech RBAD nepřepisuje — jsou to cizí data.
  Najde je a vypíše, aby po migraci nezůstaly mrtvé odkazy; oprav je ručně.
- Projekt měj před migraci v čistém pracovním stromu, ať máš nezávislý návrat přes git.

## [0.11.0] – 2026-09-22

### Přidáno

- **Repozitář RBAD používá svůj vlastní proces.** `CHANGES.md` pro plánované změny, `CHANGELOG.md`
  (dřív `VERZE.md`) pro to, co se změnilo, `AGENTS.md` pro pravidla a popis. Dosavadní `BACKLOG.md`
  se zúžil na naměřená data a přejmenoval na `MERENI.md`; slovo „backlog“ se tím v repu uvolnilo.
- **Verzované složky `vX.Y.Z/`.** Vydaná verze se zmrazí, práce jde vedle ní.
- **`MERENI.md`** (dřív `BACKLOG.md`) — jen naměřená data procesu, žádné plány.

### Změněno

- **`{{RBAD_CESTA}}` míří na kořen repozitáře, ne na složku verze.** Instalace si drží svoji verzi
  v manifestu `dev/.rbad.json`; migrace na vyšší verzi se spouští z její složky a je hlášená
  jako migrace. Downgrade se bez `-Force` odmítne.

### Opraveno

- **Čistá instalace založí celý koncept.** Test obsazenosti složky běžel uvnitř smyčky seedu,
  takže první zapsaný `01-cile.md` ji zaplnil a zbylé tři soubory se vyhodnotily jako cizí
  obsah. Stav se teď zjišťuje jednou před prvním zápisem, a to včetně skrytých položek
  a podadresářů. Nález F01, regrese z 0.10.1.
- **Aktualizace je transakční a po chybě se vrátí.** Postupný zápis bez záloh nechával projekt
  mezi starým manifestem a novými soubory a další běh označil vlastní předchozí zápis za ruční
  změnu. Nově se celý plán připraví v paměti, žurnál `dev/.rbad-journal.json` se zapíše před
  prvním dotykem a každý soubor se nahrazuje atomicky se zálohou. Při chybě se projekt vrátí
  do stavu před spuštěním a opakování nepotřebuje `-Force`; přerušený běh se pozná podle
  žurnálu a dokončí se při dalším spuštění. Nedokončená obnova zálohy `*.rbad-bak` nemaže.
  Nález F02.
- **Zápis neuteče přes adresářový junction.** Kontrola hranice byla jen lexikální, takže
  `<cíl>/dev` mohl být odkaz mířící do jiného projektu. Nově se odmítne každý reparse point
  na cestě pod cílem; cíl samotný odkaz být smí a rozluskne se na fyzickou hranici. Nález F03.
- **Pořadí klíčů v manifestu je stabilní.** `generovane` a `hodnoty` se serializovaly
  z neuspořádané hashtable, takže i `-Update` beze změn mohl vyrobit jiný soubor a dělat šum
  v gitu. Našla to regresní sada.
- **Instalátor vrací výslovnou nulu.** Bez ní zůstal `$LASTEXITCODE` z předchozího běhu
  a volající nepoznal úspěch od cizího selhání.
- **Skripty jdou spustit ve Windows PowerShell 5.1.** Zapisovaly se v UTF-8 bez BOM, takže je
  PS 5.1 četl v systémové kódové stránce a diakritika mu rozbila parsování — neprošel ani
  `install.ps1`. `.ps1` se nově zapisují s BOM, `.md` a `.json` zůstávají bez něj. Otisky
  v manifestu se nemění, takže `-Update` nehlásí ruční změnu a migrace není potřeba.
- **Příkazy v README jdou zkopírovat.** Obsahovaly rozžrané escape sekvence (nález F09).

### Přidáno (nástroje repa)

- **`tests/run.ps1`** — spustí všechny sady a vrátí nenulový kód, když některá selže.
- **`tests/test-parser.ps1`** — ověří, že každý skript nejvyšší verze má BOM a projde parserem
  v pwsh 7 i ve Windows PowerShell 5.1.
- **`tests/test-instalace.ps1`** — 10 scénářů instalátoru v dočasných projektech: celý koncept,
  neprázdný koncept, nástroj citací, junction, cesta mimo cíl, obnova po selhání zápisu,
  opakování bez `-Force`, dokončení přerušené operace, `-WhatIf` a migrace verzí. Ověřuje
  výsledný stav souborů, ne jen návratový kód (položka 18).

## [0.10.1] – 2026-09-21

### Opraveno

- **Seed konceptu se nezakládá ani do neprázdné složky.** Dosud se přeskočil, jen když `-Koncept`
  mířil na soubor; při migraci projektu, který má `concept/` jako složku s vlastními soubory, by
  do ní instalátor nasypal `01-cile.md`, `otevrene-otazky.md` a `citace-autora.md`.

## [0.10.0] – 2026-09-21

### Přidáno

- **Kdo předává práci, přihlásí se k oznámení o dokončení.** Pravidlo „pošli živou zprávu zadavateli“
  drží jen kázeň protistrany a zpráva může uvíznout na schválení. V praxi se architekt o hotovém
  tasku dozvěděl až tím, že se sám podíval do gitu. Umí-li to prostředí, zapne se odběr při předání;
  jinak se počítá s tím, že se stav zjistí z registru. Vývojáře to z hlášení neomlouvá — je to
  pojistka, ne náhrada.

## [0.9.2] – 2026-09-21

### Změněno

- **Složka RBAD přejmenována na `_role-based-agent-development`.** Cesta se do projektů propisuje
  až při instalaci, takže stačilo spustit `-Update` z nového umístění; odkazy v `README.md`
  a `BACKLOG.md` opraveny ručně.

## [0.9.1] – 2026-09-21

### Opraveno

- **Tabulátor v příkazu `claim-role`.** Cesta `.\tools\` se při zápisu pravidla rozpadla na
  tabulátor, takže `AGENTS.md` ukazoval nespustitelný příkaz.

## [0.9.0] – 2026-09-21

### Přidáno

- **Roli drží vždy jen jedna session.** Nad sdíleným stromem vyhrává poslední zápis, takže dva agenti
  v téže roli si přepisují práci, aniž se to dozvědí. Držení se zapisuje do **hlavičky status souboru**
  té role — tam, kam se každý agent stejně dívá na začátku úkolu.
- **`claim-role.ps1`** zapíše držení, **odmítne ho sebrat živému držiteli** (nezapíše nic a skončí
  kódem 1), umí `-Show`, `-Release` a `-Force` (zapíše, po kom se přebíralo). Chybějící řádky
  v hlavičce si doplní sám.
- **Čtyři pravidla v `AGENTS.md`:** roli si agent **nikdy nebere sám**, jen na přímý pokyn autora ·
  držení se zapíše dřív, než agent cokoli změní · před zápisem do cizího registru se ověří · držení
  starší než **12 h** bez oživení je zapomenuté a smí se převzít.
- `check-dev.ps1` hlásí **zapomenuté držení** a držení bez času oživení.

**`REV` se nezamlouvá** — je jednorázový a jednosměrný, vlastní jen `dev/revize/**` a do sdílených
registrů nepíše, takže si dvě revize nemají co přepsat.

Není to zámek: dvě session mohou skript spustit ve stejnou chvíli a pracovní strom nemá transakce.
Chytá to roztržitost při střídání nástrojů, ne souběh.

## [0.8.1] – 2026-09-21

### Změněno

- **Volací znaky dotaženy do zbytku šablony:** tabulka vlastníků v `dev/README.md`, hlavičky
  `dev/zadani/README.md` a `dev/revize/README.md` a přehled rolí v `README.md`. Znak se používá
  tam, kde je to krátký údaj v tabulce; v souvislém textu zůstává celé slovo, aby se to dalo číst
  bez klíče.

## [0.8.0] – 2026-09-21

### Přidáno

- **Volací znaky rolí: `ARCH`, `DEV`, `REV`.** Krátké oslovení pro chat s autorem a pro zprávy mezi
  session („DEV: hotovo, Z-007“). Názvy souborů zůstávají celým slovem, aby šly přečíst bez klíče.

## [0.7.0] – 2026-09-21

### Přidáno

- **Projektová část `AGENTS.md`.** Za značkou `RBAD:PROJEKTOVA-CAST` si projekt píše vlastní pravidla
  (testy, vydání, zvyklosti rozhraní) a `-Update` je nikdy nepřepíše. Procesní část nad značkou
  zůstává generovaná. Bez toho by zralý projekt musel volit mezi aktualizovatelností a vlastními
  pravidly.
- **Parametr `-Architektura`** (výchozí `ARCHITEKTURA.md`). Zdroj pravdy o architektuře může být
  soubor i složka — symbolon má `architecture/` s devíti soubory.
- **Zdroje pravdy se při instalaci nezakládají, když je projekt už má.** Seed přeskočí `koncept`,
  míří-li `-Koncept` na existující soubor, a přeskočí architekturu, existuje-li cíl. Tím jde RBAD
  nasadit na zralý projekt, ne jen na prázdnou složku.

### Změněno

- `{{KONCEPT}}` se v textech píše bez natvrdo přidaného lomítka, aby zástupný symbol snesl složku
  i jediný soubor.
- Odkaz na podrobné příkazy vede na `{{ARCHITEKTURA}}` místo natvrdo psaného
  `docs/VYVOJ-A-OVEROVANI.md`, který v každém projektu neexistuje.

Ověřeno nasazením na `symbolon` (Electron + Svelte, 13 archivovaných sprintů, vlastní `architecture/`).

## [0.6.0] – 2026-09-21

### Přidáno

- **Pravidlo „pravidla žijí jen v `AGENTS.md`“.** Codex ho načítá nativně, Claude Code přes
  `CLAUDE.md` s jediným řádkem `@AGENTS.md`. Kopírovat pravidla do `CLAUDE.md` nebo do souborů
  pokynů jiných nástrojů se zakazuje – dvě kopie znamenají dvě verze pravdy a jedna tiše zastará.

## [0.5.1] – 2026-09-21

### Změněno

- **Odkaz na formát záznamu revize je první větou role, ne poslední.** Revizor se spouští pokynem
  „načti `AGENTS.md` a proveď revizi toho a toho“, takže povinné čtení `dev/revize/README.md` musí
  potkat hned, ne až na konci sekce.

## [0.5.0] – 2026-09-21

### Přidáno

- **Role `revizor` – nezávislá kontrola hotové práce.** Není to třetí stálá session: proběhne
  jednorázově, zapíše nález do `dev/revize/R-NNN-*.md` a skončí. **Musí ji dělat jiný model
  v čerstvé session, ideálně od jiného dodavatele** — revize toutéž session, která práci dělala,
  jen potvrdí vlastní předpoklady. Každý nález nese, **jak byl reprodukován**; co reprodukovat
  nešlo, se značí jako nepotvrzené. Revizor nic neopravuje: nálezy zařazuje architekt jako
  `Z-NNN` nebo `BUGS`.
- **`dev/revize/README.md`** – postup, priority P1–P3 a šablona záznamu `R-NNN`.
- Vlastní revize RBAD jsou v `revize/`; první je
  [R-001](revize/R-001-2026-09-21-instalator-a-skripty.md).

### Změněno

- Archiv `dev/sprinty/` a nová složka `dev/revize/` vznikají ze seedu (`.gitkeep`) místo
  zvláštní větve v instalátoru.

## [0.4.0] – 2026-09-21

### Změněno

- **Pojmenováno: RBAD — Role-Based Agent Development.** Složka `_dev` přejmenována na
  `role-based-agent-development`, zástupné symboly na `{{RBAD_VERZE}}` a `{{RBAD_CESTA}}`, manifest
  na `dev/.rbad.json`. Slovo „mustr“ zmizelo z textů; RBAD je metodika i její referenční implementace.
- **Neúplná aktualizace se už nestane.** `-Update` nejdřív prověří všechny generované soubory a při
  jediném konfliktu skončí kódem 1 **ještě před prvním zápisem**. Dřív dopsal, co šlo, a do manifestu
  zapsal novou verzi, takže projekt hlásil verzi, kterou ve skutečnosti neměl.

### Opraveno

- **Únik zápisu mimo `-Target`.** Hodnota `-Koncept` se vkládala do relativní cesty bez kontroly, takže
  `-Koncept '..\escaped'` zapsal seed soubory do sourozenecké složky. Parametr nyní přijímá jediný
  bezpečný název a každá cílová cesta se navíc ověřuje proti normalizovanému kořeni projektu.
- **`new-sprint.ps1` mohl při kolizi smazat cizí sprint.** Rollback mazal záznam a vracel index
  bez ohledu na to, kdo je vytvořil; při souběhu dvou session tak mohl odstranit už zapsanou práci.
  Nyní maže jen to, co vytvořil sám, a index zapíše jen tehdy, když se od načtení nezměnil.
  Stejná kontrola indexu přibyla do `close-sprint.ps1`.
- **První sprint v novém repozitáři.** `new-sprint.ps1` končil chybou `Nelze přečíst git log.`,
  dokud nevznikl první commit. Repozitář bez commitu je teď platný stav (`(zatím žádné commity)`).

### Přidáno

- **`seed/README.md`** – kořenový rozcestník, který pravidla označovala za povinný, ale instalace
  ho nevytvářela.
- Nouzová ruční kontrola citací je v PowerShellu; `bash` verze předpokládala Git Bash.

Nálezy pochází z nezávislé revize ([R-001](revize/R-001-2026-09-21-instalator-a-skripty.md)).

## [0.3.0] – 2026-09-21

### Přidáno

- **`check-dev.ps1`** – kontrola mezisouborových invariantů `dev/`: nejvýš jeden otevřený sprint a jeho
  shoda s indexem, duplicitní čísla včetně archivu, existence odkazovaných záznamů, platné stavy tasků
  a delta limit statusů. Nic neopravuje; při nálezu končí kódem 1.
- **`new-citace.ps1`** – přidělí citaci další volné číslo, zapíše ji a ověří, že se žádné neopakuje;
  při kolizi zápis vrátí. Bere text doslovně a víceřádkový vstup zachová. Výchozí soubor je
  `<koncept>/citace-autora.md`, parametrem `-File` jde použít na jakýkoli číslovaný seznam.

### Změněno

- Návod na zápis citací v seedu už nevede přes ruční `tail` + `grep`, ale přes `new-citace.ps1`;
  ruční postup zůstal jako nouzová varianta včetně povinné kontroly.

## [0.2.0] – 2026-09-21

### Přidáno

- **Pravidlo „deterministickou práci dělá skript, ne model“.** Co má pokaždé stejný postup, patří do
  `tools/`; práh je třetí ruční opakování. Vzniklo z pozorování autora, že běhy trvají hodiny strojového
  času a opakovaná ruční práce je v nich nejdražší položka.
- **`BACKLOG.md`** – nedodělané procesní nástroje a naměřená data převzatá ze zrušené role auditora
  v platformeru.

## [0.1.0] – 2026-09-21

### Přidáno

- **První vypreparování flow z `game-2d-platformer`.** Dvě role (architekt, vývojář), sebestačná
  zadání `Z-NNN`, sprinty se záznamem a archivem, protokol zápisu, režim CHANGES/BUGS, pravidla
  větví a vydání.
- **`install.ps1`** s režimy install a `-Update`, manifestem `dev/.rbad.json` a detekcí ručních
  změn generovaných souborů podle otisků.

### Změněno oproti platformeru

- **Zrušena role auditora procesu (`A`).** Proces se nyní ladí v RBAD, ne třetí session uvnitř
  projektu. Soubory, které auditor vlastnil, se staly generovanými a nemá je v projektu nikdo.
- **Role pojmenované slovem** místo písmen `K`/`P`: `architekt`, `vyvojar`.
- Vypuštěna herní a doménová specifika (design pillars, vertical slice, koncept hry) — nahrazena
  obecnými cíli projektu v `<koncept>/01-cile.md`.
