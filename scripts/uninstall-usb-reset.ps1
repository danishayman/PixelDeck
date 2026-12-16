# Removes the optional "PixelDeck USB Reset" boot task added by install-usb-reset.ps1.
$ErrorActionPreference = 'Stop'
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Start-Process powershell.exe -Verb RunAs -Wait -ArgumentList "-NoProfile -ExecutionPolicy Bypass -NoExit -File `"$PSCommandPath`""
    return
}
Unregister-ScheduledTask -TaskName 'PixelDeck USB Reset' -Confirm:$false -ErrorAction SilentlyContinue
Remove-Item (Join-Path $env:ProgramFiles 'PixelDeck') -Recurse -Force -ErrorAction SilentlyContinue
"Removed 'PixelDeck USB Reset'. (The log in $(Join-Path $env:ProgramData 'PixelDeck') is left in place.)"
