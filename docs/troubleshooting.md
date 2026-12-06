# Troubleshooting

### "This VM backup cannot be configured using standard policy, please use Enhanced Policy"
The VM uses Trusted Launch, which only supports Enhanced backup policies. `02-Configure-Backup.ps1` already creates an Enhanced policy. If you set backup up in the portal, choose **Policy sub type: Enhanced**.

### "Storage redundancy can't be changed"
Redundancy is locked once any item has been protected in the vault. Stop protection, delete the backup data, and set it again, or create a new vault.

### The first backup is taking a long time
The first backup copies the entire OS disk to the vault. 30 to 90 minutes is normal. Later backups only copy what changed.

### The file-recovery executable won't mount the disks
- Run it **as Administrator**.
- The VM needs outbound HTTPS (port 443) to Azure, plus outbound iSCSI (port 3260). The default NSG allows all outbound traffic, so this only matters if you've added outbound deny rules.
- The executable has to run on a compatible OS. A Windows Server 2025 backup can be mounted on Windows Server 2025, Windows 11 or Windows 10.
- Each download only works for 12 hours. Download a new one if it has expired.

### `Set-AzRecoveryServicesVaultProperty` couldn't disable soft delete
Some subscriptions turn on *always-on* soft delete or enhanced security for new vaults. The lab still works, but after cleanup the deleted backup data is kept for 14 days and the vault can't be removed until then. You can delete the VM and network resources right away and leave the empty vault, which costs nothing once the data has expired.

### `Remove-AzResourceGroup` fails because of the vault
The vault still holds backup items. Run `99-Remove-Lab.ps1`, which removes the backup data first. If items are soft-deleted, undelete them in the portal, then stop protection and delete the data again with soft delete turned off.

### Can't connect over Remote Desktop
Your public IP has probably changed since the NSG rule was created. Update the rule's source address in the portal (NSG > Inbound security rules > *Allow-RDP-From-My-IP*), or run `01-Deploy-Lab.ps1` again.

### Running the scripts on a Mac
- Run them from PowerShell 7 (`pwsh`), not from Terminal's default zsh shell.
- Use forward slashes: `./scripts/01-Deploy-Lab.ps1`.
- If `Connect-AzAccount` can't open a browser, run `Connect-AzAccount -UseDeviceAuthentication` and enter the code it shows at microsoft.com/devicelogin.
- The scripts in `vm/` run inside the Windows VM, not on your Mac.
