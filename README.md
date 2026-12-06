# Azure VM Backup & File-Level Restore Lab

Back up a Windows Server 2025 VM with Azure Backup, permanently delete business files, restore them from a recovery point, and **prove** the restore worked by comparing SHA-256 hashes against the originals.

Every step can be run with the PowerShell scripts in this repo (on Windows or macOS) or by hand in the Azure portal. Each step lists the screenshot to take as evidence.

```mermaid
flowchart LR
    You["Your PC<br/>(Az PowerShell)"] -->|"RDP, your IP only"| VM
    subgraph RG["Resource group: rg-backup-lab"]
        VM["Windows Server 2025 VM<br/>Trusted Launch<br/>C:\LabData"]
        Vault["Recovery Services vault<br/>Enhanced daily policy<br/>7-day retention"]
    end
    VM -->|"1. daily / on-demand backup"| Vault
    Vault -->|"2. mount recovery point<br/>(file recovery .exe)"| VM
```

## At a glance

| | |
|---|---|
| **Scenario** | A user permanently deletes a folder of finance and HR files. Restore it from last night's backup without restoring the whole VM. |
| **Azure services** | Virtual Machines, Recovery Services vault, Azure Backup (Enhanced policy), Network Security Groups |
| **Tools** | PowerShell 7 with the Az module, Remote Desktop (Windows) or Windows App (Mac) |
| **OS** | Windows Server 2025 Datacenter: Azure Edition |
| **Time** | About 2 hours, most of it waiting for the first backup |
| **Cost** | A few US dollars if you run it in one sitting and run the cleanup script |

## Results

> Fill this in with your own numbers after running the lab. Don't copy example values.

| Measure | Result |
|---|---|
| Initial backup duration (from `03-Run-Backup.ps1`) | _hh:mm:ss_ |
| Files deleted | _n_ files |
| Files restored with matching SHA-256 hash | _n_ of _n_ |
| Time from deletion to verified restore (from `Test-Restore.ps1`) | _n_ minutes |
| Restore type | File-level restore from a vault recovery point |

## Repository layout

```
scripts/                 Run from your own computer (Az PowerShell)
  config.ps1             All names and settings in one place
  01-Deploy-Lab.ps1      Resource group, NSG locked to your IP, Windows Server 2025 VM
  02-Configure-Backup.ps1  Vault, Enhanced daily policy, enable protection
  03-Run-Backup.ps1      On-demand backup, waits and times it
  04-File-Recovery.ps1   Download the file-recovery executable (-Mount) / close access (-Unmount)
  99-Remove-Lab.ps1      Delete backup data and the resource group
vm/                      Run inside the VM
  New-TestData.ps1       Create sample files and a SHA-256 manifest
  Invoke-DataLoss.ps1    Permanently delete the files and log the time
  Test-Restore.ps1       Copy files back from the recovery point and verify every hash
docs/
  screenshots.md         Shot list for evidence
  troubleshooting.md     Errors you might hit and how to fix them
images/                  Your screenshots go here
```

## Prerequisites

- An Azure subscription where you can create resources
- PowerShell 7
  - Windows: `winget install Microsoft.PowerShell`
  - Mac: `brew install --cask powershell`, then start it with `pwsh`
- The Az module, installed from inside PowerShell 7: `Install-Module Az -Scope CurrentUser`
- A Remote Desktop client: built into Windows; on a Mac, install **Windows App** from the Mac App Store
- Sign in: `Connect-AzAccount`
- Review `scripts/config.ps1` and change the region or names if you want

## Walkthrough

### 1. Deploy the VM

```powershell
./scripts/01-Deploy-Lab.ps1
```

This creates the resource group, a network security group that allows RDP **only from your current public IP**, and a Windows Server 2025 VM. You're prompted for the admin password, which is never saved to a file.

**Portal equivalent:** Virtual machines > Create > image *Windows Server 2025 Datacenter: Azure Edition*. Under Networking, allow RDP and then edit the NSG rule's source to *My IP address*.

📸 `01-vm-overview.png`: VM overview showing status *Running* and security type *Trusted launch*.

### 2. Create the vault and protect the VM

```powershell
./scripts/02-Configure-Backup.ps1
```

- Creates a Recovery Services vault **in the same region as the VM** (Azure Backup requires this).
- Sets storage redundancy to locally redundant. This must happen before anything is protected because it can't be changed afterwards.
- Creates an **Enhanced** daily policy with 7-day retention. New VMs use Trusted Launch by default, and Trusted Launch VMs can only be backed up with an Enhanced policy, so the Standard *DefaultPolicy* would fail here.
- Turns soft delete off **for this lab only**, so cleanup is immediate. In production you leave it on: it keeps deleted backups for 14 days in case of mistakes or ransomware.

📸 `02-backup-policy.png`: the policy's schedule and retention.
📸 `03-backup-items.png`: vault > Backup items > Azure Virtual Machine, showing the VM as protected.

### 3. Create test data

Connect to the VM over Remote Desktop and copy the `vm` folder into it. On a Mac, the easiest way is in Windows App: edit the VM's connection, go to **Folders**, and share the folder that holds the repo. It then shows up in the VM's File Explorer under *This PC*. In the VM, open PowerShell as Administrator, go to the `vm` folder, and run:

```powershell
.\New-TestData.ps1
```

This creates `C:\LabData` (an invoice CSV, an HR checklist, an app config file and a 10 MB binary file) and saves each file's SHA-256 hash to `C:\LabEvidence\manifest.json`.

📸 `04-test-data.png`: script output listing the files and hashes.

### 4. Back up the VM

From your own computer:

```powershell
./scripts/03-Run-Backup.ps1
```

This starts an on-demand backup, checks its status every minute, and prints the total time and the recovery points. The first backup copies the whole disk, so expect 30 to 90 minutes.

📸 `05-backup-job-complete.png`: vault > Backup jobs showing the job *Completed*, with its duration.

### 5. Simulate data loss

In the VM:

```powershell
.\Invoke-DataLoss.ps1
```

This permanently deletes `C:\LabData` (it skips the Recycle Bin) and records the time in `C:\LabEvidence\incident.json`.

📸 `06-data-deleted.png`: script output and File Explorer showing the folder is gone.

### 6. Restore the files

**Mount the recovery point.** From your computer:

```powershell
./scripts/04-File-Recovery.ps1 -Mount
```

This downloads the file-recovery executable and prints a one-time password. You can also do this in the portal: VM > Backup > File Recovery > pick the recovery point > Download Executable.

Copy the `.exe` into the VM, run it **as Administrator**, and enter the password. On a Mac it's simpler to skip the script and download the executable from inside the VM: open Edge in the VM, sign in to the Azure portal, and use VM > Backup > File Recovery > Download Executable, which also shows the password. The backed-up disks appear as new drive letters (for example `F:`).

📸 `07-recovery-point-mounted.png`: File Explorer showing the mounted recovery volumes.

**Copy the files back and verify them.** In the VM:

```powershell
.\Test-Restore.ps1 -SourcePath 'F:\LabData'   # use the drive letter you got
```

Every file is copied back, hashed, and compared with the manifest. The script prints PASS or FAIL per file and the minutes from deletion to verified restore.

📸 `08-restore-verified.png`: the *RESTORE VERIFIED* output.

**Close access.** From your computer:

```powershell
./scripts/04-File-Recovery.ps1 -Unmount
```

Access closes on its own after 12 hours, but closing it right away is good practice.

### 7. Clean up

```powershell
./scripts/99-Remove-Lab.ps1
```

A vault can't be deleted while it still holds backup data, so the script stops protection and deletes the recovery points first, then deletes the resource group. Check the portal afterwards to confirm the resource group is gone.

## What I learned

> Replace these prompts with your own notes. This is often the part reviewers read most closely.

- What surprised you or went wrong, and how you fixed it (for example the Standard vs Enhanced policy error)
- How long the first backup took compared with what you expected
- When you'd choose file-level restore, restoring a disk, or restoring the whole VM
- What you'd change for production: geo-redundant storage, soft delete on, alerts on failed backup jobs, Azure Bastion instead of a public RDP port

## Going further

- **Restore the whole VM:** vault > Backup items > the VM > Restore VM > *Create new*. Time it and compare with the file-level restore.
- **Cross-region restore:** set `Redundancy = 'GeoRedundant'` in `config.ps1` before step 2, enable Cross Region Restore on the vault, and restore into the paired region.
- **Backup alerts:** route failed-job alerts to email with Azure Monitor.
- **No public RDP:** replace the public IP and NSG rule with Azure Bastion.

## References

- [Back up an Azure VM using Enhanced policy](https://learn.microsoft.com/azure/backup/backup-azure-vms-enhanced-policy)
- [Recover files from Azure VM backup](https://learn.microsoft.com/azure/backup/backup-azure-restore-files-from-vm)
- [Az.RecoveryServices PowerShell reference](https://learn.microsoft.com/powershell/module/az.recoveryservices)
