# M365UserProvisioning

Creates a Microsoft 365 user, assigns a license and adds default group memberships. All tenant configuration is read from **Azure Key Vault**, so no domains, SKU IDs or group IDs live in the script.

## Requirements

- PowerShell 7+
- `Az.Accounts`, `Az.KeyVault` and `Microsoft.Graph` modules
- Key Vault secrets: `domain`, `license-sku-id` and `group-object-ids` (comma-separated)
- Graph scopes `User.ReadWrite.All`, `Group.ReadWrite.All` and `Directory.Read.All`

## Parameters

| Parameter | Description |
|---|---|
| `-KeyVaultName` | Key Vault that holds the configuration secrets |
| `-FirstName / LastName` | The UPN is built as `first.last@<domain>` |
| `-Department / Location` | Optional profile fields |
| `-UsageLocation` | Two-letter country code, required for licensing (default `US`) |

## Usage

```powershell
.\M365UserProvisioning.ps1 -KeyVaultName kv-identity-config -FirstName Jane -LastName Doe -Department Finance -UsageLocation US

# Preview without creating anything
.\M365UserProvisioning.ps1 -KeyVaultName kv-identity-config -FirstName Jane -LastName Doe -WhatIf
```

## Security notes

- Generates a cryptographically random 20-character password and requires a change at first sign-in
- Never writes passwords to the console or log
- Checks for an existing UPN before it creates the user

---

<sub>Built by <b>Alejandro (Alex) Cortez</b> · Founder &amp; Chief Solutions Architect, <a href="https://syntengrovision.com">Syntengro Vision</a> · San Diego, CA</sub>
