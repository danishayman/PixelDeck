# Runs once at Windows startup (as SYSTEM, from the "PixelDeck USB Reset" task).
# If the phone hasn't shown up over USB a couple of minutes after boot, restart the
# USB hub it was last plugged into, so the phone gets a fresh connection, like a replug.
#
# Why: many motherboards keep USB powered while the PC is off, so the phone never sees
# the cable go away and doesn't reconnect after a cold boot. The real fix is the BIOS
# "ErP" setting (see README); this is a fallback for when that isn't available.
#
# Install with scripts\install-usb-reset.ps1 (it copies this file to a protected folder).
# Test without changing anything:  .\scripts\usb-reset-at-boot.ps1 -DryRun -WaitSeconds 0
param(
    [int]$WaitSeconds = 90,   # give the phone this long to appear by itself first
    [switch]$DryRun
)
$ErrorActionPreference = 'Continue'
$logDir = Join-Path $env:ProgramData 'PixelDeck'
$log = Join-Path $logDir 'usb-reset.log'

function Write-Log($msg) {
    $line = '{0:yyyy-MM-dd HH:mm:ss} {1}' -f (Get-Date), $msg
    Write-Output $line
    if (-not $DryRun) {
        try {
            New-Item -ItemType Directory -Force $logDir | Out-Null
            Add-Content -Path $log -Value $line -Encoding utf8
        } catch {}
    }
}

# Every phone with USB debugging on exposes an interface of this USB class,
# whether or not it's plugged in right now (Windows remembers unplugged devices).
$AdbClass = 'USB\Class_ff&SubClass_42&Prot_01'

function Get-AdbNodes {
    Get-PnpDevice | Where-Object { $_.CompatibleID -contains $AdbClass }
}

function Test-PhonePresent {
    [bool](Get-AdbNodes | Where-Object { $_.Present })
}

function Get-Prop($id, $key) {
    (Get-PnpDeviceProperty -InstanceId $id -KeyName $key -ErrorAction SilentlyContinue).Data
}

# Walk up from a phone node to the USB hub it hangs off.
function Get-HubOf($id) {
    for ($i = 0; $i -lt 6 -and $id; $i++) {
        $parent = Get-Prop $id 'DEVPKEY_Device_Parent'
        if (-not $parent) { return $null }
        if ($parent -like 'USB\ROOT_HUB*') { return $parent }
        $p = Get-PnpDevice -InstanceId $parent -ErrorAction SilentlyContinue
        if ($p -and ($p.CompatibleID -contains 'USB\Class_09')) { return $parent }
        $id = $parent
    }
    return $null
}

function Restart-Device($id) {
    $name = (Get-PnpDevice -InstanceId $id -ErrorAction SilentlyContinue).FriendlyName
    if ($DryRun) { Write-Log "dry run: would restart $name [$id]"; return }
    Write-Log "restarting $name [$id]"
    $out = & pnputil.exe /restart-device "$id" 2>&1 | Out-String
    Write-Log ("pnputil exit {0}: {1}" -f $LASTEXITCODE, ($out -replace '\s+', ' ').Trim())
}

function Wait-Phone($seconds) {
    $until = (Get-Date).AddSeconds($seconds)
    do {
        if (Test-PhonePresent) { return $true }
        Start-Sleep -Seconds 5
    } while ((Get-Date) -lt $until)
    return (Test-PhonePresent)
}

if (Wait-Phone $WaitSeconds) {
    Write-Log 'phone present, nothing to do'
    exit 0
}

# Phone missing: find the hub of the phone that was connected most recently.
$last = Get-AdbNodes | Sort-Object { Get-Prop $_.InstanceId 'DEVPKEY_Device_LastArrivalDate' } -Descending | Select-Object -First 1
if (-not $last) { Write-Log 'no phone has ever been connected; nothing to do'; exit 0 }
$hub = Get-HubOf $last.InstanceId
if (-not $hub) { Write-Log "couldn't find the USB hub for $($last.InstanceId)"; exit 1 }
Write-Log "phone not found after boot; last seen as $($last.InstanceId) on $hub"

# Step 1: restart the hub (its other devices drop for a few seconds).
Restart-Device $hub
if (-not $DryRun -and (Wait-Phone 25)) { Write-Log 'phone back after hub restart'; exit 0 }

# Step 2: restart the whole USB controller above that hub.
$ctl = Get-Prop $hub 'DEVPKEY_Device_Parent'
if ($ctl -like 'PCI\*') {
    Restart-Device $ctl
    if (-not $DryRun -and (Wait-Phone 30)) { Write-Log 'phone back after controller restart'; exit 0 }
}
if (-not $DryRun) { Write-Log 'phone still not found (unplugged, or needs a real replug / BIOS ErP setting)' }
