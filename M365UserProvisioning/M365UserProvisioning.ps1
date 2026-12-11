#Requires -Version 7.0
#Requires -Modules Az.Accounts, Az.KeyVault, Microsoft.Graph.Authentication, Microsoft.Graph.Users, Microsoft.Graph.Groups, Microsoft.Graph.Identity.DirectoryManagement
<#
.SYNOPSIS
    Creates a Microsoft 365 user, assigns a licence and adds default group memberships.

.DESCRIPTION
    Tenant configuration (domain, licence SKU ID, default group IDs) is read from
    Azure Key Vault so no environment details live in the script. A strong random
    password is generated and the user must change it at first sign-in. Passwords
    are never written to the log.

.PARAMETER KeyVaultName
    Name of the Azure Key Vault holding the configuration secrets.

.EXAMPLE
    .\M365UserProvisioning.ps1 -KeyVaultName 'kv-identity-config' -FirstName 'Jane' -LastName 'Doe' -UsageLocation 'US'

.NOTES
    Author : Alejandro (Alex) Cortez, Syntengro Vision
    Key Vault secrets expected: 'domain', 'license-sku-id', 'group-object-ids' (comma-separated)
    Graph scopes: User.ReadWrite.All, Group.ReadWrite.All, Directory.Read.All
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)] [string] $KeyVaultName,
    [Parameter(Mandatory)] [string] $FirstName,
    [Parameter(Mandatory)] [string] $LastName,
    [string] $Department,
    [string] $Location,
    [ValidatePattern('^[A-Z]{2}$')] [string] $UsageLocation = 'US',
    [string] $LogFile = (Join-Path -Path $PSScriptRoot -ChildPath 'UserProvisioning.log')
)

$ErrorActionPreference = 'Stop'

function Write-Log {
    param(
        [Parameter(Mandatory)] [string] $Message,
        [ValidateSet('Info', 'Warning', 'Error')] [string] $Severity = 'Info'
    )
    $entry = '{0} [{1}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Severity, $Message
    Add-Content -Path $LogFile -Value $entry
    switch ($Severity) {
        'Error'   { Write-Error   $Message -ErrorAction Continue }
        'Warning' { Write-Warning $Message }
        default   { Write-Host    $Message }
    }
}

function Get-KeyVaultValue {
    param([Parameter(Mandatory)] [string] $SecretName)
    # -AsPlainText replaces the deprecated SecretValueText property (Az.KeyVault 3.x+)
    Get-AzKeyVaultSecret -VaultName $KeyVaultName -Name $SecretName -AsPlainText
}

function New-StrongPassword {
    param([int] $Length = 20)
    $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#$%^&*-_=+'
    $bytes = [byte[]]::new($Length)
    [System.Security.Cryptography.RandomNumberGenerator]::Fill($bytes)
    -join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] })
}

try {
    # --- Configuration from Key Vault -------------------------------------
    if (-not (Get-AzContext)) { Connect-AzAccount | Out-Null }
    $domain       = Get-KeyVaultValue -SecretName 'domain'
    $licenseSkuId = Get-KeyVaultValue -SecretName 'license-sku-id'
    $groupIds     = (Get-KeyVaultValue -SecretName 'group-object-ids') -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ }

    if (-not $domain -or -not $licenseSkuId) {
        throw 'Required configuration (domain / license-sku-id) is missing from Key Vault.'
    }

    # --- Build identity -----------------------------------------------------
    $mailNickname = ('{0}.{1}' -f $FirstName, $LastName).ToLower() -replace '[^a-z0-9.]', ''
    $upn          = '{0}@{1}' -f $mailNickname, $domain

    Write-Host "`nAbout to create:" -ForegroundColor Cyan
    [pscustomobject]@{ Name = "$FirstName $LastName"; UPN = $upn; Department = $Department; Location = $Location } | Format-List

    if (-not $PSCmdlet.ShouldProcess($upn, 'Create Microsoft 365 user')) { return }

    Connect-MgGraph -Scopes 'User.ReadWrite.All', 'Group.ReadWrite.All', 'Directory.Read.All' -NoWelcome

    if (Get-MgUser -Filter "userPrincipalName eq '$upn'" -ErrorAction SilentlyContinue) {
        throw "A user with UPN $upn already exists."
    }

    # --- Create user ----------------------------------------------------------
    $userParams = @{
        AccountEnabled    = $true
        DisplayName       = "$FirstName $LastName"
        GivenName         = $FirstName
        Surname           = $LastName
        UserPrincipalName = $upn
        MailNickname      = $mailNickname
        UsageLocation     = $UsageLocation
        PasswordProfile   = @{ Password = (New-StrongPassword); ForceChangePasswordNextSignIn = $true }
    }
    if ($Department) { $userParams['Department']     = $Department }
    if ($Location)   { $userParams['OfficeLocation'] = $Location }

    $user = New-MgUser @userParams
    Write-Log "Created user $upn"

    # --- Licence ------------------------------------------------------------
    Set-MgUserLicense -UserId $user.Id -AddLicenses @(@{ SkuId = $licenseSkuId }) -RemoveLicenses @() | Out-Null
    Write-Log "Assigned licence $licenseSkuId to $upn"

    # --- Groups -------------------------------------------------------------
    foreach ($groupId in $groupIds) {
        try {
            New-MgGroupMember -GroupId $groupId -DirectoryObjectId $user.Id
            Write-Log "Added $upn to group $groupId"
        }
        catch {
            Write-Log "Could not add $upn to group ${groupId}: $($_.Exception.Message)" -Severity Warning
        }
    }

    Write-Host "`nUser $upn provisioned. Deliver the temporary password through your secure channel (reset it in the Entra admin center if needed)." -ForegroundColor Green
}
catch {
    Write-Log "Provisioning failed: $($_.Exception.Message)" -Severity Error
    exit 1
}
finally {
    if (Get-MgContext) { Disconnect-MgGraph | Out-Null }
}
