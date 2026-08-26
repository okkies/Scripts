<#
.SYNOPSIS
    Remediation script for BitLocker health on the system drive (2026 version)
.DESCRIPTION
    Fixes what the detection script flags, without ever decrypting anything:
    - Resumes suspended protection
    - Adds a recovery password protector when none exists
    - Escrows every recovery password protector to Entra ID
      (BackupToAAD-BitLockerKeyProtector)
    Enabling encryption from scratch is deliberately left to Intune disk
    encryption policy - this script only repairs drift on devices that
    should already be encrypted.
    Designed for Intune Proactive Remediations - run in SYSTEM context, 64-bit.
#>

Start-Transcript -Path "$env:ProgramData\Microsoft\IntuneManagementExtension\Logs\BitLocker_Remediate.log" -Append

try {
    $volume = Get-BitLockerVolume -MountPoint $env:SystemDrive -ErrorAction Stop

    if ($volume.VolumeStatus -eq 'FullyDecrypted') {
        Write-Error "System drive is not encrypted - enable encryption via Intune disk encryption policy, this script only repairs drift"
        Stop-Transcript
        Exit 1
    }

    # 1. Resume protection when suspended
    if ($volume.ProtectionStatus -ne 'On' -and $volume.VolumeStatus -eq 'FullyEncrypted') {
        Write-Output "Resuming suspended BitLocker protection..."
        Resume-BitLocker -MountPoint $env:SystemDrive -ErrorAction Stop | Out-Null
    }

    # 2. Ensure a recovery password protector exists
    $volume = Get-BitLockerVolume -MountPoint $env:SystemDrive
    $recoveryProtectors = @($volume.KeyProtector | Where-Object { $_.KeyProtectorType -eq 'RecoveryPassword' })
    if ($recoveryProtectors.Count -eq 0) {
        Write-Output "Adding recovery password protector..."
        Add-BitLockerKeyProtector -MountPoint $env:SystemDrive -RecoveryPasswordProtector -ErrorAction Stop | Out-Null
        $volume = Get-BitLockerVolume -MountPoint $env:SystemDrive
        $recoveryProtectors = @($volume.KeyProtector | Where-Object { $_.KeyProtectorType -eq 'RecoveryPassword' })
    }

    # 3. Escrow all recovery password protectors to Entra ID
    foreach ($protector in $recoveryProtectors) {
        Write-Output "Escrowing recovery key protector $($protector.KeyProtectorId) to Entra ID..."
        BackupToAAD-BitLockerKeyProtector -MountPoint $env:SystemDrive -KeyProtectorId $protector.KeyProtectorId -ErrorAction Stop | Out-Null
    }

    Write-Output "BitLocker remediation completed"
    Stop-Transcript
    Exit 0
}
catch {
    Write-Error "Error during BitLocker remediation: $($_.Exception.Message)"
    Stop-Transcript
    Exit 1
}
