<#
==================================================================================================================
Name:           Install Windows Package Manager (WinGet) with PowerShell Module
Description:    Installs WinGet CLI, dependencies, and Microsoft.WinGet.Client PowerShell module
Version:        2.0
Date :          Updated January 2026
Website:        https://bonben365.com
Script by:      https://github.com/bonben365
Notes:          2026 version includes Microsoft.WinGet.Client module installation
=================================================================================================================
#>

#Requires -RunAsAdministrator

Write-Host "===========================================================" -ForegroundColor Cyan
Write-Host " WinGet Installation Script (2026 Edition)" -ForegroundColor Cyan
Write-Host "===========================================================" -ForegroundColor Cyan
Write-Host

if ((Get-ExecutionPolicy) -notmatch "RemoteSigned|Unrestricted") {
   Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force
}

# Create temporary directory
$null = New-Item -Path $env:temp\temp -ItemType Directory -Force
Set-Location $env:temp\temp
$path = "$env:temp\temp"

#Install C++ Runtime framework packages for Desktop Bridge
Write-Host "Installing VC++ Runtime Libraries..." -ForegroundColor Green
$ProgressPreference='Silent'
$url = 'https://aka.ms/Microsoft.VCLibs.x64.14.00.Desktop.appx'
(New-Object Net.WebClient).DownloadFile($url, "$env:temp\temp\Microsoft.VCLibs.x64.14.00.Desktop.appx")
Add-AppxPackage -Path Microsoft.VCLibs.x64.14.00.Desktop.appx -ErrorAction SilentlyContinue | Out-Null

#Download and extract Nuget
Write-Host
Write-Host "Installing NuGet..." -ForegroundColor Green
$ProgressPreference='Silent'
$url = "https://dist.nuget.org/win-x86-commandline/latest/nuget.exe"
(New-Object Net.WebClient).DownloadFile($url, "$env:temp\temp\nuget.exe")
.\nuget.exe install Microsoft.UI.Xaml -Version 2.7 | Out-Null
Add-AppxPackage -Path "$path\Microsoft.UI.Xaml.2.7.0\tools\AppX\x64\Release\Microsoft.UI.Xaml.2.7.appx" -ErrorAction:SilentlyContinue | Out-Null

#Download winget and license file
Write-Host
Write-Host "Installing Windows Package Manager (WinGet CLI)..." -ForegroundColor Green
function getLink($match) {
    $uri = "https://api.github.com/repos/microsoft/winget-cli/releases/latest"
    $get = Invoke-RestMethod -uri $uri -Method Get -ErrorAction stop
    $data = $get.assets | Where-Object name -Match $match
    return $data.browser_download_url
}

$url = getLink("msixbundle")
$licenseUrl = getLink("License1.xml")

# Install winget
$fileName = 'winget.msixbundle'
$licenseName = 'license1.xml'

(New-Object Net.WebClient).DownloadFile($url, "$env:temp\temp\$fileName")
(New-Object Net.WebClient).DownloadFile($licenseUrl, "$env:temp\temp\$licenseName")

Add-AppxProvisionedPackage -Online -PackagePath $fileName -LicensePath $licenseName | Out-Null

Write-Host
Write-Host "Installing Microsoft.WinGet.Client PowerShell Module..." -ForegroundColor Green

# Install the official WinGet PowerShell module (2026 recommended approach)
try {
    # Check if PSGallery is trusted
    $psGallery = Get-PSRepository -Name PSGallery -ErrorAction SilentlyContinue
    if ($psGallery.InstallationPolicy -ne 'Trusted') {
        Set-PSRepository -Name PSGallery -InstallationPolicy Trusted
    }

    # Install the Microsoft.WinGet.Client module
    Install-Module -Name Microsoft.WinGet.Client -Force -AllowClobber -Scope AllUsers

    Write-Host "Microsoft.WinGet.Client module installed successfully!" -ForegroundColor Green
}
catch {
    Write-Warning "Failed to install Microsoft.WinGet.Client module: $($_.Exception.Message)"
}

Write-Host
Write-Host "===========================================================" -ForegroundColor Cyan
Write-Host " Installation Summary" -ForegroundColor Cyan
Write-Host "===========================================================" -ForegroundColor Cyan
Write-Host

# Checking installed apps
$packages = @("DesktopAppInstaller")
$report = ForEach ($package in $packages){
    Get-AppxProvisionedPackage -Online | Where-Object {$_.DisplayName -like "*$package*"} | Select-Object DisplayName,Version
}
$report | Format-Table

# Check WinGet module
$wingetModule = Get-Module -ListAvailable -Name Microsoft.WinGet.Client
if ($wingetModule) {
    Write-Host "Microsoft.WinGet.Client Module: v$($wingetModule.Version) ✓" -ForegroundColor Green
} else {
    Write-Host "Microsoft.WinGet.Client Module: Not installed ✗" -ForegroundColor Yellow
}

# Cleanup
Write-Host
Write-Host "Cleaning up temporary files..." -ForegroundColor Gray
Remove-Item $path\* -Recurse -Force

Write-Host
Write-Host "===========================================================" -ForegroundColor Cyan
Write-Host " Installation Complete!" -ForegroundColor Green
Write-Host "===========================================================" -ForegroundColor Cyan
Write-Host
Write-Host "You can now use WinGet with:" -ForegroundColor White
Write-Host "  - CLI: winget install <package>" -ForegroundColor Gray
Write-Host "  - PowerShell: Install-WinGetPackage -Id <package>" -ForegroundColor Gray
Write-Host
