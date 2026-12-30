# Stage 4: real access test of the Sales share as each user
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory

function Read-NewPassword($sam) {
    while ($true) {
        $p = Read-Host "New password for $sam" -AsSecureString
        try { Set-ADAccountPassword $sam -Reset -NewPassword $p; return $p }
        catch { Write-Host 'Rejected by the password policy, try another.' }
    }
}

function Test-SalesAccess($sam, $root, $password) {
    $cred = New-Object PSCredential("LAB\$sam", $password)
    try {
        New-PSDrive -Name T -PSProvider FileSystem -Root $root -Credential $cred -Persist | Out-Null
        Set-Content "T:\test-$sam.txt" "written by $sam"
        $r = "$sam : ACCESS ALLOWED (wrote test-$sam.txt)"
    } catch { $r = "$sam : ACCESS DENIED - $($_.Exception.Message)" }
    Remove-PSDrive T -Force -ErrorAction SilentlyContinue
    $r
}

Set-ADUser pshah -ChangePasswordAtLogon $false
try {
    $priya = Read-NewPassword 'pshah'
    $alex = Read-NewPassword 'acarter'
    $tests = @(
        (Test-SalesAccess 'pshah' '\\DC01\Sales' $priya),
        (Test-SalesAccess 'acarter' '\\DC01.lab.internal\Sales' $alex)
    )
} finally {
    Set-ADUser pshah -ChangePasswordAtLogon $true
}

$old = Get-Content C:\lab-report.txt
$out = foreach ($line in $old) {
    if ($line -like 'pshah : ACCESS*') { $tests[0] }
    elseif ($line -like 'acarter : ACCESS*') { $tests[1] }
    else { $line }
}
$out | Set-Content C:\lab-report.txt
Clear-Host
"=== ACCESS TESTS ==="
$tests
