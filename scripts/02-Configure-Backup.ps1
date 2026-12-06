<#
.SYNOPSIS
    Creates the Recovery Services vault, an Enhanced daily backup policy, and protects the VM.

.DESCRIPTION
    - Storage redundancy must be set BEFORE any item is protected; it can't be changed afterwards.
    - Trusted Launch VMs require an Enhanced policy, so a Standard "DefaultPolicy" is not used.
    - Soft delete is turned off so the lab can be cleaned up immediately. Keep it ON in production.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'config.ps1')

# 1. Vault
$vault = Get-AzRecoveryServicesVault -ResourceGroupName $Lab.ResourceGroup -Name $Lab.VaultName -ErrorAction SilentlyContinue
if (-not $vault) {
    $vault = New-AzRecoveryServicesVault -Name $Lab.VaultName -ResourceGroupName $Lab.ResourceGroup -Location $Lab.Location
    Write-Host "Vault created: $($Lab.VaultName)"
}

Set-AzRecoveryServicesBackupProperty -Vault $vault -BackupStorageRedundancy $Lab.Redundancy
Write-Host "Storage redundancy: $($Lab.Redundancy)"

try {
    Set-AzRecoveryServicesVaultProperty -VaultId $vault.ID -SoftDeleteFeatureState Disable | Out-Null
    Write-Host 'Soft delete: disabled (lab only, so cleanup is immediate)'
} catch {
    Write-Warning "Could not disable soft delete: $($_.Exception.Message)"
    Write-Warning 'Cleanup may leave soft-deleted backup data for 14 days. See docs/troubleshooting.md.'
}

# 2. Enhanced daily policy
$policy = Get-AzRecoveryServicesBackupProtectionPolicy -Name $Lab.PolicyName -VaultId $vault.ID -ErrorAction SilentlyContinue
if (-not $policy) {
    $schedule = Get-AzRecoveryServicesBackupSchedulePolicyObject -WorkloadType AzureVM `
        -BackupManagementType AzureVM -PolicySubType Enhanced -ScheduleRunFrequency Daily

    $retention = Get-AzRecoveryServicesBackupRetentionPolicyObject -WorkloadType AzureVM `
        -BackupManagementType AzureVM -ScheduleRunFrequency Daily
    $retention.IsWeeklyScheduleEnabled  = $false
    $retention.IsMonthlyScheduleEnabled = $false
    $retention.IsYearlyScheduleEnabled  = $false
    $retention.DailySchedule.DurationCountInDays = $Lab.RetentionDays

    $policy = New-AzRecoveryServicesBackupProtectionPolicy -Name $Lab.PolicyName `
        -WorkloadType AzureVM -BackupManagementType AzureVM `
        -SchedulePolicy $schedule -RetentionPolicy $retention -VaultId $vault.ID
    Write-Host "Policy created: $($Lab.PolicyName) (daily, keep $($Lab.RetentionDays) days)"
}

# 3. Protect the VM
Enable-AzRecoveryServicesBackupProtection -ResourceGroupName $Lab.ResourceGroup -Name $Lab.VmName `
    -Policy $policy -VaultId $vault.ID | Out-Null

Write-Host ''
Write-Host "Backup protection enabled for $($Lab.VmName)." -ForegroundColor Green
Write-Host 'Next: RDP in and run vm\New-TestData.ps1, then run 03-Run-Backup.ps1.'
