# Steam Deck Tools: build custom DriverSD

DriverSD memasang versi **modifikasi** dari
[Steam Deck Tools](https://github.com/ayufan/steam-deck-tools) karya
Kamil Trzcinski (ayufan), dibangun dari tag `0.7.4`
(commit `deee7fa887c2864ee3b54eba2c32b2f58b547349`) ditambah patch di folder
`patches/`. Sumber aslinya ada di folder `sumber/` dan **tidak boleh diubah**:
workflow menolak build kalau isinya berbeda dari commit itu. Semua perubahan
dibuat sebagai patch. Build dan installer-nya dibuat oleh `.github/workflows/pre-rilis.yml`
lalu diunggah ke pre-rilis DriverSD sebagai `SteamDeckTools-0.7.4-driversd-setup.exe`.

## Lisensi

Steam Deck Tools berlisensi
[CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/): boleh
dimodifikasi dan dibagikan untuk keperluan non-komersial, dengan menyebut
pembuat aslinya, menandai perubahan, dan memakai lisensi yang sama. Build custom
ini (beserta patch di folder ini) mengikuti lisensi tersebut dan tidak boleh
dijual.

## Perubahan

### `0001-fancontrol-ec-failsafe.patch`

Bug: dalam mode kipas manual (bukan "Default"), kalau sensor suhu yang dipakai
profil tidak bisa dibaca, tidak ada RPM yang terhitung, sehingga
`SetFanDesiredRPM(0)` dikirim ke EC: kipas diminta berhenti. Aplikasi hanya
menampilkan label peringatan.

Patch: selama ada sensor yang tidak valid, kendali kipas dikembalikan ke EC
(`SetFanControl(false)`, kurva bawaan Steam Deck). Begitu semua sensor valid
lagi, kendali manual dilanjutkan.

### `0002-installer-fixes.patch` (NSIS)

- Rilis resmi memasang .NET 6, VC++ dan ViGEmBus lewat `winget`. Ini gagal
  kalau `winget` tidak ada, dan bisa berhenti di prompt persetujuan sumber
  `winget`. Build ini memakai mode `USE_REDIST`: installer resminya ikut
  dibundel (diunduh dari Microsoft/GitHub saat build, tanda tangan digitalnya
  dicek) dan dipasang senyap.
- Lokasi instalasi lama disimpan di HKLM (64-bit) tapi dibaca dari HKCU,
  sehingga instal ulang ke folder custom membuat salinan kedua. Sekarang dibaca
  dari tempat yang benar.
- `Updater.exe -uninstall` hanya dijalankan kalau sudah ada instalasi lama.
- Uninstall menghapus folder `Redist` dan folder instalasi yang kosong.
- Tidak mengirim laporan error ke Sentry milik proyek asli
  (`DisableSentryTracking.txt`), karena ini bukan build resmi.
- Nama dan versi di "Apps & features" ditandai "(DriverSD custom)".

Installer mendukung mode senyap NSIS (`/S`), yang dipakai DriverSD.

### `0003-charge-limit-lcd.patch` (Power Control)

- Bug: Charge Limit hanya diaktifkan untuk board LCD `0xA`. Di board LCD `0x6`
  perintahnya diabaikan dan menu selalu kembali ke 70% (pilihan pertama),
  walaupun batas itu tidak pernah dipasang. Board `0x6` sekarang diaktifkan,
  sama seperti [PR #171](https://github.com/ayufan/steam-deck-tools/pull/171)
  di proyek asli.
- Pilihan sekarang 50% sampai 100% dengan langkah 5%.
- Batas cas hanya 1 byte di EC, tapi versi asli menulis 4 byte sehingga tiga
  register sesudahnya ikut ditimpa nol. Sekarang hanya 1 byte.
- Mengatur batas cas tidak lagi mematikan mode kipas manual dari Fan Control.
- Kalau gagal, menu menampilkan `?` (bukan 70%), dan versi firmware serta nomor
  board dicatat ke log.

Menu tetap menampilkan `?` sebelum batas dipilih, sama seperti versi asli.

### `0004-desktop-pointer-drift.patch` (Steam Controller)

- Dalam profil Desktop, stik kanan menggerakkan pointer dan stik kiri
  menggulir. Zona mati (deadzone) keduanya dikunci di 5000 dan tidak bisa
  diatur, jadi stik yang titik tengahnya bergeser membuat pointer jalan sendiri.
- Sekarang bawaannya 8000 dan bisa diatur di Settings: `DesktopJoystickDeadzone`.
- Stik yang tidak disentuh (stik Steam Deck punya sensor sentuh) memakai zona
  mati 16000. Tidak diabaikan penuh, karena stik pengganti bisa saja tidak
  punya sensor itu.
- Perhitungan zona mati memakai `long`, karena stik yang didorong penuh ke
  sudut bisa melebihi batas `int`.

### `0005-powermode-log-spam.patch` (Steam Controller)

- Windows bisa mengirim event `StatusChange` (baterai/cas) beberapa kali per
  detik, dan versi asli mencatat semuanya: 62 ribu baris (4,3 MB) dalam sehari.
  Event itu tidak dipakai untuk apa pun, jadi sekarang tidak dicatat. Suspend
  dan Resume tetap dicatat dan ditangani seperti biasa.

### `0006-dependency-exit-codes.patch` (NSIS)

- Kode keluar installer VC++, ViGEmBus dan .NET 6 tidak pernah dibaca, jadi
  kegagalannya tidak terlihat. Sekarang dicatat di `Redist\exitcodes.ini`, dan
  installer mengembalikan 3010 kalau salah satunya perlu restart.
- DriverSD lalu memastikan ketiganya benar-benar ada di Windows. Kode keluar saja
  tidak cukup: versi lebih baru yang sudah terpasang juga memberi kode bukan 0.

### `0007-charge-top-up.patch` (Power Control)

- Kalau charger dicolok saat baterai sudah dekat Charge Limit (misalnya 78% pada
  batas 80%), chip baterai tidak mulai mengisi. Kalau energi baterai tidak naik
  selama 3 menit, batas dinaikkan 5% bertahap (paling tinggi 100%) sampai baterai
  mengisi, lalu dikembalikan begitu pilihan pengguna tercapai.
- Hanya sekali per colokan charger, supaya baterai tidak bolak-balik mengisi.
- Batas asli dikembalikan saat charger dicabut, sleep, shutdown, dan aplikasi
  ditutup. Kalau aplikasi mati mendadak, dikembalikan saat aplikasi dibuka lagi.
- Tidak dimulai selagi ada game di layar depan (dikenali lewat RTSS), dan tidak
  dilakukan kalau batas di chip sudah diubah program lain.
- Setiap langkah dicatat di log Power Control (`ChargeLimit: ...`).

### `0008-release-x360-buttons.patch` (Steam Controller)

- Kalau `KeepX360AlwaysConnected` dinyalakan, gamepad Xbox tiruan tetap tersambung
  di profil Desktop, tapi tombol terakhir tidak pernah dilepas. Contohnya OPTIONS
  yang ditahan untuk pindah profil: game melihatnya tertekan terus.
- Sekarang satu laporan kosong dikirim saat profil berhenti memakai gamepad.

### `0009-user-profile-wins.patch` (Steam Controller)

- Profil Desktop yang dipilih pengguna (menu, Power Control, atau tahan OPTIONS)
  tidak lagi diganti ke X360 oleh deteksi game. Berlaku sampai pengguna memilih
  profil lain atau aplikasi dibuka ulang.
- Pengaturan baru `AutoSwitchProfile` (bawaan `True`). Kalau `False`, profil tidak
  pernah berpindah sendiri: aplikasi mulai dari `DefaultProfile` dan hanya pengguna
  yang mengubahnya.

### `0010-unknown-tdp-reset.patch` (Power Control)

- TDP dan frekuensi CPU/GPU tidak bisa dibaca dari chip, jadi nilai awalnya `?`.
  Sesudah game berprofil ditutup, menu salah menganggap pilihan pertama (TDP 3W)
  yang berlaku, dan sesudah game kedua ditutup 3W benar-benar dipasang ke chip.
- Sekarang nilai yang tidak diketahui kembali ke bawaan (TDP 15W, frekuensi
  Default). Nilai yang dipilih pengguna sebelum game tetap dikembalikan.

### `0011-overlay-log.patch` (Performance Overlay)

- Aplikasi ini sebelumnya tidak punya log dan menyembunyikan kesalahannya. Sekarang
  keadaan RTSS dan overlay dicatat setiap kali berubah (`PerformanceOverlay_*.log`).
  Pengaturan RTSS hanya dibaca, tidak diubah.

### `0012-charge-top-up-again.patch` (Power Control)

- Sesudah batas tercapai atau pancingan pengisian menyerah, patch 0007 baru mencoba
  lagi kalau charger dicabut. Baterai yang turun selagi dicolok (misalnya saat bermain)
  jadi tertahan. Sekarang dicoba lagi begitu baterai turun 3%.
- Kurang dari 1% di bawah batas dianggap sudah tercapai, jadi tidak dipancing percuma.
- Chip baru mengisi kalau baterai lebih dari 10% di bawah batas (terlihat di log
  perangkat), jadi batas langsung dinaikkan secukupnya, tidak lagi 5% demi 5%.
- Keadaan baterai dicatat setiap berubah 2% atau charger dicolok/dicabut.

### `0013-charge-top-up-sooner.patch` (Power Control)

- Kalau baterai melapor tidak mengisi, pengisian dipancing sesudah 1 menit, bukan 3.
  Batas yang sudah dinaikkan tetap diberi 3 menit untuk mulai mengisi.
- Batas yang dipilih pengguna ikut dicatat di log.

### `0014-charge-bypass.patch` (Power Control)

- Pilihan `Bypass` di Charge Limit: persen baterai saat itu dipakai sebagai batas, jadi
  chip berhenti mengisi dan perangkat memakai listrik charger. Diambil lagi setiap charger
  dicolok dan sesudah sleep, paling rendah 50%. Pancingan pengisian (0007) dimatikan.
- Bukan mode perangkat keras terpisah: chip tetap boleh memakai baterai kalau daya
  charger kurang, dan mengisi lagi kalau baterai turun lebih dari 10%.
- Ditulis juga selagi game terbuka (saat dipilih atau saat charger dicolok).

## Yang tidak berubah

- Driver kernel `inpoutx64` dan semua fitur lain persis seperti aslinya,
  termasuk peringatan anti-cheat.
- Pengecekan pembaruan bawaan (`Updater.exe`) tetap aktif. Kalau ayufan merilis
  versi resmi yang lebih baru, aplikasi akan menawarkannya; memasang versi resmi
  berarti patch di atas tidak ikut.
- Rivatuner Statistics Server (untuk Performance Overlay) tidak dibundel, sama
  seperti rilis resmi. Aplikasi akan memberi tautan unduhannya kalau dibutuhkan.
