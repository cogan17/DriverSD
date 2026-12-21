# DriverSD - installer driver Windows sekali klik untuk Steam Deck LCD
# Sumber driver: https://help.steampowered.com/id/faqs/view/6121-ECCD-D643-BAA8
# Steam Deck Tools: https://steam-deck-tools.ayufan.dev/
#Requires -Version 5.1

param(
    [switch]$TanpaTools,   # driver saja, tanpa Steam Deck Tools
    [switch]$HanyaTools,   # Steam Deck Tools saja, tanpa driver
    [switch]$TanpaRestart  # jangan tawarkan restart di akhir
)

$ErrorActionPreference = 'Stop'
$ProgressPreference    = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$Base = 'https://steamdeck-packages.steamos.cloud/misc/windows/drivers'

# Folder kerja tanpa spasi: InstallDriver.cmd (Bluetooth) dari Realtek memanggil
# script.ps1 lewat path tanpa tanda kutip, jadi gagal kalau path-nya berspasi
# (misalnya nama pengguna Windows berspasi). Path pendek juga menghindari batas
# 260 karakter saat mengekstrak driver APU.
$Kerja = Join-Path $env:ProgramData 'DriverSD'
if ($Kerja -match ' ') { $Kerja = Join-Path $env:SystemDrive 'DriverSD' }
$Log = Join-Path $Kerja 'DriverSD.log'

# Urutan mengikuti saran Valve: APU dulu (diperlukan juga untuk audio).
# File driver tetap asli dari Valve (bertanda tangan digital, tidak diubah).
# Yang dibuat custom adalah cara memasangnya, untuk menutup celah di installer
# bawaan paket (lihat README, tabel "Yang dipasang"):
#   amd   : Setup.exe AMD dengan -INSTALL (senyap); kalau gagal, versi biasa.
#   is    : InstallShield senyap memakai setup.iss bawaan paket, hasilnya dibaca
#           dari ResultCode; kalau gagal, cadangan (INF atau installer biasa).
#   rtkbt : prosedur script.ps1 Realtek, ditulis ulang dengan pengecekan error.
#   inf   : pnputil /add-driver /install.
$Driver = @(
    @{ Nama = 'APU (grafis)';     Zip = 'Aerith_Sephiroth_Windows_Driver_2309131113.zip';                Jenis = 'amd';   File = 'Setup.exe' }
    @{ Nama = 'Wi-Fi';            Zip = 'RTLWlanE_WindowsDriver_2024.0.10.137_Drv_3.00.0039_Win11.L.zip'; Jenis = 'is';    File = 'Setup.exe';   Cadangan = @('netrtwlane.inf') }
    @{ Nama = 'Bluetooth';        Zip = 'RTBlueR_FilterDriver_1041.3005_1201.2021_new_L.zip';             Jenis = 'rtkbt'; File = 'Rtkfilter.inf' }
    @{ Nama = 'Pembaca kartu SD'; Zip = 'BayHub_SD_STOR_installV3.4.01.89_W10W11_logoed_20220228.zip';    Jenis = 'is';    File = 'setup.iss';   Cadangan = @('bhtsddr.inf', '*.msi'); Cek = 'sd' }
    @{ Nama = 'Audio 1/2';        Zip = 'cs35l41-V1.2.1.0.zip';                                          Jenis = 'inf';   File = 'cs35l41.inf' }
    @{ Nama = 'Audio 2/2';        Zip = 'NAU88L21_x64_1.0.6.0_WHQL%20-%20DUA_BIQ_WHQL.zip';              Jenis = 'inf';   File = 'NAU88L21.inf' }
)

# Kode keluar yang berarti berhasil: 0 = sukses, 3010/1641 = sukses, perlu restart.
$KodeSukses = @(0, 1641, 3010)

function Tulis([string]$teks, [string]$warna = 'Gray') {
    Write-Host $teks -ForegroundColor $warna
    try { Add-Content -LiteralPath $Log -Value ('[{0:HH:mm:ss}] {1}' -f (Get-Date), $teks) } catch { }
}

function UkuranServer([string]$url) {
    try {
        $r = Invoke-WebRequest -Uri $url -Method Head -UseBasicParsing
        $n = [int64]0
        if ([int64]::TryParse([string]$r.Headers['Content-Length'], [ref]$n)) { return $n }
    } catch { }
    return [int64]0
}

function Unduh([string]$url, [string]$tujuan) {
    $ukuran = UkuranServer $url
    if (Test-Path -LiteralPath $tujuan) {
        if ($ukuran -gt 0 -and (Get-Item -LiteralPath $tujuan).Length -eq $ukuran) {
            Tulis '   sudah ada, lewati unduhan'
            return
        }
        Remove-Item -LiteralPath $tujuan -Force
    }
    $sementara = "$tujuan.part"
    if (Test-Path -LiteralPath $sementara) { Remove-Item -LiteralPath $sementara -Force }
    try {
        Start-BitsTransfer -Source $url -Destination $sementara -DisplayName 'DriverSD' -Description (Split-Path $tujuan -Leaf)
    } catch {
        Tulis '   BITS gagal, pakai Invoke-WebRequest...' 'DarkYellow'
        if (Test-Path -LiteralPath $sementara) { Remove-Item -LiteralPath $sementara -Force }
        Invoke-WebRequest -Uri $url -OutFile $sementara -UseBasicParsing
    }
    $didapat = (Get-Item -LiteralPath $sementara).Length
    if ($didapat -le 0 -or ($ukuran -gt 0 -and $didapat -ne $ukuran)) {
        Remove-Item -LiteralPath $sementara -Force
        throw "Unduhan tidak lengkap ($didapat dari $ukuran byte). Periksa koneksi lalu coba lagi."
    }
    Move-Item -LiteralPath $sementara -Destination $tujuan -Force
}

function Ekstrak([string]$zip, [string]$folder) {
    if (Test-Path -LiteralPath $folder) { Remove-Item -LiteralPath $folder -Recurse -Force }
    try {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, $folder)
    } catch {
        # ZIP rusak: hapus supaya diunduh ulang di percobaan berikutnya.
        Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue
        throw "Gagal mengekstrak $(Split-Path $zip -Leaf): $($_.Exception.Message)"
    }
}

# Cari file dengan nama (boleh pola seperti *.msi, tanpa beda huruf besar/kecil); ambil yang paling dangkal.
function Cari([string]$folder, [string]$nama) {
    Get-ChildItem -LiteralPath $folder -Recurse -File |
        Where-Object { $_.Name -like $nama } |
        Sort-Object { ($_.FullName -split '[\\/]').Count }, FullName |
        Select-Object -First 1
}

# PID semua proses turunan (anak, cucu, ...) dari $akar yang dibuat setelah $sejak
# dan masih berjalan (Win32_Process hanya berisi proses yang hidup).
function Turunan([int]$akar, [datetime]$sejak) {
    $semua = @(Get-CimInstance Win32_Process | Where-Object { $_.CreationDate -ge $sejak })
    $hasil = @(); $antre = @($akar)
    while ($antre.Count -gt 0) {
        $anak  = @($semua | Where-Object { $antre -contains [int]$_.ParentProcessId -and $hasil -notcontains [int]$_.ProcessId } |
                   ForEach-Object { [int]$_.ProcessId })
        $hasil += $anak
        $antre = $anak
    }
    return $hasil
}

# Jalankan program dan tunggu sampai selesai, lalu kembalikan kode keluarnya.
# Proses turunan (installer di dalam installer) juga ditunggu, paling lama $menit
# menit, supaya tidak menggantung kalau installer membuka aplikasi yang terus berjalan.
function Jalankan([string]$file, [string]$argumen, [string]$folder, [int]$menit = 30) {
    $sejak = (Get-Date).AddSeconds(-2)
    $opsi = @{ FilePath = $file; WorkingDirectory = $folder; PassThru = $true }
    if ($argumen) { $opsi.ArgumentList = $argumen }
    $p = Start-Process @opsi
    $null = $p.Handle   # simpan handle agar ExitCode bisa dibaca setelah proses selesai
    $p.WaitForExit()
    $kode = $p.ExitCode

    $batas = (Get-Date).AddMinutes($menit)
    $pesan = $false
    while ((Get-Date) -lt $batas) {
        $sisa = @(Turunan $p.Id $sejak)
        if ($sisa.Count -eq 0) { break }
        if (-not $pesan) { Tulis '   menunggu proses installer lanjutan selesai...'; $pesan = $true }
        Start-Sleep -Seconds 2
    }
    return $kode
}

function CekKode($kode, [string]$program) {
    Tulis "   kode keluar: $kode"
    if ($null -eq $kode) { return }
    if ($KodeSukses -notcontains [int]$kode) { throw "$program selesai dengan kode $kode (dibatalkan atau gagal)." }
    if ([int]$kode -ne 0) { $script:PerluRestart = $true }
}

function Pasang($d, [int]$nomor) {
    $nama   = [Uri]::UnescapeDataString($d.Zip)
    $zip    = Join-Path $Kerja $nama
    $folder = Join-Path $Kerja "x$nomor"

    Tulis '   mengunduh...'
    Unduh "$Base/$($d.Zip)" $zip

    Tulis '   mengekstrak...'
    Ekstrak $zip $folder

    $f = Cari $folder $d.File
    if (-not $f) { throw "File $($d.File) tidak ditemukan di dalam $nama" }

    switch ($d.Jenis) {
        'amd'   { PasangAmd $f }
        'is'    { PasangIS $f $folder $d.Cadangan $nomor $d.Cek }
        'rtkbt' { PasangRtkBt $f }
        'inf'   { PasangInf $f.FullName }
    }
}

# pnputil /add-driver /install dengan pengecekan kode keluar.
function PasangInf([string]$inf) {
    Tulis "   memasang $(Split-Path $inf -Leaf) (pnputil)..."
    # Windows PowerShell 5.1 mengubah stderr program native menjadi error;
    # dengan 'Stop' itu akan menghentikan script, jadi dilonggarkan di sini saja.
    $ErrorActionPreference = 'Continue'
    $out = & "$env:SystemRoot\System32\pnputil.exe" /add-driver $inf /install 2>&1
    $kode = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    $out | ForEach-Object { try { Add-Content -LiteralPath $Log -Value "      $_" } catch { } }
    Tulis "   kode keluar pnputil: $kode"
    # 259 = driver sudah ditambahkan, tapi tidak ada perangkat yang perlu diperbarui
    # (biasanya karena versi yang sama sudah terpasang).
    if ($kode -eq 259) { Tulis '   driver sudah ada / sudah terbaru' }
    elseif ($KodeSukses -notcontains $kode) { throw "pnputil gagal memasang $(Split-Path $inf -Leaf) (kode $kode)." }
    elseif ($kode -ne 0) { $script:PerluRestart = $true }
}

# APU: installer AMD mendukung mode senyap -INSTALL. Kalau gagal (misalnya
# dibatalkan atau kode tidak dikenal), jalankan installer biasa sekali.
function PasangAmd($setup) {
    $logAmd = Join-Path $Kerja 'amd-install.log'
    Tulis "   memasang $($setup.Name) -INSTALL (senyap, bisa 5-15 menit, layar bisa berkedip)..."
    $kode = Jalankan $setup.FullName "-INSTALL -LOG `"$logAmd`"" $setup.DirectoryName
    Tulis "   kode keluar: $kode"
    if ($KodeSukses -contains $kode) {
        if ($kode -ne 0) { $script:PerluRestart = $true }
        # Kode 0 saja belum cukup: pastikan GPU benar-benar memakai driver AMD.
        if (CekGpu) { return }
        Tulis '   GPU belum memakai driver AMD walau installer selesai.' 'DarkYellow'
    }
    Tulis '   membuka installer AMD biasa (klik Install sampai selesai)...' 'DarkYellow'
    CekKode (Jalankan $setup.FullName '' $setup.DirectoryName) $setup.Name
    if (-not (CekGpu)) { throw 'GPU masih belum memakai driver AMD (lihat Device Manager, Display adapters).' }
}

# True kalau GPU Steam Deck LCD terdeteksi dengan driver AMD ("AMD Custom GPU 0405",
# nama yang juga dipakai Steam Deck Tools untuk Power Control).
function CekGpu {
    $ada = $false
    try {
        foreach ($g in @(Get-CimInstance Win32_VideoController)) {
            Tulis "   GPU: $($g.Name)  |  driver $($g.DriverVersion)"
            if ([string]$g.Name -like 'AMD Custom GPU 0405*') { $ada = $true }
        }
    } catch { Tulis "   tidak bisa membaca daftar GPU: $($_.Exception.Message)" 'DarkYellow'; return $true }
    return $ada
}

# Baca ResultCode dari log InstallShield (/f2). $null kalau tidak ada.
function HasilIS([string]$logIS) {
    if (-not (Test-Path -LiteralPath $logIS)) { return $null }
    $baris = Get-Content -LiteralPath $logIS | Where-Object { $_ -match '^\s*ResultCode\s*=\s*(-?\d+)' } | Select-Object -Last 1
    if ($baris -match '(-?\d+)\s*$') { return [int]$Matches[1] }
    return $null
}

# InstallShield senyap dengan setup.iss bawaan paket. Installer Realtek/BayHub
# tidak memberi kode keluar yang bisa dipercaya, jadi hasilnya dibaca dari log.
# Mode senyap gagal (ResultCode -3) kalau urutan dialog berbeda dari setup.iss,
# misalnya saat versi lama sudah terpasang; maka dipakai cara cadangan.
function PasangIS($f, [string]$folder, [string[]]$cadangan, [int]$nomor, [string]$cek) {
    if ($f.Name -ieq 'setup.iss') { $iss = $f; $setup = Join-Path $f.DirectoryName 'setup.exe' }
    else { $setup = $f.FullName; $iss = Get-Item -LiteralPath (Join-Path $f.DirectoryName 'setup.iss') -ErrorAction SilentlyContinue }
    $logIS = Join-Path $Kerja "is$nomor.log"
    if (Test-Path -LiteralPath $logIS) { Remove-Item -LiteralPath $logIS -Force }

    $hasil = $null
    if ($iss -and (Test-Path -LiteralPath $setup)) {
        Tulis "   memasang $(Split-Path $setup -Leaf) (senyap)..."
        $kode = Jalankan $setup "/s /f1`"$($iss.FullName)`" /f2`"$logIS`"" (Split-Path $setup -Parent)
        $hasil = HasilIS $logIS
        Tulis "   kode keluar: $kode, ResultCode: $hasil"
    }
    if ($hasil -eq 0 -and (Verifikasi $cek)) { return }

    # ResultCode -3 biasanya berarti produk sudah terpasang: installer masuk mode
    # perawatan (Modify/Repair/Remove) yang dialognya tidak ada di setup.iss.
    # Installer interaktif sengaja TIDAK dibuka, karena di mode itu klik Next bisa
    # meng-uninstall driver. Semua cara cadangan berjalan senyap.
    Tulis '   memakai cara cadangan (senyap)...' 'DarkYellow'
    $galat = 'driver belum aktif setelah semua cara dicoba'
    foreach ($nama in $cadangan) {
        $c = Cari $folder $nama
        if (-not $c) { $galat = "File cadangan $nama tidak ditemukan."; continue }
        try {
            if ($c.Extension -ieq '.inf') { PasangInf $c.FullName }
            elseif ($c.Extension -ieq '.msi') { PasangMsi $c.FullName $nomor }
            else { throw "Jenis cadangan tidak dikenal: $($c.Name)" }
            if (Verifikasi $cek) { return }
            $galat = "driver belum aktif setelah $($c.Name)"
        } catch {
            $galat = $_.Exception.Message
            Tulis "   cadangan $($c.Name) gagal: $galat" 'DarkYellow'
        }
    }
    throw $galat
}

# MSI senyap: perbaiki (repair) kalau produk sudah terpasang, pasang kalau belum.
function PasangMsi([string]$msi, [int]$nomor) {
    $msiexec = "$env:SystemRoot\System32\msiexec.exe"
    $logMsi = Join-Path $Kerja "msi$nomor.log"
    Tulis "   memperbaiki $(Split-Path $msi -Leaf) (msiexec /fa, senyap)..."
    $kode = Jalankan $msiexec "/fa `"$msi`" /qn /norestart /l*v `"$logMsi`"" $Kerja
    Tulis "   kode keluar: $kode"
    if ($kode -eq 1605) {   # produk belum terpasang
        Tulis "   memasang $(Split-Path $msi -Leaf) (msiexec /i, senyap)..."
        $kode = Jalankan $msiexec "/i `"$msi`" /qn /norestart /l*v `"$logMsi`"" $Kerja
        Tulis "   kode keluar: $kode"
    }
    if ($KodeSukses -notcontains $kode) { throw "msiexec gagal (kode $kode), lihat $logMsi" }
    if ($kode -ne 0) { $script:PerluRestart = $true }
}

# Pemeriksaan setelah pemasangan. '' = tidak ada pemeriksaan khusus.
function Verifikasi([string]$cek) {
    switch ($cek) {
        'sd'    { return (CekSd) }
        default { return $true }
    }
}

# Pembaca kartu SD Steam Deck LCD: pengendali PCI BayHub/O2Micro (VEN_1217).
# True kalau perangkatnya memakai driver BayHub (bhtsddr).
function CekSd {
    try {
        $dev = @(Get-CimInstance Win32_PnPSignedDriver | Where-Object { [string]$_.DeviceID -like 'PCI\VEN_1217*' })
        $ent = @(Get-CimInstance Win32_PnPEntity | Where-Object { [string]$_.PNPDeviceID -like 'PCI\VEN_1217*' })
    } catch { Tulis "   tidak bisa membaca perangkat SD: $($_.Exception.Message)" 'DarkYellow'; return $true }
    if ($ent.Count -eq 0) {
        Tulis '   pengendali kartu SD (PCI VEN_1217) tidak terlihat oleh Windows.' 'DarkYellow'
        return $true   # tidak bisa diverifikasi; jangan dianggap gagal
    }
    foreach ($e in $ent) { Tulis "   SD: $($e.Name)  |  status $($e.ConfigManagerErrorCode)  [$($e.PNPDeviceID)]" }
    $ok = $false
    foreach ($x in $dev) {
        Tulis "   SD driver: $($x.DriverProviderName) $($x.DriverVersion) ($($x.InfName))"
        if ([string]$x.DriverProviderName -like '*BayHub*' -or [string]$x.DriverVersion -eq '2.1.101.10550') { $ok = $true }
    }
    if (-not $ok) { Tulis '   pengendali kartu SD belum memakai driver BayHub.' 'DarkYellow' }
    return $ok
}

# Catat perangkat yang masih bermasalah di Device Manager (kode error selain 0),
# supaya driver yang belum terpasang langsung terlihat di log.
function CekPerangkat {
    try {
        $bermasalah = @(Get-CimInstance Win32_PnPEntity | Where-Object { $_.ConfigManagerErrorCode -ne 0 -and $null -ne $_.ConfigManagerErrorCode })
    } catch { Tulis "Tidak bisa membaca daftar perangkat: $($_.Exception.Message)" 'DarkYellow'; return }
    if ($bermasalah.Count -eq 0) { Tulis 'Device Manager: tidak ada perangkat bermasalah.' 'Green'; return }
    Tulis "Device Manager: $($bermasalah.Count) perangkat bermasalah (bisa normal sebelum restart):" 'DarkYellow'
    foreach ($b in $bermasalah) { Tulis "   kode $($b.ConfigManagerErrorCode): $($b.Name)  [$($b.PNPDeviceID)]" 'DarkYellow' }
}

# Bluetooth: sama dengan script.ps1 Realtek (salin ke Program Files lalu pnputil),
# tanpa celah aslinya: InstallDriver.cmd memanggil script lewat path tanpa tanda
# kutip, dan kegagalan pnputil tidak pernah dilaporkan.
function PasangRtkBt($inf) {
    $sumber = Split-Path $inf.DirectoryName -Parent      # folder berisi x64\, devcon.exe, script.ps1
    $tujuan = Join-Path ${env:ProgramFiles(x86)} 'REALTEK\Realtek Bluetooth'
    Tulis "   menyalin berkas ke $tujuan..."
    if (Test-Path -LiteralPath $tujuan) { Remove-Item -LiteralPath $tujuan -Recurse -Force }
    New-Item -ItemType Directory -Path $tujuan -Force | Out-Null
    Get-ChildItem -LiteralPath $inf.DirectoryName -File | Copy-Item -Destination $tujuan -Force
    foreach ($n in 'devcon.exe', 'script.ps1', 'UninstallDriver.cmd') {
        $p = Join-Path $sumber $n
        if (Test-Path -LiteralPath $p) { Copy-Item -LiteralPath $p -Destination $tujuan -Force }
    }
    PasangInf (Join-Path $tujuan $inf.Name)
}

# Steam Deck Tools versi custom DriverSD (lihat steam-deck-tools/README.md):
# dibangun dari sumber ayufan 0.7.4 dengan patch pengaman kipas dan installer
# yang memasang dependensinya sendiri secara senyap. Nilai di bawah diisi oleh
# workflow rilis saat EXE dibuat; di build lokal tetap berupa penanda.
$SdtTag  = '__DRIVERSD_TAG__'
$SdtFile = '__SDT_FILE__'
$SdtHash = '__SDT_SHA256__'

function PasangTools {
    if ($SdtTag -notlike '__*' -and $SdtFile -notlike '__*' -and $SdtHash -match '^[0-9a-fA-F]{64}$') {
        $url = "https://github.com/cogan17/DriverSD/releases/download/$SdtTag/$SdtFile"
        $exe = Join-Path $Kerja $SdtFile
        Tulis "   versi custom DriverSD ($SdtFile)"
        Tulis '   mengunduh...'
        Unduh $url $exe
        $hash = (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash
        if ($hash -ne $SdtHash.ToUpperInvariant()) {
            Remove-Item -LiteralPath $exe -Force
            throw "Checksum installer tidak cocok (didapat $hash). File dihapus; coba lagi."
        }
        Tulis '   checksum SHA256 cocok'
        Tulis '   memasang (senyap, termasuk .NET 6, VC++ dan ViGEmBus)...'
        # Installer menyalakan keempat aplikasi di akhir; aplikasi itu terus
        # berjalan, jadi proses turunannya tidak ditunggu (batas 0 menit).
        CekKode (Jalankan $exe '/S' $Kerja 0) $SdtFile
        return
    }

    # Cadangan (build lokal): installer resmi ayufan, dipasang interaktif.
    # Semua rilis ayufan bertanda prerelease, jadi /releases/latest tidak bisa
    # dipakai; ambil rilis terbaru dari daftar lengkap.
    $halaman = 'https://github.com/ayufan/steam-deck-tools/releases'
    $aset = $null; $versi = ''
    try {
        $daftar = Invoke-RestMethod -Uri 'https://api.github.com/repos/ayufan/steam-deck-tools/releases?per_page=30' -UseBasicParsing -Headers @{ 'User-Agent' = 'DriverSD' }
        foreach ($r in @($daftar | Where-Object { -not $_.draft } | Sort-Object { [datetime]$_.published_at } -Descending)) {
            $aset = $r.assets | Where-Object { $_.name -like 'SteamDeckTools-*-setup.exe' } | Select-Object -First 1
            if ($aset) { $versi = $r.tag_name; break }
        }
    } catch { $aset = $null }
    if (-not $aset) {
        Tulis '   rilis terbaru tidak bisa dibaca otomatis; membuka halaman unduhan di browser...' 'DarkYellow'
        try { Start-Process $halaman } catch { }
        throw "Unduh SteamDeckTools-<versi>-setup.exe dari $halaman lalu jalankan."
    }
    Tulis "   versi resmi $versi"
    $exe = Join-Path $Kerja $aset.name
    Tulis '   mengunduh...'
    Unduh $aset.browser_download_url $exe
    Tulis '   menjalankan installer (klik Next sampai selesai)...'
    CekKode (Jalankan $exe '' $Kerja 0) $aset.name
}

function Tanya([string]$pesan, [bool]$bawaan) {
    $j = Read-Host $pesan
    if ([string]::IsNullOrWhiteSpace($j)) { return $bawaan }
    return ($j.Trim() -match '^[yY]')
}

# ---------------------------------------------------------------- mulai
$script:PerluRestart = $false
try { $Host.UI.RawUI.WindowTitle = 'DriverSD' } catch { }
try { Clear-Host } catch { }

Write-Host '=============================================' -ForegroundColor Cyan
if ($HanyaTools) { Write-Host '   DriverSD - Steam Deck Tools'              -ForegroundColor Cyan }
else             { Write-Host '   DriverSD - Driver Windows Steam Deck LCD' -ForegroundColor Cyan }
Write-Host '=============================================' -ForegroundColor Cyan

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    Write-Host 'Harus dijalankan sebagai Administrator. Jalankan DriverSD.exe atau Install-SD.bat.' -ForegroundColor Red
    exit 1
}
if (-not [Environment]::Is64BitOperatingSystem) {
    Write-Host 'Driver Steam Deck hanya untuk Windows 64-bit.' -ForegroundColor Red
    exit 1
}
if ($TanpaTools -and $HanyaTools) {
    Write-Host '-TanpaTools dan -HanyaTools tidak bisa dipakai bersamaan.' -ForegroundColor Red
    exit 1
}

New-Item -ItemType Directory -Path $Kerja -Force | Out-Null
Tulis ('--- mulai {0:yyyy-MM-dd HH:mm:ss} ---' -f (Get-Date))

# Cek perangkat: Steam Deck LCD = model "Jupiter", BIOS F7A...; OLED = "Galileo", F7G...
$model = ''; $bios = ''
try { $model = [string](Get-CimInstance Win32_ComputerSystem).Model } catch { }
try { $bios  = [string](Get-CimInstance Win32_BIOS).SMBIOSBIOSVersion } catch { }
Tulis "Perangkat: $model  |  BIOS: $bios"
if ($model -like '*Galileo*' -or $bios -like 'F7G*') {
    Tulis 'PERINGATAN: ini terlihat seperti Steam Deck OLED. Driver ini untuk LCD.' 'Red'
    if (-not (Tanya 'Tetap lanjut? (y/N)' $false)) { exit 1 }
} elseif ($model -notlike '*Jupiter*' -and $bios -notlike 'F7A*') {
    Tulis 'PERINGATAN: perangkat tidak dikenali sebagai Steam Deck LCD.' 'DarkYellow'
    if (-not (Tanya 'Tetap lanjut? (y/N)' $false)) { exit 1 }
}

$pakaiTools = -not $TanpaTools
if ($HanyaTools) { $Driver = @() }

Tulis "Folder kerja: $Kerja"
if ($Driver.Count -gt 0) {
    # ~700 MB unduhan + hasil ekstrak + ruang untuk installer.
    $perlu = 3GB
    try {
        $huruf = (Split-Path -Qualifier $Kerja).TrimEnd(':')
        $bebas = (Get-PSDrive -Name $huruf).Free
        if ($bebas -lt $perlu) {
            Tulis ('Ruang kosong di {0}: hanya {1:N1} GB, perlu minimal {2:N0} GB.' -f $huruf, ($bebas / 1GB), ($perlu / 1GB)) 'Red'
            if (-not (Tanya 'Tetap lanjut? (y/N)' $false)) { exit 1 }
        }
    } catch { }
    Tulis 'Unduhan driver sekitar 700 MB. Jangan tutup jendela ini sampai selesai.' 'Yellow'
    Tulis 'Semua driver dipasang senyap. Layar bisa berkedip/hitam sebentar saat driver APU dipasang.' 'Yellow'
}
if ($pakaiTools) {
    Tulis 'Steam Deck Tools ikut dipasang (kipas, TDP, overlay FPS, controller).' 'Yellow'
    Tulis 'Untuk game online ber-anti-cheat: matikan fitur kernel di aplikasinya (lihat README).' 'Yellow'
}

$gagal = @()
$total = $Driver.Count + [int]$pakaiTools
$i = 0
foreach ($d in $Driver) {
    $i++
    Tulis "`n>> [$i/$total] $($d.Nama)" 'Cyan'
    try { Pasang $d $i; Tulis '   selesai' 'Green' }
    catch { Tulis "   GAGAL: $($_.Exception.Message)" 'Red'; $gagal += $d.Nama }
}

if ($pakaiTools) {
    $i++
    Tulis "`n>> [$i/$total] Steam Deck Tools (ayufan)" 'Cyan'
    try { PasangTools; Tulis '   selesai' 'Green' }
    catch { Tulis "   GAGAL: $($_.Exception.Message)" 'Red'; $gagal += 'Steam Deck Tools' }
}

Tulis "`n=============================================" 'Cyan'
if ($gagal.Count -eq 0) {
    Tulis 'Semua selesai terpasang.' 'Green'
    # Bersihkan file unduhan dan hasil ekstrak; semua file log tetap disimpan.
    Get-ChildItem -LiteralPath $Kerja -Force |
        Where-Object { $_.PSIsContainer -or $_.Extension -ine '.log' } |
        ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }
} else {
    Tulis ('Gagal: ' + ($gagal -join ', ') + '. Jalankan ulang untuk mencoba lagi (file yang sudah lengkap tidak diunduh ulang).') 'Red'
}
if ($Driver.Count -gt 0) { CekPerangkat }
Tulis "Log: $Log"

if (-not $TanpaRestart -and ($Driver.Count -gt 0 -or $script:PerluRestart)) {
    if (Tanya "`nRestart sekarang agar driver aktif? (Y/n)" $true) { Restart-Computer -Force }
}

if ($gagal.Count -gt 0) { exit 1 }
exit 0
