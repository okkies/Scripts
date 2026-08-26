<#
.SYNOPSIS
    Remediation script that asks the logged-on user to reboot (2026 version)
.DESCRIPTION
    Never force-reboots a device with a user logged on. Instead it shows a
    toast notification asking the user to restart. When NO user is logged on,
    the device is restarted immediately with a 5 minute grace period.
    Designed for Intune Proactive Remediations - run in SYSTEM context, 64-bit.
#>

Start-Transcript -Path "$env:ProgramData\Microsoft\IntuneManagementExtension\Logs\PendingReboot_Remediate.log" -Append

$ToastTitle   = "Herstart vereist"
$ToastMessage = "Je computer moet opnieuw opgestart worden om updates af te ronden. Sla je werk op en herstart wanneer het uitkomt."

try {
    $loggedOnUser = (Get-CimInstance -ClassName Win32_ComputerSystem).UserName

    if (-not $loggedOnUser) {
        Write-Output "No user logged on - restarting device in 5 minutes"
        & shutdown.exe /r /t 300 /c "Automatische herstart om updates af te ronden." /d p:4:1
        Stop-Transcript
        Exit 0
    }

    Write-Output "User '$loggedOnUser' is logged on - showing reboot toast notification instead of forcing a reboot"

    # Toast notifications must run in the user session; register a one-time
    # scheduled task that runs as the logged-on user.
    $toastScript = @"
[Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null
[Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] | Out-Null

`$template = @'
<toast scenario="reminder">
  <visual>
    <binding template="ToastGeneric">
      <text>$ToastTitle</text>
      <text>$ToastMessage</text>
    </binding>
  </visual>
  <audio src="ms-winsoundevent:Notification.Default" />
</toast>
'@

`$xml = New-Object Windows.Data.Xml.Dom.XmlDocument
`$xml.LoadXml(`$template)
`$toast = New-Object Windows.UI.Notifications.ToastNotification(`$xml)
[Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('Windows.SystemToast.DeviceManagement').Show(`$toast)
"@

    $scriptPath = "$env:ProgramData\Microsoft\IntuneManagementExtension\RebootToast.ps1"
    $toastScript | Out-File -FilePath $scriptPath -Encoding UTF8 -Force

    $taskName  = "IntuneRebootToast"
    $action    = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scriptPath`""
    $principal = New-ScheduledTaskPrincipal -UserId $loggedOnUser -RunLevel Limited
    $settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries

    Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
    Register-ScheduledTask -TaskName $taskName -Action $action -Principal $principal -Settings $settings | Out-Null
    Start-ScheduledTask -TaskName $taskName

    # Give the toast a moment to fire, then clean up
    Start-Sleep -Seconds 10
    Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
    Remove-Item -Path $scriptPath -Force -ErrorAction SilentlyContinue

    Write-Output "Reboot notification shown to user"
    Stop-Transcript
    Exit 0
}
catch {
    Write-Error "Error during reboot remediation: $($_.Exception.Message)"
    Stop-Transcript
    Exit 1
}
