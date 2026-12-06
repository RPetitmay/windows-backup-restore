<#
.SYNOPSIS
    Starts an on-demand backup, waits for it to finish, and lists the recovery points.

.DESCRIPTION
    Run this AFTER creating test data in the VM (vm\New-TestData.ps1), so the recovery point
    contains the files you are going to delete and restore. The first backup of a VM usually
    takes 30-90 minutes because it copies the full disk to the vault.
#>
[CmdletBinding()]
param(
    [int]$KeepForDays = 7
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'config.ps1')

$vault     = Get-AzRecoveryServicesVault -ResourceGroupName $Lab.ResourceGroup -Name $Lab.VaultName
$container = Get-AzRecoveryServicesBackupContainer -ContainerType AzureVM -FriendlyName $Lab.VmName -VaultId $vault.ID
$item      = Get-AzRecoveryServicesBackupItem -Container $container -WorkloadType AzureVM -VaultId $vault.ID

$started = Get-Date
$job = Backup-AzRecoveryServicesBackupItem -Item $item -VaultId $vault.ID `
    -ExpiryDateTimeUTC (Get-Date).ToUniversalTime().AddDays($KeepForDays)
Write-Host "Backup job started at $($started.ToString('HH:mm:ss')). Job ID: $($job.JobId)"
Write-Host 'Waiting for it to finish (checks every 60 seconds)...'

do {
    Start-Sleep -Seconds 60
    $job = Get-AzRecoveryServicesBackupJobDetail -JobId $job.JobId -VaultId $vault.ID
    $elapsed = [int]((Get-Date) - $started).TotalMinutes
    Write-Host ("  {0,3} min  {1}" -f $elapsed, $job.Status)
} while ($job.Status -in 'InProgress', 'Cancelling')

if ($job.Status -ne 'Completed') {
    throw "Backup job ended with status '$($job.Status)'. Check the job in the portal for details."
}

$duration = (Get-Date) - $started
Write-Host ''
Write-Host ("Backup completed in {0:hh\:mm\:ss}." -f $duration) -ForegroundColor Green
Write-Host 'Record this time in the Results table of the README.'

$rps = Get-AzRecoveryServicesBackupRecoveryPoint -Item $item -VaultId $vault.ID `
    -StartDate (Get-Date).ToUniversalTime().AddDays(-7) -EndDate (Get-Date).ToUniversalTime()
$rps | Select-Object RecoveryPointId, RecoveryPointTime, RecoveryPointType | Format-Table -AutoSize
