#Requires -Version 7.0
<#
.SYNOPSIS
    Scans an IPv4 /24 range in parallel and reports online hosts with hostname and MAC.

.PARAMETER Subnet
    First three octets of the subnet, e.g. 192.168.1

.EXAMPLE
    .\NetworkScanner.ps1 -Subnet 192.168.1 -StartIP 1 -EndIP 254 -ThrottleLimit 32

.NOTES
    Author : Alejandro (Alex) Cortez, Syntengro Vision
    Only scan networks you own or are authorised to test. MAC addresses are read
    from the local ARP cache and are only available for hosts on the same L2 segment.
#>
[CmdletBinding()]
param(
    [ValidatePattern('^(\d{1,3})\.(\d{1,3})\.(\d{1,3})$')] [string] $Subnet = '192.168.1',
    [ValidateRange(1, 254)] [int] $StartIP = 1,
    [ValidateRange(1, 254)] [int] $EndIP = 254,
    [ValidateRange(1, 128)] [int] $ThrottleLimit = 32,
    [string] $OutputCsv = (Join-Path -Path (Get-Location) -ChildPath 'NetworkScanResults.csv')
)

if ($StartIP -gt $EndIP) { throw 'StartIP must be less than or equal to EndIP.' }

$results = $StartIP..$EndIP | ForEach-Object -ThrottleLimit $ThrottleLimit -Parallel {
    $ip = '{0}.{1}' -f $using:Subnet, $_
    if (-not (Test-Connection -TargetName $ip -Count 1 -TimeoutSeconds 1 -Quiet)) { return }

    $hostName = try { [System.Net.Dns]::GetHostEntry($ip).HostName } catch { 'N/A' }

    $mac = 'N/A'
    if ($IsWindows) {
        $neighbor = Get-NetNeighbor -IPAddress $ip -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($neighbor -and $neighbor.LinkLayerAddress) { $mac = $neighbor.LinkLayerAddress }
    }

    [pscustomobject]@{
        IPAddress  = $ip
        Status     = 'Online'
        HostName   = $hostName
        MACAddress = $mac
    }
}

$results = $results | Sort-Object { [version]$_.IPAddress }
$results | Format-Table -AutoSize
$results | Export-Csv -Path $OutputCsv -NoTypeInformation -Encoding UTF8
Write-Host "Scan complete: $(@($results).Count) host(s) online. Results saved to $OutputCsv" -ForegroundColor Green
