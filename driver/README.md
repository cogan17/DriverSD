# Driver Windows Steam Deck LCD (paket asli)

Salinan paket driver **Steam Deck LCD** dari Valve, sebagai pondasi DriverSD.
Bukan untuk Steam Deck OLED.

Sumber: <https://help.steampowered.com/id/faqs/view/6121-ECCD-D643-BAA8>
(server unduhan `steamdeck-packages.steamos.cloud`), diambil 2026-12-22.

| Driver | File di `valve-lcd/` |
|--------|----------------------|
| APU (grafis) | `Aerith_Sephiroth_Windows_Driver_2309131113.zip.001` sampai `.008` |
| Wi-Fi | `RTLWlanE_WindowsDriver_2024.0.10.137_Drv_3.00.0039_Win11.L.zip` |
| Bluetooth | `RTBlueR_FilterDriver_1041.3005_1201.2021_new_L.zip` |
| Pembaca kartu SD | `BayHub_SD_STOR_installV3.4.01.89_W10W11_logoed_20220228.zip` |
| Audio 1/2 | `cs35l41-V1.2.1.0.zip` |
| Audio 2/2 | `NAU88L21_x64_1.0.6.0_WHQL - DUA_BIQ_WHQL.zip` |

- Isinya **tidak diubah sama sekali**: driver bertanda tangan digital, dan
  Windows menolak driver yang file-nya diubah. SHA256 paket asli ada di
  `valve-lcd/SHA256SUMS.txt`.
- Paket APU (713 MB) dipecah karena GitHub membatasi ukuran file 100 MB. Untuk
  menggabungkannya kembali, jalankan dari folder repo ini:

  ```
  powershell -ExecutionPolicy Bypass -File driver\Gabung-APU.ps1
  ```

- Hak cipta tiap driver tetap milik pembuatnya (AMD, Realtek, BayHub, Cirrus
  Logic, Nuvoton) dan tunduk pada lisensi masing-masing.
- `DriverSD-Offline.zip` di halaman rilis dibuat dari paket ini. `DriverSD.exe`
  tanpa folder `offline` mengunduh paket yang sama dari server Valve.
