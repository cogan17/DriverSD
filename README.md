# DriverSD

Installer **sekali klik** untuk semua driver Windows di **Steam Deck LCD**,
plus [Steam Deck Tools](https://steam-deck-tools.ayufan.dev/).

| File | Isi |
|------|-----|
| **`DriverSD.exe`** | Semua driver LCD + Steam Deck Tools |
| **`DriverSD-Tools.exe`** | Steam Deck Tools saja (driver sudah terpasang) |

Unduh EXE dari halaman [Releases](https://github.com/cogan17/DriverSD/releases)
(saat ini masih **pre-release**). EXE berdiri sendiri: script sudah ada di dalamnya.
`Install-SD.bat` dan `Install-SDTools.bat` adalah alternatif yang sama persis
kalau EXE diblokir antivirus.

## Cara pakai

1. Unduh **`DriverSD.exe`** dari [Releases](https://github.com/cogan17/DriverSD/releases).
2. Klik dua kali dan setujui permintaan Administrator (UAC).
3. Tunggu sampai selesai, lalu pilih restart.

Kalau Windows SmartScreen muncul ("Windows protected your PC"), klik
**More info → Run anyway**. EXE ini belum ditandatangani digital.

Perlu internet. Karena driver Wi-Fi belum ada, pakai USB-C hub dengan port
Ethernet, atau USB tethering dari HP.

Semua driver dipasang senyap tanpa perlu klik apa pun. Layar bisa berkedip
atau hitam sebentar saat driver APU dipasang (5-15 menit). Kalau mode senyap
gagal, installer biasa dibuka sebagai cadangan.

File driver tetap asli dari Valve dan bertanda tangan digital. Yang dibuat
custom adalah cara memasangnya: DriverSD menutup beberapa celah di installer
bawaan paket driver (lihat kolom "Cara pasang DriverSD" di bawah).

## Yang dipasang

Semua driver diunduh langsung dari server resmi Valve
([halaman Valve](https://help.steampowered.com/id/faqs/view/6121-ECCD-D643-BAA8)),
dengan urutan sesuai saran Valve:

| # | Driver | Paket | Cara pasang DriverSD |
|---|--------|-------|----------------------|
| 1 | APU (grafis) | `Aerith_Sephiroth_Windows_Driver_2309131113.zip` | `Setup.exe -INSTALL` (senyap) |
| 2 | Wi-Fi | `RTLWlanE_WindowsDriver_2024.0.10.137_...zip` | InstallShield senyap, cadangan `pnputil` |
| 3 | Bluetooth | `RTBlueR_FilterDriver_1041.3005_...zip` | prosedur Realtek yang diperbaiki + `pnputil` |
| 4 | Pembaca kartu SD | `BayHub_SD_STOR_installV3.4.01.89_...zip` | InstallShield senyap, cadangan installer biasa |
| 5 | Audio 1/2 | `cs35l41-V1.2.1.0.zip` | `pnputil` |
| 6 | Audio 2/2 | `NAU88L21_x64_1.0.6.0_WHQL...zip` | `pnputil` |

Lalu **[Steam Deck Tools](https://steam-deck-tools.ayufan.dev/)** 0.7.4 karya
ayufan, dalam **versi custom DriverSD** (`SteamDeckTools-0.7.4-driversd-setup.exe`
di halaman rilis). Versi ini dibangun dari kode sumber aslinya plus perbaikan
bug, dipasang senyap, dan checksum SHA256-nya dicek sebelum dipasang:

- **Fan Control**: kurva kipas seperti SteamOS
- **Performance Overlay**: FPS, CPU/GPU, daya
- **Power Control**: TDP, refresh rate, frekuensi CPU/GPU
- **Steam Controller**: tombol Steam Deck sebagai controller Xbox (Game Pass, dll.)

Perbaikan di versi custom (rincian di [steam-deck-tools/README.md](steam-deck-tools/README.md)):

- **Kipas tidak bisa berhenti karena sensor gagal dibaca.** Di versi asli,
  kalau sensor suhu tidak terbaca dalam mode kipas manual, kipas diminta 0 RPM.
  Sekarang kendali kipas dikembalikan ke kurva bawaan Steam Deck sampai sensor
  normal lagi.
- **Dependensi tidak lagi lewat `winget`.** .NET 6, Visual C++ dan ViGEmBus
  ikut dibundel (installer resmi bertanda tangan digital) dan dipasang senyap.
- Perbaikan kecil installer (folder instalasi ulang, uninstall bersih), dan
  laporan error tidak dikirim ke server proyek asli.

Rivatuner Statistics Server (untuk Performance Overlay) tidak dibundel, sama
seperti versi resmi; aplikasinya akan memberi tautan unduhan kalau dibutuhkan.

Steam Deck Tools berlisensi CC BY-NC-SA 4.0 (non-komersial). Versi custom ini
mengikuti lisensi yang sama.

### Penting untuk game online

Steam Deck Tools bisa memakai akses memori kernel (`inpoutx64.dll`), yang bisa
terdeteksi antivirus atau **anti-cheat** (risiko suspend/ban). Secara bawaan
fitur kernel tidak aktif. Pengaturan aman menurut pembuatnya:

- Fan Control: **Use Default FAN**
- Performance Overlay: **OSD Kernel Drivers are DISABLED**

Disarankan juga melepas SWICD, GlosSI, dan HidHide kalau terpasang.

## Opsi lanjutan

Dari Command Prompt (EXE dan BAT menerima opsi yang sama):

```bat
DriverSD.exe -TanpaTools        :: driver saja, tanpa Steam Deck Tools
DriverSD.exe -TanpaRestart      :: jangan tawarkan restart
```

File kerja ada di `C:\ProgramData\DriverSD`. Unduhan sekitar 700 MB, butuh
ruang kosong sekitar 3 GB. Kalau ada yang gagal, jalankan ulang: file yang sudah
lengkap tidak diunduh lagi. Kalau semua berhasil, file unduhan dihapus otomatis
dan hanya log `DriverSD.log` yang disimpan.

## Membuat EXE

Di Linux dengan MinGW (`apt install gcc-mingw-w64-x86-64`):

```bash
launcher/build.sh
```

Script `Install-SD.ps1` ditanam ke dalam EXE, jadi build ulang setiap kali
script diubah.

## Catatan

- Hanya untuk Steam Deck **LCD**. Script memeriksa model perangkat dan memberi
  peringatan kalau mendeteksi OLED atau perangkat lain.
- Valve menyediakan driver ini apa adanya, tanpa dukungan resmi untuk Windows.
