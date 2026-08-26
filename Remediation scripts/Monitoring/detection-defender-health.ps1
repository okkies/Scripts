<#
.SYNOPSIS
    Detection script for Microsoft Defender health (2026 version)
.DESCRIPTION
    Verifies that Microsoft Defender is actually protecting the device:
    - Real-time protection enabled
    - Antivirus + antispyware enabled
    - Signatures not older than the threshold
    - Recent quick scan (within the threshold)
    Designed for Intune Proactive Remediations - run in SYSTEM context, 64-bit.
#>

Start-Transcript -Path "$env:ProgramData\Microsoft\IntuneManagementExtension\Logs\DefenderHealth_Detect.log" -Append

$MaxSignatureAgeDays = 3
$MaxQuickScanAgeDays = 7

try {
    $status = Get-MpComputerStatus -ErrorAction Stop
    $issues = @()

    if (-not $status.RealTimeProtectionEnabled) { $issues += "Real-time protection is disabled" }
    if (-not $status.AntivirusEnabled)          { $issues += "Antivirus is disabled" }
    if (-not $status.AntispywareEnabled)        { $issues += "Antispyware is disabled" }

    if ($status.AntivirusSignatureAge -gt $MaxSignatureAgeDays) {
        $issues += "Antivirus signatures are $($status.AntivirusSignatureAge) day(s) old (max: $MaxSignatureAgeDays)"
    }

    if ($null -eq $status.QuickScanEndTime) {
        $issues += "No quick scan has run yet"
    }
    elseif (((Get-Date) - $status.QuickScanEndTime).TotalDays -gt $MaxQuickScanAgeDays) {
        $issues += "Last quick scan was $([math]::Round(((Get-Date) - $status.QuickScanEndTime).TotalDays, 1)) day(s) ago (max: $MaxQuickScanAgeDays)"
    }

    if ($issues.Count -gt 0) {
        Write-Output "Defender health issue(s) found:"
        $issues | ForEach-Object { Write-Output "  - $_" }
        Stop-Transcript
        Exit 1
    }
    else {
        Write-Output "Microsoft Defender is healthy (signatures $($status.AntivirusSignatureAge) day(s) old)"
        Stop-Transcript
        Exit 0
    }
}
catch {
    Write-Error "Error checking Defender status: $($_.Exception.Message)"
    Stop-Transcript
    Exit 1
}
