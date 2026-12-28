# Full guide

[← Front page](../README.en.md) · [Bahasa Indonesia](pasang.md)

**Contents:** [Before you start](#before-you-start) ·
[Steps](#steps) ·
[Without internet](#without-internet) ·
[Check the version](#check-the-version) ·
[After the restart](#after-the-restart) ·
[Problems seen so far and how to fix them](#problems-seen-so-far-and-how-to-fix-them) ·
[Advanced options](#advanced-options)

## Before you start

- For the Steam Deck **LCD** only. DriverSD warns you if it detects an OLED or
  another device.
- You need internet. There is no Wi-Fi driver yet, so use a USB-C hub with an
  Ethernet port, or USB tethering from a phone. No internet? See
  [Without internet](#without-internet).
- About 6 GB of free space and a download of about 1.5 GB (without Adrenalin:
  4 GB and 800 MB).

## Steps

1. Download **`DriverSD.exe`** from the [download page](unduh.en.md).
2. Double-click it and accept the Administrator prompt (UAC).
3. Wait until it finishes and read the summary (`Ringkasan`).
4. Save your other work, type `y`, then press Enter to restart. Enter alone means
   no restart.

What the summary statuses mean:

| Status | Meaning |
|---|---|
| `terpasang` | Installed |
| `perlu restart` | Installed, active after a restart |
| `belum terverifikasi` | Nothing failed, but the result could not be confirmed. Check again after a restart |
| `dilewati` | Skipped, not installed; the reason is next to it |
| `gagal` | Failed, run DriverSD again |

The screen may flicker or go black for a moment while the APU driver installs
(5-15 minutes). If the silent APU install fails, AMD's regular installer opens
as a fallback.

If SmartScreen appears ("Windows protected your PC"), click
**More info → Run anyway**. The EXE is not digitally signed yet.

If your antivirus blocks the EXE, use `Install-SD.bat`, `Install-SDTools.bat` or
`Install-SDAdrenalin.bat` from this repo. The result is the same.

DriverSD's own messages are in Indonesian.

## Without internet

1. On a PC or phone with internet, download **`DriverSD-Offline.zip`** (about
   840 MB) from the [download page](unduh.en.md).
2. Extract **everything** to a USB drive or SD card. Do not use a card formatted
   by SteamOS (ext4), because Windows cannot read it.
3. Optional: if you want AMD Adrenalin installed too, run `Unduh-Adrenalin.bat` on
   a Windows PC with internet. AMD's package may not be redistributed, so it has
   to come straight from AMD (656 MB).
4. Optional: also run `Unduh-ADB.bat` for Google's Android USB driver (9 MB).
   Without it, fake Android devices are still cleaned up.
5. On the Steam Deck, open that folder and double-click `DriverSD.exe`.

The `offline` folder must stay next to `DriverSD.exe`. Without AMD's package,
Adrenalin is skipped and can be installed later with `DriverSD-Adrenalin.exe`.

## Check the version

- **Before running:** right-click the EXE → **Properties → Details → Product version**,
  for example `v1.0.0-pre.18`. For the offline package, check the `DriverSD.exe` inside it.
- **While running:** the version is in the window title and at the top of the screen.
- **Afterwards:** the `DriverSD:` line in `C:\ProgramData\DriverSD\DriverSD.log`.

The newest version is always shown on the [download page](unduh.en.md). Releases
before pre.18 show `1.0.0.0` in Properties.

## After the restart

Quick way (it only checks; it does not install or change anything):

1. In File Explorer, open the folder where `DriverSD.exe` is saved, usually **Downloads**.
2. Click an empty part of the address bar at the top, type `cmd`, then press Enter. A
   black window (Command Prompt) opens.
3. Type this command, press Enter, then accept UAC:

```bat
DriverSD.exe -Cek
```

The result appears in a new window. If the file has another name, such as
`DriverSD (1).exe`, put it in quotes: `"DriverSD (1).exe" -Cek`.

Or check these one by one:

- **GPU:** Device Manager → Display adapters shows `AMD Custom GPU 0405` without a
  warning sign.
- **Adrenalin:** open "AMD Software Adrenalin Edition" from the Start Menu.
- **SD card:** shows up in File Explorer.
- **Steam Deck Tools:** the icons are near the clock. Pick the charge limit in Power
  Control → Charge Limit (50% to 100%, or Bypass).

## Problems seen so far and how to fix them

All of these happened on a real Steam Deck LCD. Make sure you use the
[newest version](unduh.en.md) first.

### Drivers and apps

| What you see | Cause and fix |
|---|---|
| GPU warning sign, **code 43**, right after installing | Normal. Restart, then check again |
| The log says `ResultCode: -3` for the SD card reader | The driver was installed before. DriverSD switches to another method by itself; check the "Pembaca kartu SD" (SD card reader) status in the summary |
| SD card is not readable | Windows cannot read cards formatted by SteamOS (ext4). Otherwise, run the newest DriverSD again |
| Charge Limit always goes back to 70% | Fixed. Run the newest `DriverSD-Tools.exe` |
| Always plugged in, but the battery drops while playing and stays below the limit | Fixed after pre.30. Run the newest `DriverSD-Tools.exe`; charging starts again about a minute after the game is closed. On older versions: unplug the charger, wait half a minute, then plug it in again |
| Plugged in, but the battery does not charge | Check Charge Limit. If you plug in when the battery is already near the limit, for example 78% with an 80% limit, the battery chip does not start charging. Fixed after pre.24: run the newest `DriverSD-Tools.exe`, pick the limit once more, then wait one to a few minutes |
| Pointer drifts down in the Desktop profile | Fixed. Run the newest `DriverSD-Tools.exe`. If it still drifts, close Steam completely, then raise `DesktopJoystickDeadzone` in Steam Controller's Settings |
| A/B/X/Y button prompts flicker in a game although the profile is Desktop | In Steam Controller's Settings, set `KeepX360AlwaysConnected` to `False`, then reopen the game. The stuck button is fixed after pre.25 |
| The Desktop profile switches to X360 by itself when a game starts | Run the newest `DriverSD-Tools.exe` (after pre.26), then set `AutoSwitchProfile` to `False` in Steam Controller's Settings |
| Windows is very slow after closing a game | TDP dropped to 3W. Pick Power Control → TDP → 15W. Fixed after pre.27 |
| FPS and battery do not show in a game | Since the Steam update of 16 December 2026, the Steam overlay conflicts with RivaTuner Statistics Server (RTSS) in DirectX 11 games. Run the latest `DriverSD-Tools.exe` and restart; RTSS is adjusted automatically. If it still does not show, open RTSS and make sure **Show On-Screen Display** is ON and **Stealth mode** is OFF, or turn off the Steam overlay for that game (**Properties** → **General**) |
| Steam Controller log is several MB | Fixed. Old logs in `Documents\SteamDeckTools\Logs` are safe to delete |

### "Android Phone" has a warning sign

If the warning stays even with no phone connected, it is a **fake** device left by an old
ADB installer. Updating the driver will not fix it; it has to be removed. `DriverSD.exe`
does this automatically. To run only this part, open Command Prompt
([how to](#after-the-restart)) and run:

```bat
DriverSD.exe -HanyaAdb
```

If it is still there, right-click the Start button → **Terminal (Admin)**, then run this
in PowerShell:

```powershell
Get-PnpDevice | Where-Object InstanceId -like 'ROOT\ANDROIDUSBDEVICECLASS\*' | ForEach-Object { $_.InstanceId; pnputil /remove-device $_.InstanceId }
```

Real phones are not touched, because their IDs start with `USB\`.

### "Android Phone" is gray or missing

This is normal. Device Manager only shows devices that are connected right now. Gray
entries are records of phones that were connected before, and only show when **View →
Show hidden devices** is ticked. Untick it for a clean list.

Phones that use Windows' built-in driver show up elsewhere. For example, the Xiaomi 14T
Pro is under **Universal Serial Bus devices**, not "Android Phone".

### Check whether ADB sees your phone

`adb.exe` is not installed. Download
[SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools) from
Google, extract it, then run this in its folder:

```bat
adb devices
```

| Result | Meaning |
|---|---|
| `device` | It works, the phone is ready |
| `unauthorized` | Unlock the phone, then tap **Allow** |
| Empty list | The phone is not detected, follow the steps below |

If the list is empty:

1. Use a **data** cable, not a charge-only one. Try another port too.
2. On the phone, tap **Build number** 7 times (Xiaomi: **OS version**) in About phone,
   then turn on **USB debugging** in Developer options.
3. Switch the phone's USB mode to **File transfer**, then tap **Allow**.
4. Run `adb kill-server`, then `adb devices` again.

### Warning signs you can ignore

`ACPI\VLV0100` and `ACPI\PRP0001` (code 28) have no driver in Valve's LCD package.
Devices from other apps, such as Skizze Pen, are not part of DriverSD either.

Still stuck? See [Problems and logs](masalah-dan-log.en.md).

## Advanced options

From Command Prompt (the EXE and BAT files take the same options):

```bat
DriverSD.exe -TanpaTools        :: without Steam Deck Tools
DriverSD.exe -TanpaAdrenalin    :: without AMD Software Adrenalin
DriverSD.exe -TanpaAdb          :: without the Android USB driver (ADB)
DriverSD.exe -HanyaAdb          :: Android USB driver (ADB) only
DriverSD.exe -Cek               :: only check the installation
DriverSD.exe -TanpaRestart      :: do not offer a restart
```
