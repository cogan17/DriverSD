# Driver dan Adrenalin

[← Halaman depan](../README.md) · [English](driver.en.md)

## Yang dipasang

Semua driver diunduh langsung dari server resmi Valve
([halaman Valve](https://help.steampowered.com/id/faqs/view/6121-ECCD-D643-BAA8)),
dengan urutan sesuai saran Valve:

| # | Driver | Paket | Cara pasang DriverSD |
|---|--------|-------|----------------------|
| 1 | APU (grafis) | `Aerith_Sephiroth_Windows_Driver_2309131113.zip` | `Setup.exe -INSTALL` (senyap); dilewati kalau versinya sudah sama dan GPU normal |
| 2 | Wi-Fi | `RTLWlanE_WindowsDriver_2024.0.10.137_...zip` | InstallShield senyap, cadangan `pnputil` |
| 3 | Bluetooth | `RTBlueR_FilterDriver_1041.3005_...zip` | prosedur Realtek yang diperbaiki + `pnputil` |
| 4 | Pembaca kartu SD | `BayHub_SD_STOR_installV3.4.01.89_...zip` | InstallShield senyap, cadangan `pnputil` lalu MSI (senyap), hasilnya dicek |
| 5 | Audio 1/2 | `cs35l41-V1.2.1.0.zip` | `pnputil` |
| 6 | Audio 2/2 | `NAU88L21_x64_1.0.6.0_WHQL...zip` | `pnputil` |

File driver tetap asli dari Valve dan bertanda tangan digital, dan SHA256-nya
dicek sebelum dipasang. Yang dibuat
custom hanya cara memasangnya. Salinan paket aslinya ada di
[driver/](../driver/README.md).

Valve menyediakan driver ini apa adanya, tanpa dukungan resmi untuk Windows.

## Driver USB Android (ADB)

DriverSD memasang driver USB resmi Google (r13), diunduh langsung dari Google
dengan SHA256 dan tanda tangan digital yang dicek. Program `adb.exe` tidak ikut.

Installer ADB lama sering membuat perangkat Android palsu yang selalu bertanda
seru (kode 10) di Device Manager, walau tidak ada HP yang tersambung. Memperbarui
driver tidak bisa memperbaikinya, jadi DriverSD menghapusnya. HP asli tidak
tersentuh. Tidak perlu? Pakai opsi `-TanpaAdb`.

## AMD Software Adrenalin

Paket driver Valve tidak berisi aplikasi Adrenalin, dan installer lengkap dari
AMD menolak GPU Steam Deck. DriverSD mengunduh paket resmi AMD **23.9.1**
langsung dari server AMD (checksum SHA256 dicek), lalu memasang **aplikasinya
saja**. Driver Valve tidak diganti.

- Dipakai 23.9.1, bukan versi terbaru, karena itu yang sepasang dengan driver
  LCD Valve. Versi lain bisa menolak jalan dengan pesan versi tidak cocok.
- **Jangan memperbarui driver lewat Adrenalin.** Driver umum AMD tidak mendukung
  GPU Steam Deck. DriverSD mematikan pembaruan otomatisnya.
- Buka dari Start Menu setelah restart: "AMD Software Adrenalin Edition" (atau
  "AMD Settings", pintasan bawaan AMD ke aplikasi yang sama).
- Fitur rekam/streaming tidak ikut dipasang (AMD hanya mengizinkannya lewat
  installer lengkap). Fitur lain tergantung dukungan driver Valve.
- Atur TDP dan kipas dari satu tempat saja: Steam Deck Tools.

Adrenalin tidak muncul di daftar aplikasi Windows. Untuk mencopotnya, jalankan
di Command Prompt (Administrator):

```bat
msiexec /x {B6B275B8-B10E-45B7-ACD1-203BAEEF7364}
```
