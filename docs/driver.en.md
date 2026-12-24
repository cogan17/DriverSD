# Drivers and Adrenalin

[← Front page](../README.en.md) · [Bahasa Indonesia](driver.md)

## What gets installed

Every driver is downloaded straight from Valve's official server
([Valve's page](https://help.steampowered.com/en/faqs/view/6121-ECCD-D643-BAA8)),
in the order Valve recommends:

| # | Driver | Package | How DriverSD installs it |
|---|--------|---------|--------------------------|
| 1 | APU (graphics) | `Aerith_Sephiroth_Windows_Driver_2309131113.zip` | `Setup.exe -INSTALL` (silent); skipped if the version already matches and the GPU is healthy |
| 2 | Wi-Fi | `RTLWlanE_WindowsDriver_2024.0.10.137_...zip` | silent InstallShield, falls back to `pnputil` |
| 3 | Bluetooth | `RTBlueR_FilterDriver_1041.3005_...zip` | fixed Realtek procedure + `pnputil` |
| 4 | SD card reader | `BayHub_SD_STOR_installV3.4.01.89_...zip` | silent InstallShield, falls back to `pnputil` then MSI (silent), result is verified |
| 5 | Audio 1/2 | `cs35l41-V1.2.1.0.zip` | `pnputil` |
| 6 | Audio 2/2 | `NAU88L21_x64_1.0.6.0_WHQL...zip` | `pnputil` |

The driver files are Valve's originals, digitally signed, and their SHA256 is checked
before installing. Only the way they
are installed is custom. Copies of the original packages are in
[driver/](../driver/README.md) (page in Indonesian).

Valve provides these drivers as is, without official support for Windows.

## Android USB driver (ADB)

DriverSD installs Google's official USB driver (r13), downloaded straight from
Google with its SHA256 and digital signature checked. `adb.exe` is not included.

Old ADB installers often create fake Android devices that always show a warning
sign (code 10) in Device Manager, even with no phone connected. Updating the driver
cannot fix them, so DriverSD removes them. Real phones are not touched. Do not need
it? Use the `-TanpaAdb` option.

## AMD Software Adrenalin

Valve's driver package does not include the Adrenalin app, and AMD's full
installer rejects the Steam Deck GPU. DriverSD downloads AMD's official
**23.9.1** package straight from AMD (SHA256 checked) and installs **only the
app**. Valve's driver is not replaced.

- It uses 23.9.1 rather than the newest version because that is the one that
  pairs with Valve's LCD driver. Other versions may refuse to run with a version
  mismatch message.
- **Do not update the driver through Adrenalin.** AMD's general drivers do not
  support the Steam Deck GPU. DriverSD turns off its automatic updates.
- After a restart, open it from the Start Menu: "AMD Software Adrenalin Edition"
  (or "AMD Settings", AMD's own shortcut to the same app).
- Recording/streaming is not installed (AMD only allows it through the full
  installer). Other features depend on what Valve's driver supports.
- Control TDP and the fan from one place only: Steam Deck Tools.

Adrenalin does not appear in the Windows app list. To uninstall it, run this in
Command Prompt (Administrator):

```bat
msiexec /x {B6B275B8-B10E-45B7-ACD1-203BAEEF7364}
```
