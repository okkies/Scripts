try{
    $Winget = Get-ChildItem -Path (Join-Path -Path (Join-Path -Path $env:ProgramFiles -ChildPath "WindowsApps") -ChildPath "Microsoft.DesktopAppInstaller*_x64*\winget.exe")

    # upgrade command for ALL packages
    &$Winget upgrade --all --silent --accept-package-agreements --accept-source-agreements

    exit 0

}catch{
    Write-Error "Error while installing upgrade for all packages: $($_.Exception.Message)"
    exit 1
}
