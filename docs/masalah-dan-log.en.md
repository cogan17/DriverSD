# Problems and logs

[← Front page](../README.en.md) · [Bahasa Indonesia](masalah-dan-log.md)

More cases with step-by-step fixes, including ADB and Device Manager warning signs, are in
the [Full guide](pasang.en.md#problems-seen-so-far-and-how-to-fix-them).

| Problem | Try this |
|---------|----------|
| A step failed | Run DriverSD again. Files that are already complete are not downloaded again |
| GPU error (code 43) right after installing | Restart |
| SD card is not readable | Cards formatted by SteamOS (ext4) cannot be read by Windows |
| Charge Limit shows `?` after you pick a value | Send the Steam Deck Tools log |
| Pointer moves by itself in the Desktop profile | Close Steam completely. If it still moves, raise `DesktopJoystickDeadzone` in Steam Controller's Settings |
| Watch Dogs 2 closes by itself | [Watch Dogs 2 fix](watch-dogs-2.en.md), offline only |

## Log locations

- DriverSD: `C:\ProgramData\DriverSD\DriverSD.log`
- Steam Deck Tools: `Documents\SteamDeckTools\Logs`

When every step succeeds, the downloaded files are deleted automatically and only
the logs are kept. Report problems in
[Issues](https://github.com/cogan17/DriverSD/issues) and attach the log.
