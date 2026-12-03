# R-004 — sprint: push po uzavření sprintu a jeden commit za zadání

| | |
|---|---|
| **Datum** | 2026-12-03 |
| **Rozsah** | sprint BACKLOG 57 ve `v1.0.0/`, nad HEAD `c4b836d` s necommitnutými změnami |
| **Cesta** | codex |
| **Model** | `gpt-6.1-sol`, úsilí high (z výpisu běhu Codex CLI; doplnil architekt), běh asi 19 min, jen pro čtení |
| **Nezávislost** | jiný dodavatel |
| **Nálezy** | 6 (P1: 2, P2: 4, P3: 0) |

## Shrnutí

Implementace pokrývá hlavní průchod částí A–C, ale zkratka pro jediné zadání narušuje následné opravy a kontrola commitů má dvě mezery. Změna vlastníka `.gitignore` navíc vyžaduje dořešit instalační commit. Během prošel parser všech 16 skriptů v pwsh 7 i Windows PowerShellu 5.1 a lint textů; čtení skutečných commitů ověřilo diakritiku i zkrácené hashe s různou velikostí písmen. Vybrané vady byly potvrzeny sondami v paměti. Testy „57“ zastavil sandbox při zakládání projektu v TEMP, takže integrační scénáře ani celá sada `tests/run.ps1` nebyly ověřeny během. Ostatní závěry vycházejí z kódu; do repozitáře se nezapisovalo.

## Nálezy

### [P1] N1 — Zkratka pro jediné zadání zablokuje následnou opravu

**Místo:** `v1.0.0/generovane/tools/close-sprint.ps1:233`, `v1.0.0/generovane/tools/close-sprint.ps1:374`, `v1.0.0/generovane/tools/close-sprint.ps1:380`, `v1.0.0/generovane/tools/set-zadani.ps1:97`; `tests/test-revize.ps1:930`.

Při automatickém dokončení jediného zadání se ověří existence jeho commitu, ale jeho hash se nezapíše do *Průběhu zadání*. Sloupec Commit zůstane `–`. Po vrácení zadání proto `set-zadani.ps1` nerozpozná předchozí implementaci a odmítne správně pojmenovanou opravu jako první commit. Přidání nového opravného zadání přes `-Pridat` obdobně způsobí, že další odevzdání odmítne původní zadání kvůli chybějícímu hashi.

**Reprodukce:**

1. Založit sprint nad `Z-001` s `-Jedine`.
2. Vytvořit commit `Z-001: implementace` a odevzdat sprint přímo přes `close-sprint.ps1`, bez `set-zadani.ps1`.
3. Před revizí vrátit zadání přes `new-sprint.ps1 -Vratit Z-001 -Duvod 'Chyba při ověření.'`.
4. Vytvořit `Z-001: oprava chyby` a předat jeho hash do `set-zadani.ps1 -Stav hotovo`.

Podle kódu se oprava odmítne, protože žádný předchozí řádek zadání nenese commit. Sonda v paměti také potvrdila, že stejný záznam projde s `-BezZapisu`, ale bez této výjimky vrátí „Průběh zadání u Z-001 nenese commit zadání…“. Existující test ověřuje první odevzdání, následnou opravu nepokrývá.

**Dopad:** Podporovaný průchod `-Jedine` není slučitelný s opravným cyklem sprintu bez dodatečného doplňování původního commitu.

**Doporučení:** Při automatickém dokončení uložit nalezený commit zadání do *Průběhu zadání* i do výsledku zadání. Doplnit navazující scénáře s `-Vratit` a `-Pridat`.

### [P1] N2 — Commit označující více zadání bez slova „oprava“ unikne kontrole

**Místo:** `v1.0.0/generovane/tools/rbad-lib.ps1:819`, `v1.0.0/generovane/tools/close-sprint.ps1:223`, `v1.0.0/generovane/tools/close-sprint.ps1:252`.

Parser rozpozná seznam zadání i u zprávy `Z-001, Z-002: další implementace`, ale nastaví současně `CommitZad = false` a `Oprava = false`. Odevzdání takový commit dále nehodnotí. Jde přitom o commit výslovně označující zadání, nikoli o výjimku pro evidenci ARCH nebo záznam revize.

**Reprodukce:**

1. Dokončit a zapsat dva správné commity `Z-001: první` a `Z-002: druhé`.
2. Přidat další implementační commit `Z-001, Z-002: další implementace`.
3. Odevzdat sprint.

Sonda nad skutečnými funkcemi v paměti potvrdila nulový počet chyb i pro dodatečný commit `Z-001, Z-002, Z-999: dodatecna implementace`. Parser jej rozpoznal, ale nezařadil do žádné kontrolované kategorie.

**Dopad:** Další implementační commity lze označit více zadáními a obejít pravidlo, že po hlavním commitu smějí následovat jen pojmenované opravy.

**Doporučení:** Rozpoznaný seznam více zadání přijmout pouze u opravy; ostatní takto označené commity odmítnout s návodem na přejmenování.

### [P2] N3 — Nový vlastník `.gitignore` blokuje společný commit aktualizace

**Místo:** `v1.0.0/generovane/tools/check-vlastnictvi.ps1:64`, `v1.0.0/install.ps1:789`, `tests/test-role-soubeh.ps1:262`.

Instalátor nově založený nebo doplněný `dev/revize/.gitignore` ponechá mezi změnami aktualizace, ale kontrola jej nyní správně považuje za soubor ARCH. Společný commit s přegenerovanými soubory proto hook odmítne jako směs ARCH a RBAD. Výslovná role ARCH nepomůže, protože generované soubory této roli nepatří. Jde také o otevřenou otázku 57.6; nový test ověřuje vlastníka a kombinaci se souborem ARCH, nikoli instalační commit.

**Reprodukce:**

1. Aktualizovat projekt, ve kterém `dev/revize/.gitignore` chybí.
2. Připravit ke commitu tento soubor spolu s přegenerovanými procesními soubory.
3. Commitnout s nainstalovaným hookem.

Přímé spuštění kontroly pro cesty `tools/check-vlastnictvi.ps1` a `dev/revize/.gitignore` během revize skutečně vypsalo „Stage míchá soubory různých vlastníků“.

**Dopad:** První commit takové aktualizace vyžaduje ruční rozdělení nebo obejití hooku, aniž instalační postup tuto novou situaci řeší.

**Doporučení:** Doplnit instalační výstup a dokumentaci o oddělený commit souboru ARCH, případně zavést úzce vymezenou instalační výjimku. Ověřit skutečným commitem s hookem.

### [P2] N4 — Bez hotových zadání se nekontrolují ani opravy cizích zadání

**Místo:** `v1.0.0/generovane/tools/close-sprint.ps1:206`, `v1.0.0/generovane/tools/close-sprint.ps1:252`.

`Get-ChybyCommitu` při prázdném seznamu hotových zadání okamžitě skončí. Přeskočí tím i samostatné pravidlo části B.5, podle kterého každý opravný commit smí jmenovat pouze zadání tohoto sprintu. Odevzdání se stavem `hotovo` přitom dovoluje sprint, jehož všechna zadání byla jednotlivě označena jako `blokováno`.

**Reprodukce:**

1. Založit sprint nad `Z-001` a `Z-002`.
2. Vytvořit commit `Z-999: oprava mimo sprint`.
3. Obě zadání označit přes `set-zadani.ps1` jako `blokováno`.
4. Odevzdat sprint s výchozím stavem `hotovo` a vyplněným plným ověřením.

Sonda v paměti potvrdila, že `Get-ChybyCommitu -Hotova @()` vrátí nula chyb bez kontroly připraveného cizího opravného commitu.

**Dopad:** Kontrola příslušnosti oprav závisí na nesouvisející existenci alespoň jednoho hotového zadání.

**Doporučení:** Vyhodnocovat opravné commity nezávisle na počtu hotových zadání; prázdný seznam má přeskočit pouze kontrolu hlavních commitů.

### [P2] N5 — Rozsah kontroly neověřuje Výchozí commit

**Místo:** `v1.0.0/generovane/tools/close-sprint.ps1:207`, `v1.0.0/generovane/tools/close-sprint.ps1:212`.

Syntakticky platný Výchozí commit se předá přímo do `git log <hash>..HEAD`, aniž se ověří, že je předkem HEAD. Git takový rozsah přijme i pro dvě odbočené historie. Chybějící nebo jinak neplatné pole navíc tiše přepne kontrolu na celou historii `HEAD`. Nerozlišuje se legitimní založení sprintu bez prvního commitu od ztracené hranice již existující historie.

**Reprodukce:**

1. Založit sprint na commitu X.
2. Přejít na jinou historii vycházející z předka X, která X neobsahuje.
3. Mít na této historii správně pojmenované a zapsané commity zadání.
4. Spustit odevzdání.

Podle kódu se kontroluje rozdíl dosažitelných commitů bez odmítnutí nepříbuzné hranice. U chybějícího pole sonda v paměti potvrdila volání `git log --format=%H%x09%s HEAD` a přijetí připraveného commitu.

**Dopad:** Kontrola může hodnotit commity mimo skutečný sprint, přijmout starší práci nebo hlásit falešné duplicity.

**Doporučení:** Ověřit existenci a předkovství zadané hranice. Prázdnou počáteční historii evidovat výslovně; chybějící či poškozené pole nebrat automaticky jako tento případ.

### [P2] N6 — Vypsaný push nechrání název větve před interpretací PowerShellem

**Místo:** `v1.0.0/generovane/tools/close-sprint.ps1:675`, `v1.0.0/generovane/tools/check-dev.ps1:95`.

Název vývojové větve se do příkazu vloží bez uvozování. Platné názvy větví přitom mohou obsahovat znaky významné pro PowerShell, například `$`. Zkopírovaný příkaz pak může poslat jinou větev.

**Reprodukce:**

1. Nastavit vývojovou větev na `dev$work`; `git check-ref-format --branch 'dev$work'` tento název přijímá.
2. Po uzavření se vypíše `git push origin dev$work`.
3. Spustit příkaz v session bez proměnné `$work`.

Bez provedení skutečného pushe bylo v pwsh 7 i Windows PowerShellu 5.1 ověřeno, že výsledné argumenty jsou `push|origin|dev`.

**Dopad:** Push selže, nebo odešle existující větev `dev`, zatímco commity správné vývojové větve zůstanou lokální.

**Doporučení:** Název větve ve vypisovaných příkazech bezpečně uvozovat a escapovat pro oba podporované PowerShelly. Doplnit test s platným názvem obsahujícím `$`.
