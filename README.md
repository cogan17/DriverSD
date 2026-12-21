# DriverSD

Installer **sekali klik** untuk semua driver Windows di **Steam Deck LCD**.

## Cara pakai

1. Unduh repo ini (tombol **Code → Download ZIP**) lalu ekstrak.
2. Klik dua kali **`Install-SD.bat`** dan setujui permintaan Administrator.
3. Jawab dua pertanyaan (pasang Steam Deck Tools? restart?), selesai.

Perlu internet. Karena driver Wi-Fi belum ada, pakai USB-C hub dengan port
Ethernet, atau USB tethering dari HP.

Installer APU dan pembaca kartu SD membuka jendela sendiri: klik saja
Next/Install sampai selesai. Selain itu semua berjalan otomatis.

## Yang dipasang

Semua driver diunduh langsung dari server resmi Valve
([halaman Valve](https://help.steampowered.com/id/faqs/view/6121-ECCD-D643-BAA8)),
dengan urutan sesuai saran Valve:

| # | Driver | File |
|---|--------|------|
| 1 | APU (grafis) | `Aerith_Sephiroth_Windows_Driver_2309131113.zip` → `setup.exe` |
| 2 | Wi-Fi | `RTLWlanE_WindowsDriver_2024.0.10.137_...zip` → `Setup.exe /s` |
| 3 | Bluetooth | `RTBlueR_FilterDriver_1041.3005_...zip` → `InstallDriver.cmd` |
| 4 | Pembaca kartu SD | `BayHub_SD_STOR_installV3.4.01.89_...zip` → `setup.exe` |
| 5 | Audio 1/2 | `cs35l41-V1.2.1.0.zip` → `cs35l41.inf` |
| 6 | Audio 2/2 | `NAU88L21_x64_1.0.6.0_WHQL...zip` → `NAU88L21.inf` |

Opsional: **[Steam Deck Tools](https://steam-deck-tools.ayufan.dev/)** (versi
terbaru dari GitHub): kontrol kipas, TDP/refresh rate, overlay FPS, dan tombol
Steam Deck sebagai controller Xbox. Catatan: tool ini memakai akses memori
kernel, jadi bisa dianggap ancaman oleh antivirus atau anti-cheat game online.

## Opsi lanjutan

```bat
Install-SD.bat -TanpaTools      :: lewati Steam Deck Tools
Install-SD.bat -DenganTools     :: pasang Steam Deck Tools tanpa bertanya
Install-SD.bat -TanpaRestart    :: jangan tawarkan restart
```

File unduhan disimpan di `%TEMP%\DriverSD` (beserta log `DriverSD.log`).
Kalau dijalankan ulang, file yang sudah lengkap tidak diunduh lagi.

## Catatan

- Hanya untuk Steam Deck **LCD**. Script memeriksa model perangkat dan memberi
  peringatan kalau mendeteksi OLED atau perangkat lain.
- Valve menyediakan driver ini apa adanya, tanpa dukungan resmi untuk Windows.
