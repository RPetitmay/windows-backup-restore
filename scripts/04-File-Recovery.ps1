<#
.SYNOPSIS
    Gets (or closes) file-level access to the latest recovery point.

.DESCRIPTION
    -Mount   Downloads the Azure Backup file-recovery executable and prints its password.
             Copy the .exe into the VM, run it as Administrator, enter the password, and the
             recovery point's volumes appear as new drive letters.
    -Unmount Closes access when you're done. Do this every time; access expires after 12 hours anyway.

    You can do the same in the portal: VM > Backup > File Recovery > Download Executable.

.EXAMPLE
    .\04-File-Recovery.ps1 -Mount
    .\04-File-Recovery.ps1 -Unmount
#>
[CmdletBinding(DefaultParameterSetName = 'Mount')]
param(
    [Parameter(ParameterSetName = 'Mount')]   [switch]$Mount,
    [Parameter(ParameterSetName = 'Unmount')] [switch]$Unmount,
    [string]$DownloadPath = (Join-Path (Split-Path $PSScriptRoot -Parent) 'recovery')
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'config.ps1')

$vault     = Get-AzRecoveryServicesVault -ResourceGroupName $Lab.ResourceGroup -Name $Lab.VaultName
$container = Get-AzRecoveryServicesBackupContainer -ContainerType AzureVM -FriendlyName $Lab.VmName -VaultId $vault.ID
$item      = Get-AzRecoveryServicesBackupItem -Container $container -WorkloadType AzureVM -VaultId $vault.ID

$rp = Get-AzRecoveryServicesBackupRecoveryPoint -Item $item -VaultId $vault.ID `
        -StartDate (Get-Date).ToUniversalTime().AddDays(-30) -EndDate (Get-Date).ToUniversalTime() |
      Sort-Object RecoveryPointTime -Descending | Select-Object -First 1

if (-not $rp) { throw 'No recovery points found. Run 03-Run-Backup.ps1 first.' }
Write-Host "Using recovery point from $($rp.RecoveryPointTime) (UTC)"

if ($Unmount) {
    Disable-AzRecoveryServicesBackupRPMountScript -RecoveryPoint $rp -VaultId $vault.ID
    Write-Host 'Recovery point access closed.' -ForegroundColor Green
    return
}

New-Item -ItemType Directory -Path $DownloadPath -Force | Out-Null
$script = Get-AzRecoveryServicesBackupRPMountScript -RecoveryPoint $rp -VaultId $vault.ID -Path $DownloadPath

Write-Host ''
Write-Host 'File-recovery executable downloaded.' -ForegroundColor Green
Write-Host "  File:     $(Join-Path $DownloadPath $script.Filename)"
Write-Host "  Password: $($script.Password)   (needed when you run it; do not commit it)"
Write-Host ''
Write-Host 'Next: copy the .exe into the VM, run it as Administrator, then run vm\Test-Restore.ps1'
Write-Host '      with -SourcePath pointing at the mounted drive. Finish with: .\04-File-Recovery.ps1 -Unmount'
