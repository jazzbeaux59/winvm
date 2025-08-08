# ================================
# Windows Server 2022 Post-Install Script
# Run as Administrator inside the VM
# ================================

# -------- CONFIGURE THESE --------
$InterfaceAlias = "Ethernet"           # Name shown in 'Get-NetAdapter'
$StaticIP      = "192.168.4.50"        # Your chosen static IP
$SubnetMask    = "255.255.252.0"       # Matches your /22 network
$Gateway       = "192.168.4.1"         # Your network's default gateway
$DNS           = @("8.8.8.8","8.8.4.4")# DNS servers
$VirtioDrive   = "E:\"                  # Drive letter of VirtIO ISO
# ----------------------------------

Write-Host "=== Enabling Remote Desktop ==="
Set-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\Terminal Server' `
                 -Name "fDenyTSConnections" -Value 0
Enable-NetFirewallRule -DisplayGroup "Remote Desktop"

Write-Host "=== Setting Static IP ==="
New-NetIPAddress -InterfaceAlias $InterfaceAlias `
                 -IPAddress $StaticIP `
                 -PrefixLength 22 `
                 -DefaultGateway $Gateway -ErrorAction SilentlyContinue
Set-DnsClientServerAddress -InterfaceAlias $InterfaceAlias -ServerAddresses $DNS

Write-Host "=== Installing VirtIO Drivers ==="
# Recursively install all drivers from VirtIO ISO
pnputil /add-driver ($VirtioDrive + "*.inf") /subdirs /install

Write-Host "=== Running Windows Update (may take a while) ==="
Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force
Set-PSRepository PSGallery -InstallationPolicy Trusted
Install-Module PSWindowsUpdate -Force
Import-Module PSWindowsUpdate
Install-WindowsUpdate -AcceptAll -AutoReboot

Write-Host "=== Post-install configuration complete! ==="

