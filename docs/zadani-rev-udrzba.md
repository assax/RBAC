# Zadání: revize v rozsahu údržba

| | |
|---|---|
| **Pro** | session RBAD (rozpracovaná verze `v1.0.0/`) |
| **Zdroj** | [napady-z-harness-engineeringu.md](napady-z-harness-engineeringu.md) bod 4; rozhovor s autorem 2026-10-08 |
| **Rozhodl** | autor: kdy (po minor verzi), kdo (subagent běžně, GPT externě na milníku), výstup (položky, ne sprint) |
| **Revize** | 1 |
| **Závislost** | nezávislé; s hotovým `check-kod.ps1` (zadání *invarianty kódu*) se mechanická část údržby zúží, ale zadání na něm nestojí |

## Cíl

Revizor (`REV`) má vedle dnešního rozsahu **chování** druhý rozsah **údržba**: po vydání minor verze
se podívá zpět na kód a dokumentaci, najde, co zestárlo nebo se rozlezlo, a zapíše to jako položky
`P-NNN` se zdrojem `udrzba`. Nic neopravuje, nic nemá přednost před prací autora.

## Proč

Nic v RBAD se nedívá zpět. Archiv sprintů se záměrně nečte (správně), `ARCHITEKTURA.md` píše ARCH
podle toho, co mu subagent řekl, a kód mezitím žije svým životem. Symbolonu za 26 dní vyrostl
soubor o 6 459 řádcích, který nikdo neplánoval. Článek o harness engineeringu popisuje totéž jako
entropii: model napodobuje vzory, které v repu vidí, slabý vzor se rozmnoží, a ruční úklid
neškáluje; řešením jsou periodické agentní běhy, které hlásí odchylky a otevírají cílené opravy.

Dva důvody pro jiného dodavatele na milníku: model **své vlastní vzory nevidí jako vzory**
(stejná rodina, která kód psala, najde duplicitu, ale ne „tohle se takhle normálně nedělá“),
a zkušenost autora: revize GPT nad kódem od Claude (R-001 v Symbolonu, dva reprodukované P1)
fungují dobře.

## Konkrétní hodnoty

### 1. Dva rozsahy revize

Do `dev/revize/README.md` (generovaný) tabulka:

| | Rozsah **chování** (dnešní) | Rozsah **údržba** (nový) |
|---|---|---|
| Kdy | před vydáním · po změně procesu · po sprintu s protokolem, ukládáním, bezpečností · na pokyn autora | **po vydání minor verze** (`X.Y.0`) · na pokyn autora · ARCH smí spustit i mimo, když vidí důvod (zapíše proč) |
| Co hledá | rozpor mezi tím, co je napsané, a tím, co se děje | co zestárlo nebo se rozlezlo: viz sekce 2 |
| Důkaz u nálezu | reprodukce (příkaz, vstup, výsledek) | **místo** (soubor a řádky, nebo dva soubory, které si odporují); reprodukce není co |
| Priorita | P1–P3 podle dopadu | návrh priority pro frontu: `vysoka` (blokuje srozumitelnost nebo roste rychle), `bezna`, `nizka` |
| Výstup | záznam `R-NNN` + zařazení ARCH do `B-NNN`/`P-NNN`/`Z-NNN` | záznam `R-NNN` + **každý nález jako položka `P-NNN` se zdrojem `udrzba R-NNN`** (zakládá ARCH při zařazení, viz sekce 4) |
| Kdo | jiný model s čerstvým kontextem, ideálně jiný dodavatel | **běžně subagent `rbad-rev`** (čerstvý kontext stačí); **na milníku externí session jiného dodavatele**, viz sekce 3 |

Název souboru záznamu: `R-NNN-YYYY-MM-DD-udrzba-<verze>.md`; čítač `R-NNN` je společný pro oba rozsahy.

### 2. Co údržbová revize kontroluje

Pevný seznam, aby dva běhy byly srovnatelné; revizor projde všechny body a u každého napíše
*nic*, nebo nálezy:

1. **Dokumentace proti kódu**: `{{ARCHITEKTURA}}` (struktura, trvalá rozhodnutí, invarianty)
   a `README.md` říkají něco, co v kódu není, nebo kód dělá něco, co tam chybí.
2. **Duplicitní pomocné funkce a vzory**: totéž napsané dvakrát na různých místech; lokální
   helper, kde existuje sdílený.
3. **Osiřelé věci**: testy bez testovaného kódu, kód bez volání, soubory, na které nic neodkazuje,
   zapnuté přepínače a zástupné implementace, které měly být dočasné.
4. **Velikost a směr**: soubory, které od poslední údržby nejvíc narostly; závislosti proti směru
   deklarovanému v architektuře (je-li `check-kod.ps1`, jen to, co neumí: úsudek, ne čísla).
5. **Rozlezlý slabý vzor**: idiom, který se opakuje a je horší než to, co repo jinde používá
   (chybové hlášky bez kontextu, `any`, kopírované konstanty, ad hoc parsování).
6. **Evidence**: položky v `rozpracovano/` starší než 30 dní bez pohybu; zadání `čeká` bez sprintu
   déle než 30 dní; otevřené otázky bez odpovědi. Jen výčet, rozhoduje autor.
7. **Dluh zapsaný v kódu**: `TODO`, `FIXME`, `HACK` bez čísla položky.

Záznam má na konci **tabulku trendů**: řádky `soubory nad 1000 řádků`, `TODO bez čísla`,
`položky > 30 dní`, hodnoty teď a při minulé údržbě (z minulého záznamu `R-NNN-…-udrzba-…`).
To je jediný případ, kdy revizor čte předchozí revizi.

### 3. Kdo revizi dělá

- **Výchozí: subagent `rbad-rev`** spuštěný ARCH po vydání minor verze, stejný mechanismus jako
  dnes (`dev/revize/README.md`, závěrečná zpráva, commit jen svého záznamu).
- **Milník: externí session jiného dodavatele.** Milník je: každá třetí minor verze od poslední
  externí údržby, první veřejné vydání, nebo pokyn autora. ARCH to pozná z hlavičky poslední
  externí údržby (pole *Model*). Postup pro externí session: stejný `dev/revize/README.md`,
  pracuje nad **klonem nebo worktree** (ne nad živým stromem, poučení z R-001), záznam zapíše
  do `dev/revize/` a commitne jen jeho.
- Model vždy do hlavičky záznamu (už je zvykem).

### 4. Co s nálezy

- Revizor **nezakládá položky** (nemá do `dev/pozadavky/` psát); nálezy jsou v záznamu v tabulce
  s navrženou prioritou.
- ARCH při zařazení založí `new-polozka.ps1 -Druh pozadavek -Zdroj 'udrzba R-NNN' -Nazev …` pro
  každý nález, který nezamítne; zamítnuté nálezy dostanou v tabulce *Zařazení* důvod.
- **Údržbové položky nemají přednost.** Do dávky sprintu je ARCH přidává jen jako doplněk
  k práci autora (např. nejvýš jedna na sprint, pokud autor neřekne jinak). Sprint složený jen
  z údržby jen na výslovný pokyn autora. Jinak si proces vyrábí práci sám pro sebe.
- Mechanicky opravitelný nález (přejmenování, přesun) ARCH rovnou převede na zadání s `Ověření`;
  nález vyžadující rozhodnutí (rozdělit soubor jak?) jde autorovi jako otázka `N.M` v položce.

### 5. Změny v RBAD

- `v1.0.0/generovane/dev/revize/README.md`: sekce *Dva rozsahy*, seznam ze sekce 2, pravidla ze
  sekcí 3 a 4, šablona záznamu údržby (hlavička + sedm bodů + tabulka trendů + tabulka *Zařazení*).
- `v1.0.0/generovane/.claude/agents/rbad-rev.md`: odstavec „rozsah ti řekne ARCH při spuštění:
  *chování*, nebo *údržba*; u údržby projdi všech sedm bodů a nic nereprodukuj, dokládej místem“.
- `v1.0.0/generovane/AGENTS.md` (nebo `dev/README.md` po zkrácení): v odstavci o revizi jeden
  řádek „údržba po minor verzi, položky bez přednosti“.
- `v1.0.0/generovane/tools/new-polozka.ps1`: `-Zdroj` přijímá `udrzba R-NNN` (dnes jen volný text,
  ověřit, že tvar projde a že `INDEX.md` zdroj ukazuje).
- `v1.0.0/generovane/tools/check-dev.ps1`: varování, když poslední minor vydání v `CHANGELOG.md`
  je starší než poslední záznam údržby o víc než jednu minor verzi (tj. údržba se vynechala).
  Jen varování, `-Strict` z něj dělá chybu.
- `docs/jak-to-funguje.md`: odstavec *Údržba* v části o revizi.
- `CHANGELOG.md` § Nevydáno, *Přidáno*.
- Testy (`tests/test-konzistence.ps1` nebo nová sada): (a) `check-dev` varuje při vynechané
  údržbě a mlčí, když údržba proběhla; (b) `new-polozka -Zdroj 'udrzba R-004'` založí položku
  a `INDEX.md` zdroj ukazuje; (c) lint textů nad novou šablonou.

## Podklady

- `v1.0.0/generovane/dev/revize/README.md` – dnešní pravidla a šablona.
- `v1.0.0/generovane/.claude/agents/rbad-rev.md`.
- `C:\MyWork\_project\symbolon\dev\revize\R-001-2026-10-05-pred-vydanim.md` – vzor záznamu
  chování od GPT; tabulka *Zařazení* na konci je to, co ARCH doplňuje.
- `REQUESTS.md` záznam z 2026-10-05 (revize nad živým stromem) – důvod pro klon/worktree
  u externí session.
- `v1.0.0/generovane/tools/check-dev.ps1` – kam přidat varování; čtení `CHANGELOG.md` kvůli
  poslední verzi.

## Hotovo, když

- [ ] `dev/revize/README.md` má oba rozsahy, seznam sedmi bodů, pravidlo o přednosti a šablonu
      záznamu údržby s tabulkou trendů.
- [ ] `rbad-rev.md` umí oba rozsahy podle pokynu ARCH.
- [ ] `check-dev.ps1` varuje při vynechané údržbě; test to dokládá.
- [ ] `new-polozka.ps1 -Zdroj 'udrzba R-NNN'` funguje a je vidět v `INDEX.md`.
- [ ] Zkušební běh: subagent `rbad-rev` v rozsahu údržba nad klonem Symbolonu (0.60.0) vrátí
      záznam se všemi sedmi body a tabulkou trendů; výsledek přiložit k CHANGELOGu jako důkaz,
      že šablona jde vyplnit.
- [ ] Celá sada RBAD zelená (kromě známého selhání souběhu A01).

## Mimo rozsah

- Automatické opravy čehokoli; revizor dál nic nemění.
- Mechanické kontroly velikosti a směru (`check-kod.ps1`, samostatné zadání).
- Pravidla pro paralelní revize nebo víc revizorů najednou.
- Rozhodnutí, které nálezy z prvního zkušebního běhu se v Symbolonu udělají – to je autorovo.
