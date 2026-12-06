<#
.SYNOPSIS
    Run INSIDE the VM. Simulates accidental data loss by permanently deleting C:\LabData.

.DESCRIPTION
    Uses Remove-Item, so the files skip the Recycle Bin and the only way back is the backup.
    The time of the deletion is saved to C:\LabEvidence\incident.json so Test-Restore.ps1 can
    report how long recovery took.
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string]$DataPath     = 'C:\LabData',
    [string]$EvidencePath = 'C:\LabEvidence'
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $DataPath)) { throw "$DataPath doesn't exist. Run New-TestData.ps1 first." }
if (-not $PSCmdlet.ShouldProcess($DataPath, 'Permanently delete (simulated data loss)')) { return }

$fileCount = (Get-ChildItem -Path $DataPath -File -Recurse).Count
Remove-Item -Path $DataPath -Recurse -Force

$incident = [pscustomobject]@{
    DeletedPath  = $DataPath
    FilesDeleted = $fileCount
    DeletedAt    = (Get-Date).ToString('o')
}
$incident | ConvertTo-Json | Set-Content -Path "$EvidencePath\incident.json"

Write-Host "Deleted $fileCount files from $DataPath at $(Get-Date -Format 'HH:mm:ss')." -ForegroundColor Yellow
Write-Host "Test-Path $DataPath -> $(Test-Path $DataPath)"
Write-Host 'Take a screenshot now, then start the file recovery.'
