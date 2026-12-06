<#
.SYNOPSIS
    Run INSIDE the VM. Copies files back from the mounted recovery point and proves they're identical.

.DESCRIPTION
    If -SourcePath is given (the LabData folder on the drive the recovery executable mounted,
    for example F:\LabData), the files are copied back to C:\LabData first.
    Every file is then hashed and compared with C:\LabEvidence\manifest.json, and the time since
    the simulated incident is reported. Results are saved to C:\LabEvidence\restore-report.json.

.EXAMPLE
    .\Test-Restore.ps1 -SourcePath 'F:\LabData'
#>
[CmdletBinding()]
param(
    [string]$SourcePath,
    [string]$DataPath     = 'C:\LabData',
    [string]$EvidencePath = 'C:\LabEvidence'
)

$ErrorActionPreference = 'Stop'
$manifestFile = Join-Path $EvidencePath 'manifest.json'
if (-not (Test-Path $manifestFile)) { throw "No manifest at $manifestFile. Run New-TestData.ps1 first." }

if ($SourcePath) {
    if (-not (Test-Path $SourcePath)) { throw "Source path $SourcePath not found. Is the recovery point mounted?" }
    Write-Host "Copying $SourcePath -> $DataPath"
    Copy-Item -Path $SourcePath -Destination $DataPath -Recurse -Force
}

$expected = Get-Content $manifestFile -Raw | ConvertFrom-Json
$results = foreach ($file in $expected) {
    $path = Join-Path $DataPath $file.RelativePath
    if (Test-Path $path) {
        $hash = (Get-FileHash -Path $path -Algorithm SHA256).Hash
        [pscustomobject]@{ File = $file.RelativePath; Status = if ($hash -eq $file.Sha256) { 'PASS' } else { 'HASH MISMATCH' } }
    } else {
        [pscustomobject]@{ File = $file.RelativePath; Status = 'MISSING' }
    }
}

$results | Format-Table -AutoSize
$passed = @($results | Where-Object Status -eq 'PASS').Count
$total  = $results.Count

$incidentFile = Join-Path $EvidencePath 'incident.json'
$minutes = $null
if (Test-Path $incidentFile) {
    $deletedAt = [datetime](Get-Content $incidentFile -Raw | ConvertFrom-Json).DeletedAt
    $minutes = [math]::Round(((Get-Date) - $deletedAt).TotalMinutes, 1)
}

[pscustomobject]@{
    VerifiedAt          = (Get-Date).ToString('o')
    FilesPassed         = $passed
    FilesExpected       = $total
    MinutesSinceIncident = $minutes
} | ConvertTo-Json | Set-Content -Path (Join-Path $EvidencePath 'restore-report.json')

if ($passed -eq $total) {
    Write-Host "RESTORE VERIFIED: $passed of $total files match their original SHA-256 hash." -ForegroundColor Green
} else {
    Write-Host "RESTORE INCOMPLETE: $passed of $total files match." -ForegroundColor Red
}
if ($null -ne $minutes) { Write-Host "Time from deletion to verified restore: $minutes minutes" }
Write-Host 'Take a screenshot, then unmount the recovery point (scripts\04-File-Recovery.ps1 -Unmount).'
