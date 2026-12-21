# Steam Deck Tools: build custom DriverSD

DriverSD memasang versi **modifikasi** dari
[Steam Deck Tools](https://github.com/ayufan/steam-deck-tools) karya
Kamil Trzcinski (ayufan), dibangun dari tag `0.7.4`
(commit `deee7fa887c2864ee3b54eba2c32b2f58b547349`) ditambah patch di folder
`patches/`. Build dan installer-nya dibuat oleh `.github/workflows/pre-rilis.yml`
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

## Yang tidak berubah

- Driver kernel `inpoutx64` dan semua fitur lain persis seperti aslinya,
  termasuk peringatan anti-cheat.
- Pengecekan pembaruan bawaan (`Updater.exe`) tetap aktif. Kalau ayufan merilis
  versi resmi yang lebih baru, aplikasi akan menawarkannya; memasang versi resmi
  berarti patch di atas tidak ikut.
- Rivatuner Statistics Server (untuk Performance Overlay) tidak dibundel, sama
  seperti rilis resmi. Aplikasi akan memberi tautan unduhannya kalau dibutuhkan.
