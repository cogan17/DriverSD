# Steam Deck Tools

[← Front page](../README.en.md) · [Bahasa Indonesia](steam-deck-tools.md)

**[Steam Deck Tools](https://steam-deck-tools.ayufan.dev/)** 0.7.4 by ayufan, in
a **custom DriverSD build** (`SteamDeckTools-0.7.4-driversd-setup.exe` on the
releases page). It is built from the original source plus bug fixes, installed
silently, and its SHA256 checksum is verified first:

- **Fan Control**: a fan curve like SteamOS
- **Performance Overlay**: FPS, CPU/GPU, power
- **Power Control**: TDP, refresh rate, CPU/GPU frequency
- **Steam Controller**: the Steam Deck's buttons as an Xbox controller (Game Pass, etc.)

Fixes in the custom build (details in
[steam-deck-tools/README.md](../steam-deck-tools/README.md), in Indonesian):

- **The fan no longer stops because a sensor could not be read.** In the
  original, an unreadable temperature sensor in manual fan mode requests 0 RPM.
  Fan control now goes back to the Steam Deck's built-in curve until the sensor
  recovers.
- **Charge Limit can be set** on Steam Deck LCD board `0x6`. In the original the
  menu always falls back to 70% without setting any limit. The choices are now
  50% to 100%.
- **Charging reaches the Charge Limit.** In the original, a battery plugged in at 78%
  with an 80% limit does not charge at all. Power Control now starts the charging a few
  minutes after the charger is connected.
- **The pointer is less prone to moving by itself in the Desktop profile.** The
  stick deadzone is larger and can be changed in Steam Controller's Settings
  (`DesktopJoystickDeadzone`).
- **The Steam Controller log no longer balloons.** Battery status changes, which can
  arrive several times per second, are not logged any more.
- **Dependencies no longer go through `winget`.** .NET 6, Visual C++ and ViGEmBus
  are bundled (official, digitally signed installers) and installed silently.
- Small installer fixes (reinstall folder, clean uninstall), and error reports
  are not sent to the original project's server.

Rivatuner Statistics Server (for Performance Overlay) is not bundled, same as the
official release; the app links to its download when needed.

Steam Deck Tools is licensed under CC BY-NC-SA 4.0 (non-commercial). This custom
build follows the same license.

## Important for online games

Steam Deck Tools can use kernel memory access (`inpoutx64.dll`), which antivirus
or **anti-cheat** software may detect (risk of a suspension or ban). Kernel
features are off by default. Safe settings according to the author:

- Fan Control: **Use Default FAN**
- Performance Overlay: **OSD Kernel Drivers are DISABLED**

It is also recommended to remove SWICD, GlosSI and HidHide if they are installed.
