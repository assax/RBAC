# Citace autora

Doslovné výroky autora v pořadí, jak zazněly. **Rozhoduje při sporu, co bylo myšleno.**
Nepřepisovat, nepřečíslovávat, nemazat. Odkazuje se na ně jako `cit. N`.

**Číslo se nikdy nebere z paměti** – je to sdílený čítač mezi session a přesně tak vznikají kolize.
Zapisuje se skriptem, který číslo přidělí a hned ověří, že se žádné neopakuje:

```powershell
.\tools\new-citace.ps1 -Text 'doslovny text autora'
```

Ruční zápis je až nouzová varianta; po něm je povinná kontrola, která **musí zůstat prázdná**:

```powershell
Select-String -Path {{KONCEPT}}/citace-autora.md -Pattern '^(\d+)\.' |
  ForEach-Object { $_.Matches[0].Groups[1].Value } |
  Group-Object | Where-Object Count -gt 1
```

Když kontrola něco najde, **hned to přečísluj** na první volné číslo a oprav odkazy `cit. N`
v souborech, které to číslo používaly.

---
