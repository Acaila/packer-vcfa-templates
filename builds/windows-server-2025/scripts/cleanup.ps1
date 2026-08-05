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
Write-Host "Removing non-present network adapters..."
Get-PnpDevice -Class Net -ErrorAction SilentlyContinue |
    Where-Object { $_.Status -in @("Unknown", "Error") -or $_.Problem -eq 45 } |
    ForEach-Object {
        pnputil /remove-device $_.InstanceId | Out-Null
    }

Write-Host "Removing stale network connection profiles..."
Get-ChildItem "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\NetworkList\Profiles" -ErrorAction SilentlyContinue |
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
Get-ChildItem "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\NetworkList\Signatures\Unmanaged" -ErrorAction SilentlyContinue |
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
Get-ChildItem "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\NetworkList\Signatures\Managed" -ErrorAction SilentlyContinue |
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue

$adapters = Get-NetAdapter | Where-Object { $_.HardwareInterface -and $_.Status -ne "Disabled" }
foreach ($adapter in $adapters) {
    & netsh interface ipv4 set address name="$($adapter.Name)" source=dhcp
    & netsh interface ipv4 set dnsservers name="$($adapter.Name)" source=dhcp
}

$primaryAdapter = Get-NetAdapter |
    Where-Object { $_.HardwareInterface -and $_.Status -ne "Disabled" } |
    Sort-Object -Property ifIndex |
    Select-Object -First 1

if ($primaryAdapter -and $primaryAdapter.Name -ne "Ethernet0") {
    Rename-NetAdapter -Name $primaryAdapter.Name -NewName "Ethernet0" -ErrorAction SilentlyContinue
}

Write-Host "Disabling IPv6 on all network adapters..."
New-Item -Path "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters" -Force | Out-Null
Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters" -Name "DisabledComponents" -Type DWord -Value 0xff
Get-NetAdapterBinding -ComponentID ms_tcpip6 -ErrorAction SilentlyContinue |
    Where-Object { $_.Enabled } |
    ForEach-Object {
        Disable-NetAdapterBinding -Name $_.Name -ComponentID ms_tcpip6
    }

Write-Host "Persisting default OOBE locale and privacy choices..."
& reg.exe add "HKLM\SYSTEM\CurrentControlSet\Control\Nls\Language" /v InstallLanguage /t REG_SZ /d 0409 /f | Out-Null
& reg.exe add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\OOBE" /v SkipMachineOOBE /t REG_DWORD /d 1 /f | Out-Null
& reg.exe add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\OOBE" /v SkipUserOOBE /t REG_DWORD /d 1 /f | Out-Null
& reg.exe add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\OOBE" /v PrivacyConsentStatus /t REG_DWORD /d 1 /f | Out-Null
& reg.exe add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\CloudExperienceHost\OOBE" /v DisableVoice /t REG_DWORD /d 1 /f | Out-Null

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

Write-Host "Provisioning complete. Packer will shut down without Sysprep; VCFA will run guest customization."
