# Zadání: push po uzavření sprintu a jeden commit za zadání (BACKLOG 57)

| | |
|---|---|
| **Pro** | session RBAD (rozpracovaná verze `v1.0.0/`), úkoly dělá subagent s čerstvým kontextem |
| **Zdroj** | [BACKLOG.md](../BACKLOG.md) položka 57, oddíl *Návrh ARCH* (A, B) a *Otázky na autora* |
| **Rozhodl** | autor 2026-12-03: *„ano, souhlasím se všemi doporučeními“* (57.1–57.4), pokyn „pusť sprint“ |
| **Ověření** | dílčí: `pwsh -NoProfile -File .\tests\<sada>.ps1 -Jen '<regex>'`; plné: `pwsh -NoProfile -File .\tests\run.ps1` |

Jedna dávka, tři části. Zadání je sebestačné; BACKLOG číst nemusíš, hodnoty jsou opsané tady.

## Proč

V projektu symbolon se ztratily tři týdny historie gitu, protože pravidlo „nepushovat bez výslovného
pokynu, ani na `dev`“ způsobilo, že commity byly jen na jednom disku. Autor chce pravidelný push
a čitelnou historii: jeden commit za jedno zadání `Z-NNN`. Slučování commitů zpětně (`git reset --soft`)
nejde, protože hash commitu zadání zapisuje `set-zadani.ps1` do zadání a do tabulky *Průběh zadání*
a revize se odkazuje na revidovaný commit. Čitelnost se proto zajistí **dřív, než na commit
cokoli odkáže**.

## Část A — push po uzavření sprintu

1. `v1.0.0/generovane/AGENTS.md` § *Větve*: řádek „**Nepushovat bez výslovného pokynu autora.**“
   nahraď pravidlem:
   - **Jedno uzavření sprintu = jeden push `{{VETEV_VYVOJ}}`.** Po `close-sprint.ps1 -Faze uzavreni`
     ARCH commitne uzávěrku (`Sprint NNN: uzavřeno`) a pushne `git push origin {{VETEV_VYVOJ}}`.
   - Subagenti (`rbad-dev`, `rbad-rev`) nepushují nikdy.
   - Nepushuje se, když uzavření neprošlo.
   - `{{VETEV_VYDANI}}` a značky jen při vydání na pokyn autora.
   - Krátce proč (ztráta historie, která byla jen na jednom disku), jednou větou.
2. Skript **nepushuje** (platí zásada „skript nikdy sám necommituje“). `close-sprint.ps1 -Faze uzavreni`
   na konci úspěšného běhu vypíše dva řádky: příkaz pro commit uzávěrky (s cestami, které uzavření
   změnilo) a příkaz `git push origin <vývojová větev>`. Název větve vezmi tak, jak ho nástroje už
   znají (zástupný symbol `{{VETEV_VYVOJ}}` v šabloně, nebo manifest `dev/.rbad.json`, `hodnoty.VETEV_VYVOJ`);
   podívej se, jak to dělají jiné nástroje, a drž se toho.
3. `check-dev.ps1`: **varování** (ne chyba), když není otevřený sprint a vývojová větev má commity, které
   nejsou na `origin/<větev>` (`git rev-list --count origin/<větev>..<větev>`). Nic nestahuje (`fetch` ne).
   Když `origin` nebo sledovaná větev neexistuje, kontrolu tiše přeskoč.
4. `rbad-dev.md` „Nepushuj.“ a zákaz pushe v `rbad-rev.md` a `new-revize.ps1` zůstávají.
5. Sjednoť zmínky v `generovane/dev/README.md`, `docs/jak-to-funguje.md` a `docs/prubeh-vyvoje.puml`
   (krok uzavření sprintu), pokud o pushi nebo uzávěrce mluví.

## Část B — jeden commit za zadání

1. `AGENTS.md` § *Sprint*, *Ověřování ve sprintu* bod 1: místo „commit“ napiš, že po zadání vznikne
   **právě jeden commit** se zprávou `Z-NNN: <název zadání>` (kód a testy toho zadání; procesní soubory
   ne). Průběžné commity během zadání se nedělají. Jednou větou proč: v 1.0.0 zapisuje kód jen jeden
   subagent, takže ochrana průběžnými commity není potřeba, a hash commitu zadání je odkaz v záznamech.
2. **Procesní zápisy** (zadání: Stav, Výsledek, Vazba; záznam sprintu; úlomek změn) jdou do commitu
   `Sprint NNN: odevzdáno` po `close-sprint.ps1 -Faze odevzdani`. Do commitu zadání nepatří.
   Opakované odevzdání po opravách: `Sprint NNN: odevzdáno (kolo k)`.
3. **Opravy** (regrese z plného ověření, oprava nálezu revize): vlastní commit `Z-NNN: oprava <co>`,
   u nálezu `Z-NNN: oprava R-NNN Nk`. Oprava, která sahá do víc zadání: `Z-031, Z-032: oprava <co>`.
4. `set-zadani.ps1 -Stav hotovo -Commit <hash>`: ověř, že commit existuje a jeho první řádek začíná
   `<Id>: `. Opakované volání nad hotovým zadáním (připisuje commit opravy) přijme i commit, jehož
   seznam zadání před `: oprava` obsahuje `<Id>`. Jinak chyba s jednou větou, jak commit pojmenovat
   (`git commit --amend -m …` u posledního commitu).
5. `close-sprint.ps1 -Faze odevzdani`: v rozsahu od **Výchozího commitu** sprintu po HEAD ověř, že
   - každé zadání sprintu ve stavu `hotovo` má **právě jeden** commit `Z-NNN: ` bez slova `oprava`,
   - hash zapsaný u zadání v *Průběhu zadání* je ten commit (případně s připsanými opravami),
   - každý commit `…: oprava` jmenuje jen zadání tohoto sprintu.
   Porušení je **chyba** (odevzdání neprojde) s jednou větou, co přejmenovat. Commity, které zadání
   neoznačují (ARCH: evidence, záznam revize), nekontroluj.
6. `rbad-dev.md`: pravidla commitů z bodů 1–3 stručně, s příkladem historie sprintu:
   `Z-031: …`, `Z-032: …`, `Sprint 012: odevzdáno`, `Z-032: oprava R-005 N1`, `Sprint 012: odevzdáno (kolo 2)`.
7. Sjednoť `generovane/dev/README.md`, `generovane/dev/zadani/README.md` a `docs/jak-to-funguje.md`.

## Část C — vlastník `dev/revize/.gitignore`

Rozpor: `install.ps1` (kolem ř. 786) říká, že soubor není generovaný a projekt si do něj smí připsat
pravidla; `check-vlastnictvi.ps1` (ř. 64) ho má jako `rbad` (nikdo nepíše). Oprava: vlastník je `ARCH`.
- `check-vlastnictvi.ps1`: řádek pro `^dev/revize/\.gitignore$` s `Kdo = 'arch'`, popis „pravidla
  ignorování revizí; řádek `prace/` hlídá instalátor“. Musí zůstat před obecným `^dev/revize/`.
- `AGENTS.md` tabulka *Vlastnictví souborů* řádek 6: přidej `dev/revize/.gitignore`.
- Zkontroluj, že `check-dev.ps1` (ř. ~527) a komentář v `install.ps1` tomu odpovídají.

## Testy

- Každá část dostane scénáře, které **na dnešním kódu selžou** (ověř to před opravou) a po opravě
  projdou: A — výpis příkazu push při uzavření, varování `check-dev` o nepushnutých commitech (testovací
  repo s holým `origin` v dočasné složce) a tichý přeskok bez `origin`; B — `set-zadani` odmítne commit
  se špatnou zprávou a přijme správný i opravu; odevzdání odmítne zadání se dvěma commity, s chybějícím
  commitem a s opravou cizího zadání; C — `check-vlastnictvi -Show` vrátí pro `dev/revize/.gitignore`
  vlastníka `arch`.
- Existující scénáře, které volají `set-zadani` s libovolným hashem, uprav tak, aby dělaly skutečné
  commity se správnou zprávou. Neoslabuj jejich kontroly.
- Na konci celé `tests/run.ps1` musí projít.

## Pravidla pro práci

- Pracuje se jen v `v1.0.0/`, `tests/`, `docs/jak-to-funguje.md`, `docs/prubeh-vyvoje.puml`
  a `CHANGELOG.md` (sekce `[Nevydáno]`, položky s odkazem „BACKLOG 57“). Vydané složky, `revize/**`,
  `BACKLOG.md`, `REQUESTS.md` a ostatní `docs/` se nemění.
- Soubory měň **jen nástroji Edit a Write**, ne shellovým skriptem (`Replace`, `WriteAllText`,
  `Set-Content`, `sed -i`, heredoc s kódem). V shellu spouštěj jen jednoduché příkazy (`pwsh -File …`,
  `git`, `grep`); delší logiku napiš do souboru a spusť ho.
- `.ps1` v UTF-8 **s BOM**, Markdown a JSON bez BOM, konce řádků jen LF. Řádky v Markdownu do 100 znaků.
- Nic se necommituje. Nic mimo repozitář se nemění (dočasné projekty testů jsou v TEMP).
- Volba, kterou zadání nerozhoduje a jde vrátit, se udělá a zapíše do zprávy. Obsahová nebo nevratná
  volba se nedělá: zastav se a vrať přesnou otázku.

## Opravy po revizi R-004

Záznam: `revize/R-004-2026-12-03-sprint-push-a-commit-za-zadani.md` (nálezy včetně reprodukcí,
jen čti). Opravit všech šest, pro každý nejdřív scénář, který na dnešním kódu selže:

- **N1:** zkratka jediného zadání v `close-sprint.ps1 -Faze odevzdani` zapíše nalezený commit
  zadání do *Průběhu zadání* (sloupec Commit) i do pole Výsledek zadání. Výjimka `-BezZapisu` pak
  není potřeba; odstraň ji, pokud nic jiného nepotřebuje. Scénáře: `-Jedine` → `-Vratit` →
  `Z-001: oprava …` přes `set-zadani` projde; `-Jedine` → `-Pridat` → další odevzdání projde.
- **N2:** commit, jehož zpráva jmenuje víc zadání (`Z-001, Z-002: …`) bez slova `oprava`, je při
  odevzdání chyba s návodem na přejmenování; `set-zadani` ho také nepřijme.
- **N3:** `install.ps1` po `-Update`, který založil nebo doplnil `dev/revize/.gitignore`, ve
  výpisu doporučí dva commity: generované soubory zvlášť a `.gitignore` zvlášť s rolí ARCH
  (`git -c rbad.role=arch commit -m … -- dev/revize/.gitignore`). Výjimka v hooku se nezavádí.
  Test skutečným commitem s nainstalovaným hookem: oba doporučené commity projdou.
- **N4:** opravné commity se kontrolují i bez hotových zadání; prázdný seznam přeskočí jen
  kontrolu hlavních commitů.
- **N5:** Výchozí commit musí existovat a být předkem HEAD (`git merge-base --is-ancestor`), jinak
  chyba. Celá historie `HEAD` se bere jen tehdy, když pole výslovně říká, že sprint začal bez
  commitu (podívej se, co tam v tom případě zapisuje `new-sprint.ps1`). Chybějící nebo
  poškozené pole je chyba.
- **N6:** název větve ve vypsaném `git push` (`close-sprint.ps1`) i ve varování `check-dev.ps1`
  dej do jednoduchých uvozovek se zdvojeným `'`. Test s názvem `dev$work`.

Pak celé `tests/run.ps1`. Položku v `CHANGELOG.md` [Nevydáno] doplň jen tam, kde se mění
popsané chování. Platí pravidla pro práci výš.

## Výstup

Zpráva pro ARCH česky: co je hotové po částech (soubor:řádek), důkaz, že nové scénáře před opravou
selhaly (citace výpisu), výsledek `tests/run.ps1`, volby udělané bez zadání, otevřené otázky.
