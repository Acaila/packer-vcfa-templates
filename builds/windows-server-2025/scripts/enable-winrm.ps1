$ErrorActionPreference = "Stop"

Set-Item -Path WSMan:\localhost\Service\Auth\Basic -Value $true
Set-Item -Path WSMan:\localhost\Service\AllowUnencrypted -Value $true

winrm quickconfig -quiet
winrm set winrm/config/service '@{AllowUnencrypted="true"}'
winrm set winrm/config/service/auth '@{Basic="true"}'

Set-NetFirewallRule -DisplayGroup "Windows Remote Management" -Enabled True -Profile Domain,Private,Public -ErrorAction SilentlyContinue

Set-Service WinRM -StartupType Automatic
Restart-Service WinRM
