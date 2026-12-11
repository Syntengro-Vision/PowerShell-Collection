#Requires -Modules Microsoft.Graph.Authentication, Microsoft.Graph.Users
<#
.SYNOPSIS
    Exports a CSV report of Microsoft 365 users and their key attributes.

.DESCRIPTION
    Connects to Microsoft Graph, retrieves users (optionally filtered), and exports
    display name, UPN, mail, account status, user type, assigned licence SKU IDs and
    last sign-in time to CSV.

.PARAMETER OutputPath
    Path to the output CSV. Defaults to .\M365_User_Report_<yyyyMMdd>.csv

.PARAMETER Filter
    Optional OData filter, e.g. "accountEnabled eq true" or "startswith(displayName,'A')".

.PARAMETER LicensedUsersOnly
    Include only users with at least one assigned licence.

.EXAMPLE
    .\Get-M365UserReport.ps1

.EXAMPLE
    .\Get-M365UserReport.ps1 -OutputPath "D:\Reports\Sales.csv" -Filter "department eq 'Sales'"

.EXAMPLE
    .\Get-M365UserReport.ps1 -LicensedUsersOnly -Verbose

.NOTES
    Author : Alejandro (Alex) Cortez, Syntengro Vision
    Scopes : User.Read.All, AuditLog.Read.All (AuditLog is required for sign-in activity)
#>
[CmdletBinding()]
param(
    [string] $OutputPath = (Join-Path -Path (Get-Location) -ChildPath ("M365_User_Report_{0:yyyyMMdd}.csv" -f (Get-Date))),
    [string] $Filter,
    [switch] $LicensedUsersOnly
)

$ErrorActionPreference = 'Stop'

try {
    Write-Verbose "Connecting to Microsoft Graph..."
    Connect-MgGraph -Scopes 'User.Read.All', 'AuditLog.Read.All' -NoWelcome

    $properties = 'displayName', 'userPrincipalName', 'mail', 'accountEnabled', 'userType', 'assignedLicenses', 'signInActivity'
    $params = @{ All = $true; Property = $properties }
    if ($Filter) {
        Write-Verbose "Applying filter: $Filter"
        $params['Filter'] = $Filter
    }

    $users = Get-MgUser @params

    if ($LicensedUsersOnly) {
        $users = $users | Where-Object { $_.AssignedLicenses.Count -gt 0 }
    }

    if (-not $users) {
        Write-Warning 'No users matched the supplied criteria.'
        return
    }

    $report = $users | Select-Object `
        DisplayName,
        UserPrincipalName,
        Mail,
        AccountEnabled,
        UserType,
        @{ Name = 'Licenses';     Expression = { ($_.AssignedLicenses.SkuId) -join ';' } },
        @{ Name = 'LastSignIn';   Expression = {
                if ($_.SignInActivity.LastSignInDateTime) { $_.SignInActivity.LastSignInDateTime.ToLocalTime() } else { 'Never / N/A' }
            }
        }

    $directory = Split-Path -Path $OutputPath -Parent
    if ($directory -and -not (Test-Path -Path $directory)) {
        Write-Verbose "Creating directory: $directory"
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
    }

    $report | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8
    Write-Host "Report generated: $OutputPath ($($report.Count) users)" -ForegroundColor Green
}
catch {
    Write-Error "Report failed: $($_.Exception.Message)"
    exit 1
}
finally {
    if (Get-MgContext) { Disconnect-MgGraph | Out-Null }
}
