$ErrorActionPreference = "Stop"

Write-Host "Installing available Windows updates..."
try {
    $updateSession = New-Object -ComObject Microsoft.Update.Session
    $updateSearcher = $updateSession.CreateUpdateSearcher()
    $searchResult = $updateSearcher.Search("IsInstalled=0 and Type='Software'")

    if ($searchResult.Updates.Count -gt 0) {
        $updates = New-Object -ComObject Microsoft.Update.UpdateColl
        foreach ($update in $searchResult.Updates) {
            if (-not $update.EulaAccepted) {
                $update.AcceptEula()
            }
            [void]$updates.Add($update)
        }

        $downloader = $updateSession.CreateUpdateDownloader()
        $downloader.Updates = $updates
        $downloadResult = $downloader.Download()

        $installer = $updateSession.CreateUpdateInstaller()
        $installer.Updates = $updates
        $installResult = $installer.Install()

        Write-Host "Windows Update result: $($installResult.ResultCode)"
        Write-Host "Reboot required: $($installResult.RebootRequired)"
    }
    else {
        Write-Host "No applicable Windows updates found."
    }
}
catch {
    Write-Warning "Windows Update failed and will not fail the build: $($_.Exception.Message)"
}

Write-Host "Confirming VMware Tools..."
$vmTools = Get-Service -Name VMTools -ErrorAction Stop
Set-Service VMTools -StartupType Automatic
if ($vmTools.Status -ne "Running") {
    Start-Service VMTools
}
