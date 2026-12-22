# Cara pasang

[← Halaman depan](../README.md) · [English](pasang.en.md)

## Sebelum mulai

- Hanya untuk Steam Deck **LCD**. DriverSD memberi peringatan kalau mendeteksi
  OLED atau perangkat lain.
- Perlu internet. Karena driver Wi-Fi belum ada, pakai USB-C hub dengan port
  Ethernet, atau USB tethering dari HP.
- Ruang kosong sekitar 5 GB, unduhan sekitar 1,4 GB (tanpa Adrenalin: 3 GB dan
  700 MB).

## Langkah

1. Unduh **`DriverSD.exe`** dari [Releases](https://github.com/cogan17/DriverSD/releases).
2. Klik dua kali dan setujui permintaan Administrator (UAC).
3. Tunggu sampai selesai, lalu pilih restart.

Layar bisa berkedip atau hitam sebentar saat driver APU dipasang (5-15 menit).
Kalau mode senyap APU gagal, installer AMD biasa dibuka sebagai cadangan.

Kalau SmartScreen muncul ("Windows protected your PC"), klik
**More info → Run anyway**. EXE ini belum ditandatangani digital.

Kalau EXE diblokir antivirus, pakai `Install-SD.bat`, `Install-SDTools.bat` atau
`Install-SDAdrenalin.bat` dari repo ini. Hasilnya sama.

## Opsi lanjutan

Dari Command Prompt (EXE dan BAT menerima opsi yang sama):

```bat
DriverSD.exe -TanpaTools        :: tanpa Steam Deck Tools
DriverSD.exe -TanpaAdrenalin    :: tanpa AMD Software Adrenalin
DriverSD.exe -TanpaRestart      :: jangan tawarkan restart
```
