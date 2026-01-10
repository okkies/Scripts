<#
.SYNOPSIS
    Detection script for Adobe Acrobat Reader upgrades (2026 version)
.DESCRIPTION
    Uses Microsoft.WinGet.Client PowerShell module to detect Adobe Reader upgrades
    Updated January 2026 to use official WinGet PowerShell module
.NOTES
    Author: John Bryntze
    Date: Updated January 2026
#>

## Variables
$JBNAppID = "Adobe.Acrobat.Reader.32-bit"
$JBNAppFriendlyName = "Adobe Acrobat Reader"

# Check if Microsoft.WinGet.Client module is available
if (-not (Get-Module -ListAvailable -Name Microsoft.WinGet.Client)) {
    Write-Host "Microsoft.WinGet.Client module not installed. Please install it first."
    exit 1
}

try {
    # Import the WinGet module
    Import-Module Microsoft.WinGet.Client -ErrorAction Stop

    # Check locally installed software version
    $installedPackage = Get-WinGetPackage -Id $JBNAppID -ErrorAction SilentlyContinue

    if ($installedPackage) {
        # Check if needs update
        if ($installedPackage.IsUpdateAvailable) {
            Write-Host "$JBNAppFriendlyName is installed but not the latest version, needs an update"
            Write-Host "Current: $($installedPackage.InstalledVersion) | Available: $($installedPackage.AvailableVersion)"
            exit 1
        }
        else {
            Write-Host "$JBNAppFriendlyName is installed and is the latest version ($($installedPackage.InstalledVersion))"
            exit 0
        }
    }
    else {
        Write-Host "$JBNAppFriendlyName is not installed"
        exit 0
    }
}
catch {
    Write-Error "Error checking Adobe Reader version: $($_.Exception.Message)"
    exit 1
}
