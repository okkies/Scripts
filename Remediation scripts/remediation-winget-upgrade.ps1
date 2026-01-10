<#
.SYNOPSIS
    Remediation script for WinGet package upgrades (2026 version)
.DESCRIPTION
    Uses Microsoft.WinGet.Client PowerShell module to upgrade packages
    Updated January 2026 to use official WinGet PowerShell module
#>

$app_2upgrade = "WINGETPROGRAMID"

# Check if Microsoft.WinGet.Client module is available
if (-not (Get-Module -ListAvailable -Name Microsoft.WinGet.Client)) {
    Write-Error "Microsoft.WinGet.Client module not installed. Please install it first."
    exit 1
}

try {
    # Import the WinGet module
    Import-Module Microsoft.WinGet.Client -ErrorAction Stop

    # Upgrade the package using the modern PowerShell cmdlet
    Write-Host "Upgrading package: $app_2upgrade"
    Update-WinGetPackage -Id $app_2upgrade -Mode Silent -Force

    Write-Host "Successfully upgraded: $app_2upgrade"
    exit 0

}
catch {
    Write-Error "Error while upgrading $app_2upgrade : $($_.Exception.Message)"
    exit 1
}
