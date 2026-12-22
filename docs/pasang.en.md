# Install

[← Front page](../README.en.md) · [Bahasa Indonesia](pasang.md)

## Before you start

- For the Steam Deck **LCD** only. DriverSD warns you if it detects an OLED or
  another device.
- You need internet. There is no Wi-Fi driver yet, so use a USB-C hub with an
  Ethernet port, or USB tethering from a phone. No internet? See
  [Without internet](#without-internet).
- About 5 GB of free space and a download of about 1.4 GB (without Adrenalin:
  3 GB and 700 MB).

## Steps

1. Download **`DriverSD.exe`** from the [download page](unduh.en.md).
2. Double-click it and accept the Administrator prompt (UAC).
3. Wait until it finishes, then choose to restart.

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

## Advanced options

From Command Prompt (the EXE and BAT files take the same options):

```bat
DriverSD.exe -TanpaTools        :: without Steam Deck Tools
DriverSD.exe -TanpaAdrenalin    :: without AMD Software Adrenalin
DriverSD.exe -TanpaAdb          :: without the Android USB driver (ADB)
DriverSD.exe -HanyaAdb          :: Android USB driver (ADB) only
DriverSD.exe -TanpaRestart      :: do not offer a restart
```
