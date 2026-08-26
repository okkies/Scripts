<#
.SYNOPSIS
    Detection script for BitLocker health on the system drive (2026 version)
.DESCRIPTION
    Verifies that the system drive is protected:
    - BitLocker enabled and fully encrypted (or encryption in progress)
    - Protection is on (not suspended)
    - A recovery password protector exists
    The recovery key escrow to Entra ID is handled by the remediation script,
    which runs BackupToAAD-BitLockerKeyProtector for every recovery protector.
    Designed for Intune Proactive Remediations - run in SYSTEM context, 64-bit.
#>

Start-Transcript -Path "$env:ProgramData\Microsoft\IntuneManagementExtension\Logs\BitLocker_Detect.log" -Append

try {
    $volume = Get-BitLockerVolume -MountPoint $env:SystemDrive -ErrorAction Stop
    $issues = @()

    Write-Output "Volume status: $($volume.VolumeStatus), protection: $($volume.ProtectionStatus), encrypted: $($volume.EncryptionPercentage)%"

    if ($volume.VolumeStatus -eq 'FullyDecrypted') {
        $issues += "System drive is not encrypted"
    }

    if ($volume.ProtectionStatus -ne 'On' -and $volume.VolumeStatus -ne 'EncryptionInProgress') {
        $issues += "BitLocker protection is off or suspended"
    }

    $recoveryProtectors = $volume.KeyProtector | Where-Object { $_.KeyProtectorType -eq 'RecoveryPassword' }
    if (-not $recoveryProtectors) {
        $issues += "No recovery password protector present"
    }

    if ($issues.Count -gt 0) {
        Write-Output "BitLocker issue(s) found:"
        $issues | ForEach-Object { Write-Output "  - $_" }
        Stop-Transcript
        Exit 1
    }
    else {
        Write-Output "BitLocker is healthy"
        Stop-Transcript
        Exit 0
    }
}
catch {
    Write-Error "Error checking BitLocker status: $($_.Exception.Message)"
    Stop-Transcript
    Exit 1
}
