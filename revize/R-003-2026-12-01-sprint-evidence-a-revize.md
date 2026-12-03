# R-003 — sprint: evidence čtyř druhů a revize po každém sprintu

| | |
|---|---|
| **Datum** | 2026-12-01 |
| **Rozsah** | sprint: implementace `docs/spec-evidence-a-revize-po-sprintu.md` 0.3 ve `v1.0.0/`, nad HEAD `c4b836d` s necommitnutými změnami |
| **Cesta** | codex |
| **Model** | `gpt-6.1-sol`, úsilí high (z výpisu běhu Codex CLI; doplnil architekt), běh 15,3 min, jen pro čtení |
| **Nezávislost** | jiný dodavatel |
| **Nálezy** | 13 (P1: 10, P2: 3, P3: 0) |

## Shrnutí

Implementace zavádí čtyři druhy evidence, dvě fáze uzavření sprintu a společný postup revizí; parser všech 16 skriptů prošel v pwsh 7 i Windows PowerShellu 5.1. Migrace však obsahuje případy poškození obsahu a přerušení úklidu žurnálu může při dalším spuštění odstranit převedené záznamy bez obnovení původních. Schválení a revizi sprintu lze obejít několika doloženými vstupy; opakovaná kontrola zdrojů pod zámkem navíc používá dříve načtené zadání. Instalační a procesní scénáře zapisující do projektů nebyly spuštěny; jejich výsledky níže jsou odvozené z kódu, vybrané čisté funkce byly ověřeny v paměti.

## Nálezy

### [P1] N1 — Přerušení úklidu žurnálu způsobí při obnově ztrátu převedené evidence

**Místo:** `v1.0.0/install.ps1:313`, `v1.0.0/install.ps1:288`, `v1.0.0/install.ps1:298`, `v1.0.0/install.ps1:1720`; specifikace § 5.10 a § 5.17, zejména `docs/spec-evidence-a-revize-po-sprintu.md:684`.

`Remove-JournalArtifacts` nejdřív smaže zálohy jednotlivých souborů a až potom žurnál. Přerušení mezi těmito kroky ponechá žurnál označující operaci za nedokončenou, ale odstraní podklady pro její vrácení. Další spuštění obnovy ponechá přepsané existující soubory, jejichž záloha už chybí, a současně odstraní nově vytvořené soubory. U migrace mezi ně patří právě převedené záznamy evidence.

**Reprodukce:** Nad čistě commitnutou kopií projektu 0.14.3 obsahující položku v `BACKLOG.md`:

1. V interaktivním pwsh nastavte `Set-PSBreakpoint -Script .\v1.0.0\install.ps1 -Line 323`.
2. Spusťte `.\v1.0.0\install.ps1 -Target $projekt -Update`.
3. Při zastavení na řádku 323 jsou zálohy odstraněné, ale žurnál ještě existuje. Z druhého procesu ukončete proces instalátoru.
4. Spusťte stejný `-Update` znovu.

Očekává se dokončení instalace nebo úplná obnova. Podle kódu obnova smaže nově vytvořený `REQ-…`, ale původní `BACKLOG.md` nevrátí, protože jeho `.rbad-bak` už neexistuje. Nový manifest přitom může zůstat zachovaný a následující aktualizace pokračuje bez původních položek.

**Dopad:** Evidence zmizí z pracovního stromu a projekt může zůstat mezi starou a novou podobou. Původní obsah je nutné dohledat ručně v gitu.

**Doporučení:** Před mazáním záloh trvale označit transakci jako dokončenou a při dalším spuštění dokončenou transakci pouze uklidit.

### [P1] N2 — Migrace zamění číslovanou tabulku uvnitř položky za registr

**Místo:** `v1.0.0/install.ps1:888`, `v1.0.0/install.ps1:906`, `v1.0.0/install.ps1:919`, `v1.0.0/install.ps1:939`; specifikace § 5.10, `docs/spec-evidence-a-revize-po-sprintu.md:438`.

`Split-Evidence` hledá tabulky v celém dokumentu bez rozlišení, zda jsou přehledem registru, nebo součástí konkrétní položky. Stačí číselná první buňka. Takovou tabulku odstraní z původního těla a její řádky použije jako samostatné záznamy evidence.

**Reprodukce:** Do položky registru 0.14.x vložte:

```markdown
## 12 — Export

Tabulka příkladů:

| # | Vstup | Očekávané |
|---|---|---|
| 1 | dokument | PDF |
```

Po commitu spusťte instalátor s `-Update`. Očekává se jediný `REQ-00012` se zachovanou tabulkou. Podle kódu vznikne navíc `REQ-00001` bez názvu a tabulka v těle `REQ-00012` chybí. Tento výsledek byl potvrzen zavoláním migračních funkcí v paměti.

**Dopad:** Migrace mění význam a strukturu projektové evidence, vytváří neexistující požadavky a může přimíchat data k již existujícímu číslu položky.

**Doporučení:** Rozpoznávat přehledovou tabulku podle jejího kontextu a hlavičky a tabulky uvnitř položek zachovat jako tělo.

### [P1] N3 — Escapovaná svislice při migraci posune sloupce a zahodí obsah

**Místo:** `v1.0.0/install.ps1:890`, `v1.0.0/install.ps1:895`, `v1.0.0/install.ps1:900`; specifikace § 5.10, `docs/spec-evidence-a-revize-po-sprintu.md:438`.

Parser registrů dělí řádky pomocí `Split('|')`, takže platnou markdownovou sekvenci `\|` považuje za oddělovač buněk. Následující hodnoty přiřadí jiným sloupcům a přebytečné zahodí. Funkce `Split-Bunky`, která escapování respektuje, se zde nepoužívá.

**Reprodukce:** Migrujte registr obsahující:

```markdown
| # | Shrnutí | Stav |
|---|---|---|
| 1 | A \| B | hotovo |
```

Očekává se hotový požadavek s názvem `A | B`. Podle kódu vznikne rozpracovaný požadavek s názvem zkráceným na `A \`, pole **Původní stav** dostane `B` a hodnota `hotovo` se zahodí. Výsledek byl potvrzen na čistých migračních funkcích v paměti.

**Dopad:** Migrace poškozuje text i stav evidence a může vrátit dokončenou práci mezi rozpracované položky.

**Doporučení:** Použít při rozkladu registrů dělení buněk respektující escapované svislice.

### [P1] N4 — Pole Ověřeno lze vyrobit bez úspěšného závěru revize

**Místo:** `v1.0.0/generovane/tools/rbad-lib.ps1:927`, `v1.0.0/generovane/tools/rbad-lib.ps1:967`, `v1.0.0/generovane/tools/rbad-lib.ps1:976`, `v1.0.0/generovane/tools/close-sprint.ps1:472`; specifikace § 5.13 a § 5.15, `docs/spec-evidence-a-revize-po-sprintu.md:560`, `docs/spec-evidence-a-revize-po-sprintu.md:639`.

Platnost revize se odvozuje pouze z textového pole **Ověřeno** a otisku vypočteného ze stejného záznamu. Neověřuje se, zda skutečně proběhl `-Zaver`, zda existoval snímek stromu ani zda jeho kontrola uspěla. Značku lze doplnit ručně pomocí veřejné funkce knihovny.

**Reprodukce:** V odevzdaném sprintu 001 vytvořte ručně záznam `R-007-2026-12-01-rucne.md` s polem **Sprint** `001`, oddíly *Nálezy* (`žádné`), *Prověřeno* a prázdným *Zařazením*. Bez `-Priprav` a `-Zaver`:

1. Načtěte knihovnu a text záznamu.
2. Spočítejte `Get-RbadOtiskRevize $text`.
3. Do **Ověřeno** vložte `new-revize.ps1 -Zaver 2026-12-01 10:00; commit <HEAD>; otisk <vypočtený otisk>`.
4. Do sprintu vložte **Revize** `R-007, odevzdání 1, <HEAD>`.
5. Spusťte `.\tools\close-sprint.ps1 -Faze uzavreni`.

Očekává se odmítnutí revize nepotvrzené nástrojem. Podle kódu projde: formát i otisk souhlasí a commit pokrývá první odevzdání. V paměti bylo ověřeno, že přidání takto sestaveného pole **Ověřeno** vypočtený otisk nezmění.

**Dopad:** Lze obejít kontrolu změn stromu i celou přípravu a závěr revize. Stejnou značku přijímá také schvalování SPEC.

**Doporučení:** Ověřovat potvrzení revize proti samostatnému záznamu úspěšné kontroly vytvořenému `-Zaver`, nikoli pouze proti poli a otisku ve vstupním záznamu.

### [P1] N5 — Zdroj pouze v závorce obejde schválení SPEC nebo REQ

**Místo:** `v1.0.0/generovane/tools/rbad-lib.ps1:447`, `v1.0.0/generovane/tools/new-sprint.ps1:267`, `v1.0.0/generovane/tools/new-sprint.ps1:277`, `v1.0.0/generovane/tools/new-sprint.ps1:281`; specifikace § 5.7, `docs/spec-evidence-a-revize-po-sprintu.md:379`.

Počet nalezených zdrojů zahrnuje i vedlejší záznamy v závorkách. Podmínky schválení se ale kontrolují pouze pro hlavní zdroje. Zadání bez jediného hlavního zdroje proto projde, pokud v závorce odkazuje na existující záznam.

**Reprodukce:**

1. Založte `SPEC-00001` a ponechte ji ve stavu `koncept`.
2. Připravte zadání `Z-001` ve stavu `čeká`, s vyplněným **Ověřením** a se zdrojem `(SPEC-00001)`.
3. Spusťte `.\tools\new-sprint.ps1 -Title 'Zkouška' -Scope Z-001 -Jedine`.

Očekává se odmítnutí neschválené specifikace. Podle kódu sprint vznikne a specifikace zůstane `koncept`. Izolovaná funkce `Get-PlanZdroju` s tímto vstupem skutečně prošla; při změně zdroje na `SPEC-00001` stejnou specifikaci odmítla.

**Dopad:** Povinné schválení zdroje lze obejít pouhým uzavřením jeho čísla do závorek. `check-dev.ps1` ověřuje existenci zdroje a tento případ nezachytí.

**Doporučení:** Vyžadovat u každého zadání alespoň jeden hlavní zdroj mimo závorky.

### [P1] N6 — Prázdné A se počítá jako odpověď autora

**Místo:** `v1.0.0/generovane/tools/rbad-lib.ps1:394`, `v1.0.0/generovane/tools/rbad-lib.ps1:397`, `v1.0.0/generovane/tools/set-stav.ps1:221`; specifikace § 5.6 a § 5.7, `docs/spec-evidence-a-revize-po-sprintu.md:349`, `docs/spec-evidence-a-revize-po-sprintu.md:366`.

`Get-RbadOtazky` považuje za zodpovězenou každou otázku, pod níž najde značku `**A:**` bez textu `(návrh, AI)`. Neověřuje neprázdnou odpověď ani doklad potvrzení autorem.

**Reprodukce:** Do REQ s platným `FR-1` vložte:

```markdown
**Q1:** Platí to i pro tisk?
**A:**
```

Při existující citaci `C-001` spusťte:

```powershell
.\tools\set-stav.ps1 -Id REQ-00001 -Stav schvaleny -Citace C-001
```

Očekává se odmítnutí nezodpovězené otázky. Podle kódu schválení projde. Přímé volání `Get-RbadOtazky` nad uvedeným textem skutečně vrátilo `Odpoved = ano` a `Otevrena = false`.

**Dopad:** Nevyřešená otázka zmizí z výpisu otevřených otázek a neblokuje schválení záznamu.

**Doporučení:** Uznávat odpověď až po ověření neprázdného textu a požadovaného dokladu autora.

### [P1] N7 — Zmínka revize v historii dovolí schválit libovolně změněnou SPEC

**Místo:** `v1.0.0/generovane/tools/set-stav.ps1:129`, `v1.0.0/generovane/tools/set-stav.ps1:136`, `v1.0.0/generovane/tools/set-stav.ps1:143`; specifikace § 5.7, `docs/spec-evidence-a-revize-po-sprintu.md:369`.

Při neshodě otisku těla stačí libovolný tabulkový řádek v historii obsahující číslo revize. Kontrola nevyžaduje vazbu na existující nález. Výjimka projde dokonce po revizi bez jediného nálezu, takže změna z nálezů ani nemohla vzniknout.

**Reprodukce:**

1. Proveďte platnou revizi návrhu `SPEC-00001` jako `R-001` s výsledkem `žádné`.
2. Změňte návrh řešení na jiný obsah a zvyšte verzi.
3. Do historie přidejte například `| 0.2 | 2026-12-01 | ARCH | Viz R-001 |`.
4. Spusťte `.\tools\set-stav.ps1 -Id SPEC-00001 -Stav schvalena -Citace C-001 -Revize R-001`.

Očekává se požadavek nové revize, protože změna nepatří k žádnému nálezu. Podle kódu schválení projde. Izolovaná funkce `Assert-RevizeNavrhu` tuto kombinaci přijala se zprávou „změny po ní zapsané k jejím nálezům“.

**Dopad:** Revize původního návrhu může sloužit ke schválení jiného, nerevidovaného řešení.

**Doporučení:** Přijímat výjimku z otisku pouze pro explicitně doložené změny navázané na existující nálezy dané revize.

### [P1] N8 — Libovolné nové zadání po revizi se automaticky považuje za opravu nálezů

**Místo:** `v1.0.0/generovane/tools/new-sprint.ps1:318`, `v1.0.0/generovane/tools/new-sprint.ps1:324`, `v1.0.0/generovane/tools/close-sprint.ps1:479`, `v1.0.0/generovane/tools/close-sprint.ps1:486`; specifikace § 5.14 a § 5.15, `docs/spec-evidence-a-revize-po-sprintu.md:613`, `docs/spec-evidence-a-revize-po-sprintu.md:639`.

`-Pridat` ověřuje obecné podmínky zadání, ale ne jeho vztah k nálezu revize. Uzavření následně bez dalšího považuje všechna pozdější odevzdání za opravy nálezů a spokojí se s revizí prvního odevzdání.

**Reprodukce:**

1. Odevzdejte sprint a dokončete jeho platnou revizi bez nálezů.
2. Založte nový malý REQ a zadání `Z-003` na novou funkci.
3. Spusťte `.\tools\new-sprint.ps1 -Pridat Z-003`.
4. Implementujte a commitněte novou funkci, zadání označte `set-zadani.ps1` jako hotové a sprint znovu odevzdejte.
5. Bez další revize spusťte `.\tools\close-sprint.ps1 -Faze uzavreni`.

Očekává se odmítnutí použití výjimky pro opravy nálezů na novou práci. Podle kódu sprint projde a druhé odevzdání bude ve výpisu označeno za opravy nálezů, přestože revize žádné nálezy nemá.

**Dopad:** Do hotového sprintu lze dostat nový kód, který neprošel revizí.

**Doporučení:** Při přidání opravného zadání ověřovat jeho vazbu na konkrétní existující nález platné revize tohoto sprintu.

### [P1] N9 — Kontrola zdroje pod zámkem používá starou hlavičku zadání

**Místo:** `v1.0.0/generovane/tools/new-sprint.ps1:227`, `v1.0.0/generovane/tools/new-sprint.ps1:238`, `v1.0.0/generovane/tools/new-sprint.ps1:263`, `v1.0.0/generovane/tools/new-sprint.ps1:485`, `v1.0.0/generovane/tools/new-sprint.ps1:499`; specifikace § 5.7 a § 5.17; vlastní pravidlo knihovny `v1.0.0/generovane/tools/rbad-lib.ps1:7`.

Hlavička zadání se načte před získáním zámku. Opakovaná kontrola zdrojů pod zámkem znovu čte evidenci, ale pole **Zdroj** stále bere z uloženého objektu `$zadani`. Při zápisu se aktuální zadání přečte, jeho stav, ověření a zdroj se však už nekontrolují.

**Reprodukce:**

1. Připravte čekající `Z-001` se zdrojem `BUG-00001`, vyplněným ověřením a neschválenou `SPEC-00001`.
2. Proces A otevře `dev/.rbad.lock` s `FileShare.None`.
3. Proces B spustí `new-sprint.ps1 -Title 'Zkouška' -Scope Z-001 -Jedine`. Po výpisu posledních commitů čeká na zámek.
4. Proces A pod drženým zámkem změní zdroj zadání z `BUG-00001` na `SPEC-00001` a zámek uvolní.

Očekává se odmítnutí aktuálního neschváleného zdroje. Podle kódu B zkontroluje původní BUG, ale do práce přepne aktuální zadání odkazující na neschválenou SPEC. Stejným způsobem může přehlédnout mezitím zrušené zadání nebo odstraněné ověření.

**Dopad:** Souběh obejde podmínky před GO i při používání společného zámku.

**Doporučení:** Načíst a ověřit aktuální hlavičky zadání znovu pod zámkem a z těchto dat sestavit celý plán zápisu.

### [P1] N10 — Windows PowerShell 5.1 poškozuje UTF-8 manifest a cesty žurnálu

**Místo:** `v1.0.0/install.ps1:359`, `v1.0.0/install.ps1:386`, `v1.0.0/install.ps1:1655`, `v1.0.0/install.ps1:1678`; související čtení `v1.0.0/generovane/tools/get-otazky.ps1:66`, `v1.0.0/generovane/tools/check-dev.ps1:492`; specifikace `docs/spec-evidence-a-revize-po-sprintu.md:116`.

Manifest a žurnál se zapisují jako UTF-8 bez BOM, ale instalátor je čte přes `Get-Content -Raw` bez `-Encoding UTF8`. Windows PowerShell 5.1 je na stroji s výchozí CP1250 dekóduje jako CP1250. Hodnoty konfigurace se pak znovu uloží poškozené; při obnově žurnálu mohou být poškozené také absolutní cesty.

**Reprodukce:**

1. V pwsh 7 nainstalujte projekt s `-Popis 'Český projekt'` a například `-TestPlny 'pwsh -File .\skripty\ověření.ps1'`.
2. Na Windows s výchozí CP1250 spusťte aktualizaci přes `powershell -NoProfile -File .\v1.0.0\install.ps1 -Target $projekt -Update`.
3. Porovnejte uložené hodnoty manifestu a vygenerované příkazy.

Očekává se zachování konfigurace. Podle kódu se české znaky poškodí a poškozená podoba se uloží. Na tomto stroji bylo bez zápisu ověřeno, že PS 5.1 používá CP1250 a jeho `Get-Content -Raw` nad českým souborem UTF-8 bez BOM vrací jiný text než `ReadAllText`.

**Dopad:** Aktualizace může rozbít příkazy projektu. Obnova přerušené instalace může pracovat s neexistujícími cestami, pokud obsahují diakritiku.

**Doporučení:** Všechny JSON soubory číst výslovně jako UTF-8, stejně jako se zapisují.

### [P2] N11 — Závěr přijme nevyplněnou šablonu po pouhé změně whitespace

**Místo:** `v1.0.0/generovane/tools/new-revize.ps1:225`, `v1.0.0/generovane/tools/new-revize.ps1:585`, `v1.0.0/generovane/tools/new-revize.ps1:588`, `v1.0.0/generovane/tools/rbad-lib.ps1:893`; specifikace § 5.13 a § 5.17, `docs/spec-evidence-a-revize-po-sprintu.md:551`, `docs/spec-evidence-a-revize-po-sprintu.md:690`.

Nástroj poznává nevyplněnou šablonu pouze shodou celého otisku. Poté kontroluje existenci nadpisů a přítomnost značek v nálezech. Neověřuje, že oddíly byly skutečně vyplněny. Ani značky **Místo:** a **Reprodukce:** nemusejí obsahovat žádnou hodnotu.

**Reprodukce:**

1. Nad odevzdaným sprintem spusťte `.\tools\new-revize.ps1 -Priprav -Cesta subagent`.
2. Do připraveného záznamu pouze přidejte jeden prázdný řádek.
3. Bez vyplnění *Nálezů* a *Prověřeno* spusťte `.\tools\new-revize.ps1 -Zaver -Revize R-001`.

Očekává se odmítnutí nevyplněné šablony. Podle kódu projde jako platná revize s nulou nálezů. Samostatně bylo v paměti potvrzeno, že nález s prázdnými `**Místo:**` a `**Reprodukce:**` dostane `MaMisto = true` a `MaReprodukci = true`.

**Dopad:** Neúplný nebo omylem pouze dotčený koncept může být potvrzen jako dokončená revize.

**Doporučení:** Validovat skutečný obsah povinných částí a u výsledku bez nálezů vyžadovat výslovné vyplnění tohoto výsledku.

### [P2] N12 — Pravidla subagenta zakazují podklady potřebné pro revizi návrhu

**Místo:** `v1.0.0/generovane/.claude/agents/rbad-rev.md:18`, `v1.0.0/generovane/dev/revize/README.md:76`, oproti `v1.0.0/generovane/tools/new-revize.ps1:302`, `v1.0.0/generovane/tools/new-revize.ps1:446`; specifikace § 5.16, `docs/spec-evidence-a-revize-po-sprintu.md:662`.

Vstup pro revizi návrhu výslovně dovoluje čtení specifikace a jejích zdrojových REQ/GAP. Definice subagenta i obecná tabulka pravidel revize však bez výjimky zakazují čtení celé evidence. Specifikace i její zdroje přitom leží právě v evidenci.

**Reprodukce:** Připravte revizi příkazem:

```powershell
.\tools\new-revize.ps1 -Priprav -Rozsah navrh -Spec SPEC-00001 -Cesta subagent
```

Porovnejte vzniklý vstup s definicí `rbad-rev`: vstup přikazuje číst `dev/evidence/spec/…` a zdroje, definice čtení `dev/evidence/` zakazuje. Rozpor je doložen texty; skutečná reakce modelu na tyto protichůdné pokyny je **Nepotvrzeno**, subagent nebyl spuštěn.

**Dopad:** Cesta `subagent` nemá jednoznačná pravidla pro povinnou revizi návrhu a může vynechat její hlavní podklady.

**Doporučení:** Doplnit do pravidel REV výslovnou výjimku pro specifikaci a zdrojové záznamy uvedené ve vstupu revize návrhu.

### [P2] N13 — Test deklarující odmítnutí revize jiného sprintu tento případ nezkouší

**Místo:** `tests/test-revize.ps1:360`, `tests/test-revize.ps1:364`, `tests/test-revize.ps1:369`; kontrolovaná větev `v1.0.0/generovane/tools/close-sprint.ps1:475`; specifikace § 5.15, `docs/spec-evidence-a-revize-po-sprintu.md:640`.

Scénář má v názvu „revize jiného sprintu nebo ručně psaná nestačí“, ale vytváří ruční revizi se stejným číslem sprintu `001`. Ta navíc nemá potvrzení `-Zaver`, takže test skončí na neplatnosti revize a větev ověřující cizí sprint se vůbec neprovede.

**Reprodukce:** Přečtěte scénář na řádcích 360–378: jediný záporný pokus používá záznam s **Sprint** `001` proti sprintu `001` a kontroluje zprávu o chybějícím potvrzení. Platná revize jiného sprintu se nevytváří ani nepředává.

Očekává se ověření odmítnutí platné revize patřící jinému sprintu. Skutečně se ověřuje pouze odmítnutí nepotvrzeného ručního záznamu; test by nerozpoznal odstranění kontroly příslušnosti ke sprintu.

**Dopad:** Test dává nepodloženou jistotu o jedné z výslovně požadovaných pojistek uzavření.

**Doporučení:** Doplnit samostatný záporný případ s platně potvrzenou revizí jiného sprintu.

## Prověřeno

- Ověřen HEAD `c4b836d`, stav pracovního stromu, přehled změn a diffy relevantních procesních souborů a testů; zahrnuty i nesledované nové nástroje, šablony a test revizí.
- Přečtena specifikace 0.3 a zadání `docs/zadani-evidence-a-revize.md`; porovnány podmínky schválení, migrace, revize návrhu, snímku stromu, opravných zadání a uzavření sprintu.
- Přečteny hlavní cesty v `rbad-lib.ps1`, `new-zaznam.ps1`, `set-stav.ps1`, `get-otazky.ps1`, `new-sprint.ps1`, `close-sprint.ps1`, `new-revize.ps1`, `set-zadani.ps1`, `check-dev.ps1` a instalátoru. Zkontrolovány související změny řazení a vlastnictví v dalších nástrojích.
- Porovnány šablony čtyř druhů, pravidla evidence a revizí, `generovane/AGENTS.md`, pravidla zadání, definice DEV/REV a změny seedu. Prověřena i práce s dřívějšími otisky šablon a konceptem obsahujícím pouze podsložku podkladů.
- Čtením potvrzeno oddělení běžné migrace od git indexu, odmítnutí migrace s otevřeným sprintem při převodu, zachování `obecne.md` z rozpracované 1.0.0, mapování odpovědí ze souboru otázek a evidence `OTAZKY_NEPREVEDENO`.
- Čtením potvrzeno používání výhradního zámku pro zakládání záznamů, rozšíření čísel zadání a sprintů přes 999, slučování úlomku při opakovaném odevzdání a vracení zadání přes `-Vratit`.
- Přečteny relevantní scénáře instalace, konzistence, souběhu a revizí. `test-revize.ps1` je zapojený do `tests/run.ps1`. Test obnovy po chybě na manifestu kontroluje i zachování staged změn; nepokrývá přerušení úklidu transakce z N1.
- Spuštěn pouze nezapisující `pwsh -NoProfile -File .\tests\test-parser.ps1 -Verze v1.0.0`: všech 16 skriptů má BOM a prošlo parserem v pwsh 7 i Windows PowerShellu 5.1.
- Bez zápisu ověřeny čisté funkce pro prázdnou odpověď, zdroj pouze v závorce, záměnu vnitřní tabulky za registr, escapovanou svislici, otisk revize, prázdné značky nálezu a výjimku ze shody otisku SPEC po revizi bez nálezů. U kontrol s projektovými závislostmi byly použity objekty v paměti.
- Bez zápisu ověřena výchozí CP1250 ve Windows PowerShellu 5.1 a rozdílné dekódování českého souboru UTF-8 bez BOM přes `Get-Content` a `ReadAllText`.
- Nebyly spuštěny instalační ani procesní testy zakládající projekty v TEMP, skutečný Codex ani subagent. Reprodukční postupy měnící soubory nebo ukončující proces jsou popsané pro následné ověření, nebyly provedeny.
- Nebyly čteny zakázané revizní záznamy, `arch-review.md`, obsah `BACKLOG.md` ani soubory s tajemstvími. Nic nebylo změněno, zapsáno ani commitnuto.

## Zařazení

| Nález | Rozhodnutí | Záznam | Stav |
|---|---|---|---|