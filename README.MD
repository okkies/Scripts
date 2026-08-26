# Scripts

I HATE POWERSHELL MODULES!!!!

...but here we are. A collection of PowerShell scripts for Microsoft Intune / Entra ID management, using Graph API REST calls wherever possible so we depend on as few modules as we can get away with.

## Structure

| Folder | Contents |
|---|---|
| `Connect-graph.ps1` | Connect to Microsoft Graph with certificate authentication, returns an access token for `Invoke-RestMethod` calls |
| `Intune/` | Intune management: device configuration policies, Autopilot profiles, enrollment status pages, LAPS, update rings, app creation |
| `Intune/Configprofiles/` | Export/import of Settings Catalog policies |
| `Remediation scripts/` | Intune Proactive Remediations (detection + remediation pairs): WinGet upgrades, LAPS local admin |
| `Remediation scripts/Monitoring/` | Device health monitoring remediations: disk space, pending reboot, Defender health |
| `Sandbox/` | Windows Sandbox helpers (install WinGet / Microsoft Store) |
| `Usefull crap/` | Misc: send mail via Graph, copy Entra ID group memberships |

## Remediation scripts

Each remediation comes as a pair: a `detection-*.ps1` that exits `1` when remediation is needed (and `0` when healthy), and a matching `remediation-*.ps1` that fixes it. Deploy them in Intune under **Devices > Scripts and remediations**, running as SYSTEM in 64-bit PowerShell.

All remediation scripts log to `%ProgramData%\Microsoft\IntuneManagementExtension\Logs\` via transcripts.

### Monitoring pack

| Pair | What it does |
|---|---|
| `detection/remediation-diskspace` | Flags devices below 10% / 20 GB free; cleans temp files, WU cache, Delivery Optimization cache and Recycle Bin |
| `detection/remediation-pendingreboot` | Flags pending reboots (CBS, WU, file renames, rename, uptime > 14 days); toasts the logged-on user, or reboots after 5 min when nobody is logged on |
| `detection/remediation-defender-health` | Flags disabled real-time protection, stale signatures or missing scans; re-enables protection, updates signatures, kicks off a quick scan |
| `detection/remediation-bitlocker` | Flags unencrypted/suspended BitLocker or a missing recovery protector; resumes protection, adds a recovery password and escrows it to Entra ID |

Thresholds live at the top of each script - tune them before deploying.
