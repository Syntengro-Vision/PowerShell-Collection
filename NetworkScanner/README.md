# NetworkScanner

A fast, parallel IPv4 sweep of a /24 range. It reports online hosts with reverse-DNS hostname and MAC address, and exports the results to CSV.

> Only scan networks you own or are authorized to test.

## Requirements

- PowerShell 7+ (uses `ForEach-Object -Parallel`)
- MAC lookup works on Windows, for hosts on the same layer-2 segment

## Parameters

| Parameter | Description |
|---|---|
| `-Subnet` | First three octets, for example `192.168.1` |
| `-StartIP / EndIP` | Last-octet range (1-254) |
| `-ThrottleLimit` | Number of parallel probes (default 32) |
| `-OutputCsv` | CSV path (default `.\NetworkScanResults.csv`) |

## Usage

```powershell
.\NetworkScanner.ps1 -Subnet 192.168.1 -StartIP 1 -EndIP 254 -ThrottleLimit 32
```

---

<sub>Built by <b>Alejandro (Alex) Cortez</b> · Founder &amp; Chief Solutions Architect, <a href="https://syntengrovision.com">Syntengro Vision</a> · San Diego, CA</sub>
