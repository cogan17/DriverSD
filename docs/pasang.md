# Panduan lengkap

[← Halaman depan](../README.md) · [English](pasang.en.md)

**Isi:** [Sebelum mulai](#sebelum-mulai) · [Langkah](#langkah) ·
[Tanpa internet](#tanpa-internet) · [Cek versi](#cek-versi) ·
[Sesudah restart](#sesudah-restart) ·
[Masalah dan solusinya](#masalah-yang-pernah-terjadi-dan-solusinya) ·
[Opsi lanjutan](#opsi-lanjutan)

## Sebelum mulai

- Hanya untuk Steam Deck **LCD**. DriverSD memberi peringatan kalau mendeteksi
  OLED atau perangkat lain.
- Perlu internet. Karena driver Wi-Fi belum ada, pakai USB-C hub dengan port
  Ethernet, atau USB tethering dari HP. Tidak ada internet? Lihat
  [Tanpa internet](#tanpa-internet).
- Ruang kosong sekitar 6 GB, unduhan sekitar 1,5 GB (tanpa Adrenalin: 4 GB dan
  800 MB).

## Langkah

1. Unduh **`DriverSD.exe`** dari [halaman unduh](unduh.md).
2. Klik dua kali dan setujui permintaan Administrator (UAC).
3. Tunggu sampai selesai dan baca ringkasannya.
4. Simpan pekerjaan lain, ketik `y`, lalu Enter untuk restart. Enter saja berarti
   tidak restart.

Arti status di ringkasan:

| Status | Artinya |
|---|---|
| `terpasang` | Beres |
| `perlu restart` | Terpasang, aktif sesudah restart |
| `belum terverifikasi` | Tidak ada kegagalan, tapi hasilnya tidak bisa dipastikan. Cek lagi sesudah restart |
| `dilewati` | Tidak dipasang; alasannya tertulis di sebelahnya |
| `gagal` | Jalankan ulang DriverSD |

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

## Sesudah restart

Cara cepat (hanya memeriksa, tidak memasang atau mengubah apa pun):

1. Di File Explorer, buka folder tempat `DriverSD.exe` disimpan, biasanya **Downloads**.
2. Klik bagian kosong di kotak alamat di atas, ketik `cmd`, lalu tekan Enter. Jendela
   hitam (Command Prompt) terbuka.
3. Ketik perintah ini, tekan Enter, lalu setujui UAC:

```bat
DriverSD.exe -Cek
```

Hasilnya muncul di jendela baru. Kalau nama filenya berbeda, misalnya
`DriverSD (1).exe`, tulis dengan tanda kutip: `"DriverSD (1).exe" -Cek`.

Atau periksa satu per satu:

- **GPU:** di Device Manager → Display adapters tertulis `AMD Custom GPU 0405` tanpa
  tanda seru.
- **Adrenalin:** buka "AMD Software Adrenalin Edition" dari Start Menu.
- **Kartu SD:** muncul di File Explorer.
- **Steam Deck Tools:** ikonnya ada di dekat jam. Batas cas dipilih di Power Control →
  Charge Limit (50% sampai 100%, atau Bypass).

## Masalah yang pernah terjadi dan solusinya

Semua kasus ini pernah terjadi di Steam Deck LCD sungguhan. Pastikan dulu memakai
[versi terbaru](unduh.md).

### Driver dan aplikasi

| Yang terlihat | Penyebab dan solusi |
|---|---|
| GPU bertanda seru, **kode 43**, tepat sesudah pemasangan | Normal. Restart, lalu cek lagi |
| Log menulis `ResultCode: -3` di pembaca kartu SD | Drivernya sudah pernah dipasang. DriverSD otomatis memakai cara lain; lihat status "Pembaca kartu SD" di ringkasan |
| Kartu SD tidak terbaca | Kartu berformat SteamOS (ext4) memang tidak bisa dibaca Windows. Kalau bukan itu, jalankan ulang DriverSD versi terbaru |
| Charge Limit selalu kembali ke 70% | Sudah diperbaiki. Jalankan `DriverSD-Tools.exe` terbaru |
| Charger terus dicolok, baterai turun saat bermain lalu tertahan di bawah batas | Diperbaiki sesudah pre.30. Pasang `DriverSD-Tools.exe` terbaru; pengisian dimulai lagi sekitar satu menit sesudah game ditutup. Untuk versi lama: cabut charger, tunggu setengah menit, lalu colok lagi |
| Charger dicolok tapi baterai tidak naik | Cek Charge Limit. Kalau charger dicolok saat baterai sudah dekat batasnya, misalnya 78% pada batas 80%, chip baterai tidak mulai mengisi. Diperbaiki sesudah pre.24: pasang `DriverSD-Tools.exe` terbaru, pilih batasnya sekali lagi, lalu tunggu satu sampai beberapa menit |
| Pointer turun sendiri di profil Desktop | Sudah diperbaiki. Jalankan `DriverSD-Tools.exe` terbaru. Kalau masih, tutup Steam sepenuhnya, lalu naikkan `DesktopJoystickDeadzone` di Settings Steam Controller |
| Tulisan tombol A/B/X/Y di game berkedip padahal profilnya Desktop | Di Settings Steam Controller, ubah `KeepX360AlwaysConnected` menjadi `False`, lalu buka ulang gamenya. Tombol yang tersangkut diperbaiki sesudah pre.25 |
| Profil Desktop pindah sendiri ke X360 saat game dibuka | Pasang `DriverSD-Tools.exe` terbaru (sesudah pre.26), lalu di Settings Steam Controller ubah `AutoSwitchProfile` menjadi `False` |
| Windows sangat lambat sesudah menutup game | TDP jatuh ke 3W. Pilih Power Control → TDP → 15W. Diperbaiki sesudah pre.27 |
| FPS dan baterai tidak muncul di game | Sejak pembaruan Steam 16 Desember 2026, overlay Steam bentrok dengan RivaTuner Statistics Server (RTSS) di game DirectX 11. Jalankan `DriverSD-Tools.exe` terbaru lalu restart; RTSS disesuaikan otomatis. Kalau masih, buka RTSS dan pastikan **Show On-Screen Display** ON dan **Stealth mode** OFF, atau matikan overlay Steam untuk game itu (**Properties** → **General**) |
| Log Steam Controller berukuran beberapa MB | Sudah diperbaiki. Log lama di `Documents\SteamDeckTools\Logs` aman dihapus |

### "Android Phone" bertanda seru

Kalau tanda serunya tetap ada walau tidak ada HP yang dicolok, itu perangkat **palsu**
sisa installer ADB lama. Memperbarui driver tidak akan memperbaikinya; harus dihapus.
`DriverSD.exe` melakukannya otomatis. Untuk bagian ini saja, buka Command Prompt
([caranya](#sesudah-restart)), lalu jalankan:

```bat
DriverSD.exe -HanyaAdb
```

Kalau masih ada, klik kanan tombol Start → **Terminal (Admin)**, lalu jalankan di
PowerShell:

```powershell
Get-PnpDevice | Where-Object InstanceId -like 'ROOT\ANDROIDUSBDEVICECLASS\*' | ForEach-Object { $_.InstanceId; pnputil /remove-device $_.InstanceId }
```

HP asli tidak tersentuh, karena ID-nya diawali `USB\`.

### "Android Phone" abu-abu atau tidak terlihat

Ini normal. Device Manager hanya menampilkan perangkat yang sedang tersambung. Entri
abu-abu adalah catatan HP yang pernah dicolok, dan hanya terlihat kalau **View → Show
hidden devices** dicentang. Hilangkan centangnya supaya bersih.

HP yang memakai driver bawaan Windows muncul di tempat lain. Contohnya, Xiaomi 14T Pro
ada di **Universal Serial Bus devices**, bukan di "Android Phone".

### Cek apakah HP terdeteksi ADB

`adb.exe` tidak ikut dipasang. Unduh
[SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools) dari
Google, ekstrak, lalu jalankan di foldernya:

```bat
adb devices
```

| Hasil | Artinya |
|---|---|
| `device` | Berhasil, HP siap dipakai |
| `unauthorized` | Buka kunci layar HP, lalu ketuk **Izinkan** |
| Daftar kosong | HP belum terdeteksi, ikuti langkah di bawah |

Kalau daftarnya kosong:

1. Pakai kabel **data**, bukan kabel khusus cas. Coba juga port lain.
2. Di HP, ketuk **Nomor build** 7 kali (Xiaomi: **Versi OS**) di Tentang ponsel, lalu
   nyalakan **USB debugging** di Opsi pengembang.
3. Ubah mode USB di HP ke **Transfer file**, lalu ketuk **Izinkan**.
4. Jalankan `adb kill-server`, lalu `adb devices` lagi.

### Tanda seru yang boleh diabaikan

`ACPI\VLV0100` dan `ACPI\PRP0001` (kode 28) tidak punya driver di paket LCD Valve.
Perangkat dari aplikasi lain, misalnya Skizze Pen, juga bukan bagian DriverSD.

Masih bermasalah? Lihat [Masalah dan log](masalah-dan-log.md).

## Opsi lanjutan

Dari Command Prompt, [caranya di sini](#sesudah-restart) (EXE dan BAT menerima opsi yang sama):

```bat
DriverSD.exe -TanpaTools        :: tanpa Steam Deck Tools
DriverSD.exe -TanpaAdrenalin    :: tanpa AMD Software Adrenalin
DriverSD.exe -TanpaAdb          :: tanpa driver USB Android (ADB)
DriverSD.exe -HanyaAdb          :: driver USB Android (ADB) saja
DriverSD.exe -Cek               :: periksa hasil pemasangan saja
DriverSD.exe -TanpaRestart      :: jangan tawarkan restart
```
