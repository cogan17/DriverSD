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
  with an 80% limit does not charge at all. Power Control now starts the charging about
  a minute after the charger is connected.
- **The pointer is less prone to moving by itself in the Desktop profile.** The
  stick deadzone is larger and can be changed in Steam Controller's Settings
  (`DesktopJoystickDeadzone`).
- **Gamepad buttons no longer get stuck** when switching from the X360 profile to Desktop
  with `KeepX360AlwaysConnected` turned on.
- **The profile you pick is kept.** If you pick Desktop, starting a game does not switch
  it to X360. To turn off automatic switching completely, set `AutoSwitchProfile` to
  `False` in Steam Controller's Settings.
- **Charging is retried while the charger stays connected.** If the battery drops by 3% or more,
  for example while playing, charging starts again after the game is closed.
- **Bypass in the Charge Limit menu** (below 100%). The battery is held at its current level and
  the Steam Deck runs from the charger, useful for playing while plugged in.
  - The level is taken again every time the charger is connected. Below 50%, the battery may be charged to 50% first.
  - With a charger that is too weak, the battery is still used. If it drops by more than 10%, the
    chip charges it back to the held level, so it does not run empty.
  - Bypass stays on after a restart. To charge again, pick one of the percentages.
- **The FPS overlay shows again alongside the Steam overlay.** If RTSS is installed, DriverSD turns
  off the Direct3D 10 renderer in RTSS (`ProfileTemplates\Global`), as [suggested by the RTSS author](https://forums.guru3d.com/threads/steam-nov-18th-2026-beta-broke-rtss-osd-compatibility.462558).
  As a result the overlay does not show in DirectX 10 games. The original file is kept as `Global.driversd.bak`.
  After installing or updating RTSS, run `DriverSD-Tools.exe` once more.
- **TDP no longer drops to 3W** after closing a game that has a Power Control profile.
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

Steam Deck Tools uses the `inpoutx64` kernel driver, which antivirus or
**anti-cheat** software may detect (risk of a suspension or ban). Good to know:

- Power Control uses it every time it is opened, even if nothing is changed.
- Fan Control uses it when the fan is not set to **Default**, and Performance Overlay
  when **OSD Kernel Drivers** is enabled.
- Once used, the driver starts with Windows every time. Closing the apps alone does
  not turn it off.

### Turning off the kernel driver

1. Right-click the **Power Control** and **Performance Overlay** icons near the clock
   and untick **Run On Startup**. In **Fan Control**, pick the **Default** fan first,
   then untick it as well.
2. Close all three: right-click the icon, then **Exit**. According to the author,
   Steam Controller is not affected.
3. Right-click the Start button, pick **Terminal (Admin)**, then run:

   ```bat
   sc.exe delete inpoutx64
   ```

4. **Restart** Windows.
5. Check the result:

   ```bat
   sc.exe query inpoutx64
   ```

   If it shows **1060**, the driver is gone.

Do not open Power Control before playing an online game, because that installs the
driver again. If you did, repeat steps 2 to 5.

While Power Control is closed, TDP and Charge Limit cannot be changed, and charging
exactly up to the limit does not work. **To turn it back on**, just open Power Control.

These steps lower the risk but do not guarantee you will not be banned: every game has
its own rules. They are based on the application's code and have not been tested on a
Steam Deck yet.

It is also recommended to remove SWICD, GlosSI and HidHide if they are installed.
