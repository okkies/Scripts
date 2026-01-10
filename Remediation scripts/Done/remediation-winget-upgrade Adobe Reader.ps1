<#
.SYNOPSIS
    Remediation script for Adobe Acrobat Reader upgrades (2026 version)
.DESCRIPTION
    Uses Microsoft.WinGet.Client PowerShell module to upgrade Adobe Reader
    Updated January 2026 to use official WinGet PowerShell module
.NOTES
    Author: John Bryntze
    Date: Updated January 2026
#>

## Variables
$JBNAppID = "Adobe.Acrobat.Reader.32-bit"

# Check if Microsoft.WinGet.Client module is available
if (-not (Get-Module -ListAvailable -Name Microsoft.WinGet.Client)) {
    Write-Error "Microsoft.WinGet.Client module not installed. Please install it first."
    exit 1
}

try {
    # Import the WinGet module
    Import-Module Microsoft.WinGet.Client -ErrorAction Stop

    Write-Host "Upgrading $JBNAppID..."

    # Upgrade Adobe Reader using the modern PowerShell cmdlet
    Update-WinGetPackage -Id $JBNAppID -Mode Silent -Force

    Write-Host "Successfully upgraded: $JBNAppID"
    exit 0

}
catch {
    Write-Error "Error while upgrading $JBNAppID : $($_.Exception.Message)"
    exit 1
}
