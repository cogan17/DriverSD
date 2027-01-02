# Watch Dogs 2 di Steam Deck LCD

[← Halaman depan](../README.md) · [English](watch-dogs-2.en.md)

> [!IMPORTANT]
> **Hanya untuk main sendiri (offline). Tidak bisa multiplayer.** Perbaikan ini mematikan Easy
> Anti-Cheat untuk game ini. Jangan mencoba masuk mode online selama perbaikan terpasang.

Untuk Watch Dogs 2 versi **Steam** yang menutup sendiri (FC) beberapa detik sesudah dibuka.
Dites di Steam Deck LCD dengan driver Valve: tidak FC lagi dan lancar, juga dengan RTSS dan
Steam Deck Tools menyala.

## Yang perlu diunduh

| File | Perlu? | Untuk apa |
|------|--------|-----------|
| [**DriverSD-WatchDogs2.bat**](unduh.md) | **Wajib** | Perbaikannya. Bagian lain yang dibutuhkan diunduh sendiri |
| DXVK 2.6.2 (10 MB) | Otomatis | Diunduh dari [GitHub resminya](https://github.com/doitsujin/dxvk/releases/tag/v2.6.2) dan dicek SHA256-nya |
| [Fusion Fix](https://fusionfix.io/games/watchdogs2) | Opsional | Melewati logo pembuka. Terpasang di perangkat uji, tapi bukan yang menghilangkan FC |
| [DriverSD](unduh.md) | Kalau belum | Driver grafis Steam Deck LCD harus sudah terpasang |

## Langkah

1. Buka Watch Dogs 2 sekali supaya file pengaturannya terbentuk, lalu tutup. Tidak apa-apa kalau FC.
2. Di Steam, klik kanan **Watch_Dogs 2** → **Properties** → **General**. Isi **Launch Options** dengan:

   ```
   -eac_launcher
   ```

   Di halaman yang sama, matikan **Steam Overlay**.
3. Di Ubisoft Connect, buka **Settings** dan matikan overlay dalam game.
4. Klik dua kali `DriverSD-WatchDogs2.bat`, pilih **Yes**, dan tunggu sampai **SELESAI**. Butuh internet.
5. Buka gamenya. **Pertama kali, layar bisa hitam agak lama** selama pointer masih bisa digerakkan. Tunggu saja.
6. Di pengaturan grafis game, atur **FPS Limit** ke **30** dan biarkan mode layar **Borderless**.

Awalnya game bisa tersendat di tempat baru karena efek grafisnya sedang disiapkan.

## Yang diubah

| Bagian | Perubahan |
|--------|-----------|
| Folder `bin` game | Ditambah `d3d11.dll` dan `dxgi.dll` dari DXVK. Hanya dipakai game ini |
| `DbgHelp.dll` di folder itu | Diganti nama menjadi `DbgHelp.dll_`, supaya game memakai versi Windows yang lebih baru |
| `WD2_GamerProfile.xml` | Borderless, V-Sync mati, `DeferredFxQuality="pc"`, kualitas Custom (sebagian besar medium), Depth of Field dan Motion Blur mati |

Driver dan Windows tidak diubah. Pengaturan asli dicadangkan di sebelahnya dengan nama
`WD2_GamerProfile.sebelum-driversd.xml`.

## Kenapa game-nya FC

Rekaman saat FC menunjukkan crash terjadi di dalam driver AMD untuk DirectX 11 (`atidxx64.dll`),
bukan di anti-cheat atau overlay. DXVK menjalankan gamenya lewat Vulkan, jadi bagian driver itu
tidak dipakai lagi.

## Kalau ada masalah

| Masalah | Coba ini |
|---------|----------|
| FC lagi sesudah update atau **Verify integrity** di Steam | Buka `DriverSD-WatchDogs2.bat` lagi, lalu tekan ENTER |
| FC lagi sesudah mode layar diganti ke Fullscreen | Sama seperti di atas |
| Patah-patah sesudah memilih preset seperti High atau Ultra | Sama seperti di atas |
| Layar hitam lebih dari 10 menit | Tutup game, matikan RTSS dan overlay lain, lalu coba lagi |
| Macet di logo, dan ada `mfplat.dll` atau `mfreadwrite.dll` di folder `bin` | Di perangkat uji, dua file itu versi lama dan dinonaktifkan dengan menambah `_` di akhir namanya. Belum pasti berpengaruh |

## Melepas

Buka `DriverSD-WatchDogs2.bat` lagi, ketik **L**, lalu ENTER. Pengaturan game kembali seperti sebelum
perbaikan dipasang. Kalau ingin main online lagi, hapus juga `-eac_launcher` di Steam dan lepas Fusion Fix.
