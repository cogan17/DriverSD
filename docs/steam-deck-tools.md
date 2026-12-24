# Steam Deck Tools

[← Halaman depan](../README.md) · [English](steam-deck-tools.en.md)

**[Steam Deck Tools](https://steam-deck-tools.ayufan.dev/)** 0.7.4 karya
ayufan, dalam **versi custom DriverSD** (`SteamDeckTools-0.7.4-driversd-setup.exe`
di halaman rilis). Versi ini dibangun dari kode sumber aslinya plus perbaikan
bug, dipasang senyap, dan checksum SHA256-nya dicek sebelum dipasang:

- **Fan Control**: kurva kipas seperti SteamOS
- **Performance Overlay**: FPS, CPU/GPU, daya
- **Power Control**: TDP, refresh rate, frekuensi CPU/GPU
- **Steam Controller**: tombol Steam Deck sebagai controller Xbox (Game Pass, dll.)

Perbaikan di versi custom (rincian di [steam-deck-tools/README.md](../steam-deck-tools/README.md)):

- **Kipas tidak bisa berhenti karena sensor gagal dibaca.** Di versi asli,
  kalau sensor suhu tidak terbaca dalam mode kipas manual, kipas diminta 0 RPM.
  Sekarang kendali kipas dikembalikan ke kurva bawaan Steam Deck sampai sensor
  normal lagi.
- **Batas cas (Charge Limit) bisa diatur** di Steam Deck LCD board `0x6`. Di
  versi asli menunya selalu kembali ke 70% tanpa memasang batas apa pun.
  Pilihannya sekarang 50% sampai 100%.
- **Pengisian sampai tepat di Charge Limit.** Di versi asli, baterai yang dicolok
  di 78% dengan batas 80% tidak mengisi sama sekali. Sekarang Power Control
  memancing pengisian beberapa menit sesudah charger dicolok.
- **Pointer tidak mudah jalan sendiri di profil Desktop.** Zona mati stik
  diperbesar dan bisa diatur di Settings Steam Controller
  (`DesktopJoystickDeadzone`).
- **Log Steam Controller tidak lagi membengkak.** Perubahan status baterai yang
  muncul beberapa kali per detik tidak dicatat lagi.
- **Dependensi tidak lagi lewat `winget`.** .NET 6, Visual C++ dan ViGEmBus
  ikut dibundel (installer resmi bertanda tangan digital) dan dipasang senyap.
- Perbaikan kecil installer (folder instalasi ulang, uninstall bersih), dan
  laporan error tidak dikirim ke server proyek asli.

Rivatuner Statistics Server (untuk Performance Overlay) tidak dibundel, sama
seperti versi resmi; aplikasinya akan memberi tautan unduhan kalau dibutuhkan.

Steam Deck Tools berlisensi CC BY-NC-SA 4.0 (non-komersial). Versi custom ini
mengikuti lisensi yang sama.

## Penting untuk game online

Steam Deck Tools bisa memakai akses memori kernel (`inpoutx64.dll`), yang bisa
terdeteksi antivirus atau **anti-cheat** (risiko suspend/ban). Secara bawaan
fitur kernel tidak aktif. Pengaturan aman menurut pembuatnya:

- Fan Control: **Use Default FAN**
- Performance Overlay: **OSD Kernel Drivers are DISABLED**

Disarankan juga melepas SWICD, GlosSI, dan HidHide kalau terpasang.
