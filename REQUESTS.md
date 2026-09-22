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
