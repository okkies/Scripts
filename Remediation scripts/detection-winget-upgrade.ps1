<#
.SYNOPSIS
    Detection script for WinGet package upgrades (2026 version)
.DESCRIPTION
    Uses Microsoft.WinGet.Client PowerShell module to detect available upgrades
    Updated January 2026 to use official WinGet PowerShell module
#>

$app_2upgrade = "WINGETPROGRAMID"

# Check if Microsoft.WinGet.Client module is available
if (-not (Get-Module -ListAvailable -Name Microsoft.WinGet.Client)) {
    Write-Host "Microsoft.WinGet.Client module not installed. Please install it first."
    exit 1
}

try {
    # Import the WinGet module
    Import-Module Microsoft.WinGet.Client -ErrorAction Stop

    # Get the installed package
    $installedPackage = Get-WinGetPackage -Id $app_2upgrade -ErrorAction SilentlyContinue

    if ($installedPackage) {
        # Check if an update is available
        if ($installedPackage.IsUpdateAvailable) {
            Write-Host "Upgrade available for: $app_2upgrade (Current: $($installedPackage.InstalledVersion), Available: $($installedPackage.AvailableVersion))"
            exit 1 # upgrade available, remediation needed
        }
        else {
            Write-Host "No upgrade available for: $app_2upgrade (Version: $($installedPackage.InstalledVersion))"
            exit 0 # no upgrade, no action needed
        }
    }
    else {
        Write-Host "Package $app_2upgrade not found"
        exit 0
    }
}
catch {
    Write-Error "Error checking for upgrades: $($_.Exception.Message)"
    exit 1
}
