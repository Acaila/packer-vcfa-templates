$ErrorActionPreference = "Stop"

Write-Host "Removing temporary build files..."
Remove-Item "C:\Windows\Temp\packer-*.tmp" -Force -ErrorAction SilentlyContinue
Remove-Item "C:\Windows\Panther\Unattend.xml" -Force -ErrorAction SilentlyContinue
Remove-Item "C:\Windows\Panther\Unattend\Unattend.xml" -Force -ErrorAction SilentlyContinue

Write-Host "Configuring WinRM for VCFA template consumption..."
winrm quickconfig -quiet
winrm set winrm/config/service '@{AllowUnencrypted="true"}'
winrm set winrm/config/service/auth '@{Basic="true"}'
Set-Item -Path WSMan:\localhost\Service\Auth\Basic -Value $true
Set-Item -Path WSMan:\localhost\Service\AllowUnencrypted -Value $true
Set-Service WinRM -StartupType Automatic
Start-Service WinRM -ErrorAction SilentlyContinue

Write-Host "Ensuring WinRM firewall access remains open..."
Set-NetFirewallProfile -Profile Domain,Private,Public -Enabled True
Set-NetFirewallRule -DisplayGroup "Windows Remote Management" -Enabled True -Profile Domain,Private,Public -ErrorAction SilentlyContinue
if (-not (Get-NetFirewallRule -DisplayName "VCFA WinRM HTTP 5985" -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule `
        -DisplayName "VCFA WinRM HTTP 5985" `
        -Direction Inbound `
        -Action Allow `
        -Protocol TCP `
        -LocalPort 5985 `
        -Profile Domain,Private,Public | Out-Null
}

Write-Host "Resetting all connected physical adapters to DHCP..."
$adapters = Get-NetAdapter | Where-Object { $_.HardwareInterface -and $_.Status -ne "Disabled" }
foreach ($adapter in $adapters) {
    & netsh interface ipv4 set address name="$($adapter.Name)" source=dhcp
    & netsh interface ipv4 set dnsservers name="$($adapter.Name)" source=dhcp
}

Write-Host "Removing any build-time autologon registry values..."
$winlogonPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon"
Remove-ItemProperty -Path $winlogonPath -Name "AutoAdminLogon" -ErrorAction SilentlyContinue
Remove-ItemProperty -Path $winlogonPath -Name "DefaultUserName" -ErrorAction SilentlyContinue
Remove-ItemProperty -Path $winlogonPath -Name "DefaultPassword" -ErrorAction SilentlyContinue

Write-Host "Final image validation..."
$vmTools = Get-Service -Name VMTools -ErrorAction Stop
if ($vmTools.Status -ne "Running") {
    throw "VMware Tools is not running."
}

$pendingReboot = @(
    "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending",
    "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired"
) | Where-Object { Test-Path $_ }

if ($pendingReboot) {
    throw "A pending reboot was detected. Add a restart provisioner loop before finalising the production build."
}

$disabledFirewallProfiles = Get-NetFirewallProfile | Where-Object { -not $_.Enabled }
if ($disabledFirewallProfiles) {
    throw "One or more Windows Firewall profiles are disabled: $($disabledFirewallProfiles.Name -join ', ')"
}

Write-Host "Provisioning complete. Packer will run Sysprep during shutdown."
