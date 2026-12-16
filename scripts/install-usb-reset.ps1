# Optional fallback: after a cold boot, if the phone hasn't reconnected over USB,
# restart its USB hub so it reconnects without a replug. See usb-reset-at-boot.ps1.
# Needs admin (restarting a USB hub does); it asks for it. Undo with uninstall-usb-reset.ps1
# Run this again after editing usb-reset-at-boot.ps1, so the installed copy is updated.
$ErrorActionPreference = 'Stop'
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Start-Process powershell.exe -Verb RunAs -Wait -ArgumentList "-NoProfile -ExecutionPolicy Bypass -NoExit -File `"$PSCommandPath`""
    return
}

# The task runs as SYSTEM, so it runs a copy in Program Files that only admins can change,
# not the one in this (user-writable) project folder.
$dest = Join-Path $env:ProgramFiles 'PixelDeck'
New-Item -ItemType Directory -Force $dest | Out-Null
$script = Join-Path $dest 'usb-reset-at-boot.ps1'
Copy-Item (Join-Path $PSScriptRoot 'usb-reset-at-boot.ps1') $script -Force

$name = 'PixelDeck USB Reset'
$action = New-ScheduledTaskAction -Execute 'powershell.exe' `
    -Argument "-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$script`""
$trigger = New-ScheduledTaskTrigger -AtStartup
$trigger.Delay = 'PT30S'
$principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
    -ExecutionTimeLimit (New-TimeSpan -Minutes 10) -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Principal $principal `
    -Settings $settings -Description 'PixelDeck: reconnect the phone over USB after a cold boot' -Force | Out-Null
"Registered '$name'. After each boot it checks for the phone and resets its USB hub if needed."
"Log: $(Join-Path $env:ProgramData 'PixelDeck\usb-reset.log')"
