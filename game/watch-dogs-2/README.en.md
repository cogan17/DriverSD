<h1 align="center">Fix WD 2 · Watch Dogs 2</h1>

<p align="center">
  Crash fix for Watch Dogs 2 (Steam) on the Steam Deck <b>LCD</b>
</p>

<p align="center">
  <a href="README.md"><img src="https://flagcdn.com/24x18/id.png" width="22" alt=""> Bahasa Indonesia</a> &nbsp;·&nbsp; <b><img src="https://flagcdn.com/24x18/gb.png" width="22" alt=""> English</b>
</p>

<h3 align="center"><a href="https://github.com/cogan17/DriverSD/releases/download/wd2-pre.1/Fix-WD2.bat">⬇️ Download Fix-WD2.bat</a></h3>

<p align="center">
  Version <code>wd2-pre.1</code> &nbsp;·&nbsp; Pre-Release &nbsp;·&nbsp; <a href="../../README.en.md">← Front page</a>
</p>

---

> [!IMPORTANT]
> **Single player (offline) only. No multiplayer.** This fix turns Easy Anti-Cheat off for this
> game. Do not try to go online while the fix is installed.

For the **Steam** version of Watch Dogs 2 when it closes by itself a few seconds after starting.
Tested on a Steam Deck LCD with Valve's driver: no more crashes and it runs smoothly, also with RTSS
and Steam Deck Tools running.

## What to download

| File | Needed? | What for |
|------|---------|----------|
| [**Fix-WD2.bat**](https://github.com/cogan17/DriverSD/releases/download/wd2-pre.1/Fix-WD2.bat) | **Required** | The fix. It downloads whatever else it needs |
| DXVK 2.6.2 (10 MB) | Automatic | Downloaded from its [official GitHub](https://github.com/doitsujin/dxvk/releases/tag/v2.6.2) and checked against its SHA256 |
| [Fusion Fix](https://fusionfix.io/games/watchdogs2) | Optional | Skips the intro logos. It was installed on the test device, but it is not what stopped the crash. **Skip it if you want to use ScriptHook**, see below |
| [DriverSD](../../docs/unduh.en.md) | If missing | The Steam Deck LCD graphics driver must already be installed |

> [!WARNING]
> **Planning to use a cheat menu or any ScriptHook mod? Leave Fusion Fix out.** Both ship a file called
> `dinput8.dll`, so the game can only load one of them. If Fusion Fix is already there, move its
> `dinput8.dll` out of the `bin` folder first. `Fix-WD2.bat` uses other file names and does not clash.
>
> Cheat menu for PC and Steam Deck: [CoganWD2](https://github.com/cogan17/ModGame/blob/Utama/ModWD2/README.en.md)
> (not tested in the game yet). Apply this fix first, check that the game runs, then add the menu.

## Steps

1. Start Watch Dogs 2 once so it creates its settings file, then close it. It is fine if it crashes.
2. In Steam, right-click **Watch_Dogs 2** → **Properties** → **General**. Set **Launch Options** to:

   ```
   -eac_launcher
   ```

   On the same page, turn off the **Steam Overlay**.
3. In Ubisoft Connect, open **Settings** and turn off the in-game overlay.
4. Double-click `Fix-WD2.bat`, choose **Yes**, and wait for **SELESAI** (done). Needs internet.
5. Start the game. **The first time, the screen can stay black for a while** with the pointer still moving. Just wait.
6. In the game's graphics settings, set **FPS Limit** to **30** and keep the window mode on **Borderless**.

The game can hitch in new places at first while its graphics effects are being prepared.

## What it changes

| Part | Change |
|------|--------|
| The game's `bin` folder | Adds `d3d11.dll` and `dxgi.dll` from DXVK. Only this game uses them |
| `DbgHelp.dll` in that folder | Renamed to `DbgHelp.dll_`, so the game uses the newer one in Windows |
| `WD2_GamerProfile.xml` | Borderless, V-Sync off, `DeferredFxQuality="pc"`, Custom quality (mostly medium), Depth of Field and Motion Blur off |

**This is not a driver.** Your driver and Windows are not changed. The original settings are backed up next to the file as
`WD2_GamerProfile.sebelum-fix-wd2.xml`.

## Why the game crashed

A recording of the crash shows it happens inside AMD's DirectX 11 driver (`atidxx64.dll`), not in the
anti-cheat or an overlay. DXVK runs the game through Vulkan, so that part of the driver is no longer used.

## If something goes wrong

| Problem | Try this |
|---------|----------|
| Crashes again after an update or **Verify integrity** in Steam | Open `Fix-WD2.bat` again and press ENTER |
| Crashes again after switching the window mode to Fullscreen | Same as above |
| Stutters after picking a preset such as High or Ultra | Same as above |
| Black screen for more than 10 minutes | Close the game, turn off RTSS and other overlays, then try again |
| Stuck on the logo, and `mfplat.dll` or `mfreadwrite.dll` is in the `bin` folder | On the test device these two were old versions and were disabled by adding `_` to the end of their names. It is not certain that this matters |

## Removing it

Open `Fix-WD2.bat` again, type **L**, then press ENTER. The game settings go back to what they
were before the fix. To play online again, also remove `-eac_launcher` in Steam and uninstall Fusion Fix.
