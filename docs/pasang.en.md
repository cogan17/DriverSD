# Install

[← Front page](../README.en.md) · [Bahasa Indonesia](pasang.md)

## Before you start

- For the Steam Deck **LCD** only. DriverSD warns you if it detects an OLED or
  another device.
- You need internet. There is no Wi-Fi driver yet, so use a USB-C hub with an
  Ethernet port, or USB tethering from a phone.
- About 5 GB of free space and a download of about 1.4 GB (without Adrenalin:
  3 GB and 700 MB).

## Steps

1. Download **`DriverSD.exe`** from [Releases](https://github.com/cogan17/DriverSD/releases).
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

## Advanced options

From Command Prompt (the EXE and BAT files take the same options):

```bat
DriverSD.exe -TanpaTools        :: without Steam Deck Tools
DriverSD.exe -TanpaAdrenalin    :: without AMD Software Adrenalin
DriverSD.exe -TanpaRestart      :: do not offer a restart
```
