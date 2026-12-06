<#
.SYNOPSIS
    Run INSIDE the VM. Creates sample business files and records their SHA-256 hashes.

.DESCRIPTION
    Creates C:\LabData with a few realistic files plus one larger binary file, then writes a
    manifest (file names, sizes, hashes) to C:\LabEvidence\manifest.json. Test-Restore.ps1
    compares restored files against this manifest to prove they came back byte-for-byte identical.
#>
[CmdletBinding()]
param(
    [string]$DataPath     = 'C:\LabData',
    [string]$EvidencePath = 'C:\LabEvidence'
)

$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Path $DataPath, "$DataPath\Finance", "$DataPath\HR" -Force | Out-Null
New-Item -ItemType Directory -Path $EvidencePath -Force | Out-Null

# Sample files
$invoices = 1..50 | ForEach-Object {
    [pscustomobject]@{
        InvoiceId = 'INV-{0:D5}' -f (10000 + $_)
        Customer  = "Customer $_"
        Amount    = [math]::Round((Get-Random -Minimum 100 -Maximum 25000) + (Get-Random) / [int]::MaxValue, 2)
        DueDate   = (Get-Date).AddDays((Get-Random -Minimum 1 -Maximum 60)).ToString('yyyy-MM-dd')
    }
}
$invoices | Export-Csv -Path "$DataPath\Finance\invoices-q4.csv" -NoTypeInformation

@"
Employee onboarding checklist
-----------------------------
1. Create account in Active Directory
2. Assign license and mailbox
3. Add to department security group
4. Issue laptop and enroll in Intune
Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm')
"@ | Set-Content -Path "$DataPath\HR\onboarding-checklist.txt"

@{ App = 'Payroll'; Version = '3.2.1'; Server = $env:COMPUTERNAME; Created = (Get-Date).ToString('o') } |
    ConvertTo-Json | Set-Content -Path "$DataPath\app-config.json"

# A 10 MB binary file, so the test isn't only tiny text files
$bytes = New-Object byte[] (10MB)
[System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
[System.IO.File]::WriteAllBytes("$DataPath\archive.bin", $bytes)

# Manifest of hashes
$manifest = Get-ChildItem -Path $DataPath -File -Recurse | ForEach-Object {
    [pscustomobject]@{
        RelativePath = $_.FullName.Substring($DataPath.Length).TrimStart('\')
        SizeBytes    = $_.Length
        Sha256       = (Get-FileHash -Path $_.FullName -Algorithm SHA256).Hash
    }
}
$manifest | ConvertTo-Json | Set-Content -Path "$EvidencePath\manifest.json"

Write-Host "Created $($manifest.Count) files in $DataPath" -ForegroundColor Green
$manifest | Format-Table RelativePath, SizeBytes, @{ n = 'Sha256 (first 16)'; e = { $_.Sha256.Substring(0, 16) } } -AutoSize
Write-Host "Manifest saved to $EvidencePath\manifest.json"
Write-Host 'Next: run scripts\03-Run-Backup.ps1 from your own computer.'
