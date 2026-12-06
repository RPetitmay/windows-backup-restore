<#
.SYNOPSIS
    Deploys the lab: resource group, a locked-down NSG, and a Windows Server 2025 VM.

.DESCRIPTION
    RDP (3389) is allowed only from your current public IP address, not from the whole internet.
    The VM is created with the Azure default security type (Trusted Launch), which is why
    02-Configure-Backup.ps1 uses an Enhanced backup policy.

.NOTES
    Requires the Az PowerShell module (Install-Module Az) and Connect-AzAccount.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'config.ps1')

if (-not (Get-AzContext)) { Connect-AzAccount | Out-Null }
Write-Host "Subscription: $((Get-AzContext).Subscription.Name)" -ForegroundColor Cyan

# 1. Resource group
New-AzResourceGroup -Name $Lab.ResourceGroup -Location $Lab.Location -Force | Out-Null
Write-Host "Resource group ready: $($Lab.ResourceGroup)"

# 2. NSG that only allows RDP from your IP
$myIp = (Invoke-RestMethod -Uri 'https://api.ipify.org').Trim()
Write-Host "Your public IP: $myIp (RDP will be allowed from this address only)"

$rdpRule = New-AzNetworkSecurityRuleConfig -Name 'Allow-RDP-From-My-IP' `
    -Description 'Temporary RDP access for the backup lab' `
    -Access Allow -Protocol Tcp -Direction Inbound -Priority 1000 `
    -SourceAddressPrefix "$myIp/32" -SourcePortRange '*' `
    -DestinationAddressPrefix '*' -DestinationPortRange 3389

New-AzNetworkSecurityGroup -Name $Lab.NsgName -ResourceGroupName $Lab.ResourceGroup `
    -Location $Lab.Location -SecurityRules $rdpRule -Force | Out-Null

# 3. VM. The password is prompted for and never written to disk.
$cred = Get-Credential -UserName $Lab.AdminUsername `
    -Message 'Password for the VM admin (12+ chars, upper, lower, number, symbol)'

$vm = New-AzVM -ResourceGroupName $Lab.ResourceGroup -Name $Lab.VmName -Location $Lab.Location `
    -Image $Lab.VmImage -Size $Lab.VmSize -Credential $cred `
    -VirtualNetworkName $Lab.VnetName -SubnetName $Lab.SubnetName `
    -SecurityGroupName $Lab.NsgName -PublicIpAddressName $Lab.PublicIpName -PublicIpSku Standard

$ip = (Get-AzPublicIpAddress -ResourceGroupName $Lab.ResourceGroup -Name $Lab.PublicIpName).IpAddress
$securityType = (Get-AzVM -ResourceGroupName $Lab.ResourceGroup -Name $Lab.VmName).SecurityProfile.SecurityType

Write-Host ''
Write-Host 'VM deployed.' -ForegroundColor Green
Write-Host "  Name:          $($Lab.VmName)"
Write-Host "  Public IP:     $ip"
Write-Host "  Security type: $securityType"
Write-Host "  Connect with:  Remote Desktop (Windows) or Windows App (Mac) to $ip, user $($Lab.AdminUsername)"
