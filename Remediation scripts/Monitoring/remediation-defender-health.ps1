<#
.SYNOPSIS
    Remediation script for Microsoft Defender health (2026 version)
.DESCRIPTION
    Fixes the issues the detection script looks for:
    - Re-enables real-time protection
    - Updates antivirus signatures
    - Starts a quick scan when the last one is too old
    Designed for Intune Proactive Remediations - run in SYSTEM context, 64-bit.
    Note: if real-time protection is disabled by policy or tamper protection,
    Set-MpPreference cannot override it - the error is logged and reported.
#>

Start-Transcript -Path "$env:ProgramData\Microsoft\IntuneManagementExtension\Logs\DefenderHealth_Remediate.log" -Append

$MaxQuickScanAgeDays = 7

try {
    $status = Get-MpComputerStatus -ErrorAction Stop

    if (-not $status.RealTimeProtectionEnabled) {
        Write-Output "Re-enabling real-time protection..."
        Set-MpPreference -DisableRealtimeMonitoring $false -ErrorAction Stop
    }

    Write-Output "Updating Defender signatures..."
    Update-MpSignature -ErrorAction Stop

    $needsScan = ($null -eq $status.QuickScanEndTime) -or
                 (((Get-Date) - $status.QuickScanEndTime).TotalDays -gt $MaxQuickScanAgeDays)
    if ($needsScan) {
        Write-Output "Starting quick scan (runs in the background)..."
        Start-MpScan -ScanType QuickScan -AsJob | Out-Null
    }

    # Verify the result
    $status = Get-MpComputerStatus -ErrorAction Stop
    Write-Output "Real-time protection: $($status.RealTimeProtectionEnabled)"
    Write-Output "Signature age: $($status.AntivirusSignatureAge) day(s)"

    if (-not $status.RealTimeProtectionEnabled) {
        Write-Error "Real-time protection is still disabled (possibly enforced by policy or tamper protection)"
        Stop-Transcript
        Exit 1
    }

    Write-Output "Defender remediation completed"
    Stop-Transcript
    Exit 0
}
catch {
    Write-Error "Error during Defender remediation: $($_.Exception.Message)"
    Stop-Transcript
    Exit 1
}
