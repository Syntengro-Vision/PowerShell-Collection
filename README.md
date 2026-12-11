# PowerShell Collection

![PowerShell 7](https://img.shields.io/badge/PowerShell%207-5391FE?style=flat-square&logo=powershell&logoColor=white) ![Microsoft Graph](https://img.shields.io/badge/Microsoft%20Graph-0078D4?style=flat-square) ![Az Modules](https://img.shields.io/badge/Az%20Modules-0078D4?style=flat-square&logo=microsoftazure&logoColor=white) ![License: MIT](https://img.shields.io/badge/License:%20MIT-green?style=flat-square)

Production-minded PowerShell for **Microsoft 365, Entra ID and Azure administration**. Every script uses parameters, supports `-WhatIf` where it changes anything, handles errors, and keeps secrets out of the code.

## Scripts

| Script | What it does | Changes data? |
|---|---|---|
| [**Get-M365UserReport**](./Get-M365UserReport) | Exports users, licenses and last sign-in to CSV through Microsoft Graph | No (read-only) |
| [**M365UserProvisioning**](./M365UserProvisioning) | Creates a user, assigns a license and adds groups, with config pulled from Azure Key Vault | Yes, `-WhatIf` supported |
| [**Invoke-AzureResourceGroupCleanup**](./Invoke-AzureResourceGroupCleanup) | Removes unused VMs, storage accounts and empty resource groups, with exclusions | Yes, `-WhatIf` supported |
| [**HelpDeskAutomation**](./HelpDeskAutomation) | Interactive menu to map drives, clear print queues and test connectivity | Local or remote |
| [**NetworkScanner**](./NetworkScanner) | Parallel /24 sweep with hostname and MAC, exported to CSV | No (read-only) |

## Conventions

- `[CmdletBinding()]` and comment-based help on every script, so `Get-Help .\Script.ps1 -Full` works
- `#Requires` statements declare module and version dependencies up front
- No hard-coded tenants, domains, IDs or credentials. Configuration comes from parameters or Azure Key Vault.
- Run anything that changes data with `-WhatIf` first, in a test tenant or subscription

## Getting started

```powershell
git clone https://github.com/Syntengro-Vision/PowerShell-Collection.git
cd PowerShell-Collection
Install-Module Microsoft.Graph, Az -Scope CurrentUser
Get-Help .\Get-M365UserReport\Get-M365UserReport.ps1 -Full
```

## License

[MIT](./LICENSE). Use at your own risk, and test in a non-production environment first.

---

<sub>Built by <b>Alejandro (Alex) Cortez</b> · Founder &amp; Chief Solutions Architect, <a href="https://syntengrovision.com">Syntengro Vision</a> · San Diego, CA</sub>
