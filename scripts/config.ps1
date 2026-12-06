# Shared settings for every lab script. Edit these once, before you start.
# Each script dot-sources this file:  . (Join-Path $PSScriptRoot 'config.ps1')

$Lab = @{
    Location        = 'eastus'                   # Keep the vault in the same region as the VM
    ResourceGroup   = 'rg-backup-lab'
    VmName          = 'vm-backup-lab'
    VmSize          = 'Standard_B2s'             # Cheap size that runs Windows Server comfortably
    VmImage         = 'MicrosoftWindowsServer:WindowsServer:2025-datacenter-azure-edition:latest'
    AdminUsername   = 'labadmin'
    VnetName        = 'vnet-backup-lab'
    SubnetName      = 'snet-default'
    NsgName         = 'nsg-backup-lab'
    PublicIpName    = 'pip-backup-lab'
    VaultName       = 'rsv-backup-lab'
    PolicyName      = 'lab-enhanced-daily'
    RetentionDays   = 7                          # Daily recovery points kept for this many days
    Redundancy      = 'LocallyRedundant'         # Cheapest; use GeoRedundant to test cross-region restore
}
