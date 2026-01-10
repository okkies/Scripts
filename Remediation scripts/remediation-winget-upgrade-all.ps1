<#
.SYNOPSIS
    Remediation script to upgrade all WinGet packages (2026 version)
.DESCRIPTION
    Uses Microsoft.WinGet.Client PowerShell module to upgrade all packages
    Updated January 2026 to use official WinGet PowerShell module
#>

# Check if Microsoft.WinGet.Client module is available
if (-not (Get-Module -ListAvailable -Name Microsoft.WinGet.Client)) {
    Write-Error "Microsoft.WinGet.Client module not installed. Please install it first."
    exit 1
}

try {
    # Import the WinGet module
    Import-Module Microsoft.WinGet.Client -ErrorAction Stop

    Write-Host "Upgrading all packages..."

    # Get all packages with available updates
    $packagesWithUpdates = Get-WinGetPackage | Where-Object { $_.IsUpdateAvailable -eq $true }

    if ($packagesWithUpdates.Count -gt 0) {
        Write-Host "Updating $($packagesWithUpdates.Count) package(s)..."

        # Update all packages using the modern PowerShell cmdlet
        Update-WinGetPackage -All -Mode Silent -Force

        Write-Host "Successfully upgraded all packages"
    }
    else {
        Write-Host "No packages to upgrade"
    }

    exit 0

}
catch {
    Write-Error "Error while upgrading packages: $($_.Exception.Message)"
    exit 1
}
