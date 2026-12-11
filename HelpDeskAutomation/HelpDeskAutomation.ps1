<#
.SYNOPSIS
    Interactive help-desk toolkit: map network drives, clear remote print queues
    and troubleshoot connectivity.

.EXAMPLE
    .\HelpDeskAutomation.ps1

.NOTES
    Author : Alejandro (Alex) Cortez, Syntengro Vision
    Requires Windows PowerShell 5.1+ or PowerShell 7+ on Windows.
    Clearing remote print queues requires admin rights on the target computer.
#>
[CmdletBinding()]
param()

function Connect-NetworkDrive {
    param(
        [Parameter(Mandatory)] [ValidatePattern('^[A-Za-z]$')] [string] $DriveLetter,
        [Parameter(Mandatory)] [ValidatePattern('^\\\\[^\\]+\\.+')] [string] $NetworkPath,
        [switch] $Persist
    )
    try {
        $DriveLetter = $DriveLetter.ToUpper()
        Write-Host "Mapping ${DriveLetter}: to $NetworkPath..."
        New-PSDrive -Name $DriveLetter -PSProvider FileSystem -Root $NetworkPath -Persist:$Persist -Scope Global -ErrorAction Stop | Out-Null
        Write-Host "Drive ${DriveLetter}: mapped to $NetworkPath." -ForegroundColor Green
    }
    catch {
        Write-Error "Failed to map drive ${DriveLetter}: $($_.Exception.Message)"
    }
}

function Clear-RemotePrintQueue {
    param(
        [Parameter(Mandatory)] [string] $ComputerName,
        [Parameter(Mandatory)] [string] $PrinterName
    )
    try {
        if (-not (Test-Connection -ComputerName $ComputerName -Count 1 -Quiet)) {
            throw "$ComputerName is not reachable."
        }
        Write-Host "Clearing print queue for '$PrinterName' on $ComputerName..."
        $jobs = @(Get-CimInstance -ClassName Win32_PrintJob -ComputerName $ComputerName -ErrorAction Stop |
                  Where-Object { $_.Name -like "*$PrinterName*" })
        $jobs | Remove-CimInstance -ErrorAction Stop
        Write-Host "Cleared $($jobs.Count) print job(s) for '$PrinterName' on $ComputerName." -ForegroundColor Green
    }
    catch {
        Write-Error "Failed to clear print queue: $($_.Exception.Message)"
    }
}

function Test-HostConnectivity {
    param([Parameter(Mandatory)] [string] $Hostname)
    try {
        Write-Host "Pinging $Hostname..."
        if (Test-Connection -ComputerName $Hostname -Count 2 -Quiet) {
            Write-Host "$Hostname is reachable." -ForegroundColor Green
        }
        else {
            Write-Host "$Hostname is not reachable." -ForegroundColor Red
        }

        Write-Host "Resolving DNS for $Hostname..."
        $records = Resolve-DnsName -Name $Hostname -ErrorAction Stop | Where-Object { $_.IPAddress }
        Write-Host "DNS for ${Hostname}: $(($records.IPAddress) -join ', ')" -ForegroundColor Green
    }
    catch {
        Write-Error "Connectivity check failed for ${Hostname}: $($_.Exception.Message)"
    }
}

function Show-Menu {
    do {
        Write-Host "`n--- Help Desk Automation ---" -ForegroundColor Cyan
        Write-Host '1. Map a network drive'
        Write-Host '2. Clear a remote print queue'
        Write-Host '3. Troubleshoot connectivity'
        Write-Host '4. Exit'
        $choice = Read-Host 'Enter your choice (1-4)'

        switch ($choice) {
            '1' {
                $letter  = Read-Host 'Drive letter (e.g., Z)'
                $path    = Read-Host 'Network path (e.g., \\server\share)'
                $persist = (Read-Host 'Persist across sign-ins? (y/n)') -eq 'y'
                Connect-NetworkDrive -DriveLetter $letter -NetworkPath $path -Persist:$persist
            }
            '2' {
                Clear-RemotePrintQueue -ComputerName (Read-Host 'Remote computer name') -PrinterName (Read-Host 'Printer name')
            }
            '3' {
                Test-HostConnectivity -Hostname (Read-Host 'Hostname or IP address')
            }
            '4' { Write-Host 'Goodbye!' -ForegroundColor Yellow }
            default { Write-Host 'Invalid choice. Please try again.' -ForegroundColor Red }
        }
    } while ($choice -ne '4')
}

Show-Menu
