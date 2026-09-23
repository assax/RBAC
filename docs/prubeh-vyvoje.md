# Průběh vývoje v RBAD — diagram

> **Tenhle dokument není autoritativní.** Je to obrazový výklad pro lidi; kanonická pravidla jsou
> v [`v0.14.3/generovane/AGENTS.md`](../v0.14.3/generovane/AGENTS.md) a při rozporu platí ona.
> Diagramy popisují verzi **0.14.3** a udržují se podle změn. Souvislý text je
> v [jak-to-funguje.md](jak-to-funguje.md).

Diagramy jsou v Mermaidu: vykreslí je GitHub, GitLab i náhled Markdownu ve VS Code.
Oranžově jsou místa, kde pravidla dnes nejsou jednoznačná; každé odkazuje na položku
v [BACKLOG.md](../BACKLOG.md).

| Barva | Kdo |
|---|---|
| šedá | autor — rozhoduje o obsahu a chování |
| fialová | ARCH — architekt: koncept, zadání, převzetí |
| zelená | DEV — vývojář: kód, sprinty, BACKLOG, BUGS |
| červená | REV — revizor: nezávislá kontrola, nic neopravuje |
| oranžová | nejasné místo v pravidlech |

## 1. Od podnětu po vydání

```mermaid
flowchart TD
    classDef autor fill:#4a4a48,stroke:#9a9a96,color:#ffffff
    classDef arch fill:#3c3489,stroke:#8f87ee,color:#ffffff
    classDef dev fill:#085041,stroke:#1d9e75,color:#ffffff
    classDef rev fill:#712b13,stroke:#d85a30,color:#ffffff
    classDef gap fill:#633806,stroke:#ef9f27,color:#fac775

    ROLE(["Předpoklad: session drží role na pokyn autora<br/>claim-role.ps1 · token držení"]):::autor

    P0(["Autor: podnět v chatu"]):::autor
    P1["ARCH: citace doslova<br/>new-citace.ps1 → cit. N"]:::arch
    P2["Jaký je to podnět?<br/>rozcestí bez pravidla · BACKLOG 36"]:::gap

    ROLE -.-> P0
    P0 --> P1 --> P2

    %% --- větev chyby ---
    P2 -->|"hlášení chyby<br/>zpráva začíná bug:"| B1["DEV: zápis do BUGS.md<br/>jen zapsat, neopravovat"]:::dev
    B1 --> B2(["Autor: „oprav“"]):::autor

    %% --- větev změny k rozboru ---
    P2 -->|"změna, která potřebuje rozbor"| C1["DEV: rozbor v BACKLOG.md<br/>dopady, varianty, otázky N.M"]:::dev
    C1 --> C2(["Autor: odpovědi N.M<br/>„pusť sprint“"]):::autor

    %% --- větev rozhodnutí o obsahu ---
    P2 -->|"rozhodnutí o obsahu"| K0{"Mění chování,<br/>formát, rozsah?"}:::arch
    K0 -->|ano| K1["ARCH: návrh a varianty"]:::arch
    K1 --> K2(["Autor rozhodne"]):::autor
    K2 --> K3
    K0 -->|"ne — technické"| K3["ARCH: rozhodnutí do concept/<br/>co a proč"]:::arch
    K3 --> Z1["ARCH: sebestačné zadání Z-NNN<br/>Cíl · Proč · Podklady · Hodnoty ·<br/>Mimo rozsah · Hotovo, když<br/>stav čeká · Revize 1"]:::arch
    Z1 --> Z2["Kdo zadání schvaluje?<br/>sebestačnost nikdo nekontroluje<br/>BACKLOG 36"]:::gap
    Z2 --> Z3["ARCH: registr zadání<br/>sync-zadani.ps1"]:::arch
    Z3 --> F0{"DEV volný?"}:::arch
    F0 -->|"ne — běží jiný cíl"| F1["ARCH: zařadit do FRONTA.md<br/>rozběhnutý sprint se nepřerušuje"]:::arch
    F1 --> F2
    F0 -->|ano| F2["ARCH: předání DEV<br/>zpráva + přihlášení k oznámení<br/>o dokončení"]:::arch

    %% --- sprint ---
    B2 --> S0
    C2 --> S0
    F2 --> S0
    S0["DEV: new-sprint.ps1<br/>rozsah Z-NNN / BACKLOG N / BNNN<br/>task → v práci"]:::dev
    S0 --> S0G["registr se nesrovná<br/>BACKLOG 33"]:::gap
    S0G --> S1["DEV: krátký pracovní cyklus<br/>viz diagram 2"]:::dev
    S1 --> S2["DEV: close-sprint.ps1<br/>Výsledek, archiv, CHANGELOG Nevydáno<br/>task → hotovo"]:::dev
    S2 --> S2G["tokeny ani průběh se nezapíší<br/>BACKLOG 34, 35"]:::gap
    S2G --> S3["DEV: check-dev.ps1<br/>pak oznámení zadavateli"]:::dev

    %% --- převzetí ---
    S3 --> V0{"ARCH ověří<br/>Hotovo, když"}:::arch
    V0 -->|"nesedí"| V2["ARCH: vráceno<br/>důvod do Výsledku, task → v práci<br/>DEV pokračuje v témže sprintu"]:::arch
    V0 -->|"sedí"| V1["ARCH: převzato"]:::arch

    %% --- vydání a revize ---
    V1 --> R0(["Autor: „vydej“"]):::autor
    R0 --> R1["REV: nezávislá revize<br/>jiný model, čerstvá session<br/>dev/revize/R-NNN"]:::rev
    R1 --> R2["ARCH: zařadí nálezy<br/>Z-NNN, nebo žádost DEV do BUGS"]:::arch
    R2 -.-> R4["nové Z-NNN začíná<br/>v kroku zadání výš"]:::arch
    R1 --> R3["DEV: vydání<br/>SemVer, CHANGELOG, tag"]:::dev
```

## 2. Uvnitř sprintu — krátký pracovní cyklus DEV

```mermaid
flowchart TD
    classDef autor fill:#4a4a48,stroke:#9a9a96,color:#ffffff
    classDef arch fill:#3c3489,stroke:#8f87ee,color:#ffffff
    classDef dev fill:#085041,stroke:#1d9e75,color:#ffffff

    S0["new-sprint.ps1 · task v práci"]:::dev
    S1["kód"]:::dev
    S2["lokální build a testy<br/>na CI se nečeká"]:::dev
    S3{"zelené?"}:::dev
    S4["commit jen vlastních cest<br/>git commit -- cesty<br/>hook check-vlastnictvi.ps1"]:::dev
    S5{"cíl hotový?"}:::dev
    S6["close-sprint.ps1"]:::dev

    S0 --> S1 --> S2 --> S3
    S3 -->|ne| S1
    S3 -->|ano| S4 --> S5
    S5 -->|ne| S1
    S5 -->|ano| S6

    %% vratné a trvalé technické rozhodnutí
    S1 -.->|"technické rozhodnutí"| T1["rozhodne sám<br/>trvalé → ARCHITEKTURA.md"]:::dev
    T1 -.-> S1

    %% chybí údaj
    S1 -.->|"v zadání chybí údaj"| Q1["žádost ve statusu DEV"]:::dev
    Q1 -.-> Q2["ARCH doplní zadání<br/>Revize +1"]:::arch
    Q2 -.-> S1

    %% chybí rozhodnutí autora
    S1 -.->|"chybí rozhodnutí o chování"| Q3["task blokováno<br/>bod do OTEVRENE.md<br/>pokračuje jinou částí"]:::dev
    Q3 -.-> Q4(["Autor rozhodne"]):::autor
    Q4 -.-> S1
```

## Kde co leží

| Krok | Soubor nebo nástroj | Zapisuje |
|---|---|---|
| citace podnětu | `concept/citace-autora.md` přes `new-citace.ps1` | ARCH |
| rozhodnutí o obsahu | `concept/**` | ARCH |
| zadání | `dev/zadani/Z-NNN-*.md` | ARCH; DEV jen `Stav`, `Výsledek`, `Vazba` |
| registr zadání | `dev/zadani/README.md` přes `sync-zadani.ps1` | ARCH; DEV jen řádek svého tasku |
| fronta | `dev/zadani/FRONTA.md` | ARCH; DEV jen `Stav` a `Výsledek` |
| rozbor změny | `BACKLOG.md` | DEV |
| chyba | `BUGS.md` | DEV |
| sprint | `dev/sprint-NNN-*.md` → `dev/sprinty/` přes `new-sprint.ps1`, `close-sprint.ps1` | DEV |
| otevřené body | `dev/OTEVRENE.md` | DEV |
| technická rozhodnutí | `ARCHITEKTURA.md` | DEV |
| revize | `dev/revize/R-NNN-*.md` | REV; ARCH jen tabulku zařazení |

## Nejasná místa

- **Rozcestí podnětu a schválení zadání** ([BACKLOG 36](../BACKLOG.md)) — pravidla neříkají, kdy
  podnět jde přes rozbor v `BACKLOG.md` a kdy rovnou do zadání `Z-NNN`, ani co přesně autor
  schvaluje. Sebestačnost zadání nikdo nekontroluje.
- **Registr po zahájení sprintu** ([BACKLOG 33](../BACKLOG.md)) — task přejde na `v práci`,
  registr zůstane `čeká`.
- **Tokeny a průběh sprintu** ([BACKLOG 34, 35](../BACKLOG.md)) — při uzavření se nezapíše
  skutečná spotřeba ani průběh.
