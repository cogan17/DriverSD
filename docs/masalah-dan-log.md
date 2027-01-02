# Masalah dan log

[← Halaman depan](../README.md) · [English](masalah-dan-log.en.md)

Kasus lain beserta langkahnya, termasuk ADB dan tanda seru di Device Manager, ada di
[Panduan lengkap](pasang.md#masalah-yang-pernah-terjadi-dan-solusinya).

| Masalah | Coba ini |
|---------|----------|
| Ada langkah yang gagal | Jalankan ulang DriverSD. File yang sudah lengkap tidak diunduh lagi |
| GPU bermasalah (kode 43) tepat setelah pemasangan | Restart |
| Kartu SD tidak terbaca | Kartu yang diformat SteamOS (ext4) memang tidak bisa dibaca Windows |
| Charge Limit menampilkan `?` sesudah dipilih | Kirim log Steam Deck Tools |
| Pointer jalan sendiri di profil Desktop | Tutup Steam sepenuhnya. Kalau masih, naikkan `DesktopJoystickDeadzone` di Settings Steam Controller |
| Watch Dogs 2 menutup sendiri (FC) | [Perbaikan Watch Dogs 2](watch-dogs-2.md), khusus offline |

## Lokasi log

- DriverSD: `C:\ProgramData\DriverSD\DriverSD.log`
- Steam Deck Tools: `Documents\SteamDeckTools\Logs`

Kalau semua langkah berhasil, file unduhan dihapus otomatis dan hanya log yang
disimpan. Lapor masalah lewat [Issues](https://github.com/cogan17/DriverSD/issues)
dengan melampirkan log itu.
