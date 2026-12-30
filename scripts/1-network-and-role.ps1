# Stage 1: static IP, AD DS role, rename to DC01, restart
$ErrorActionPreference = 'Stop'
$a = Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object -First 1
$c = Get-NetIPConfiguration -InterfaceIndex $a.ifIndex
$ip = @($c.IPv4Address)[0]
$gw = @($c.IPv4DefaultGateway)[0].NextHop
if (-not $gw) { throw 'No default gateway found. Stopping without changes.' }
$new = ($ip.IPAddress -replace '\.\d+$', '.10')
Set-NetIPInterface -InterfaceIndex $a.ifIndex -Dhcp Disabled
Remove-NetIPAddress -InterfaceIndex $a.ifIndex -AddressFamily IPv4 -Confirm:$false -ErrorAction SilentlyContinue
Remove-NetRoute -InterfaceIndex $a.ifIndex -DestinationPrefix '0.0.0.0/0' -Confirm:$false -ErrorAction SilentlyContinue
New-NetIPAddress -InterfaceIndex $a.ifIndex -IPAddress $new -PrefixLength $ip.PrefixLength -DefaultGateway $gw | Out-Null
Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ServerAddresses '127.0.0.1'
Write-Host "Static IP $new set. Installing AD DS..."
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
Rename-Computer -NewName 'DC01' -Force -Restart
