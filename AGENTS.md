# Pokyny pro agenty — RBAD

Referenční podoba procesu, kterým se v těchto projektech vyvíjí s více agenty. Tady se flow
**udržuje**; do projektů se **instaluje**. Rozcestník je [README.md](README.md).

Tenhle soubor platí pro práci **na RBAD samotném**. Pravidla, která se instalují do projektů,
jsou v šabloně `vX.Y.Z/generovane/AGENTS.md` — ta se odsud needitují, mají vlastní životní cyklus.

## Zdroje pravdy

| Co | Soubor |
|---|---|
| plánované změny, nálezy, požadavky | [BACKLOG.md](BACKLOG.md) |
| příchozí žádosti z jiných projektů | [REQUESTS.md](REQUESTS.md) |
| co se změnilo, po verzích | [CHANGELOG.md](CHANGELOG.md) |
| naměřená data procesu | [MERENI.md](MERENI.md) |
| nezávislé revize frameworku | [revize/](revize/), [arch-review.md](arch-review.md) |
| pravidla pro práci tady | tenhle soubor |

Nic z toho se nekopíruje mezi soubory. Každá věc má jeden kanonický soubor a ostatní na něj odkazují.

## Režim BACKLOG — kód se nemění bez pokynu

Každý požadavek, nález revize nebo návrh se **nejdřív zapíše do `BACKLOG.md`** a rozebere.
Implementovat se začne teprve, až autor řekne **„pusť sprint“** nebo **„zapracuj změny“**.

To platí i pro zjevně správné opravy. Zapsat nález a čekat je správný výsledek, ne polovičatá práce.
Výjimkou je jen bod, který autor v téže zprávě výslovně označí k opravě.

Žádost přiletěvší z jiného projektu se zapíše do `REQUESTS.md`, **ověří se** a teprve ověřená
se přetřídí do `BACKLOG.md`; žádost pak dostane odkaz na číslo položky. Ověřením se často
ukáže, že je problém jinde nebo širší, než hlásí zdroj.

Hotová položka se z `BACKLOG.md` **nemaže** — dostane stav `hotovo` a odkaz do `CHANGELOG.md`.
Otázky na autora mají stálé číslo „změna.otázka“ (26.3) a nepřečíslovávají se.

## Verzované složky

```
vX.Y.Z/          install.ps1 + generovane/ + seed/ — jedna verze frameworku
```

- **Vydaná složka se už nemění.** Je to referenční snapshot, proti kterému se dá porovnávat.
- Pracuje se vždy v **nejvyšší** složce; ta je rozpracovaná a odpovídá sekci `[Nevydáno]`.
- Hodnota `$RBADVerze` v `install.ps1` se musí shodovat s názvem složky.
- Nová verze vzniká kopií té předchozí v samostatném commitu, ať je diff čitelný.

Semver: **major** = rozbije existující projekt (přejmenování rolí či souborů), **minor** = nové
pravidlo nebo soubor, **patch** = formulace a opravy.

## Co se needituje

- **`vX.Y.Z/` u vydané verze.** Oprava patří do rozpracované složky, ne zpětně do vydané.
- **Procesní soubory uvnitř nainstalovaných projektů.** Opravují se tady a do projektu se vrací
  přegenerováním přes `-Update`. Tím se zlepšení sbírají na jednom místě a nedriftují po projektech.
- **`revize/**` a `arch-review.md`.** Revize je záznam stavu k datu; nálezy se nepřepisují,
  vyřizují se položkou v `BACKLOG.md`.

## Instalace a migrace projektů

`{{RBAD_CESTA}}` v šablonách míří na **kořen tohoto repozitáře**, ne na složku verze — cesta
uložená v projektu tak přežije vydání nové verze.

Každá instalace si drží svoji verzi v manifestu `dev/.rbad.json`. Migrace je proto **řízená**:
spustí se `install.ps1 -Update` z té složky `vX.Y.Z/`, na kterou se má projekt dostat. Instalátor
porovná verzi v manifestu s vlastní a migraci ohlásí; downgrade bez `-Force` odmítne.

```powershell
.\v1.0.0\install.ps1 -Target <projekt> -Update
```

## Testy ve sprintu

- **DEV pouští jen dílčí testy** toho, čeho se jeho práce týká: dotčené sady, případně
  s `-Jen '<regex>'`. Důkaz, že test selže na kódu před změnou, stačí u nových scénářů.
- **Celou sadu pouští ARCH, jednou na konci** sprintu nebo opravného kola. Sady pouští
  **paralelně**, každou zvlášť, protože jsou na sobě nezávislé.
- Regresi z celé sady ARCH **vrátí DEV** k opravě a pak pustí znovu jen dotčené sady, nakonec
  celou sadu.

## Texty a příkazy

Skripty `.ps1` se zapisují v **UTF-8 s BOM** — bez něj je Windows PowerShell 5.1 čte v systémové
kódové stránce a diakritika rozbije parsování. Markdown a JSON zůstávají bez BOM. Hlídá to
`tests/test-parser.ps1`, který ověří i průchod parserem v pwsh 7 i v PS 5.1.

Česky. Příkazy v dokumentaci musí jít **zkopírovat a spustit** — pozor na cesty s `\t`, `\n`, `\v`
a podobnými sekvencemi, které umí rozžrat generátor textu. V souborech nesmí být žádný řídicí
znak kromě LF; konce řádků drží `.gitattributes` na LF bez ohledu na `core.autocrlf`.

Co je projektově specifické, patří do zástupných symbolů `{{…}}`, ne natvrdo do šablony.

## Git

Commit zmrazení, kopie nové verze a obsahová změna jsou **tři různé commity**. Přesun souborů
dělej přes `git mv`, ať zůstane rename čitelný. Skripty frameworku nic necommitují samy.
