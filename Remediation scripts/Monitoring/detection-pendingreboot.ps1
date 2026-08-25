<#
.SYNOPSIS
    Detection script for devices with a long-pending reboot (2026 version)
.DESCRIPTION
    Checks the well-known pending reboot indicators:
    - Component Based Servicing (CBS)
    - Windows Update
    - Pending file rename operations
    - Pending computer rename / domain join
    Also flags devices with an uptime above the maximum, since those
    have effectively skipped reboots (fast startup hides this from users).
    Designed for Intune Proactive Remediations - run in SYSTEM context, 64-bit.
#>

Start-Transcript -Path "$env:ProgramData\Microsoft\IntuneManagementExtension\Logs\PendingReboot_Detect.log" -Append

$MaxUptimeDays = 14

try {
    $reasons = @()

    if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') {
        $reasons += "Component Based Servicing (CBS)"
    }

    if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') {
        $reasons += "Windows Update"
    }

    $pfro = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -Name 'PendingFileRenameOperations' -ErrorAction SilentlyContinue
    if ($pfro -and $pfro.PendingFileRenameOperations) {
        $reasons += "Pending file rename operations"
    }

    $activeName  = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ActiveComputerName' -ErrorAction SilentlyContinue).ComputerName
    $pendingName = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ComputerName' -ErrorAction SilentlyContinue).ComputerName
    if ($activeName -and $pendingName -and ($activeName -ne $pendingName)) {
        $reasons += "Pending computer rename ($activeName -> $pendingName)"
    }

    $lastBoot   = (Get-CimInstance -ClassName Win32_OperatingSystem).LastBootUpTime
    $uptimeDays = [math]::Round(((Get-Date) - $lastBoot).TotalDays, 1)
    Write-Output "Device uptime: $uptimeDays day(s)"
    if ($uptimeDays -gt $MaxUptimeDays) {
        $reasons += "Uptime exceeds $MaxUptimeDays days"
    }

    if ($reasons.Count -gt 0) {
        Write-Output "Reboot needed. Reason(s):"
        $reasons | ForEach-Object { Write-Output "  - $_" }
        Stop-Transcript
        Exit 1
    }
    else {
        Write-Output "No pending reboot detected"
        Stop-Transcript
        Exit 0
    }
}
catch {
    Write-Error "Error checking pending reboot: $($_.Exception.Message)"
    Stop-Transcript
    Exit 1
}
