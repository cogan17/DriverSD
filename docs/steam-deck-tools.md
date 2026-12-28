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
  memancing pengisian sekitar satu menit sesudah charger dicolok.
- **Pointer tidak mudah jalan sendiri di profil Desktop.** Zona mati stik
  diperbesar dan bisa diatur di Settings Steam Controller
  (`DesktopJoystickDeadzone`).
- **Tombol gamepad tidak lagi tersangkut** saat pindah dari profil X360 ke Desktop
  dengan `KeepX360AlwaysConnected` menyala.
- **Profil pilihanmu tidak ditimpa.** Kalau kamu memilih Desktop, game yang dibuka
  tidak memindahkannya ke X360. Untuk mematikan perpindahan otomatis sepenuhnya,
  ubah `AutoSwitchProfile` menjadi `False` di Settings Steam Controller.
- **Pengisian dicoba lagi selagi charger tetap dicolok.** Kalau baterai turun 3% atau lebih,
  misalnya karena dipakai bermain, pengisian dimulai lagi sesudah game ditutup.
- **Bypass di menu Charge Limit** (di bawah 100%). Baterai ditahan di persen saat itu dan
  Steam Deck memakai listrik dari charger, cocok untuk bermain sambil dicolok.
  - Persennya diambil lagi setiap charger dicolok. Di bawah 50%, baterai bisa diisi dulu sampai 50%.
  - Kalau charger kurang kuat, baterai tetap ikut terpakai. Kalau turun lebih dari 10%, chip
    mengisinya lagi sampai persen yang ditahan, jadi baterai tidak habis.
  - Bypass tetap menyala sesudah restart. Untuk mengisi lagi, pilih salah satu angka.
- **Overlay FPS muncul lagi bersama overlay Steam.** Kalau RTSS terpasang, DriverSD mematikan
  penampil Direct3D 10 di RTSS (`ProfileTemplates\Global`), sesuai [saran pembuat RTSS](https://forums.guru3d.com/threads/steam-nov-18th-2026-beta-broke-rtss-osd-compatibility.462558).
  Akibatnya overlay tidak tampil di game DirectX 10. File aslinya ada di `Global.driversd.bak`.
  Kalau RTSS baru dipasang atau diperbarui, jalankan `DriverSD-Tools.exe` sekali lagi.
- **TDP tidak lagi jatuh ke 3W** sesudah game yang punya profil di Power Control ditutup.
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

Steam Deck Tools memakai driver kernel `inpoutx64`, yang bisa terdeteksi antivirus
atau **anti-cheat** (risiko suspend/ban). Yang perlu diketahui:

- Power Control memakainya setiap kali dibuka, walaupun tidak ada yang diubah.
- Fan Control memakainya kalau fan bukan **Default**, dan Performance Overlay kalau
  **OSD Kernel Drivers** dinyalakan.
- Begitu pernah dipakai, driver itu ikut menyala setiap Windows dinyalakan.
  Menutup aplikasinya saja tidak mematikannya.

### Mematikan driver kernel

1. Klik kanan ikon **Power Control** dan **Performance Overlay** di dekat jam, lalu
   hilangkan centang **Run On Startup**. Di **Fan Control**, pilih fan **Default**
   dulu, lalu hilangkan juga centangnya.
2. Tutup ketiganya: klik kanan ikonnya, lalu **Exit**. Menurut pembuatnya, Steam
   Controller tidak terpengaruh.
3. Klik kanan tombol Start, pilih **Terminal (Admin)**, lalu jalankan:

   ```bat
   sc.exe delete inpoutx64
   ```

4. **Restart** Windows.
5. Periksa hasilnya:

   ```bat
   sc.exe query inpoutx64
   ```

   Kalau muncul **1060**, drivernya sudah tidak ada.

Jangan membuka Power Control sebelum main game online, karena drivernya terpasang
lagi. Kalau telanjur, ulangi langkah 2 sampai 5.

Selama Power Control ditutup, TDP dan Charge Limit tidak bisa diubah, dan pengisian
sampai tepat di batas tidak bekerja. **Untuk mengaktifkan lagi**, cukup buka Power
Control.

Langkah ini mengurangi risiko, tapi tidak menjamin bebas ban: aturan tiap game
berbeda. Langkahnya disusun dari kode aplikasi dan belum diuji di Steam Deck.

Disarankan juga melepas SWICD, GlosSI, dan HidHide kalau terpasang.
