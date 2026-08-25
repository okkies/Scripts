<#
.SYNOPSIS
    Remediation script to free up disk space on the system drive (2026 version)
.DESCRIPTION
    Safely cleans up common space wasters:
    - User and system temp folders (files older than 7 days)
    - Windows Update download cache
    - Delivery Optimization cache
    - Recycle Bin
    Designed for Intune Proactive Remediations - run in SYSTEM context, 64-bit.
#>

Start-Transcript -Path "$env:ProgramData\Microsoft\IntuneManagementExtension\Logs\DiskSpace_Remediate.log" -Append

$TempFileMaxAgeDays = 7

function Get-FreeGB {
    $volume = Get-Volume -DriveLetter $env:SystemDrive.TrimEnd(':')
    return [math]::Round($volume.SizeRemaining / 1GB, 2)
}

try {
    $freeBefore = Get-FreeGB
    Write-Output "Free space before cleanup: $freeBefore GB"

    # 1. Clean temp folders (only files older than the cutoff, never locked files)
    $cutoff = (Get-Date).AddDays(-$TempFileMaxAgeDays)
    $tempPaths = @(
        "$env:SystemRoot\Temp"
        "$env:SystemDrive\Users\*\AppData\Local\Temp"
    )
    foreach ($tempPath in $tempPaths) {
        Write-Output "Cleaning temp files older than $TempFileMaxAgeDays days in: $tempPath"
        Get-ChildItem -Path $tempPath -Recurse -Force -ErrorAction SilentlyContinue |
            Where-Object { -not $_.PSIsContainer -and $_.LastWriteTime -lt $cutoff } |
            Remove-Item -Force -ErrorAction SilentlyContinue
    }

    # 2. Clean Windows Update download cache
    Write-Output "Cleaning Windows Update download cache..."
    Stop-Service -Name wuauserv -Force -ErrorAction SilentlyContinue
    Remove-Item -Path "$env:SystemRoot\SoftwareDistribution\Download\*" -Recurse -Force -ErrorAction SilentlyContinue
    Start-Service -Name wuauserv -ErrorAction SilentlyContinue

    # 3. Clean Delivery Optimization cache (cmdlet is not present on every SKU)
    if (Get-Command -Name Delete-DeliveryOptimizationCache -ErrorAction SilentlyContinue) {
        Write-Output "Cleaning Delivery Optimization cache..."
        Delete-DeliveryOptimizationCache -Force -ErrorAction SilentlyContinue
    }

    # 4. Empty Recycle Bin for all users
    Write-Output "Emptying Recycle Bin..."
    Clear-RecycleBin -Force -ErrorAction SilentlyContinue

    $freeAfter = Get-FreeGB
    $reclaimed = [math]::Round($freeAfter - $freeBefore, 2)
    Write-Output "Free space after cleanup: $freeAfter GB (reclaimed: $reclaimed GB)"

    Stop-Transcript
    Exit 0
}
catch {
    Write-Error "Error during disk cleanup: $($_.Exception.Message)"
    Stop-Transcript
    Exit 1
}
