# CLAUDE.md

## Aturan kerja (dari pemilik repo)

Harus teliti, hati-hati, pastikan semua benar, berjalan dengan baik, cegah
sekecil apapun untuk ruang bug/glitch dan sebagainya. Tidak perlu mengulang-ulang
action berkali karena pemborosan, jika memang dibutuh action untuk beberapa kali
maka lakukan, sebisa mungkin hemat action.

## Rilis

- Rilis di GitHub **hanya pre-rilis** (`prerelease: true`). Jangan pernah membuat
  rilis biasa/stabil.
- Pre-rilis dibuat otomatis oleh `.github/workflows/pre-rilis.yml` setiap kali
  `Install-SD.ps1`, `launcher/`, atau workflow itu berubah di `Utama` (atau
  dijalankan manual). Isinya `DriverSD.exe`, `DriverSD-Tools.exe`, dan
  `SHA256SUMS.txt`, dengan tag `v1.0.0-pre.<nomor run>`.
- EXE tidak di-commit ke repo (ada di `.gitignore`), hanya diunggah ke rilis.

## Proyek

Installer driver Windows sekali klik untuk **Steam Deck LCD** (bukan OLED;
pemilik repo memakai LCD). Default branch: `Utama`.

- `Install-SD.ps1`: logika utama (Windows PowerShell 5.1). Mengunduh driver LCD
  resmi Valve, memasang sesuai instruksi Valve, lalu Steam Deck Tools (ayufan).
- `launcher/`: sumber EXE (C, MinGW). `launcher/build.sh` menanam
  `Install-SD.ps1` ke dalam `DriverSD.exe` dan `DriverSD-Tools.exe`
  (`-HanyaTools`). **Build ulang EXE setiap kali `Install-SD.ps1` diubah.**
- `Install-SD.bat`, `Install-SDTools.bat`: alternatif EXE dengan perilaku sama.

## Sumber

- Driver: https://help.steampowered.com/id/faqs/view/6121-ECCD-D643-BAA8
  (bagian **Steam Deck LCD** saja; bagian OLED punya 3 driver audio, LCD hanya 2).
- Steam Deck Tools: https://steam-deck-tools.ayufan.dev/

## Hal yang harus dijaga

- `Install-SD.ps1` harus ASCII murni (PS 5.1 membaca file tanpa BOM sebagai
  ANSI) dan kompatibel dengan PowerShell 5.1 (tanpa `?:`, `??`, `&&`).
- Folder kerja tidak boleh berspasi: `InstallDriver.cmd` (Bluetooth Realtek)
  memanggil `script.ps1` lewat path tanpa tanda kutip.
- File driver dari Valve **tidak boleh diubah**: semuanya bertanda tangan digital
  (.cat). Driver yang file-nya diubah ditolak Windows 64-bit, kecuali test
  signing dinyalakan (melemahkan keamanan dan memicu anti-cheat). "Custom" di
  proyek ini berarti prosedur pemasangannya, bukan file drivernya.
- Urutan pasang: APU dulu (diperlukan untuk audio).

## Patch installer (hasil audit paket driver LCD)

| Driver | Celah di installer bawaan | Patch di DriverSD |
|--------|---------------------------|-------------------|
| APU | `Setup.exe` interaktif (butuh klik) | `Setup.exe -INSTALL -LOG` senyap; gagal, buka installer biasa |
| Wi-Fi | `Install.bat` menulis log ke `C:\setup.log` dan tidak memeriksa hasil; `setup.iss` direkam untuk versi 3.00.0036, paketnya 3.00.0039 | InstallShield senyap dengan log sendiri, `ResultCode` dibaca; gagal, `pnputil` ke `netrtwlane.inf` (cara `Install.cmd` Realtek sendiri) |
| Bluetooth | `InstallDriver.cmd` memanggil `script.ps1` lewat path tanpa tanda kutip (gagal kalau path berspasi); hasil `pnputil` tidak pernah dilaporkan | Prosedur `script.ps1` ditulis ulang di `PasangRtkBt` dengan pengecekan kode keluar |
| Kartu SD | `setup.exe` interaktif | `x64\setup.exe /s` dengan `setup.iss` bawaan, `ResultCode` dibaca; gagal, installer biasa |
| Audio | (tidak ada) | `pnputil` dengan pengecekan kode keluar |

InstallShield mode senyap gagal dengan `ResultCode=-3` kalau urutan dialog
berbeda dari `setup.iss` (misalnya versi lama sudah terpasang); karena itu
setiap mode senyap punya cara cadangan.
- Kode keluar 0, 1641, 3010 = sukses; `pnputil` 259 = driver sudah terbaru.
