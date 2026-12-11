# Get-M365UserReport

Exports a CSV report of Microsoft 365 users: display name, UPN, mail, account status, user type, assigned licenses and **last sign-in time**.

## Requirements

- PowerShell 7+ (or Windows PowerShell 5.1)
- `Microsoft.Graph.Authentication` and `Microsoft.Graph.Users` modules
- Graph scopes `User.Read.All` and `AuditLog.Read.All` (sign-in activity needs Entra ID P1 or P2)

## Parameters

| Parameter | Description |
|---|---|
| `-OutputPath` | CSV path. Defaults to `.\M365_User_Report_<yyyyMMdd>.csv` |
| `-Filter` | Optional OData filter, for example `accountEnabled eq true` |
| `-LicensedUsersOnly` | Only include users with at least one assigned license |

## Usage

```powershell
# All users, default output (current folder)
.\Get-M365UserReport.ps1

# Licensed users in Sales, custom path
.\Get-M365UserReport.ps1 -Filter "department eq 'Sales'" -LicensedUsersOnly -OutputPath D:\Reports\Sales.csv
```

---

<sub>Built by <b>Alejandro (Alex) Cortez</b> · Founder &amp; Chief Solutions Architect, <a href="https://syntengrovision.com">Syntengro Vision</a> · San Diego, CA</sub>
