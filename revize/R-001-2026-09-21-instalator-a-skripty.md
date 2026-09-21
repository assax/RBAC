# Revize RBAD `_project/role-based-agent-development`

Datum revize: 2026-09-21  
Rozsah: aktuální obsah `C:\MyWork\_project
ole-based-agent-development`, zejména `install.ps1`, generované procesní skripty a vzájemná konzistence šablon.

Adresář není Git repozitář, proto jde o revizi aktuálního snapshotu, nikoli o revizi změn proti předchozí verzi.

## Shrnutí

Nalezeno 5 problémů:

- 2× vysoká priorita (P1), z toho jeden ověřený zápisem mimo cílovou složku,
- 3× střední priorita (P2).

Čistá instalace proběhla úspěšně. Po vytvoření prvního commitu fungoval i celý cyklus `new-sprint.ps1` → `close-sprint.ps1`. PowerShell parser nenašel v žádném ze tří skriptů syntaktickou chybu.

## Nálezy

### [P1] `-Koncept` dovoluje zápis mimo `-Target`

**Místo:** `install.ps1:33`, `install.ps1:208-211`

Parametr `Koncept` nemá omezení na bezpečný relativní název. Jeho hodnota se vloží do relativní cesty a ta se bez následné kontroly spojí s cílovou složkou. Hodnota jako `..\escaped` proto zapíše čtyři seed soubory do sourozeneckého adresáře mimo `Target`.

Reprodukce byla provedena s cílem `...\path-check\project` a hodnotou `-Koncept '..\escaped'`; vznikl mimo jiné soubor `...\path-check\escaped\README.md`. Výpis instalátoru sám ukázal položky `+ ..\escaped/...`.

**Dopad:** instalátor může vytvářet adresáře a soubory kdekoli, kam má proces právo zápisu. To porušuje základní hranici deklarovanou parametrem `Target` a při překlepu může znečistit jiný projekt.

**Doporučení:** povolit pro `Koncept` pouze jeden bezpečný název adresáře (bez kořene, `..`, oddělovačů a prázdných segmentů). Navíc po sestavení každé cílové cesty použít `GetFullPath` a ověřit, že začíná normalizovaným `targetRoot` následovaným oddělovačem cesty.

### [P1] Rollback `new-sprint.ps1` může smazat cizí platný sprint a vrátit index zpět

**Místo:** `generovane/tools/new-sprint.ps1:155-166`

Skript vytváří záznam přes `FileMode.CreateNew`, ale v `catch` bezpodmínečně obnoví starou kopii `SPRINTY.md` a smaže `recordPath`, pokud existuje. Nesleduje, zda právě tento proces soubor skutečně vytvořil.

Při dvou souběžných voláních mohou oba procesy spočítat stejné číslo. První vytvoří záznam a řádek indexu. Druhému selže `CreateNew`; jeho rollback pak může přepsat index starou verzí a smazat záznam vytvořený prvním procesem. Výsledkem je ztráta už úspěšně zapsané práce. Stejný problém nastane při jakékoli změně indexu mezi jeho načtením a rollbackem.

**Dopad:** nástroj určený pro sdílený pracovní strom může při kolizi data nejen odmítnout, ale aktivně odstranit.

**Doporučení:** mazat záznam jen tehdy, když jej aktuální proces prokazatelně vytvořil; držet příznak nastavený až po úspěšném `CreateNew`. Index aktualizovat pod exkluzivním zámkem nebo přes atomický dočasný soubor a před nahrazením ověřit, že se od načtení nezměnil. Rollback nesmí přepisovat novější cizí obsah.

### [P2] První sprint nelze založit v čerstvě inicializovaném repozitáři

**Místo:** `generovane/tools/new-sprint.ps1:48-50`

`git log --oneline -5` končí v repozitáři bez jediného commitu chybou a skript ji převádí na výjimku. Ověřeno postupem: čistá instalace → `git init` → `new-sprint.ps1`; výsledkem bylo `Nelze přečíst git log.`

To koliduje s deklarovaným použitím pro nový projekt: instalátor nic necommituje a dokumentace neříká, že před prvním sprintem musí vzniknout ruční inicializační commit.

**Dopad:** hlavní procesní nástroj je bez dodatečného, nedokumentovaného kroku v novém projektu nepoužitelný.

**Doporučení:** stav „repozitář zatím nemá commit“ považovat za platný a vypsat například `(žádné commity)`. Alternativně přidat povinný inicializační commit do instalačního postupu, ale odolnější je upravit skript.

### [P2] Neúplná aktualizace se v manifestu označí jako aktuální verze

**Místo:** `install.ps1:179-188`, `install.ps1:239-247`

Když `-Update` narazí na ručně změněný generovaný soubor, pouze jej přidá do seznamu přeskočených a pokračuje aktualizací ostatních souborů. Nakonec vždy zapíše do manifestu globální `verze = $RBADVerze` a nové datum aktualizace.

Po běžném zvýšení verze RBAD tak může projekt obsahovat směs starých a nových procesních souborů, zatímco `dev/.rbad.json` hlásí nejnovější verzi. Starý hash přeskočeného souboru sice zůstane a další běh konflikt znovu rozpozná, ale hlavní verze manifestu už není pravdivým údajem o instalovaném stavu.

**Dopad:** automatizace i člověk mohou považovat projekt za plně aktualizovaný, přestože klíčový soubor (například `AGENTS.md`) zůstal na staré verzi.

**Doporučení:** udělat nejprve kompletní preflight všech generovaných souborů a při konfliktu ukončit aktualizaci nenulovým stavem ještě před prvním zápisem. Pokud je částečná aktualizace záměrná, musí manifest explicitně nést stav `neúplná` a seznam souborů s jejich efektivní verzí; globální verzi nelze bez dalšího označit za hotovou.

### [P2] Nová instalace nevytvoří kořenový `README.md`, přestože s ním proces počítá

**Místo:** `generovane/AGENTS.md:17`, `generovane/AGENTS.md:35`, `README.md:70-74`

Generované pokyny označují kořenový `README.md` jako rozcestník a jako soubor vlastněný architektem. Není ale ani mezi generovanými soubory, ani v `seed/`. Čistá instalace do neexistujícího cíle proto žádný kořenový `README.md` nevytvoří.

**Dopad:** nově založený projekt nesplňuje vlastní popsanou strukturu a chybí mu deklarovaný vstupní rozcestník.

**Doporučení:** přidat parametrizovaný `seed/README.md`, nebo v pokynech jasně uvést, že jej po instalaci musí vytvořit architekt, včetně minimálního požadovaného obsahu. První varianta lépe odpovídá slibu instalátoru pro nový projekt.

## Další poznámka

`seed/koncept/citace-autora.md:8-11` předepisuje povinný postup v Bash (`tail`, `grep`, `sort -V`, `uniq`), zatímco celý RBAD a jeho dokumentace jsou orientované na Windows PowerShell. Neřadím to mezi hlavních pět nálezů, protože prostředí může mít Git Bash, ale na čistém Windows tento povinný postup nebude přenosný. Backlog už správně počítá s `new-citace.ps1`; do jeho vzniku by měla existovat alespoň PowerShell varianta.

## Provedené ověření

- načtení všech zdrojových a generovaných souborů,
- syntaktické parsování `install.ps1`, `new-sprint.ps1` a `close-sprint.ps1`: 0 chyb,
- čistá instalace do dočasného projektu: úspěšná,
- kontrola nevyplněných `{{PLACEHOLDERŮ}}` po instalaci: bez nálezu,
- založení sprintu v repozitáři bez commitu: reprodukovaná chyba,
- založení a uzavření sprintu po inicializačním commitu: úspěšné,
- pokus s `-Koncept '..\escaped'`: reprodukovaný zápis mimo `Target`.

Zdrojové soubory během revize nebyly měněny.
