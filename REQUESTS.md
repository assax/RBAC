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
