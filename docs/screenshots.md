# Screenshot checklist

Save each screenshot in `images/` with the file name below, so the README links don't need changing.
Before saving, blur or crop out your subscription ID, tenant ID, email address and public IP address.

| # | File name | What it should show |
|---|---|---|
| 1 | `01-vm-overview.png` | VM overview: status *Running*, size, region, security type *Trusted launch* |
| 2 | `02-backup-policy.png` | Backup policy: Enhanced, daily schedule, 7-day retention |
| 3 | `03-backup-items.png` | Vault > Backup items > Azure Virtual Machine with the VM listed as protected |
| 4 | `04-test-data.png` | `New-TestData.ps1` output with file names and hashes |
| 5 | `05-backup-job-complete.png` | Vault > Backup jobs: the on-demand job *Completed*, with duration |
| 6 | `06-data-deleted.png` | `Invoke-DataLoss.ps1` output and File Explorer showing `C:\LabData` gone |
| 7 | `07-recovery-point-mounted.png` | File Explorer showing the recovery point volumes as new drive letters |
| 8 | `08-restore-verified.png` | `Test-Restore.ps1` output: every file PASS, minutes since incident |
| 9 | `09-cleanup.png` (optional) | Resource groups list without `rg-backup-lab` |

To show a screenshot in the README, add a line under the matching step:

```markdown
![Restore verified](images/08-restore-verified.png)
```
