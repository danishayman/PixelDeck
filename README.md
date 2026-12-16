<div align="center">

# PixelDeck

**Turn an old Android phone into a retro-pixel desk dashboard for your Windows PC.**

![Platform: Windows](https://img.shields.io/badge/platform-Windows%2010%20%7C%2011-0b0b0b?style=flat-square&labelColor=ffd23f)
![Python 3.11+](https://img.shields.io/badge/python-3.11%2B-0b0b0b?style=flat-square&labelColor=3ddc84)
![Phone: Android + Chrome](https://img.shields.io/badge/phone-Android%20%2B%20Chrome-0b0b0b?style=flat-square&labelColor=ff5ca8)
![License: MIT](https://img.shields.io/badge/license-MIT-0b0b0b?style=flat-square&labelColor=3cd7ff)

<img src="docs/images/clock-bigclock.png" alt="PixelDeck clock page: big pixel clock, CPU, GPU, RAM and network cards, prayer times, weather and now playing" width="880">

</div>

Plug an old phone into your PC with a USB cable and it becomes a desk screen: a big pixel clock, live PC stats, weather, prayer times, your next calendar event and what's playing. No Wi-Fi setup, and nothing exposed to your network.

<table>
  <tr>
    <td width="33%"><img src="docs/images/desk-clock.jpg" alt="PixelDeck clock page on a phone in a wooden stand"></td>
    <td width="33%"><img src="docs/images/desk-music.jpg" alt="PixelDeck music page with synced lyrics and a spectrum visualizer"></td>
    <td width="33%"><img src="docs/images/desk-controls.jpg" alt="PixelDeck control page with volume, mic, app and system buttons"></td>
  </tr>
  <tr>
    <td align="center"><b>Clock</b></td>
    <td align="center"><b>Music</b></td>
    <td align="center"><b>Controls</b></td>
  </tr>
</table>

<table>
  <tr>
    <td width="50%"><img src="docs/images/clock-classic.png" alt="PixelDeck classic clock layout"></td>
    <td width="50%"><img src="docs/images/controls.png" alt="PixelDeck control page"></td>
  </tr>
  <tr>
    <td align="center"><b>Classic clock layout</b></td>
    <td align="center"><b>Control page</b></td>
  </tr>
</table>

## Features

- **Clock**: big pixel clock, phone battery, prayer times (Malaysia, optional) and your next calendar event
- **PC stats**: CPU, NVIDIA GPU, RAM, network, free disk space, and internet ping with an offline alert
- **Weather**: forecast with a 2-hour rain alert, air quality and UV
- **Music**: now playing with ⏮ ⏯ ⏭, synced lyrics and a live visualizer
- **Controls**: PC volume, mic mute, app shortcuts, screenshot, show desktop, lock and sleep
- **Screen care**: pixel shifting, night and idle dimming, and a moving clock when the PC is locked

## How it works

```
 Windows PC                          USB cable               Phone
 Python agent on 127.0.0.1:8765  ◄── adb reverse ──►  Chrome web app, fullscreen
```

A small Python agent on the PC collects the data and serves a web page. The phone opens it through the USB cable, and it updates every second. The agent only listens on your PC, and the app buttons only run commands you put in `config.json`.

## Setup

You need Windows 10/11, Python 3.11+, [adb](https://developer.android.com/tools/releases/platform-tools), and an Android phone with Chrome and USB debugging turned on.

```powershell
git clone https://github.com/danishayman/PixelDeck.git
cd PixelDeck
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
copy config.example.json config.json
.\scripts\install-autostart.ps1    # start at every logon
.\scripts\restart-agent.ps1        # start now
```

Then on the phone:

1. Plug it in, unlock it, and allow USB debugging if asked.
2. Open `http://localhost:8765` in Chrome.
3. Chrome menu (⋮) → **Add to Home screen** → **Install**. Open **PixelDeck** and turn the phone sideways.

That's it. From now on the agent starts when you log in, opens the app whenever the phone is plugged in, and starts again by itself within 2 minutes if it ever stops.

## Using it

| Do this | To |
| --- | --- |
| Swipe left or right | Switch between the clock, music and control pages |
| Tap the clock | Switch 12 / 24 hour time |
| Hold the clock for 2 s | Reload the page |
| Hold LOCK or SLEEP for 1 s | Lock or sleep the PC |

## Configuration

Edit `config.json`, then run `.\scripts\restart-agent.ps1`. The settings you'll most likely change:

| Setting | What it does |
| --- | --- |
| `city` | Weather location (or set `latitude` and `longitude`) |
| `prayer_zone` | JAKIM zone code, e.g. `PNG01` for Penang. Leave empty to hide prayer times |
| `calendar.ics` | iCal links to show events from (see below) |
| `apps` | Your own app buttons, up to six (see below) |
| `clock_24h`, `layout` | Clock format, and style: `"bigclock"` or `"classic"` |
| `night_dim`, `idle_dim_minutes` | When to dim the screen |

All settings and their defaults are in [`agent/config.py`](agent/config.py).

**Google Calendar:** in Google Calendar's settings, open your calendar → **Integrate calendar** and copy the **Secret address in iCal format** into `calendar.ics`.

> [!WARNING]
> That address lets anyone read your calendar, so keep it private. `config.json` is git-ignored for this reason.

**App buttons:** each one has a `label` and either `run` (a program) or `open` (a link, file or folder):

```json
"apps": [
  { "label": "Steam", "open": "steam://open/main" },
  { "label": "Discord", "run": "C:\\Users\\you\\AppData\\Local\\Discord\\Update.exe", "args": "--processStart Discord.exe" }
]
```

## Troubleshooting

- **Phone says "PC offline"**: run `adb devices` and check the phone shows as `device`, then look in `logs\agent.log`.
- **Nothing on port 8765**: run `.\scripts\restart-agent.ps1`, or `.\.venv\Scripts\python.exe -m agent` to see errors. For the second one, first run `Disable-ScheduledTask 'PixelDeck Agent'`, or the watchdog may start the background agent in the meantime. Run `Enable-ScheduledTask 'PixelDeck Agent'` when you're done.
- **Weather error**: check `city` in `config.json`.
- **Phone not found after the PC was shut down, until you replug it**: many motherboards keep the USB ports powered while the PC is off. The phone never sees the cable go away, so when the PC starts again it doesn't reconnect. In your BIOS, turn on **ErP** (or turn off **USB power in S4/S5**, sometimes called "Deep Sleep" or "Charging USB when off"). Then the ports go dead when the PC is off, and starting the PC works like plugging the phone in. A restart isn't affected, only a full shutdown. If your BIOS has no such setting, run `.\scripts\install-usb-reset.ps1` (asks for admin). After each boot, if the phone hasn't shown up within about 2 minutes, it restarts the phone's USB hub, then if needed the USB controller. Other devices on that controller (for example a USB Bluetooth adapter or sound card) drop out for a few seconds. It may not help on every board, because it can't cut power to the port. It logs to `C:\ProgramData\PixelDeck\usb-reset.log`. Remove it with `.\scripts\uninstall-usb-reset.ps1`.

<details>
<summary><b>Optional: CPU temperature</b></summary>

Windows often can't read CPU temperature on its own. Install LibreHardwareMonitor (`winget install LibreHardwareMonitor.LibreHardwareMonitor`), then run this from the project folder and accept the admin prompt:

```powershell
$exe = (Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\LibreHardwareMonitor*" -Recurse -Filter LibreHardwareMonitor.exe).FullName
Start-Process powershell -Verb RunAs -ArgumentList "-ExecutionPolicy Bypass -File `"$PWD\scripts\setup-lhm.ps1`" -Exe `"$exe`" -User `"$env:USERDOMAIN\$env:USERNAME`""
```

</details>

<details>
<summary><b>Good to know</b></summary>

- **Burn-in:** AMOLED screens can burn in. PixelDeck shifts and dims the layout to help, but make `night_dim` longer or stronger if you see ghosting.
- **Battery:** being plugged in all the time wears the battery. Keep the phone somewhere airy and unplug it if it ever swells.
- **Unlocked phone:** the screen stays on and unlocked, so anyone at your desk can swipe into your other apps.
- **Vibration:** Chrome won't vibrate while the phone is on silent or Do Not Disturb.

</details>

<details>
<summary><b>Uninstall</b></summary>

1. Run `.\scripts\uninstall-autostart.ps1`. The agent stops for good the next time you sign out. If you installed the USB reset fallback, also run `.\scripts\uninstall-usb-reset.ps1`.
2. On the phone, long-press **PixelDeck** → Uninstall.
3. Delete the project folder.

</details>

## Credits

Weather from [Open-Meteo](https://open-meteo.com), lyrics from [LRCLIB](https://lrclib.net), prayer times from [JAKIM e-Solat](https://www.e-solat.gov.my). Fonts: Press Start 2P, VT323 and DotGothic16 under the [SIL Open Font License](web/fonts/OFL.txt).

## License

[MIT](LICENSE) © 2026 danishayman
