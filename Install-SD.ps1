# DriverSD - installer driver Windows sekali klik untuk Steam Deck LCD
# Sumber driver: https://help.steampowered.com/id/faqs/view/6121-ECCD-D643-BAA8
# Steam Deck Tools: https://steam-deck-tools.ayufan.dev/
# AMD Software Adrenalin: https://www.amd.com/en/products/software/adrenalin.html
#Requires -Version 5.1

param(
    [switch]$TanpaTools,      # tanpa Steam Deck Tools
    [switch]$TanpaAdrenalin,  # tanpa AMD Software Adrenalin
    [switch]$TanpaAdb,        # tanpa driver USB Android (ADB)
    [switch]$HanyaTools,      # Steam Deck Tools saja
    [switch]$HanyaAdrenalin,  # AMD Software Adrenalin saja (driver APU harus sudah terpasang)
    [switch]$HanyaAdb,        # driver USB Android (ADB) saja
    [switch]$Cek,             # hanya periksa hasil pemasangan (misalnya sesudah restart), tanpa mengubah apa pun
    [switch]$TanpaRestart     # jangan tawarkan restart di akhir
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

# Folder "offline" di sebelah EXE (path-nya dari launcher) atau di sebelah script ini.
# Paket di dalamnya dipakai lebih dulu, jadi pemasangan bisa tanpa internet.
$Asal = $env:DRIVERSD_DIR
if (-not $Asal) { $Asal = $PSScriptRoot }
$Offline = [IO.Path]::Combine($Asal, 'offline')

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
    @{ Nama = 'APU (grafis)';     Zip = 'Aerith_Sephiroth_Windows_Driver_2309131113.zip';                Jenis = 'amd';   File = 'Setup.exe'; Versi = '31.0.21020.1014'; Hash = '530f82da29e7cf48437b993c0642a4eb66a5ead47635d8226846d9935947ee81' }
    @{ Nama = 'Wi-Fi';            Zip = 'RTLWlanE_WindowsDriver_2024.0.10.137_Drv_3.00.0039_Win11.L.zip'; Jenis = 'is';    File = 'Setup.exe';   Cadangan = @('netrtwlane.inf'); Cek = 'wifi'; Hash = 'cc4ec7534287a323529c3ac4f173a2b23f9f7ffd161774e2d7d36ab67fa76580' }
    @{ Nama = 'Bluetooth';        Zip = 'RTBlueR_FilterDriver_1041.3005_1201.2021_new_L.zip';             Jenis = 'rtkbt'; File = 'Rtkfilter.inf'; Hash = '8dd2b65d8bc9c34289ff3835486643a63207a38106fc1bb0a5ff008663aed7ef' }
    @{ Nama = 'Pembaca kartu SD'; Zip = 'BayHub_SD_STOR_installV3.4.01.89_W10W11_logoed_20220228.zip';    Jenis = 'is';    File = 'setup.iss';   Cadangan = @('bhtsddr.inf', '*.msi'); Cek = 'sd'; Hash = '142687b729f9a83d21a877c89e3f53a479015402401c03a713d4be7fec93ec2e' }
    @{ Nama = 'Audio 1/2';        Zip = 'cs35l41-V1.2.1.0.zip';                                          Jenis = 'inf';   File = 'cs35l41.inf'; Hash = 'd3b9b0fdbf098a3f9a39fde05cda8a0cc6189c24fe1048fbfd12a2a54a4b9637' }
    @{ Nama = 'Audio 2/2';        Zip = 'NAU88L21_x64_1.0.6.0_WHQL%20-%20DUA_BIQ_WHQL.zip';              Jenis = 'inf';   File = 'NAU88L21.inf'; Hash = 'f042cb68ff58cfcbf5c303edc418fe26aba63c96961ab56372bb21dfc80f6109' }
)

# Versi driver di paket Wi-Fi (DriverVer di netrtwlane.inf).
$WifiVersi = '2024.0.10.137'

# Kode keluar yang berarti berhasil: 0 = sukses, 3010/1641 = sukses, perlu restart.
$KodeSukses = @(0, 1641, 3010)

function Tulis([string]$teks, [string]$warna = 'Gray') {
    Write-Host $teks -ForegroundColor $warna
    try { Add-Content -LiteralPath $Log -Value ('[{0:HH:mm:ss}] {1}' -f (Get-Date), $teks) } catch { }
}

# Salin paket dari folder offline ke folder kerja. $false kalau tidak ada atau rusak;
# SHA256 wajib cocok, karena isi folder itu dijalankan sebagai Administrator.
function AmbilOffline([string]$nama, [string]$tujuan, [string]$sha256) {
    $f = [IO.Path]::Combine($Offline, $nama)
    if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { return $false }
    Tulis '   menyalin paket offline...'
    try {
        Copy-Item -LiteralPath $f -Destination $tujuan -Force
        if ((Get-FileHash -LiteralPath $tujuan -Algorithm SHA256).Hash -eq $sha256) {
            Tulis '   checksum SHA256 cocok'
            return $true
        }
        Tulis "   paket offline $nama rusak atau beda versi; mencoba mengunduh" 'DarkYellow'
    } catch { Tulis "   paket offline tidak bisa disalin: $($_.Exception.Message)" 'DarkYellow' }
    Remove-Item -LiteralPath $tujuan -Force -ErrorAction SilentlyContinue
    return $false
}

# Status komponen yang sedang dikerjakan. Langkah yang tidak gagal belum tentu sudah
# terpasang, jadi keadaan lain dicatat di sini dan ikut di ringkasan akhir:
# 'perlu restart', 'belum terverifikasi', atau 'dilewati' (urut dari yang paling ringan).
$script:Hasil        = @()
$script:Catatan      = @()
$script:PerluRestart = $false
$script:Macet        = $false   # ada installer yang belum selesai; langkah berikutnya ditahan
$TingkatStatus = @('terpasang', 'perlu restart', 'belum terverifikasi', 'dilewati')

function Catat([string]$status, [string]$alasan) {
    $script:Catatan += @{ Status = $status; Alasan = $alasan }
}

# Kerjakan satu komponen dan simpan statusnya ke $script:Hasil.
function Langkah([string]$judul, [scriptblock]$aksi) {
    if ($script:Macet) {
        Tulis '   DILEWATI: installer sebelumnya masih berjalan' 'DarkYellow'
        $script:Hasil += @{ Nama = $judul; Status = 'dilewati'; Alasan = 'installer sebelumnya masih berjalan' }
        return
    }
    $restartLama = $script:PerluRestart
    $script:PerluRestart = $false
    $script:Catatan = @()
    try {
        $null = & $aksi
        if ($script:PerluRestart) { Catat 'perlu restart' '' }
        $status = 'terpasang'
        foreach ($c in $script:Catatan) {
            if ([array]::IndexOf($TingkatStatus, $c.Status) -gt [array]::IndexOf($TingkatStatus, $status)) { $status = $c.Status }
        }
        $alasan = @($script:Catatan | Where-Object { $_.Status -eq $status -and $_.Alasan } | ForEach-Object { $_.Alasan } | Select-Object -Unique) -join '; '
        if ($status -eq 'terpasang') { Tulis '   selesai' 'Green' }
        elseif ($status -eq 'perlu restart') { Tulis '   selesai, aktif sesudah restart' 'Green' }
        else { Tulis "   $($status.ToUpper()): $alasan" 'DarkYellow' }
    } catch {
        $status = 'gagal'; $alasan = $_.Exception.Message
        Tulis "   GAGAL: $alasan" 'Red'
    }
    $script:Hasil += @{ Nama = $judul; Status = $status; Alasan = $alasan }
    if ($restartLama) { $script:PerluRestart = $true }
}

# True kalau server $url menjawab apa pun (403/404 juga berarti terjangkau). Tiap server
# hanya dicek sekali, karena satu server yang mati bukan berarti tidak ada internet.
$script:Jangkau = @{}
function Terjangkau([string]$url) {
    $server = ([Uri]$url).Authority
    if (-not $script:Jangkau.ContainsKey($server)) {
        $ada = $false
        foreach ($coba in 1, 2) {
            try { $null = Invoke-WebRequest -Uri $url -Method Head -UseBasicParsing -TimeoutSec 15; $ada = $true }
            catch { $ada = ($null -ne $_.Exception.Response) }
            if ($ada) { break }
        }
        $script:Jangkau[$server] = $ada
    }
    return $script:Jangkau[$server]
}

function AdaPaket([string]$nama) { Test-Path -LiteralPath ([IO.Path]::Combine($Offline, $nama)) -PathType Leaf }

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

# File yang baru diunduh harus persis seperti yang sudah diperiksa, karena dijalankan
# sebagai Administrator. Kalau berbeda, dihapus dan langkahnya gagal.
function PastikanHash([string]$file, [string]$sha256) {
    $hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
    if ($hash -ne $sha256) {
        Remove-Item -LiteralPath $file -Force
        throw "Checksum $(Split-Path $file -Leaf) tidak cocok (didapat $hash). File dihapus; coba lagi. Kalau tetap sama, file di servernya sudah berubah: pakai DriverSD versi terbaru."
    }
    Tulis '   checksum SHA256 cocok'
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
# $batasUtama: batas menit untuk programnya sendiri (0 = tanpa batas, untuk installer
# interaktif yang menunggu pengguna). Kalau terlampaui, prosesnya TIDAK dimatikan, karena
# menghentikan pemasangan driver di tengah jalan bisa merusak sistem; langkah ini
# dilaporkan gagal dan langkah berikutnya ditahan.
# $menit: batas tambahan untuk proses turunannya (installer di dalam installer). 0 = tidak
# ditunggu, untuk installer yang membuka aplikasi yang memang terus berjalan.
function Jalankan([string]$file, [string]$argumen, [string]$folder, [double]$menit = 30, [double]$batasUtama = 60) {
    $sejak = (Get-Date).AddSeconds(-2)
    $opsi = @{ FilePath = $file; WorkingDirectory = $folder; PassThru = $true }
    if ($argumen) { $opsi.ArgumentList = $argumen }
    $p = Start-Process @opsi
    $null = $p.Handle   # simpan handle agar ExitCode bisa dibaca setelah proses selesai
    $nama = Split-Path $file -Leaf

    # Stopwatch, bukan jam: jam Windows bisa berubah saat sinkronisasi.
    $jam = [Diagnostics.Stopwatch]::StartNew()
    $lapor = 10
    while (-not $p.WaitForExit(2000)) {
        $lama = $jam.Elapsed.TotalMinutes
        if ($batasUtama -gt 0 -and $lama -ge $batasUtama) {
            $script:Macet = $true
            throw "$nama belum selesai setelah $batasUtama menit. Prosesnya dibiarkan berjalan; tunggu sampai selesai atau restart Windows, lalu jalankan DriverSD lagi."
        }
        if ($lama -ge $lapor) { Tulis "   $nama masih berjalan ($lapor menit)..."; $lapor += 10 }
    }
    $kode = $p.ExitCode
    if ($menit -le 0) { return $kode }

    $jam = [Diagnostics.Stopwatch]::StartNew()
    $pesan = $false
    while ($true) {
        $sisa = @(Turunan $p.Id $sejak)
        if ($sisa.Count -eq 0) { break }
        if ($jam.Elapsed.TotalMinutes -ge $menit) {
            $siapa = @(Get-Process -Id $sisa -ErrorAction SilentlyContinue | ForEach-Object { $_.ProcessName } | Select-Object -Unique) -join ', '
            Tulis "   proses lanjutan masih berjalan setelah $menit menit: $siapa" 'DarkYellow'
            Catat 'belum terverifikasi' "proses lanjutan $nama belum selesai ($siapa)"
            break
        }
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
    # Memasang ulang APU me-reset GPU yang sedang berjalan; lewati kalau sudah sehat.
    if ($d.Jenis -eq 'amd' -and (ApuSehat $d.Versi)) {
        Tulis "   driver $($d.Versi) sudah terpasang dan GPU normal, dilewati"
        return
    }

    $nama   = [Uri]::UnescapeDataString($d.Zip)
    $zip    = Join-Path $Kerja $nama
    $folder = Join-Path $Kerja "x$nomor"

    if (-not (AmbilOffline $nama $zip $d.Hash)) {
        Tulis '   mengunduh...'
        Unduh "$Base/$($d.Zip)" $zip
        PastikanHash $zip $d.Hash
    }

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

# Jalankan pnputil, catat keluarannya ke log, dan kembalikan kode keluarnya.
function Pnputil([string[]]$argumen) {
    # Windows PowerShell 5.1 mengubah stderr program native menjadi error;
    # dengan 'Stop' itu akan menghentikan script, jadi dilonggarkan di sini saja.
    $ErrorActionPreference = 'Continue'
    $out = & "$env:SystemRoot\System32\pnputil.exe" $argumen 2>&1
    $kode = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    $out | ForEach-Object { try { Add-Content -LiteralPath $Log -Value "      $_" } catch { } }
    Tulis "   kode keluar pnputil: $kode"
    return $kode
}

# pnputil /add-driver /install dengan pengecekan kode keluar.
function PasangInf([string]$inf) {
    Tulis "   memasang $(Split-Path $inf -Leaf) (pnputil)..."
    $kode = Pnputil @('/add-driver', $inf, '/install')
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
    CekKode (Jalankan $setup.FullName '' $setup.DirectoryName 30 0) $setup.Name
    if (-not (CekGpu)) { throw 'GPU masih belum memakai driver AMD (lihat Device Manager, Display adapters).' }
}

# True kalau GPU Steam Deck LCD terdeteksi dengan driver AMD ("AMD Custom GPU 0405",
# nama yang juga dipakai Steam Deck Tools untuk Power Control).
function CekGpu {
    $ada = $false
    try {
        foreach ($g in @(Get-CimInstance Win32_VideoController)) {
            Tulis "   GPU: $($g.Name)  |  driver $($g.DriverVersion)"
            if ([string]$g.Name -like 'AMD Custom GPU 0405*') {
                $ada = $true
                # Driver terpasang tapi perangkatnya belum jalan (misalnya kode 43).
                # Tepat setelah pemasangan ini bisa normal, jadi bukan kegagalan.
                $status = [int]$g.ConfigManagerErrorCode
                if ($status -ne 0) {
                    $script:PerluRestart = $true
                    Tulis "   GPU berstatus kode $status (belum aktif): restart Windows. Kalau sesudah restart masih sama, Adrenalin tidak akan bisa dibuka." 'DarkYellow'
                }
            }
        }
    } catch {
        Tulis "   tidak bisa membaca daftar GPU: $($_.Exception.Message)" 'DarkYellow'
        Catat 'belum terverifikasi' 'status GPU tidak bisa dibaca'
        return $true
    }
    return $ada
}

# True hanya kalau GPU memakai driver $versi, berstatus normal, dan tidak ada
# perangkat AMD lain (PCI VEN_1002/1022, termasuk audio APU) yang bermasalah.
# Kalau tidak bisa dipastikan, hasilnya False supaya driver tetap dipasang.
function ApuSehat([string]$versi) {
    try {
        $g = @(Get-CimInstance Win32_VideoController | Where-Object { [string]$_.Name -like 'AMD Custom GPU 0405*' })
        if ($g.Count -eq 0) { return $false }
        foreach ($x in $g) {
            Tulis "   GPU sebelum pemasangan: driver $($x.DriverVersion), status $($x.ConfigManagerErrorCode)"
            if ([string]$x.DriverVersion -ne $versi -or $null -eq $x.ConfigManagerErrorCode -or [int]$x.ConfigManagerErrorCode -ne 0) { return $false }
        }
        $rusak = @(Get-CimInstance Win32_PnPEntity | Where-Object { [string]$_.PNPDeviceID -match '^PCI\\VEN_(1002|1022)' -and $_.ConfigManagerErrorCode })
        return ($rusak.Count -eq 0)
    } catch { return $false }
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
function PasangMsi([string]$msi, [string]$nomor, [string]$opsi = '') {
    $msiexec = "$env:SystemRoot\System32\msiexec.exe"
    $logMsi = Join-Path $Kerja "msi$nomor.log"
    Tulis "   memperbaiki $(Split-Path $msi -Leaf) (msiexec /fa, senyap)..."
    $kode = Jalankan $msiexec ("/fa `"$msi`" /qn /norestart /l*v `"$logMsi`" $opsi").Trim() $Kerja
    Tulis "   kode keluar: $kode"
    if ($kode -eq 1605) {   # produk belum terpasang
        Tulis "   memasang $(Split-Path $msi -Leaf) (msiexec /i, senyap)..."
        $kode = Jalankan $msiexec ("/i `"$msi`" /qn /norestart /l*v `"$logMsi`" $opsi").Trim() $Kerja
        Tulis "   kode keluar: $kode"
    }
    if ($KodeSukses -notcontains $kode) { throw "msiexec gagal (kode $kode), lihat $logMsi" }
    if ($kode -ne 0) { $script:PerluRestart = $true }
}

# Pemeriksaan setelah pemasangan. '' = tidak ada pemeriksaan khusus. Perangkat bisa
# sedang dimulai ulang tepat setelah drivernya dipasang, jadi dicoba beberapa kali.
function Verifikasi([string]$cek) {
    foreach ($coba in 1..3) {
        switch ($cek) {
            'sd'    { $ok = CekSd }
            'wifi'  { $ok = CekWifi }
            default { return $true }
        }
        if ($ok) { return $true }
        if ($coba -lt 3) { Start-Sleep -Seconds 3 }
    }
    return $false
}

# Drivernya benar tapi perangkatnya belum jalan: normal sebelum restart.
function CekStatus([string]$apa, $perangkat) {
    foreach ($e in $perangkat) {
        if ([int]$e.ConfigManagerErrorCode -ne 0) {
            $script:PerluRestart = $true
            Tulis "   $apa berstatus kode $($e.ConfigManagerErrorCode): restart Windows, lalu periksa lagi." 'DarkYellow'
        }
    }
}

# Wi-Fi Steam Deck LCD: Realtek (PCI VEN_10EC). True kalau adaptornya memakai driver
# Realtek. Windows boleh memilih versi lain (misalnya dari Windows Update); itu bukan
# kegagalan, tapi versi yang lebih lama dari paket dicatat.
function CekWifi {
    try {
        $dev = @(Get-CimInstance Win32_PnPSignedDriver | Where-Object { [string]$_.DeviceID -like 'PCI\VEN_10EC*' })
        $ent = @(Get-CimInstance Win32_PnPEntity | Where-Object { [string]$_.PNPDeviceID -like 'PCI\VEN_10EC*' })
    } catch {
        Tulis "   tidak bisa membaca adaptor Wi-Fi: $($_.Exception.Message)" 'DarkYellow'
        Catat 'belum terverifikasi' 'status adaptor Wi-Fi tidak bisa dibaca'
        return $true
    }
    if ($ent.Count -eq 0) {
        Tulis '   adaptor Wi-Fi (PCI VEN_10EC) tidak terlihat oleh Windows.' 'DarkYellow'
        Catat 'belum terverifikasi' 'adaptor Wi-Fi tidak terlihat oleh Windows'
        return $true
    }
    foreach ($e in $ent) { Tulis "   Wi-Fi: $($e.Name)  |  status $($e.ConfigManagerErrorCode)  [$($e.PNPDeviceID)]" }
    $ok = $false; $lama = ''
    foreach ($x in $dev) {
        Tulis "   Wi-Fi driver: $($x.DriverProviderName) $($x.DriverVersion) ($($x.InfName))"
        if ([string]$x.DriverProviderName -like '*Realtek*') {
            $ok = $true
            $v = $null
            if (-not [Version]::TryParse([string]$x.DriverVersion, [ref]$v) -or $v -lt [Version]$WifiVersi) { $lama = [string]$x.DriverVersion }
        }
    }
    if (-not $ok) { Tulis '   adaptor Wi-Fi belum memakai driver Realtek.' 'DarkYellow'; return $false }
    if ($lama) { Catat 'belum terverifikasi' "Wi-Fi memakai driver $lama, bukan $WifiVersi" }
    CekStatus 'Wi-Fi' $ent
    return $true
}

# Pembaca kartu SD Steam Deck LCD: pengendali PCI BayHub/O2Micro (VEN_1217).
# True kalau perangkatnya memakai driver BayHub (bhtsddr).
function CekSd {
    try {
        $dev = @(Get-CimInstance Win32_PnPSignedDriver | Where-Object { [string]$_.DeviceID -like 'PCI\VEN_1217*' })
        $ent = @(Get-CimInstance Win32_PnPEntity | Where-Object { [string]$_.PNPDeviceID -like 'PCI\VEN_1217*' })
    } catch {
        Tulis "   tidak bisa membaca perangkat SD: $($_.Exception.Message)" 'DarkYellow'
        Catat 'belum terverifikasi' 'status pembaca kartu SD tidak bisa dibaca'
        return $true
    }
    if ($ent.Count -eq 0) {
        Tulis '   pengendali kartu SD (PCI VEN_1217) tidak terlihat oleh Windows.' 'DarkYellow'
        Catat 'belum terverifikasi' 'pembaca kartu SD tidak terlihat oleh Windows'
        return $true   # tidak bisa diverifikasi; jangan dianggap gagal
    }
    foreach ($e in $ent) { Tulis "   SD: $($e.Name)  |  status $($e.ConfigManagerErrorCode)  [$($e.PNPDeviceID)]" }
    $ok = $false
    foreach ($x in $dev) {
        Tulis "   SD driver: $($x.DriverProviderName) $($x.DriverVersion) ($($x.InfName))"
        if ([string]$x.DriverProviderName -like '*BayHub*' -or [string]$x.DriverVersion -eq '2.1.101.10550') { $ok = $true }
    }
    if ($ok) { CekStatus 'pembaca kartu SD' $ent }
    else { Tulis '   pengendali kartu SD belum memakai driver BayHub.' 'DarkYellow' }
    return $ok
}

# Perangkat yang bermasalah di Device Manager (kode error selain 0). Ok = $false kalau
# daftarnya tidak bisa dibaca.
function PerangkatBermasalah {
    try {
        $d = @(Get-CimInstance Win32_PnPEntity | Where-Object { $null -ne $_.ConfigManagerErrorCode -and $_.ConfigManagerErrorCode -ne 0 } |
               ForEach-Object { @{ Id = [string]$_.PNPDeviceID; Nama = [string]$_.Name; Kode = [int]$_.ConfigManagerErrorCode } })
        return @{ Ok = $true; Daftar = $d }
    } catch {
        Tulis "Tidak bisa membaca daftar perangkat: $($_.Exception.Message)" 'DarkYellow'
        return @{ Ok = $false; Daftar = @() }
    }
}

# Bandingkan Device Manager sebelum dan sesudah pemasangan, supaya masalah lama tidak
# tercampur dengan yang baru muncul. Mengembalikan jumlah masalah baru (-1 = tidak tahu).
function CekPerangkat($awal) {
    $baru = @(); $lama = @()
    foreach ($coba in 1..3) {
        $kini = PerangkatBermasalah
        if (-not $kini.Ok) { return -1 }
        $baru = @(); $lama = @()
        foreach ($b in $kini.Daftar) {
            $sama = @($awal.Daftar | Where-Object { $_.Id -eq $b.Id -and $_.Kode -eq $b.Kode })
            if ($awal.Ok -and $sama.Count -eq 0) { $baru += $b } else { $lama += $b }
        }
        if ($baru.Count -eq 0) { break }
        if ($coba -lt 3) { Start-Sleep -Seconds 5 }   # perangkat bisa sedang dimulai ulang
    }
    if ($kini.Daftar.Count -eq 0) { Tulis 'Device Manager: tidak ada perangkat bermasalah.' 'Green'; return 0 }
    if ($baru.Count -gt 0) {
        Tulis "Device Manager: $($baru.Count) masalah BARU (bisa normal sebelum restart):" 'Yellow'
        foreach ($b in $baru) { Tulis "   kode $($b.Kode): $($b.Nama)  [$($b.Id)]" 'Yellow' }
    }
    if ($lama.Count -gt 0) {
        $ket = 'sudah ada sebelum DriverSD dijalankan'
        if (-not $awal.Ok) { $ket = 'kondisi awal tidak diketahui' }
        Tulis "Device Manager: $($lama.Count) perangkat bermasalah ($ket):" 'DarkYellow'
        foreach ($b in $lama) { Tulis "   kode $($b.Kode): $($b.Nama)  [$($b.Id)]" 'DarkYellow' }
    }
    if (-not $awal.Ok) { return -1 }
    return $baru.Count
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

# Versi DriverSD = tag rilisnya. Ditampilkan di judul jendela, layar, dan log.
$Versi = $SdtTag
if ($Versi -like '__*') { $Versi = 'build lokal' }

# ViGEmBus (controller Xbox virtual): terdaftar saja belum cukup, perangkatnya harus aktif.
# Hanya dicatat, bukan kegagalan: sebelum restart perangkatnya memang bisa belum aktif.
function CekViGEm {
    try { $bus = @(Get-CimInstance Win32_PnPEntity | Where-Object { [string]$_.Service -eq 'ViGEmBus' }) }
    catch { Catat 'belum terverifikasi' 'status ViGEmBus tidak bisa dibaca'; return }
    foreach ($b in $bus) { Tulis "   ViGEmBus: $($b.Name)  |  status $($b.ConfigManagerErrorCode)" }
    if (@($bus | Where-Object { $_.ConfigManagerErrorCode -eq 0 }).Count -eq 0) {
        Catat 'belum terverifikasi' 'ViGEmBus (controller Xbox virtual) belum aktif; restart, lalu periksa dengan DriverSD.exe -Cek'
    }
}

# Yang dibutuhkan Steam Deck Tools tapi belum ada. Dinilai dari keadaan Windows, bukan dari
# kode keluar installernya, karena versi yang sudah ada bisa membuat kodenya bukan 0.
function ToolsKurang {
    $kurang = @()
    $folder = ''
    try { $folder = [string](Get-Item -LiteralPath 'HKLM:\SOFTWARE\SteamDeckTools' -ErrorAction Stop).GetValue('') } catch { }
    if (-not $folder) { $folder = Join-Path $env:ProgramFiles 'SteamDeckTools' }
    foreach ($a in 'FanControl', 'PerformanceOverlay', 'PowerControl', 'SteamController') {
        if (-not (Test-Path -LiteralPath (Join-Path $folder "$a.exe"))) { $kurang += "$a.exe" }
    }
    $vc = @('HKLM:\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\VisualStudio\14.0\VC\Runtimes\x64') |
        Where-Object { (Get-ItemProperty -LiteralPath $_ -ErrorAction SilentlyContinue).Installed -eq 1 }
    if (-not $vc) { $kurang += 'Visual C++ Runtime' }
    # Aplikasinya dibuat untuk .NET 6 dan tidak berjalan dengan .NET versi utama lain.
    foreach ($n in 'Microsoft.NETCore.App', 'Microsoft.WindowsDesktop.App') {
        if (-not (Test-Path -Path (Join-Path $env:ProgramFiles "dotnet\shared\$n\6.*"))) { $kurang += '.NET 6 Desktop Runtime'; break }
    }
    if (Test-Path -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Services\ViGEmBus') { CekViGEm }
    else { $kurang += 'ViGEmBus' }
    # Kode keluar tiap dependensi dicatat installer (patch 0006); berguna untuk melacak kegagalan.
    $ini = Join-Path $folder 'Redist\exitcodes.ini'
    if (Test-Path -LiteralPath $ini) {
        Get-Content -LiteralPath $ini | Where-Object { $_ -match '=' } | ForEach-Object { Tulis "   kode keluar $_" }
    }
    return $kurang
}

function PastikanTools {
    $kurang = @(ToolsKurang)
    if ($kurang.Count -gt 0) { throw "Steam Deck Tools belum lengkap, tidak ada: $($kurang -join ', ')." }
    Tulis '   aplikasi, .NET 6, VC++ dan ViGEmBus terpasang'
}

# Folder pemasangan RTSS (penampil overlay FPS), atau kosong kalau tidak terpasang.
function FolderRtss {
    foreach ($k in 'HKLM:\SOFTWARE\WOW6432Node\Unwinder\RTSS', 'HKLM:\SOFTWARE\Unwinder\RTSS') {
        $f = [string](Get-ItemProperty -LiteralPath $k -ErrorAction SilentlyContinue).InstallDir
        if ($f -and (Test-Path -LiteralPath $f -PathType Container)) { return $f }
    }
    return ''
}

# Sejak pembaruan Steam 16 Desember 2026, overlay Steam membuat perangkat Direct3D 10
# tiruan di game Direct3D 11. RTSS lalu salah memilih penampil dan overlay FPS hilang.
# Solusi pembuat RTSS: penampil Direct3D 10 dimatikan di ProfileTemplates\Global.
# File asli disimpan sebagai Global.driversd.bak. Tidak pernah menggagalkan pemasangan.
function AturRtss {
    $folder = FolderRtss
    if (-not $folder) { Tulis '   RTSS tidak terpasang; overlay FPS butuh RTSS'; return }
    $file = [IO.Path]::Combine($folder, 'ProfileTemplates', 'Global')
    try {
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "$file tidak ada" }
        # Latin-1 mempertahankan setiap byte, jadi hanya satu angka yang berubah.
        $kode = [Text.Encoding]::GetEncoding(28591)
        $lama = $kode.GetString([IO.File]::ReadAllBytes($file))
        $pola = [regex]'(?m)^(\[RendererDirect3D10\](?:.*\n(?!\[))*?Enable[ \t]*=[ \t]*)([01])(?=[ \t]*\r?$)'
        $cocok = $pola.Match($lama)
        if (-not $cocok.Success) { throw 'setelan Direct3D 10 tidak ditemukan' }
        if ($cocok.Groups[2].Value -eq '0') { Tulis '   RTSS: sudah cocok dengan overlay Steam'; return }
        $cadangan = "$file.driversd.bak"
        if (-not (Test-Path -LiteralPath $cadangan)) { Copy-Item -LiteralPath $file -Destination $cadangan -ErrorAction Stop }
        [IO.File]::WriteAllBytes($file, $kode.GetBytes($pola.Replace($lama, '${1}0', 1)))
        Tulis '   RTSS: disesuaikan dengan overlay Steam, aktif sesudah restart'
        $script:PerluRestart = $true
    } catch {
        Catat 'belum terverifikasi' "RTSS tidak bisa disesuaikan dengan overlay Steam: $($_.Exception.Message)"
    }
}

function PasangTools {
    if ($SdtTag -notlike '__*' -and $SdtFile -notlike '__*' -and $SdtHash -match '^[0-9a-fA-F]{64}$') {
        $url = "https://github.com/cogan17/DriverSD/releases/download/$SdtTag/$SdtFile"
        $exe = Join-Path $Kerja $SdtFile
        Tulis "   versi custom DriverSD ($SdtFile)"
        if (-not (AmbilOffline $SdtFile $exe $SdtHash)) {
            Tulis '   mengunduh...'
            Unduh $url $exe
            PastikanHash $exe $SdtHash
        }
        Tulis '   memasang (senyap, termasuk .NET 6, VC++ dan ViGEmBus)...'
        # Installer menyalakan keempat aplikasi di akhir; aplikasi itu terus
        # berjalan, jadi proses turunannya tidak ditunggu (batas 0 menit).
        CekKode (Jalankan $exe '/S' $Kerja 0) $SdtFile
        PastikanTools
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
    CekKode (Jalankan $exe '' $Kerja 0 0) $aset.name
    PastikanTools
}

# AMD Software Adrenalin (aplikasi pengaturan GPU).
# Paket driver Valve hanya berisi driver, tanpa aplikasi Adrenalin, dan installer
# lengkap AMD menolak GPU Steam Deck karena driver di dalamnya tidak mendukungnya.
# Yang dipasang di sini hanya aplikasinya (ccc-next64.msi) dari paket resmi AMD
# 23.9.1, versi yang sepasang dengan driver LCD Valve (keduanya cabang 23.10).
# Driver Valve tidak disentuh. Jangan naikkan versi tanpa mengecek pasangannya.
$AdrUrl    = 'https://drivers.amd.com/drivers/whql-amd-software-adrenalin-edition-23.9.1-win10-win11-sep6.exe'
$AdrNama   = Split-Path $AdrUrl -Leaf
$AdrUkuran = [int64]655800264
$AdrHash   = '40be093fef295b1f8c74d7155c53b7ac5a7898a23ca98fc91b30742db39e48dc'
$AdrProduk = '{B6B275B8-B10E-45B7-ACD1-203BAEEF7364}'
# 7-Zip resmi, hanya diekstrak ke folder kerja (tidak dipasang) untuk membuka paket AMD.
$ZipUrl    = 'https://github.com/ip7z/7zip/releases/download/24.09/7z2409-x64.msi'
$ZipUkuran = [int64]1987584
$ZipHash   = 'ec6af1ea0367d16dde6639a89a080a524cebc4d4bedfe00ed0cac4b865a918d8'

# Unduh file yang ukuran dan SHA256-nya sudah diketahui. Bisa melanjutkan unduhan
# yang terputus, dan mengirim Referer (server AMD menolak permintaan tanpa Referer).
function UnduhPasti([string]$url, [string]$tujuan, [int64]$ukuran, [string]$sha256, [string]$referer = '') {
    if (Test-Path -LiteralPath $tujuan) {
        if ((Get-FileHash -LiteralPath $tujuan -Algorithm SHA256).Hash -eq $sha256) { Tulis '   sudah ada, lewati unduhan'; return }
        Remove-Item -LiteralPath $tujuan -Force
    }
    $bagian = "$tujuan.part"
    $gagalBeruntun = 0; $lapor = 0
    while ($true) {
        $ada = [int64]0
        if (Test-Path -LiteralPath $bagian) { $ada = (Get-Item -LiteralPath $bagian).Length }
        if ($ada -gt $ukuran) { Remove-Item -LiteralPath $bagian -Force; $ada = [int64]0 }
        if ($ada -eq $ukuran) { break }
        $awal = $ada
        $resp = $null; $masuk = $null; $keluar = $null; $galat = 'koneksi terputus'
        try {
            $req = [Net.HttpWebRequest][Net.WebRequest]::Create($url)
            $req.UserAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'
            $req.Timeout = 60000
            $req.ReadWriteTimeout = 60000
            if ($referer) { $req.Referer = $referer }
            if ($ada -gt 0) { $req.AddRange($ada, $ukuran - 1) }
            $resp = $req.GetResponse()
            $mode = [IO.FileMode]::Append
            # Server AMD bisa menjawab 200 (bukan 206) walau yang dikirim hanya sisanya;
            # itu dikenali dari panjangnya. Hasil akhir tetap dijaga oleh SHA256.
            if ([int]$resp.StatusCode -ne 206 -and $resp.ContentLength -ne ($ukuran - $ada)) { $mode = [IO.FileMode]::Create; $ada = [int64]0; $awal = [int64]0 }
            $masuk  = $resp.GetResponseStream()
            $keluar = New-Object IO.FileStream($bagian, $mode, [IO.FileAccess]::Write)
            $blok = New-Object byte[] 1048576
            while (($n = $masuk.Read($blok, 0, $blok.Length)) -gt 0) {
                $keluar.Write($blok, 0, $n)
                $ada += $n
                if ($ada -gt $ukuran) { break }
                $persen = [int][Math]::Floor($ada * 10 / $ukuran) * 10
                if ($ukuran -gt 50MB -and $persen -gt $lapor -and $persen -lt 100) { $lapor = $persen; Tulis "   $persen%" }
            }
        } catch { $galat = $_.Exception.Message }
        finally {
            if ($keluar) { $keluar.Dispose() }
            if ($masuk)  { $masuk.Dispose() }
            if ($resp)   { $resp.Dispose() }
        }
        if ($ada -eq $ukuran) { break }
        if ($ada -gt $ukuran) { Remove-Item -LiteralPath $bagian -Force; throw "Ukuran file dari server berubah ($(Split-Path $tujuan -Leaf))." }
        if ($ada -gt $awal) { $gagalBeruntun = 0 }
        $gagalBeruntun++
        if ($gagalBeruntun -ge 5) { throw "Unduhan gagal ($ada dari $ukuran byte): $galat" }
        Tulis "   unduhan terputus ($galat), melanjutkan..." 'DarkYellow'
        Start-Sleep -Seconds 5
    }
    $hash = (Get-FileHash -LiteralPath $bagian -Algorithm SHA256).Hash
    if ($hash -ne $sha256) {
        Remove-Item -LiteralPath $bagian -Force
        throw "Checksum $(Split-Path $tujuan -Leaf) tidak cocok (didapat $hash). File dihapus; coba lagi."
    }
    Move-Item -LiteralPath $bagian -Destination $tujuan -Force
    Tulis '   checksum SHA256 cocok'
}

# Data Adrenalin yang terpasang dari registry: ProductCode dan path RadeonSoftware.exe.
function CariAdrenalin {
    $k = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\ATI Technologies\Install\CNext' -ErrorAction SilentlyContinue
    $kode = ''; if ($k) { $kode = [string]$k.ProductCode }
    $exe = Join-Path $env:ProgramFiles 'AMD\CNext\CNext\RadeonSoftware.exe'
    $c = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\AMD\CN' -ErrorAction SilentlyContinue
    if ($c -and $c.InstallDir) {
        $lain = Join-Path ([string]$c.InstallDir) 'RadeonSoftware.exe'
        if (Test-Path -LiteralPath $lain) { $exe = $lain }
    }
    return @{ Kode = $kode; Exe = $exe; Ada = (Test-Path -LiteralPath $exe) }
}

# Status produk MSI: 5 = terpasang, -1 = tidak dikenal.
function StatusMsi([string]$kode) {
    $wi = New-Object -ComObject WindowsInstaller.Installer
    return [int]$wi.GetType().InvokeMember('ProductState', 'GetProperty', $null, $wi, @($kode))
}

# Salin MSI aplikasi Adrenalin lama dari cache Windows, supaya bisa dikembalikan kalau
# penggantinya gagal dipasang. Diekstrak sekali untuk memastikan isinya lengkap (tidak
# bergantung pada file sumber yang sudah tidak ada). '' kalau tidak bisa dicadangkan.
function CadangkanMsi([string]$kode) {
    $msiexec = "$env:SystemRoot\System32\msiexec.exe"
    $salinan = Join-Path $Kerja 'adrenalin-lama.msi'
    $uji = Join-Path $Kerja 'uji-lama'
    try {
        $wi = New-Object -ComObject WindowsInstaller.Installer
        $asal = [string]$wi.GetType().InvokeMember('ProductInfo', 'GetProperty', $null, $wi, @($kode, 'LocalPackage'))
        if (-not $asal) { throw 'paketnya tidak ada di cache Windows' }
        Copy-Item -LiteralPath $asal -Destination $salinan -Force
        if (Test-Path -LiteralPath $uji) { Remove-Item -LiteralPath $uji -Recurse -Force }
        $k = Jalankan $msiexec "/a `"$salinan`" /qn TARGETDIR=`"$uji`"" $Kerja
        if ($k -ne 0) { throw "isinya tidak lengkap (kode $k)" }
        if (-not (Cari $uji 'RadeonSoftware.exe')) { throw 'RadeonSoftware.exe tidak ada di dalamnya' }
        return $salinan
    } catch {
        if ($script:Macet) { throw }
        Tulis "   versi lama tidak bisa dicadangkan: $($_.Exception.Message)" 'DarkYellow'
        return ''
    } finally { Remove-Item -LiteralPath $uji -Recurse -Force -ErrorAction SilentlyContinue }
}

# Pasang kembali aplikasi Adrenalin lama. Mengembalikan keterangan hasilnya.
function PulihkanAdrenalin([string]$msi) {
    if ($script:Macet) { return "Versi lama belum dikembalikan; paketnya ada di $msi." }
    $msiexec = "$env:SystemRoot\System32\msiexec.exe"
    Tulis '   mengembalikan aplikasi Adrenalin versi lama...' 'DarkYellow'
    try {
        if ((StatusMsi $AdrProduk) -eq 5) { $null = Jalankan $msiexec "/x $AdrProduk /qn /norestart REBOOT=ReallySuppress" $Kerja }
        $k = Jalankan $msiexec "/i `"$msi`" /qn /norestart /l*v `"$(Join-Path $Kerja 'msipulih.log')`" REBOOT=ReallySuppress MSIFASTINSTALL=3" $Kerja
        Tulis "   kode keluar: $k"
        if ($KodeSukses -contains $k -and (CariAdrenalin).Ada) {
            if ($k -ne 0) { $script:PerluRestart = $true }
            return 'Versi lama sudah dikembalikan.'
        }
        return "Versi lama gagal dikembalikan (kode $k); paketnya ada di $msi."
    } catch { return "Versi lama gagal dikembalikan ($($_.Exception.Message)); paketnya ada di $msi." }
}

function PasangAdrenalin {
    if (-not (CekGpu)) {
        $pesan = 'Driver APU dari Valve belum aktif; Adrenalin tidak bisa jalan tanpa driver itu.'
        if (-not $HanyaAdrenalin) { throw $pesan }
        Tulis "   $pesan Pasang dulu dengan DriverSD.exe." 'DarkYellow'
        if (-not (Tanya '   Tetap lanjut? (y/N)' $false)) { throw 'dibatalkan' }
    }

    $a = CariAdrenalin
    if ($a.Ada -and $a.Kode -eq $AdrProduk) {
        Tulis '   Adrenalin 23.9.1 sudah terpasang'
    } else {
        $paket = Join-Path $Kerja 'adrenalin.exe'
        $zipMsi = Join-Path $Kerja '7z.msi'
        $dirZip = Join-Path $Kerja '7z'
        $dirCcc = Join-Path $Kerja 'ccc'
        $dirMsi = Join-Path $Kerja 'cnext'
        foreach ($f in $dirZip, $dirCcc, $dirMsi) { if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f -Recurse -Force } }

        Tulis '   paket resmi AMD 23.9.1 (656 MB)'
        if (-not (AmbilOffline $AdrNama $paket $AdrHash)) {
            Tulis '   mengunduh...'
            UnduhPasti $AdrUrl $paket $AdrUkuran $AdrHash 'https://www.amd.com/'
        }
        Tulis '   7-Zip (alat ekstrak)'
        if (-not (AmbilOffline (Split-Path $ZipUrl -Leaf) $zipMsi $ZipHash)) {
            Tulis '   mengunduh...'
            UnduhPasti $ZipUrl $zipMsi $ZipUkuran $ZipHash
        }

        Tulis '   mengekstrak aplikasi Adrenalin...'
        $msiexec = "$env:SystemRoot\System32\msiexec.exe"
        CekKode (Jalankan $msiexec "/a `"$zipMsi`" /qn TARGETDIR=`"$dirZip`"" $Kerja) '7-Zip'
        $z = Cari $dirZip '7z.exe'
        if (-not $z) { throw '7z.exe tidak ditemukan setelah ekstrak.' }
        CekKode (Jalankan $z.FullName "e `"$paket`" -r ccc2_install.exe `"-o$dirCcc`" -y -bso0 -bsp0" $Kerja) '7-Zip'
        $ccc = Cari $dirCcc 'ccc2_install.exe'
        if (-not $ccc) { throw 'ccc2_install.exe tidak ditemukan di paket AMD.' }
        CekKode (Jalankan $z.FullName "e `"$($ccc.FullName)`" -r ccc-next64.msi VC_redist.x64.exe `"-o$dirMsi`" -y -bso0 -bsp0" $Kerja) '7-Zip'
        $msi = Cari $dirMsi 'ccc-next64.msi'
        if (-not $msi) { throw 'ccc-next64.msi tidak ditemukan di paket AMD.' }

        # Runtime Visual C++ dari paket AMD. 1638 = versi yang lebih baru sudah ada.
        $vc = Cari $dirMsi 'VC_redist.x64.exe'
        if ($vc) {
            Tulis '   memasang Visual C++ runtime (senyap)...'
            $kode = Jalankan $vc.FullName '/q /norestart' $dirMsi
            Tulis "   kode keluar: $kode"
            if ($kode -eq 3010) { $script:PerluRestart = $true }
            elseif ($kode -ne 0 -and $kode -ne 1638) { Tulis '   Visual C++ runtime gagal dipasang; lanjut.' 'DarkYellow' }
        }

        # Adrenalin versi lain memakai folder yang sama: lepas dulu supaya tidak bercampur.
        $cadangan = ''
        if ($a.Kode -match '^\{[0-9A-Fa-f-]{36}\}$' -and $a.Kode -ne $AdrProduk -and (StatusMsi $a.Kode) -eq 5) {
            Remove-Item -LiteralPath $dirCcc -Recurse -Force -ErrorAction SilentlyContinue   # tidak dipakai lagi
            Tulis "   mencadangkan aplikasi Adrenalin versi lain $($a.Kode)..."
            $cadangan = CadangkanMsi $a.Kode
            if (-not $cadangan -and -not (Tanya '   Versi lama tidak bisa dikembalikan kalau pemasangan gagal. Tetap ganti? (y/N)' $false)) {
                throw 'versi lama tidak diganti karena tidak bisa dicadangkan'
            }
            Tulis "   melepas aplikasi Adrenalin versi lain $($a.Kode)..."
            $kode = Jalankan $msiexec "/x $($a.Kode) /qn /norestart REBOOT=ReallySuppress" $Kerja
            Tulis "   kode keluar: $kode"
            if ($kode -ne 1605 -and $KodeSukses -notcontains $kode) { throw "Adrenalin versi lama tidak bisa dilepas (kode $kode)." }
            if ($kode -eq 3010 -or $kode -eq 1641) { $script:PerluRestart = $true }
        }

        # Opsi sama dengan yang dipakai installer AMD sendiri (ccc-next64.json).
        try {
            PasangMsi $msi.FullName 'adrenalin' 'REBOOT=ReallySuppress MSIFASTINSTALL=3'
            $a = CariAdrenalin
            if (-not $a.Ada) { throw 'RadeonSoftware.exe tidak ditemukan setelah pemasangan.' }
        } catch {
            $galat = $_.Exception.Message
            if ($cadangan) { $galat = "$($galat.TrimEnd('.')). $(PulihkanAdrenalin $cadangan)" }
            throw $galat
        }
    }

    Tulis "   Adrenalin: $((Get-Item -LiteralPath $a.Exe).VersionInfo.FileVersion)  [$($a.Exe)]"
    try {
        # Pembaruan otomatis dimatikan: driver Adrenalin umum tidak mendukung GPU Steam Deck.
        $cn = 'HKCU:\Software\AMD\CN'
        if (-not (Test-Path -LiteralPath $cn)) { New-Item -Path $cn -Force | Out-Null }
        New-ItemProperty -LiteralPath $cn -Name 'AutoUpdate' -Value 0 -PropertyType DWord -Force | Out-Null
    } catch { Tulis "   pembaruan otomatis tidak bisa dimatikan: $($_.Exception.Message)" 'DarkYellow' }
    try { PintasanAdrenalin $a.Exe }
    catch { Tulis "   pintasan Start Menu gagal dibuat: $($_.Exception.Message)" 'DarkYellow' }
}

# MSI Adrenalin hanya membuat pintasan bernama "AMD Settings"; tambahkan yang namanya
# sama dengan aplikasinya supaya mudah dicari.
function PintasanAdrenalin([string]$exe) {
    $menu = [Environment]::GetFolderPath('CommonPrograms')
    $shell = New-Object -ComObject WScript.Shell
    # Pintasan lama bisa menunjuk ke aplikasi lain atau yang sudah dihapus; cek tujuannya.
    foreach ($p in @(Get-ChildItem -LiteralPath $menu -Recurse -File -Filter 'AMD Software*.lnk' -ErrorAction SilentlyContinue)) {
        if ([string]$shell.CreateShortcut($p.FullName).TargetPath -eq $exe) { Tulis "   pintasan Start Menu: $($p.BaseName)"; return }
    }
    $l = $shell.CreateShortcut((Join-Path $menu 'AMD Software Adrenalin Edition.lnk'))
    $l.TargetPath = $exe
    $l.WorkingDirectory = Split-Path $exe -Parent
    $l.Save()
    Tulis '   pintasan "AMD Software Adrenalin Edition" dibuat di Start Menu'
}

# Driver USB Android (ADB) resmi Google r13. Lisensi Android SDK tidak mengizinkan
# paketnya dibagikan ulang, jadi selalu diunduh dari Google (SHA256 tetap).
$AdbNama = 'usb_driver_r13-windows.zip'
$AdbUrl  = "https://dl.google.com/android/repository/$AdbNama"
$AdbHash = '360b01d3dfb6c41621a3a64ae570dfac2c9a40cca1b5a1f136ae90d02f5e9e0b'

# Perangkat Android palsu: dibuat manual oleh installer ADB lama (ID diawali ROOT\, bukan
# USB\), jadi tidak punya perangkat keras dan selalu bertanda seru (kode 10). Driver apa
# pun tidak bisa memperbaikinya; harus dihapus. HP yang asli selalu ber-ID USB\.
function AdbPalsu {
    @(Get-CimInstance Win32_PnPEntity | Where-Object {
        $_.PNPDeviceID -like 'ROOT\ANDROIDUSBDEVICECLASS\*' -and $null -ne $_.ConfigManagerErrorCode -and $_.ConfigManagerErrorCode -ne 0 })
}

function BuangAdbPalsu {
    $palsu = @(AdbPalsu)
    if ($palsu.Count -eq 0) { Tulis '   tidak ada perangkat Android palsu'; return }
    $restart = $false
    foreach ($p in $palsu) {
        Tulis "   menghapus perangkat palsu: $($p.Name)  |  kode $($p.ConfigManagerErrorCode)  [$($p.PNPDeviceID)]"
        $kode = Pnputil @('/remove-device', $p.PNPDeviceID)
        if ($kode -eq 3010 -or $kode -eq 1641) { $restart = $true }
    }
    $sisa = @(AdbPalsu)
    if ($sisa.Count -eq 0) { Tulis '   perangkat palsu sudah dihapus' 'Green'; return }
    if (-not $restart) { throw "$($sisa.Count) perangkat Android palsu tidak bisa dihapus. Hapus lewat Device Manager (klik kanan, Uninstall device)." }
    $script:PerluRestart = $true
    Tulis '   perangkat palsu hilang sesudah restart' 'DarkYellow'
}

function PasangAdb {
    BuangAdbPalsu
    $zip = Join-Path $Kerja $AdbNama
    if (-not (AmbilOffline $AdbNama $zip $AdbHash)) {
        if (-not (Terjangkau $AdbUrl)) {
            Catat 'dilewati' 'driver USB Google tidak dipasang: server Google tidak terjangkau dan paketnya tidak ada di folder offline (Unduh-ADB.bat)'
            return
        }
        Tulis '   mengunduh driver USB resmi Google (9 MB)...'
        Unduh $AdbUrl $zip
        PastikanHash $zip $AdbHash
    }
    $folder = Join-Path $Kerja 'xadb'
    Ekstrak $zip $folder
    $inf = Cari $folder 'android_winusb.inf'
    $cat = Cari $folder 'androidwinusba64.cat'
    if (-not $inf -or -not $cat) { throw "isi $AdbNama tidak lengkap" }
    $ttd = Get-AuthenticodeSignature -LiteralPath $cat.FullName
    if ($ttd.Status -ne 'Valid' -or $ttd.SignerCertificate.Subject -notlike '*O=Google LLC*') {
        throw "tanda tangan driver USB Google tidak valid ($($ttd.Status))"
    }
    # Driver ini ditandatangani Google, bukan Microsoft, jadi Windows menampilkan dialog
    # konfirmasi. Penerbitnya dipercaya hanya selama pemasangan, lalu dikembalikan.
    $toko = New-Object Security.Cryptography.X509Certificates.X509Store('TrustedPublisher', 'LocalMachine')
    $toko.Open('ReadWrite')
    try {
        $baru = -not $toko.Certificates.Contains($ttd.SignerCertificate)
        if ($baru) { $toko.Add($ttd.SignerCertificate) }
        try { PasangInf $inf.FullName }
        finally { if ($baru) { $toko.Remove($ttd.SignerCertificate) } }
    } finally { $toko.Close() }
}

function Tanya([string]$pesan, [bool]$bawaan) {
    $j = Read-Host $pesan
    if ([string]::IsNullOrWhiteSpace($j)) { return $bawaan }
    return ($j.Trim() -match '^[yY]')
}

# ---------------------------------------------------------------- mulai
try { $Host.UI.RawUI.WindowTitle = "DriverSD $Versi" } catch { }
try { Clear-Host } catch { }

Write-Host '=============================================' -ForegroundColor Cyan
if ($Cek)                { Write-Host '   DriverSD - Periksa hasil pemasangan' -ForegroundColor Cyan }
elseif ($HanyaTools)     { Write-Host '   DriverSD - Steam Deck Tools'       -ForegroundColor Cyan }
elseif ($HanyaAdrenalin) { Write-Host '   DriverSD - AMD Software Adrenalin' -ForegroundColor Cyan }
elseif ($HanyaAdb)       { Write-Host '   DriverSD - Driver USB Android (ADB)' -ForegroundColor Cyan }
else                     { Write-Host '   DriverSD - Driver Windows Steam Deck LCD' -ForegroundColor Cyan }
Write-Host "   Versi: $Versi" -ForegroundColor Cyan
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
if (([int][bool]$HanyaTools + [int][bool]$HanyaAdrenalin + [int][bool]$HanyaAdb) -gt 1 -or
    ($HanyaTools -and $TanpaTools) -or ($HanyaAdrenalin -and $TanpaAdrenalin) -or ($HanyaAdb -and $TanpaAdb) -or
    ($Cek -and ($HanyaTools -or $HanyaAdrenalin -or $HanyaAdb -or $TanpaTools -or $TanpaAdrenalin -or $TanpaAdb))) {
    Write-Host 'Kombinasi opsi -Cek, -Hanya... dan -Tanpa... ini tidak bisa dipakai bersamaan.' -ForegroundColor Red
    exit 1
}

New-Item -ItemType Directory -Path $Kerja -Force | Out-Null
Tulis ('--- mulai {0:yyyy-MM-dd HH:mm:ss} ---' -f (Get-Date))
Tulis "DriverSD: $Versi"

# Cek perangkat: Steam Deck LCD = model "Jupiter", BIOS F7A...; OLED = "Galileo", F7G...
$model = ''; $bios = ''
try { $model = [string](Get-CimInstance Win32_ComputerSystem).Model } catch { }
try { $bios  = [string](Get-CimInstance Win32_BIOS).SMBIOSBIOSVersion } catch { }
Tulis "Perangkat: $model  |  BIOS: $bios"
try {
    $os = Get-CimInstance Win32_OperatingSystem
    Tulis ('Windows: {0} build {1}  |  terakhir dinyalakan {2:yyyy-MM-dd HH:mm:ss}' -f $os.Caption, $os.BuildNumber, $os.LastBootUpTime)
} catch { }
if ($model -like '*Galileo*' -or $bios -like 'F7G*') {
    Tulis 'PERINGATAN: ini terlihat seperti Steam Deck OLED. Driver ini untuk LCD.' 'Red'
    if (-not (Tanya 'Tetap lanjut? (y/N)' $false)) { exit 1 }
} elseif ($model -notlike '*Jupiter*' -and $bios -notlike 'F7A*') {
    Tulis 'PERINGATAN: perangkat tidak dikenali sebagai Steam Deck LCD.' 'DarkYellow'
    if (-not (Tanya 'Tetap lanjut? (y/N)' $false)) { exit 1 }
}

# Periksa saja: tidak memasang, mengunduh, atau menghapus apa pun.
if ($Cek) {
    foreach ($c in @(
        @{ Nama = 'GPU';              Uji = { CekGpu };  Galat = 'GPU belum memakai driver AMD dari Valve.' }
        @{ Nama = 'Wi-Fi';            Uji = { CekWifi }; Galat = 'adaptor Wi-Fi belum memakai driver Realtek.' }
        @{ Nama = 'Pembaca kartu SD'; Uji = { CekSd };   Galat = 'pembaca kartu SD belum memakai driver BayHub.' }
        @{ Nama = 'Steam Deck Tools'; Uji = { $k = @(ToolsKurang); if ($k.Count -gt 0) { Tulis "   tidak ada: $($k -join ', ')" 'DarkYellow' }; $k.Count -eq 0 }; Galat = 'Steam Deck Tools belum lengkap (abaikan kalau memang tidak dipasang).' }
    )) {
        Tulis "`n>> $($c.Nama)" 'Cyan'
        Langkah $c.Nama {
            if (-not (& $c.Uji)) { throw $c.Galat }
            if ($script:PerluRestart) { throw 'perangkat belum aktif. Restart Windows kalau belum, lalu periksa lagi.' }
        }
    }
    $kini = PerangkatBermasalah
    Tulis ''
    if ($kini.Ok -and $kini.Daftar.Count -eq 0) { Tulis 'Device Manager: tidak ada perangkat bermasalah.' 'Green' }
    elseif ($kini.Ok) {
        Tulis "Device Manager: $($kini.Daftar.Count) perangkat bermasalah:" 'DarkYellow'
        foreach ($b in $kini.Daftar) { Tulis "   kode $($b.Kode): $($b.Nama)  [$($b.Id)]" 'DarkYellow' }
    }
    $buruk = @($script:Hasil | Where-Object { $_.Status -ne 'terpasang' })
    if ($buruk.Count -eq 0) { Tulis 'Semua yang diperiksa normal.' 'Green' }
    else { Tulis ('Perlu dilihat: ' + (($buruk | ForEach-Object { "$($_.Nama) ($($_.Status))" }) -join ', ')) 'Yellow' }
    Tulis "Log: $Log"
    if ($buruk.Count -gt 0) { exit 1 }
    exit 0
}

$pakaiTools     = -not $TanpaTools -and -not $HanyaAdrenalin -and -not $HanyaAdb
$pakaiAdrenalin = -not $TanpaAdrenalin -and -not $HanyaTools -and -not $HanyaAdb
$pakaiAdb       = -not $TanpaAdb -and -not $HanyaTools -and -not $HanyaAdrenalin
if ($HanyaTools -or $HanyaAdrenalin -or $HanyaAdb) { $Driver = @() }

Tulis "Folder kerja: $Kerja"
$adaOffline = Test-Path -LiteralPath $Offline -PathType Container
if ($adaOffline) { Tulis "Paket offline: $Offline" 'Green' }

# Server yang benar-benar dibutuhkan: hanya untuk paket yang tidak ada di folder offline.
$adr = CariAdrenalin
$butuh = @()
foreach ($d in $Driver) { if (-not (AdaPaket ([Uri]::UnescapeDataString($d.Zip)))) { $butuh += @{ Nama = $d.Nama; Url = "$Base/$($d.Zip)" } } }
if ($pakaiAdb -and -not (AdaPaket $AdbNama)) { $butuh += @{ Nama = 'ADB'; Url = $AdbUrl } }
if ($pakaiAdrenalin -and -not ($adr.Ada -and $adr.Kode -eq $AdrProduk)) {
    if (-not (AdaPaket $AdrNama)) { $butuh += @{ Nama = 'Adrenalin'; Url = $AdrUrl } }
    if (-not (AdaPaket (Split-Path $ZipUrl -Leaf))) { $butuh += @{ Nama = 'Adrenalin (7-Zip)'; Url = 'https://github.com/' } }
}
if ($pakaiTools -and -not (AdaPaket $SdtFile)) { $butuh += @{ Nama = 'Steam Deck Tools'; Url = 'https://github.com/' } }
$putus = @($butuh | Where-Object { -not (Terjangkau $_.Url) })

if ($butuh.Count -eq 0) {
    if ($adaOffline) { Tulis 'Semua paket ada di folder offline; internet tidak dipakai.' 'Green' }
} elseif ($putus.Count -eq $butuh.Count) {
    if ($adaOffline) { Tulis 'Tidak ada internet: memakai paket offline saja.' 'Yellow' }
    else {
        Tulis 'Tidak ada internet, dan folder "offline" tidak ada di sebelah program ini.' 'Red'
        Tulis 'Sambungkan internet, atau pakai DriverSD-Offline.zip (ekstrak dulu semua isinya).' 'Yellow'
        if (-not (Tanya 'Tetap lanjut? (y/N)' $false)) { exit 1 }
    }
} elseif ($putus.Count -gt 0) {
    foreach ($g in @($putus | Group-Object { ([Uri]$_.Url).Host })) {
        Tulis "Server $($g.Name) tidak terjangkau; dibutuhkan untuk: $(($g.Group | ForEach-Object { $_.Nama }) -join ', '). Yang lain tetap dilanjutkan." 'Yellow'
    }
}
# Paket AMD tidak ikut di DriverSD-Offline.zip; tanpa file itu, lewati saja.
if ($pakaiAdrenalin -and -not $HanyaAdrenalin -and $adaOffline -and -not $adr.Ada -and -not (AdaPaket $AdrNama) -and -not (Terjangkau $AdrUrl)) {
    Tulis 'AMD Adrenalin dilewati karena paketnya tidak ada. Pasang nanti dengan DriverSD-Adrenalin.exe.' 'Yellow'
    $pakaiAdrenalin = $false
    $script:Hasil += @{ Nama = 'AMD Software Adrenalin'; Status = 'dilewati'; Alasan = 'paketnya tidak ada; pasang nanti dengan DriverSD-Adrenalin.exe' }
}

# Ruang kosong (GB) termasuk hasil ekstrak sementara, dan ukuran unduhan (MB).
$perlu = 0; $unduhan = 0
if ($Driver.Count -gt 0) { $perlu += 3;   $unduhan += 700 }
if ($pakaiAdrenalin)     { $perlu += 2;   $unduhan += 660 }
if ($pakaiTools)         { $perlu += 1;   $unduhan += 100 }
if ($pakaiAdb)           { $perlu += 0.1; $unduhan += 9 }
$bebas = $null
try { $bebas = (Get-PSDrive -Name (Split-Path -Qualifier $Kerja).TrimEnd(':')).Free } catch { }
if ($null -eq $bebas) {
    Tulis ('Ruang kosong tidak bisa dibaca. Pastikan ada minimal {0:N1} GB.' -f $perlu) 'Yellow'
} elseif ($bebas -lt $perlu * 1GB) {
    Tulis ('Ruang kosong di {0} hanya {1:N1} GB, perlu minimal {2:N1} GB.' -f (Split-Path -Qualifier $Kerja), ($bebas / 1GB), $perlu) 'Red'
    if (-not (Tanya 'Tetap lanjut? (y/N)' $false)) { exit 1 }
}
if ($butuh.Count -gt 0 -and -not $adaOffline) { Tulis "Unduhan sekitar $unduhan MB." 'Yellow' }
Tulis 'Jangan tutup jendela ini sampai selesai.' 'Yellow'
if ($Driver.Count -gt 0) {
    Tulis 'Semua driver dipasang senyap. Layar bisa berkedip/hitam sebentar saat driver APU dipasang.' 'Yellow'
}
if ($pakaiTools) {
    Tulis 'Steam Deck Tools ikut dipasang (kipas, TDP, overlay FPS, controller).' 'Yellow'
    Tulis 'Untuk game online ber-anti-cheat: matikan fitur kernel di aplikasinya (lihat README).' 'Yellow'
}

$awal = PerangkatBermasalah
$total = $Driver.Count + [int]$pakaiAdb + [int]$pakaiAdrenalin + [int]$pakaiTools
$i = 0
foreach ($d in $Driver) {
    $i++
    Tulis "`n>> [$i/$total] $($d.Nama)" 'Cyan'
    Langkah $d.Nama { Pasang $d $i }
}

if ($pakaiAdb) {
    $i++
    Tulis "`n>> [$i/$total] Driver USB Android (ADB)" 'Cyan'
    Langkah 'Driver USB Android (ADB)' { PasangAdb }
}

if ($pakaiAdrenalin) {
    $i++
    Tulis "`n>> [$i/$total] AMD Software Adrenalin 23.9.1" 'Cyan'
    Langkah 'AMD Software Adrenalin' { PasangAdrenalin }
}

if ($pakaiTools) {
    $i++
    Tulis "`n>> [$i/$total] Steam Deck Tools (ayufan)" 'Cyan'
    Langkah 'Steam Deck Tools' { PasangTools; AturRtss }
}

Tulis "`n=============================================" 'Cyan'
# Device Manager diperiksa dulu supaya hasilnya ikut di ringkasan.
$masalahBaru = 0
if ($Driver.Count -gt 0 -or $HanyaAdb) { $masalahBaru = CekPerangkat $awal }

$gagal = @($script:Hasil | Where-Object { $_.Status -eq 'gagal' })
$lewat = @($script:Hasil | Where-Object { $_.Status -eq 'dilewati' })
$ragu  = @($script:Hasil | Where-Object { $_.Status -eq 'belum terverifikasi' })
$tunda = @($script:Hasil | Where-Object { $_.Status -eq 'perlu restart' })
Tulis 'Ringkasan:' 'Cyan'
foreach ($h in $script:Hasil) {
    $warna = 'Green'
    if ($h.Status -eq 'gagal') { $warna = 'Red' } elseif ($h.Status -notin 'terpasang', 'perlu restart') { $warna = 'Yellow' }
    $ket = ''; if ($h.Alasan) { $ket = " - $($h.Alasan)" }
    Tulis "   $($h.Nama): $($h.Status)$ket" $warna
}

if ($gagal.Count -gt 0) {
    Tulis ('Gagal: ' + (($gagal | ForEach-Object { $_.Nama }) -join ', ') + '. Jalankan ulang untuk mencoba lagi (file yang sudah lengkap tidak diunduh ulang).') 'Red'
} else {
    if ($lewat.Count -gt 0 -or $ragu.Count -gt 0) { Tulis 'Selesai tanpa kegagalan, tapi belum semuanya terpasang atau terverifikasi (lihat ringkasan).' 'Yellow' }
    elseif ($masalahBaru -ne 0) { Tulis 'Semua langkah selesai, tapi Device Manager perlu dilihat lagi sesudah restart.' 'Yellow' }
    elseif ($tunda.Count -gt 0) { Tulis 'Semua selesai terpasang. Restart Windows untuk mengaktifkannya.' 'Green' }
    else { Tulis 'Semua selesai terpasang.' 'Green' }
    # Bersihkan file unduhan dan hasil ekstrak; semua file log tetap disimpan.
    Get-ChildItem -LiteralPath $Kerja -Force |
        Where-Object { $_.PSIsContainer -or $_.Extension -ine '.log' } |
        ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }
}
if ($Driver.Count -gt 0) { Tulis 'Sesudah restart, hasilnya bisa diperiksa dengan: DriverSD.exe -Cek' }
Tulis "Log: $Log"

if ($script:Macet) {
    Tulis 'Masih ada installer yang berjalan. Jangan restart sebelum installer itu selesai.' 'Yellow'
} elseif (-not $TanpaRestart -and ($Driver.Count -gt 0 -or $script:PerluRestart)) {
    # Enter saja = tidak, dan tanpa -Force: pekerjaan yang belum disimpan tidak boleh hilang.
    if (Tanya "`nSimpan dulu pekerjaan yang terbuka. Restart Windows sekarang? (y/N)" $false) {
        try { Restart-Computer }
        catch { Tulis "Windows tidak bisa direstart otomatis: $($_.Exception.Message) Restart lewat Start Menu." 'Yellow' }
    } else { Tulis 'Jangan lupa restart Windows supaya driver aktif.' 'Yellow' }
}

# Gagal juga kalau satu-satunya komponen yang diminta ternyata tidak terpasang.
if ($gagal.Count -gt 0 -or $script:Macet -or ($lewat.Count -gt 0 -and $total -eq 1)) { exit 1 }
exit 0
