<#
.SYNOPSIS
    Removes everything the lab created so it stops costing money.

.DESCRIPTION
    A Recovery Services vault can't be deleted while it still holds backup data, so this:
      1. Stops protection and deletes the VM's recovery points.
      2. Deletes the whole resource group (VM, disks, network, vault).
    If soft delete is still on, deleted backup data is kept for 14 days and the vault
    can't be removed until then. See docs/troubleshooting.md.
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param()

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'config.ps1')

if (-not $PSCmdlet.ShouldProcess($Lab.ResourceGroup, 'Delete all backup data and the resource group')) { return }

$vault = Get-AzRecoveryServicesVault -ResourceGroupName $Lab.ResourceGroup -Name $Lab.VaultName -ErrorAction SilentlyContinue
if ($vault) {
    $items = Get-AzRecoveryServicesBackupItem -BackupManagementType AzureVM -WorkloadType AzureVM -VaultId $vault.ID
    foreach ($item in $items) {
        Write-Host "Stopping protection and deleting backup data for $($item.Name)..."
        Disable-AzRecoveryServicesBackupProtection -Item $item -VaultId $vault.ID -RemoveRecoveryPoints -Force | Out-Null
    }
}

Write-Host "Deleting resource group $($Lab.ResourceGroup) (this takes several minutes)..."
Remove-AzResourceGroup -Name $Lab.ResourceGroup -Force | Out-Null
Write-Host 'Lab removed.' -ForegroundColor Green
