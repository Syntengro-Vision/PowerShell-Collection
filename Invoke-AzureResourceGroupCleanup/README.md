# Invoke-AzureResourceGroupCleanup

Finds and removes unused Azure resources (VMs, storage accounts and resource groups left empty), with exclusions, confirmation prompts and full logging.

> ⚠️ **This script deletes resources.** Always run it with `-WhatIf` first.

## Requirements

- `Az.Accounts`, `Az.Resources`, `Az.Compute` and `Az.Storage` modules
- Contributor (or higher) on the target subscription

## Parameters

| Parameter | Description |
|---|---|
| `-SubscriptionId` | Target subscription (defaults to the current context) |
| `-Exclusions` | Resource groups that are never touched |
| `-DeleteVMs` | Remove virtual machines |
| `-DeleteStorageAccounts` | Remove storage accounts |
| `-DeleteEmptyResourceGroups` | Remove resource groups left empty after cleanup |
| `-LogFile` | Log path (defaults to the script folder) |

## Usage

```powershell
# Dry run
.\Invoke-AzureResourceGroupCleanup.ps1 -DeleteVMs -DeleteEmptyResourceGroups -WhatIf

# Remove storage accounts outside protected groups, with a prompt for each
.\Invoke-AzureResourceGroupCleanup.ps1 -DeleteStorageAccounts -Exclusions rg-prod,rg-shared
```

---

<sub>Built by <b>Alejandro (Alex) Cortez</b> · Founder &amp; Chief Solutions Architect, <a href="https://syntengrovision.com">Syntengro Vision</a> · San Diego, CA</sub>
