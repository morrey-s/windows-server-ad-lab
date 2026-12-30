# Stage 2: promote DC01 to the first domain controller of lab.internal
$ErrorActionPreference = 'Stop'
do {
    $p1 = Read-Host 'Choose a recovery (DSRM) password' -AsSecureString
    $p2 = Read-Host 'Type it again' -AsSecureString
    $same = [Net.NetworkCredential]::new('', $p1).Password -ceq [Net.NetworkCredential]::new('', $p2).Password
    if (-not $same) { Write-Host 'They did not match, try again.' }
} until ($same)
Install-ADDSForest -DomainName 'lab.internal' -DomainNetbiosName 'LAB' -InstallDns -SafeModeAdministratorPassword $p1 -Force
