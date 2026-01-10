<#
.SYNOPSIS
    Detection script for all WinGet package upgrades (2026 version)
.DESCRIPTION
    Uses Microsoft.WinGet.Client PowerShell module to detect all available upgrades
    Updated January 2026 to use official WinGet PowerShell module
#>

# Check if Microsoft.WinGet.Client module is available
if (-not (Get-Module -ListAvailable -Name Microsoft.WinGet.Client)) {
    Write-Host "Microsoft.WinGet.Client module not installed. Please install it first."
    exit 1
}

try {
    # Import the WinGet module
    Import-Module Microsoft.WinGet.Client -ErrorAction Stop

    # Get all installed packages
    $installedPackages = Get-WinGetPackage

    # Filter for packages with available updates
    $packagesWithUpdates = $installedPackages | Where-Object { $_.IsUpdateAvailable -eq $true }

    if ($packagesWithUpdates.Count -gt 0) {
        Write-Host "Upgrade(s) available for $($packagesWithUpdates.Count) package(s):"
        $packagesWithUpdates | ForEach-Object {
            Write-Host "  - $($_.Name) ($($_.Id)): $($_.InstalledVersion) -> $($_.AvailableVersion)"
        }
        exit 1 # upgrades available, remediation needed
    }
    else {
        Write-Host "No upgrades available"
        exit 0 # no upgrade, no action needed
    }
}
catch {
    Write-Error "Error checking for upgrades: $($_.Exception.Message)"
    exit 1
}
