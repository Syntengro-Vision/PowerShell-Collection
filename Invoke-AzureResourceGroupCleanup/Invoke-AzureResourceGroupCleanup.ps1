#Requires -Modules Az.Accounts, Az.Resources, Az.Compute, Az.Storage
<#
.SYNOPSIS
    Finds and removes unused Azure resources (VMs, storage accounts, empty resource groups).

.DESCRIPTION
    Iterates every resource group in the current subscription, skipping any listed in
    -Exclusions. Depending on the switches supplied, it removes VMs and/or storage
    accounts, then offers to delete resource groups that end up empty. Supports
    -WhatIf and -Confirm, and logs every action.

    Run with -WhatIf first.

.EXAMPLE
    .\Invoke-AzureResourceGroupCleanup.ps1 -DeleteVMs -DeleteEmptyResourceGroups -WhatIf

.EXAMPLE
    .\Invoke-AzureResourceGroupCleanup.ps1 -SubscriptionId '<sub-id>' -DeleteStorageAccounts -Exclusions 'rg-prod','rg-shared'

.NOTES
    Author : Alejandro (Alex) Cortez, Syntengro Vision
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string]   $SubscriptionId,
    [string[]] $Exclusions = @('CriticalRG', 'DoNotDeleteRG', 'ProductionRG'),
    [switch]   $DeleteVMs,
    [switch]   $DeleteStorageAccounts,
    [switch]   $DeleteEmptyResourceGroups,
    [string]   $LogFile = (Join-Path -Path $PSScriptRoot -ChildPath 'AzureResourceCleanup.log')
)

function Write-Log {
    param(
        [Parameter(Mandatory)] [string] $Message,
        [ValidateSet('Info', 'Warning', 'Error')] [string] $Severity = 'Info'
    )
    $entry = '{0} [{1}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Severity, $Message
    Add-Content -Path $LogFile -Value $entry -WhatIf:$false
    switch ($Severity) {
        'Error'   { Write-Error   $Message -ErrorAction Continue }
        'Warning' { Write-Warning $Message }
        default   { Write-Verbose $Message }
    }
}

if (-not ($DeleteVMs -or $DeleteStorageAccounts -or $DeleteEmptyResourceGroups)) {
    Write-Warning 'Nothing to do. Specify -DeleteVMs, -DeleteStorageAccounts and/or -DeleteEmptyResourceGroups.'
    return
}

if (-not (Get-AzContext)) { Connect-AzAccount | Out-Null }
if ($SubscriptionId) { Set-AzContext -SubscriptionId $SubscriptionId | Out-Null }

$context = Get-AzContext
Write-Log "Starting cleanup in subscription '$($context.Subscription.Name)'"

foreach ($rg in Get-AzResourceGroup) {
    $rgName = $rg.ResourceGroupName

    if ($rgName -in $Exclusions) {
        Write-Log "Skipping excluded resource group: $rgName"
        continue
    }

    Write-Log "Processing resource group: $rgName"

    if ($DeleteVMs) {
        foreach ($vm in Get-AzVM -ResourceGroupName $rgName) {
            if ($PSCmdlet.ShouldProcess("$rgName/$($vm.Name)", 'Remove VM')) {
                try {
                    Remove-AzVM -ResourceGroupName $rgName -Name $vm.Name -Force -ErrorAction Stop | Out-Null
                    Write-Log "Removed VM $($vm.Name) in $rgName"
                }
                catch { Write-Log "Failed to remove VM $($vm.Name) in ${rgName}: $($_.Exception.Message)" -Severity Error }
            }
        }
    }

    if ($DeleteStorageAccounts) {
        foreach ($sa in Get-AzStorageAccount -ResourceGroupName $rgName) {
            if ($PSCmdlet.ShouldProcess("$rgName/$($sa.StorageAccountName)", 'Remove storage account')) {
                try {
                    Remove-AzStorageAccount -ResourceGroupName $rgName -Name $sa.StorageAccountName -Force -ErrorAction Stop
                    Write-Log "Removed storage account $($sa.StorageAccountName) in $rgName"
                }
                catch { Write-Log "Failed to remove storage account $($sa.StorageAccountName) in ${rgName}: $($_.Exception.Message)" -Severity Error }
            }
        }
    }

    if ($DeleteEmptyResourceGroups) {
        $remaining = @(Get-AzResource -ResourceGroupName $rgName)
        if ($remaining.Count -eq 0 -and $PSCmdlet.ShouldProcess($rgName, 'Remove empty resource group')) {
            try {
                Remove-AzResourceGroup -Name $rgName -Force -ErrorAction Stop | Out-Null
                Write-Log "Removed empty resource group $rgName"
            }
            catch { Write-Log "Failed to remove resource group ${rgName}: $($_.Exception.Message)" -Severity Error }
        }
    }
}

Write-Log 'Cleanup complete.'
Write-Host "Cleanup complete. Log: $LogFile" -ForegroundColor Green
