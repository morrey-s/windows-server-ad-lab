# Stage 3: OUs, groups, users, Sales share, permissions, access tests, help desk tasks
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory
while ($true) { try { $dn = (Get-ADDomain).DistinguishedName; break } catch { Write-Host 'Waiting for Active Directory...'; Start-Sleep 10 } }

function Add-OU($name, $path) {
    if (-not (Get-ADOrganizationalUnit -Filter "Name -eq '$name'" -SearchBase $path -SearchScope OneLevel)) {
        New-ADOrganizationalUnit -Name $name -Path $path
    }
}
Add-OU 'Company' $dn
$co = "OU=Company,$dn"
Add-OU 'Users' $co
Add-OU 'Groups' $co
foreach ($g in 'IT', 'Sales') {
    if (-not (Get-ADGroup -Filter "Name -eq '$g'")) { New-ADGroup -Name $g -GroupScope Global -Path "OU=Groups,$co" }
}

function Set-UserPassword($sam) {
    while ($true) {
        $p = Read-Host "Password for $sam (8+ characters, upper, lower, number)" -AsSecureString
        try { Set-ADAccountPassword $sam -Reset -NewPassword $p; return $p }
        catch { Write-Host 'Rejected by the password policy, try another.' }
    }
}

$pw = @{}
foreach ($u in @(@('acarter', 'Alex', 'Carter', 'IT'), @('pshah', 'Priya', 'Shah', 'Sales'))) {
    $sam, $first, $last, $group = $u
    if (-not (Get-ADUser -Filter "SamAccountName -eq '$sam'")) {
        New-ADUser -Name "$first $last" -GivenName $first -Surname $last -SamAccountName $sam -UserPrincipalName "$sam@lab.internal" -Path "OU=Users,$co"
    }
    $pw[$sam] = Set-UserPassword $sam
    Enable-ADAccount $sam
    Add-ADGroupMember $group -Members $sam
}

New-Item -ItemType Directory -Path 'C:\Shares\Sales' -Force | Out-Null
icacls 'C:\Shares\Sales' /inheritance:d | Out-Null
icacls 'C:\Shares\Sales' /remove:g 'BUILTIN\Users' | Out-Null
icacls 'C:\Shares\Sales' /grant 'LAB\Sales:(OI)(CI)M' | Out-Null
if (-not (Get-SmbShare -Name Sales -ErrorAction SilentlyContinue)) {
    New-SmbShare -Name Sales -Path 'C:\Shares\Sales' -ChangeAccess 'NT AUTHORITY\Authenticated Users' | Out-Null
}

function Test-SalesAccess($sam, $root) {
    $cred = New-Object PSCredential("LAB\$sam", $pw[$sam])
    try {
        New-PSDrive -Name T -PSProvider FileSystem -Root $root -Credential $cred -Persist | Out-Null
        Set-Content "T:\test-$sam.txt" "written by $sam"
        $r = "$sam : ACCESS ALLOWED (wrote a file)"
    } catch { $r = "$sam : ACCESS DENIED - $($_.Exception.Message)" }
    Remove-PSDrive T -ErrorAction SilentlyContinue
    $r
}
$tests = @((Test-SalesAccess 'pshah' '\\DC01\Sales'), (Test-SalesAccess 'acarter' '\\DC01.lab.internal\Sales'))

$null = Set-UserPassword 'pshah'
Set-ADUser pshah -ChangePasswordAtLogon $true
Disable-ADAccount acarter
$off = (Get-ADUser acarter).Enabled
Enable-ADAccount acarter
$on = (Get-ADUser acarter).Enabled

$report = & {
    "=== DOMAIN ==="; (Get-ADDomain).DNSRoot; (Get-ADDomainController).Name
    "=== OUs ==="; (Get-ADOrganizationalUnit -Filter * -SearchBase $co).DistinguishedName
    "=== USERS ==="; Get-ADUser -Filter * -SearchBase "OU=Users,$co" | Format-Table SamAccountName, Name, Enabled -AutoSize | Out-String
    "=== GROUP MEMBERS ==="; foreach ($g in 'IT', 'Sales') { "$g : " + ((Get-ADGroupMember $g).SamAccountName -join ', ') }
    "=== SHARE PERMISSIONS ==="; Get-SmbShareAccess Sales | Format-Table AccountName, AccessControlType, AccessRight -AutoSize | Out-String
    "=== NTFS PERMISSIONS ==="; icacls 'C:\Shares\Sales'
    "=== ACCESS TESTS ==="; $tests
    "=== HELP DESK ==="; "pshah password reset, must change at next logon"; "acarter disabled (Enabled=$off) then re-enabled (Enabled=$on)"
}
$report | Set-Content C:\lab-report.txt
Clear-Host
$report
