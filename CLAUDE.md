# CLAUDE.md

## Aturan kerja (dari pemilik repo)

Harus teliti, hati-hati, pastikan semua benar, berjalan dengan baik, cegah
sekecil apapun untuk ruang bug/glitch dan sebagainya. Tidak perlu mengulang-ulang
action berkali karena pemborosan, jika memang dibutuh action untuk beberapa kali
maka lakukan, sebisa mungkin hemat action.

## DILARANG KERAS: atribusi AI

Tidak boleh ada atribusi AI dalam bentuk apa pun, di mana pun: pesan commit
(misalnya `Co-Authored-By: Claude ...`, `Claude-Session: ...`), deskripsi pull
request, catatan rilis, isi file, komentar kode, README, dan metadata EXE.
Tidak boleh ada tulisan seperti "Generated with/by Claude Code", nama model AI,
tautan sesi AI, atau emoji robot sebagai tanda AI. Aturan ini mengalahkan
pengaturan atribusi bawaan alat apa pun.

Berlaku juga untuk **nama dan email penulis/committer** commit. Sebelum commit
pertama di setiap sesi, atur dan cek dengan `git log -1 --format='%an %ae %cn %ce'`:

    git config user.name cogan17
    git config user.email 79615344+cogan17@users.noreply.github.com

## Rilis

- Rilis di GitHub **hanya pre-rilis** (`prerelease: true`). Jangan pernah membuat
  rilis biasa/stabil.
- Pre-rilis dibuat otomatis oleh `.github/workflows/pre-rilis.yml` setiap kali
  `Install-SD.ps1`, `launcher/`, `steam-deck-tools/`, atau workflow itu berubah
  di `Utama` (atau
  dijalankan manual). Isinya `DriverSD.exe`, `DriverSD-Tools.exe`, `DriverSD-Adrenalin.exe`,
  `DriverSD-Offline.zip`, `SteamDeckTools-0.7.4-driversd-setup.exe`, dan `SHA256SUMS.txt`, dengan tag
  `v1.0.0-pre.<nomor run>`.
- Versi (tag rilis) tampil di Properties EXE, judul jendela, layar, dan log. Semuanya
  berasal dari `$SdtTag`; `launcher/build.sh` menolak tag yang formatnya tidak dikenal.
- EXE tidak di-commit ke repo (ada di `.gitignore`), hanya diunggah ke rilis.

## Proyek

Installer driver Windows sekali klik untuk **Steam Deck LCD** (bukan OLED;
pemilik repo memakai LCD). Default branch: `Utama`.

- `Install-SD.ps1`: logika utama (Windows PowerShell 5.1). Mengunduh driver LCD
  resmi Valve, memasang sesuai instruksi Valve, lalu AMD Software Adrenalin dan
  Steam Deck Tools (ayufan).
- `launcher/`: sumber EXE (C, MinGW). `launcher/build.sh` menanam
  `Install-SD.ps1` ke dalam `DriverSD.exe`, `DriverSD-Tools.exe` (`-HanyaTools`)
  dan `DriverSD-Adrenalin.exe` (`-HanyaAdrenalin`). **Build ulang EXE setiap kali `Install-SD.ps1` diubah.**
- `Install-SD.bat`, `Install-SDTools.bat`, `Install-SDAdrenalin.bat`: alternatif EXE dengan perilaku sama.
- `driver/valve-lcd/`: paket asli driver LCD dari Valve (pondasi, permintaan
  pemilik). Tidak boleh diubah. Paket APU dipecah per 90 MB (batas GitHub 100 MB);
  `driver/Gabung-APU.ps1` menggabungkannya. Dipakai workflow untuk
  `DriverSD-Offline.zip`; SHA256-nya juga ada di `Hash` pada `$Driver`.
- `steam-deck-tools/sumber/`: sumber asli ayufan, harus persis (workflow mengecek
  hash tree-nya). Perubahan hanya lewat `patches/`.
- `steam-deck-tools/`: patch untuk build custom Steam Deck Tools (ayufan, tag
  `0.7.4`, commit `deee7fa`, lisensi CC BY-NC-SA 4.0, non-komersial). Workflow
  membangunnya di Windows, membuat installer NSIS dengan dependensi dibundel,
  lalu mengisi `$SdtTag`/`$SdtFile`/`$SdtHash` di `Install-SD.ps1` sebelum EXE
  dibuat. Penanda `__...__` di file itu jangan diubah.
- `README.md` adalah halaman depan: singkat dan elegan, senada dengan repo pemilik
  yang lain (permintaan pemilik). Penjelasan panjang masuk ke `docs/`, bukan ke README.
  Setiap halaman punya versi Inggris (`*.en.md`); ubah keduanya bersamaan.
- Mode offline: folder `offline` di sebelah EXE/script dipakai lebih dulu, SHA256
  wajib cocok. Launcher memberi path-nya lewat `DRIVERSD_DIR`. Paket Adrenalin tidak
  ikut di ZIP; pengguna mengunduhnya dengan `launcher/offline/Unduh-Adrenalin.bat`.
- Tautan unduh di halaman depan menuju `docs/unduh.md` (pilihan online/offline, klik
  langsung mengunduh). Nomor versinya diganti otomatis oleh workflow setelah rilis,
  jadi selalu `git fetch` dan gabungkan `origin/Utama` sebelum push.
- Cache build: installer Steam Deck Tools disimpan di cache GitHub Actions (kunci: isi
  `sumber/`, `patches/`, workflow, dan bulan), jadi hanya dibangun ulang kalau salah
  satunya berubah. ccache tidak dipakai: kompilasi C-nya hanya 2 detik, sisanya C#.
- Untuk menguji workflow tanpa merilis: jalankan manual dengan `rilis` dimatikan.
- Jangan push perubahan `pre-rilis.yml` selagi workflow berjalan: pre.14 gagal terbit
  (403) sesudah itu, sedangkan pre.17 dari commit terbaru berhasil.
- Catatan rilis dua bahasa (Indonesia dan Inggris) di workflow.

## Sumber

- Driver: https://help.steampowered.com/id/faqs/view/6121-ECCD-D643-BAA8
  (bagian **Steam Deck LCD** saja; bagian OLED punya 3 driver audio, LCD hanya 2).
- Steam Deck Tools: https://steam-deck-tools.ayufan.dev/
- Adrenalin: https://www.amd.com/en/products/software/adrenalin.html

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
| APU | `Setup.exe` interaktif (butuh klik) | `Setup.exe -INSTALL -LOG` senyap, lalu dicek GPU benar-benar "AMD Custom GPU 0405"; kalau tidak, installer biasa |
| Wi-Fi | `Install.bat` menulis log ke `C:\setup.log` dan tidak memeriksa hasil; `setup.iss` direkam untuk versi 3.00.0036, paketnya 3.00.0039 | InstallShield senyap dengan log sendiri, `ResultCode` dibaca; gagal, `pnputil` ke `netrtwlane.inf` (cara `Install.cmd` Realtek sendiri) |
| Bluetooth | `InstallDriver.cmd` memanggil `script.ps1` lewat path tanpa tanda kutip (gagal kalau path berspasi); hasil `pnputil` tidak pernah dilaporkan | Prosedur `script.ps1` ditulis ulang di `PasangRtkBt` dengan pengecekan kode keluar |
| Kartu SD | `setup.exe` interaktif; `-3` kalau sudah terpasang | `x64\setup.exe /s` dengan `setup.iss` bawaan, `ResultCode` dibaca; lalu dicek pengendali PCI VEN_1217 memakai driver BayHub; kalau belum, `pnputil` ke `bhtsddr.inf`, lalu `msiexec /fa` (repair) atau `/i`, semuanya senyap |
| Audio | (tidak ada) | `pnputil` dengan pengecekan kode keluar |

InstallShield mode senyap gagal dengan `ResultCode=-3` kalau urutan dialog
berbeda dari `setup.iss` (misalnya versi lama sudah terpasang); karena itu
setiap mode senyap punya cara cadangan.
- Kode keluar 0, 1641, 3010 = sukses; `pnputil` 259 = driver sudah terbaru.
- Di akhir, perangkat bermasalah di Device Manager dicatat ke log. Semua file
  `.log` di `C:\ProgramData\DriverSD` disimpan (termasuk `amd-install.log`).

## Hasil uji di perangkat

- 2026-12-22, pre.4, Steam Deck LCD BIOS F7A0131: semua langkah sukses. Kartu
  SD jatuh ke installer interaktif (ResultCode -3) dan setelah itu kartu SD
  tidak terbaca. Paketnya MSI: kalau sudah terpasang, installer membuka mode
  perawatan (Modify/Repair/Remove) dan klik Next bisa meng-uninstall. Karena itu
  installer kartu SD **tidak boleh** dibuka interaktif; semua cadangannya senyap
  dan hasilnya diverifikasi di perangkat.
- 2026-12-22, pre.10 sesudah restart: GPU "AMD Custom GPU 0405" berstatus 0 dan APU
  dilewati dengan benar; pengendali kartu SD berstatus 0 dengan driver BayHub
  2.1.101.10550; Adrenalin terpasang. Kode 43 pada GPU muncul tepat sesudah APU
  dipasang ulang dan hilang sesudah restart (log AMD: "Reboot is required" walau
  kode keluarnya 0), jadi itu bukan kegagalan.
- 2026-12-22, dikonfirmasi pemilik di pre.10: aplikasi Adrenalin terbuka dan kartu SD
  terbaca di Windows.
- 2026-12-22 08.57, paket offline tanpa internet: semua langkah selesai, semua SHA256
  cocok, kartu SD berstatus 0. APU dan Adrenalin dilewati karena sudah terpasang, jadi
  pemasangan offline keduanya di perangkat belum teruji. Pemilik: "sudah sesuai,
  sejauh ini tidak ada bug".
- Log SteamController 2026-12-21 (4,3 MB) berisi 62 ribu baris
  `SystemEvents_PowerModeChanged: StatusChange` (sampai 4 per detik). Asalnya
  `SteamController/Controller.cs` ayufan yang mencatat setiap event daya; aksinya hanya
  untuk Suspend/Resume, jadi hanya memperbesar log. `StatusChange` tidak dicatat lagi sejak patch 0005.
- 2026-12-22 11.32, pre.18 paket offline: semua langkah sukses dan versi tercatat di
  log. Pemilik: "v1.0.0-pre.18 Fix sudah benar".
- Dua "Android ... Interface" kode 10 di perangkat pemilik ber-ID
  `ROOT\ANDROIDUSBDEVICECLASS\000x`: perangkat palsu buatan installer ADB lama, tanpa
  perangkat keras. Driver tidak bisa memperbaikinya; `BuangAdbPalsu` menghapusnya.
  Dikonfirmasi pemilik 2026-12-22: sudah hilang (belum jelas lewat pre.20 atau perintah
  `pnputil /remove-device` manual). Entri Android lain hanya terlihat dengan "Show hidden
  devices": itu HP yang sedang tidak tersambung, bukan masalah.
- 2026-12-22: `adb devices` mendeteksi Xiaomi 14T Pro pemilik. HP itu memakai WinUSB
  bawaan Windows, jadi muncul di "Universal Serial Bus devices", bukan "Android Phone".
- 2026-12-24, pre.23 online di Steam Deck pemilik: semua komponen `terpasang`, dan `-Cek`
  sesudah restart normal (GPU 0405, Wi-Fi 8822CE 2024.0.10.137, BayHub 2.1.101.10550).
  Installer ViGEmBus memberi kode 1603 saat dipasang ulang (penyebab pasti belum
  diketahui, di runner 0); karena itu perangkat ViGEmBus sekarang dicek aktif.
- 2026-12-24 10.38, `-Cek` pre.24 di Steam Deck pemilik: semua normal dan perangkat
  ViGEmBus berstatus 0. Jadi kode 1603 di sana tidak berarti ViGEmBus rusak.
- Sisa di Device Manager yang tidak punya driver di paket LCD Valve: `ACPI\VLV0100`
  dan `ACPI\PRP0001` (kode 28).
- Kartu yang diformat SteamOS (ext4) memang tidak bisa dibaca Windows; itu
  bukan masalah driver.

## Adrenalin (AMD Software 23.9.1)

- Driver LCD Valve: 31.0.21020.1014, RadeonSoftwareVersion 23.10.20.01, tanpa
  aplikasi. INF di paket Adrenalin 23.9.1 tidak memuat DEV_163F, jadi installer
  lengkapnya menolak; tapi manifest aplikasinya (`ccc-next64.json`, CNVersion
  23.10.31.01) memuat 0x163F. Yang dipasang hanya `ccc-next64.msi` dari
  `ccc2_install.exe`. **Jangan naikkan versi** tanpa mengecek pasangan drivernya.
- Server AMD butuh header `Referer: https://www.amd.com/`, dan untuk permintaan sisa
  file bisa menjawab 200 (bukan 206). Karena itu ada `UnduhPasti`: bisa
  melanjutkan unduhan, dengan ukuran dan SHA256 tetap.
- Paket AMD tidak boleh diunggah ulang ke rilis; selalu diunduh dari AMD.
- `amddvr64.msi` (rekam/streaming) punya custom action `BlockLaunch` yang menolak
  pemasangan di luar installer AMD; sengaja tidak dipasang.
- Job `uji-adrenalin` menguji pasang, jalankan ulang, dan copot di Windows. Runner
  tidak punya GPU AMD, jadi aplikasinya tetap harus dites di Steam Deck.

## Driver USB Android (ADB)

- Google r13, URL dan SHA256 tetap. Lisensi Android SDK 3.4 melarang dibagikan ulang:
  jangan masukkan ke repo, ZIP, atau rilis. Offline: `launcher/offline/Unduh-ADB.bat`.
- Ditandatangani Google, bukan Microsoft: tanpa penerbit di `TrustedPublisher`, pnputil
  memunculkan dialog. Sertifikatnya ditambahkan hanya selama pemasangan.
- Hanya hapus ID `ROOT\ANDROIDUSBDEVICECLASS\*` yang bermasalah; HP asli ber-ID `USB\`.
- Job `uji-adb` membuat perangkat palsu yang sama lalu menguji online dan offline.

## Watch Dogs 2 (`game/watch-dogs-2/`)

- Permintaan pemilik 2027-01-02: "Driver hanya Driver, game yaa game". Jangan campur: file, panduan,
  dan rilis game tidak boleh masuk ke `docs/`, `DriverSD.exe`, atau rilis driver. Rilisnya sendiri dari
  `.github/workflows/fix-wd2.yml`, tag `wd2-pre.<nomor run>`, judul "Fix WD 2", juga hanya pre-rilis.
  Halaman depan dibagi dua: SD dan WD 2.
- "Dengan catatan tidak bisa multiplayer" (pemilik): catatan itu harus tetap ada di panduan, catatan
  rilis, halaman depan, dan jendela file-nya.
- FC (kode keluar 3) direkam dengan ProcDump: `ACCESS_VIOLATION` di `atidxx64.dll` +0x3103b8 (driver
  31.0.21020.1014), di thread milik driver. DXVK 2.6.2 melewatinya. **Dikonfirmasi pemilik di
  perangkat**: lancar, juga dengan RTSS dan Steam Deck Tools menyala. Yang dites pemilik adalah
  langkah terpisahnya; `Fix-WD2.bat` menggabungkannya dan baru diuji di runner.
- **Jangan naikkan DXVK ke 3.x** (bermasalah dengan RDNA2 di Windows) atau 2.7 (butuh
  `VK_KHR_maintenance5`, belum dicek di driver ini).
- Jangan memakai berkas `WD2_GamerProfile.xml` utuh: isinya milik pengguna. Yang diubah hanya atributnya.
- Windows pemilik tidak punya layanan `WerSvc`, jadi crash program tidak tercatat di Event Viewer.
- Uji: `.github/uji/uji-wd2.ps1` (folder game tiruan, DXVK sungguhan diunduh).

## Status dan ringkasan (hasil audit pre.20)

- Setiap komponen dijalankan lewat `Langkah` dan berstatus `terpasang`, `perlu restart`,
  `belum terverifikasi`, `dilewati`, atau `gagal`. Jangan pernah melaporkan selesai untuk
  sesuatu yang dilewati atau tidak bisa dipastikan; pakai `Catat`.
- Kode keluar 1 kalau ada yang gagal, atau satu-satunya komponen yang diminta dilewati.
- `-Cek` hanya memeriksa (GPU, Wi-Fi, kartu SD, Steam Deck Tools); tidak boleh mengubah apa pun.
- Installer yang melewati batas 60 menit **tidak dimatikan** (bisa merusak pemasangan
  driver); langkah berikutnya ditahan lewat `$script:Macet`.
- Semua unduhan dicek SHA256-nya, termasuk driver Valve (`PastikanHash`). Kalau Valve
  mengganti file, perbarui `Hash` di `$Driver` dan paket di `driver/valve-lcd/` bersamaan.
- Restart: bawaannya tidak, dan tanpa `-Force`.
- Internet dicek per server dan hanya untuk paket yang tidak ada di folder offline.
- Adrenalin versi lain dicadangkan dari cache MSI Windows sebelum dilepas, dan dikembalikan
  kalau penggantinya gagal.
- Uji: `.github/uji/uji-fungsi.ps1` (keadaan simulasi, bisa dijalankan lokal dengan pwsh)
  dan `.github/uji/ganti-adrenalin.ps1` (Windows sungguhan).

## Audit Steam Deck Tools (ayufan 0.7.4)

- Semua rilis ayufan bertanda prerelease, jadi `releases/latest` tidak bisa
  dipakai untuk mencari versi terbaru (jalur cadangan memakai daftar rilis).
- Rilis resmi memasang dependensi lewat `winget` (bisa tidak ada atau berhenti
  di prompt persetujuan); build custom memakai `USE_REDIST`.
- Installer NSIS menyalakan keempat aplikasi di akhir; DriverSD tidak menunggu
  proses turunannya (batas 0 menit) agar tidak menggantung.
- Bug kipas 0 RPM saat sensor tidak valid: diperbaiki di patch 0001.
- Dilaporkan pemilik 2026-12-22: Charge Limit tertahan di 70% (patch 0003) dan pointer
  selalu turun di profil Desktop (patch 0004). **Keduanya dikonfirmasi beres di perangkat
  oleh pemilik pada 2026-12-22.** Kalau Charge Limit suatu saat menampilkan `?`, nomor
  board ada di log PowerControl.
- Dilaporkan pemilik 2026-12-24: baterai tertahan di 78% dengan Charge Limit 80%. Sesudah
  dipilih 100%, naik ke 91% dalam satu jam. Laporan `powercfg /batteryreport`: baterai turun
  dari 82%, dicolok di 78%, lalu diam hampir 4 jam. Jadi bukan berhenti 2% terlalu awal,
  melainkan chip tidak mulai mengisi di dekat batas (dari 60-63% pengisian mulai normal;
  ambang pastinya belum diketahui). Jangan menambah angka batas secara tetap: bisa
  melewati 80%. Patch 0007 menaikkannya sebentar lalu mengembalikannya (logika di
  `ChargeTopUp.cs`, diuji `.github/uji/batas-cas`). **Dikonfirmasi pemilik 2026-12-24 di
  perangkat**: batas 85%, baterai 85% ("sudah fix dan work"). Log-nya belum dilihat, jadi
  belum diketahui apakah batas sempat dinaikkan atau baterai mengisi normal.
- Kalau pointer turun lagi: cek dulu dengan Steam ditutup total (konfigurasi
  Desktop milik Steam juga menggerakkan pointer), baru kemungkinan lain.
- Driver kernel `inpoutx64` didaftarkan DLL-nya sebagai `SERVICE_AUTO_START` dan tidak pernah
  dihapus, jadi menyala lagi setiap boot. Power Control memuatnya setiap dibuka
  (`VangoghGPU.Detect`). Jangan menulis "fitur kernel tidak aktif secara bawaan"; cara
  mematikannya ada di `docs/steam-deck-tools.md` (belum diuji di perangkat).
- Dilaporkan pemilik 2026-12-26: di Coral Island tulisan A/B/X/Y berkedip padahal profil Desktop.
  Log SteamController hanya berisi `Connected X360 Controller`, tanpa `Disconnected`: artinya
  `KeepX360AlwaysConnected` menyala (bawaannya mati). Laporan terakhir gamepad tidak pernah
  dilepas saat pindah profil; diperbaiki di patch 0008 (uji: `.github/uji/gamepad-lepas`).
  Dugaan kuat penyebab kedipannya, belum dikonfirmasi di perangkat.
  Foto Settings pemilik: `KeepX360AlwaysConnected` dan `DetectRTSSForeground` memang `True`.
- Permintaan pemilik 2026-12-26: "Harusnya yg menang driver atau alat settingnya". Pilihan
  pengguna harus menang atas deteksi otomatis: patch 0009 (`StayOnDesktop`, `AutoSwitchProfile`;
  uji: `.github/uji/pilihan-profil`). Setiap jalur baru yang mengganti profil atas kemauan
  pengguna harus memanggil `UserPicked()`. Belum diuji di perangkat.
- Log pemilik 2026-12-24 s.d. 27 (`ChargeLimit: ...`): patch 0007 bekerja di perangkat. Pada 24/12
  dan 25/12 batas dinaikkan bertahap, baterai mulai mengisi, lalu batas kembali ke 85%. Pada 26/12
  (batas 90%) sampai 100% pun tidak mengisi, lalu batas dikembalikan dengan benar.
- 2026-12-27: sesudah game ditutup, TDP benar-benar diset 3W (`Reset: TDP = 3W`, `param=BB8`).
  Bug asli ayufan, diperbaiki di patch 0010 (uji: `.github/uji/tdp-kembali`).
- Dilaporkan pemilik 2026-12-27: overlay FPS/baterai tidak muncul di Coral Island. RTSS berjalan dan
  mengenali gamenya (`New Process: ProjectCoral-Win64-Shipping` berasal dari RTSS), overlay-nya
  menyala. Patch 0011 menambah log `PerformanceOverlay_*.log` (`written`, `flags` bit 1 = OSD
  terlihat, `EnableOSD`). **Penyebabnya overlay Steam** (pembaruan 16 Desember, game D3D11):
  dibuktikan pemilik 2026-12-27, overlay muncul lagi sesudah overlay Steam dimatikan untuk game itu.
  `AturRtss` mematikan `[RendererDirect3D10]` di `ProfileTemplates\Global` RTSS (saran pembuat RTSS)
  supaya keduanya bisa menyala; ini **belum** dikonfirmasi di perangkat.
  RTSS tidak dibawa installer kita; hanya disesuaikan kalau sudah terpasang.
- Dilaporkan pemilik 2026-12-28 (pre.29): batas 90%, tertahan di 85%. Log: pancingan hanya dicoba pada
  89,7% (07.19-07.26), menyerah, lalu tidak pernah dicoba lagi sampai log berakhir (11.09) walau ada
  jeda antar-game. Level 85% sendiri tidak tercatat. Penyebabnya patch 0007 hanya mencoba sekali per
  colokan charger; diperbaiki di patch 0012 (uji: `batas-cas`).
- Aturan chip LCD menurut semua log 24-28/12: pengisian mulai hanya kalau baterai (dibulatkan) lebih
  dari 10% di bawah batas. Akibatnya di atas 89,5% pengisian tidak bisa dipancing, juga dengan batas 100%.
- Patch 0010 bekerja di perangkat: 28/12 `Reset: TDP = 15W` sesudah game ditutup.
- 2026-12-28, pre.31 di perangkat: 84% naik ke 90% (12.07-12.36), lalu batas kembali ke 90% ("berhasil").
  Itu sesudah aplikasi dibuka baru; percobaan ulang karena baterai turun 3% belum terlihat di log.
  Pemilik mengira di layar utama tidak mengisi: pancingan baru ditulis 5 menit 40 detik sesudah aplikasi
  dibuka (kemungkinan hitungan 3 menit diulang karena batas dipilih lagi), 2 menit sebelum game dibuka.
  Lajunya menunjukkan pengisian mulai sebelum game. Patch 0013 memendekkan tunggunya menjadi 1 menit.
- Permintaan pemilik 2026-12-28: `Bypass` di menu Charge Limit, di bawah 100% (patch 0014, logika di
  `ChargeBypass.cs`, uji: `batas-cas`). Batas chip disamakan dengan persen baterai; bukan mode idle
  chip, jadi jangan menjanjikan baterai sama sekali tidak terpakai. **Dikonfirmasi pemilik di perangkat**
  (pre.33: "Bypass dan limit ngecas sudah aman").
