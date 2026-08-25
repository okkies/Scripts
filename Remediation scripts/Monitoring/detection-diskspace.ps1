<#
.SYNOPSIS
    Detection script for low disk space on the system drive (2026 version)
.DESCRIPTION
    Checks free space on the system drive and flags the device for remediation
    when free space drops below the threshold (percentage or absolute GB).
    Designed for Intune Proactive Remediations - run in SYSTEM context, 64-bit.
#>

Start-Transcript -Path "$env:ProgramData\Microsoft\IntuneManagementExtension\Logs\DiskSpace_Detect.log" -Append

# Thresholds - remediation triggers when EITHER is breached
$MinimumFreePercent = 10   # Minimum free space as percentage of disk size
$MinimumFreeGB      = 20   # Minimum free space in GB

try {
    $systemDrive = $env:SystemDrive.TrimEnd(':')
    $volume = Get-Volume -DriveLetter $systemDrive -ErrorAction Stop

    $freeGB      = [math]::Round($volume.SizeRemaining / 1GB, 2)
    $totalGB     = [math]::Round($volume.Size / 1GB, 2)
    $freePercent = [math]::Round(($volume.SizeRemaining / $volume.Size) * 100, 2)

    Write-Output "System drive $($env:SystemDrive) - Free: $freeGB GB of $totalGB GB ($freePercent%)"

    if ($freePercent -lt $MinimumFreePercent -or $freeGB -lt $MinimumFreeGB) {
        Write-Output "Low disk space detected (threshold: $MinimumFreePercent% / $MinimumFreeGB GB) - remediation needed"
        Stop-Transcript
        Exit 1
    }
    else {
        Write-Output "Disk space is healthy"
        Stop-Transcript
        Exit 0
    }
}
catch {
    Write-Error "Error checking disk space: $($_.Exception.Message)"
    Stop-Transcript
    Exit 1
}
