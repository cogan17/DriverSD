# Cara pasang

[← Halaman depan](../README.md) · [English](pasang.en.md)

## Sebelum mulai

- Hanya untuk Steam Deck **LCD**. DriverSD memberi peringatan kalau mendeteksi
  OLED atau perangkat lain.
- Perlu internet. Karena driver Wi-Fi belum ada, pakai USB-C hub dengan port
  Ethernet, atau USB tethering dari HP. Tidak ada internet? Lihat
  [Tanpa internet](#tanpa-internet).
- Ruang kosong sekitar 5 GB, unduhan sekitar 1,4 GB (tanpa Adrenalin: 3 GB dan
  700 MB).

## Langkah

1. Unduh **`DriverSD.exe`** dari [halaman unduh](unduh.md).
2. Klik dua kali dan setujui permintaan Administrator (UAC).
3. Tunggu sampai selesai, lalu pilih restart.

Layar bisa berkedip atau hitam sebentar saat driver APU dipasang (5-15 menit).
Kalau mode senyap APU gagal, installer AMD biasa dibuka sebagai cadangan.

Kalau SmartScreen muncul ("Windows protected your PC"), klik
**More info → Run anyway**. EXE ini belum ditandatangani digital.

Kalau EXE diblokir antivirus, pakai `Install-SD.bat`, `Install-SDTools.bat` atau
`Install-SDAdrenalin.bat` dari repo ini. Hasilnya sama.

## Tanpa internet

1. Di PC atau HP yang punya internet, unduh **`DriverSD-Offline.zip`** (sekitar
   840 MB) dari [halaman unduh](unduh.md).
2. Ekstrak **semua isinya** ke flashdisk atau kartu SD. Jangan pakai kartu
   berformat SteamOS (ext4), karena Windows tidak bisa membacanya.
3. Opsional: kalau ingin AMD Adrenalin ikut terpasang, jalankan
   `Unduh-Adrenalin.bat` di PC Windows yang punya internet. Paket AMD tidak boleh
   dibagikan ulang, jadi harus diunduh langsung dari AMD (656 MB).
4. Opsional: jalankan juga `Unduh-ADB.bat` untuk driver USB Android dari Google
   (9 MB). Tanpa itu, perangkat Android palsu tetap dibersihkan.
5. Di Steam Deck, buka folder itu lalu klik dua kali `DriverSD.exe`.

Folder `offline` harus tetap di sebelah `DriverSD.exe`. Tanpa paket AMD,
Adrenalin dilewati dan bisa dipasang nanti dengan `DriverSD-Adrenalin.exe`.

## Cek versi

- **Sebelum dijalankan:** klik kanan EXE → **Properties → Details → Product version**,
  misalnya `v1.0.0-pre.18`. Untuk paket offline, lihat `DriverSD.exe` di dalamnya.
- **Saat dijalankan:** versinya ada di judul jendela dan di bagian atas layar.
- **Sesudahnya:** baris `DriverSD:` di `C:\ProgramData\DriverSD\DriverSD.log`.

Versi terbaru selalu tertulis di [halaman unduh](unduh.md). Rilis sebelum pre.18
menampilkan `1.0.0.0` di Properties.

## Opsi lanjutan

Dari Command Prompt (EXE dan BAT menerima opsi yang sama):

```bat
DriverSD.exe -TanpaTools        :: tanpa Steam Deck Tools
DriverSD.exe -TanpaAdrenalin    :: tanpa AMD Software Adrenalin
DriverSD.exe -TanpaAdb          :: tanpa driver USB Android (ADB)
DriverSD.exe -HanyaAdb          :: driver USB Android (ADB) saja
DriverSD.exe -TanpaRestart      :: jangan tawarkan restart
```
