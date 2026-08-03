$ErrorActionPreference = "Stop"

if (Get-Service -Name VMTools -ErrorAction SilentlyContinue) {
    Write-Host "VMware Tools is already installed."
    exit 0
}

Write-Host "Searching attached CD-ROM media for VMware Tools setup.exe..."
$installer = Get-Volume |
    Where-Object { $_.DriveType -eq "CD-ROM" -and $_.DriveLetter } |
    ForEach-Object {
        $root = "$($_.DriveLetter):\"
        $toolsPath = Join-Path $root "Program Files\VMware\VMware Tools"
        $setupPath = Join-Path $root "setup.exe"

        if ((Test-Path $toolsPath) -and (Test-Path $setupPath)) {
            Get-Item $setupPath
        }
    } |
    Select-Object -First 1

if (-not $installer) {
    throw "VMware Tools setup.exe was not found on attached CD-ROM media."
}

Write-Host "Installing VMware Tools from $($installer.FullName)..."
$arguments = '/S /v "/qn REBOOT=R ADDLOCAL=ALL"'
$process = Start-Process -FilePath $installer.FullName -ArgumentList $arguments -Wait -PassThru

if ($process.ExitCode -notin @(0, 3010)) {
    throw "VMware Tools installer failed with exit code $($process.ExitCode)."
}

$vmTools = Get-Service -Name VMTools -ErrorAction Stop
Set-Service VMTools -StartupType Automatic
if ($vmTools.Status -ne "Running") {
    Start-Service VMTools
}

Write-Host "VMware Tools installation complete."
