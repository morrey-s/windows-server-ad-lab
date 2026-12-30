# Windows Server 2025 Active Directory lab

A single domain controller built on Windows Server 2025 Server Core (evaluation) in VirtualBox, configured entirely with PowerShell.

## What it covers

- Static IP, computer rename and the AD DS role
- A new forest, `lab.internal`, with DNS
- OUs, security groups and user accounts
- A `Sales` file share with least-privilege NTFS permissions
- Access tests run as real users
- Help desk tasks: password reset with forced change, disable and re-enable an account

## Layout

| Item | Detail |
| --- | --- |
| Server | `DC01`, 10.0.2.10, VirtualBox NAT network |
| Domain | `lab.internal` |
| OUs | `Company` > `Users`, `Groups` |
| Users and groups | Alex Carter in `IT`, Priya Shah in `Sales` |
| Share permissions | Authenticated Users: Change |
| NTFS permissions | `Sales`: Modify; SYSTEM and Administrators: Full; CREATOR OWNER: Full on items they create |

## Scripts

Run in order from an elevated PowerShell prompt. Passwords are prompted for and never stored.

1. [`1-network-and-role.ps1`](scripts/1-network-and-role.ps1) (restarts)
2. [`2-promote-dc.ps1`](scripts/2-promote-dc.ps1) (restarts)
3. [`3-directory-and-share.ps1`](scripts/3-directory-and-share.ps1)
4. [`4-test-access.ps1`](scripts/4-test-access.ps1) (repeats the access test)

## Results

Full output: [`results/lab-report.txt`](results/lab-report.txt)

- Priya (in `Sales`) could write to the share.
- Alex (not in `Sales`) was denied. The share let him connect, but the NTFS permissions blocked him: the more restrictive of the two applies.

## Screenshots

### Domain controller
![DC01 joined to lab.internal](screenshots/1-domain-controller.png)

### OUs and users
![OUs and user accounts](screenshots/2-domain-ous-users.png)

### Groups, permissions and help desk tasks
![Group members, share and NTFS permissions](screenshots/3-permissions-and-tests.png)

### Access test
![Priya allowed, Alex denied](screenshots/4-access-test.png)

## A problem found during testing

The first access test failed for both users with "Could not find a part of the path", with the share path repeated inside it. The cause was how the temporary PowerShell drive was mapped, not the permissions. Adding `-Persist` to `New-PSDrive` fixed it. Script 3 here includes that fix; the fixed test was run with script 4.
