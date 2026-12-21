# DriverSD - installer driver Windows sekali klik untuk Steam Deck LCD
# Sumber driver: https://help.steampowered.com/id/faqs/view/6121-ECCD-D643-BAA8
# Steam Deck Tools (opsional): https://steam-deck-tools.ayufan.dev/
#Requires -Version 5.1

param(
    [switch]$TanpaTools,   # lewati Steam Deck Tools
    [switch]$DenganTools,  # pasang Steam Deck Tools tanpa bertanya
    [switch]$TanpaRestart  # jangan tawarkan restart di akhir
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Base  = 'https://steamdeck-packages.steamos.cloud/misc/windows/drivers'
$Kerja = Join-Path $env:TEMP 'DriverSD'
$Log   = Join-Path $Kerja 'DriverSD.log'

# Urutan mengikuti saran Valve: APU dulu (diperlukan juga untuk audio).
$Driver = @(
    @{ Nama = 'APU (grafis)';       Zip = 'Aerith_Sephiroth_Windows_Driver_2309131113.zip';                     Jenis = 'exe'; File = 'setup.exe';        Arg = '' }
    @{ Nama = 'Wi-Fi';              Zip = 'RTLWlanE_WindowsDriver_2024.0.10.137_Drv_3.00.0039_Win11.L.zip';      Jenis = 'exe'; File = 'Setup.exe';        Arg = '/s' }
    @{ Nama = 'Bluetooth';          Zip = 'RTBlueR_FilterDriver_1041.3005_1201.2021_new_L.zip';                  Jenis = 'cmd'; File = 'InstallDriver.cmd'; Arg = '' }
    @{ Nama = 'Pembaca kartu SD';   Zip = 'BayHub_SD_STOR_installV3.4.01.89_W10W11_logoed_20220228.zip';         Jenis = 'exe'; File = 'setup.exe';        Arg = '' }
    @{ Nama = 'Audio 1/2';          Zip = 'cs35l41-V1.2.1.0.zip';                                               Jenis = 'inf'; File = 'cs35l41.inf';      Arg = '' }
    @{ Nama = 'Audio 2/2';          Zip = 'NAU88L21_x64_1.0.6.0_WHQL%20-%20DUA_BIQ_WHQL.zip';                   Jenis = 'inf'; File = 'NAU88L21.inf';     Arg = '' }
)

function Tulis($teks, $warna = 'Gray') {
    Write-Host $teks -ForegroundColor $warna
    Add-Content -Path $Log -Value ("[{0:HH:mm:ss}] {1}" -f (Get-Date), $teks)
}

function Unduh($url, $tujuan) {
    if (Test-Path $tujuan) {
        try {
            $ukuran = [int64](Invoke-WebRequest -Uri $url -Method Head -UseBasicParsing).Headers['Content-Length']
            if ($ukuran -gt 0 -and (Get-Item $tujuan).Length -eq $ukuran) { Tulis "   sudah ada, lewati unduhan"; return }
        } catch { }
        Remove-Item $tujuan -Force
    }
    try {
        Start-BitsTransfer -Source $url -Destination $tujuan -DisplayName 'DriverSD' -Description (Split-Path $tujuan -Leaf)
    } catch {
        Tulis "   BITS gagal, pakai Invoke-WebRequest..." 'DarkYellow'
        Invoke-WebRequest -Uri $url -OutFile $tujuan -UseBasicParsing
    }
}

# Cari file dengan nama tertentu; ambil yang paling dangkal letaknya.
function Cari($folder, $nama) {
    Get-ChildItem -Path $folder -Recurse -File -Filter $nama |
        Sort-Object { ($_.FullName -split '[\\/]').Count } |
        Select-Object -First 1
}

function Pasang($d) {
    $zip    = Join-Path $Kerja ([Uri]::UnescapeDataString($d.Zip))
    $folder = $zip -replace '\.zip$', ''

    Tulis "   mengunduh..."
    Unduh "$Base/$($d.Zip)" $zip

    Tulis "   mengekstrak..."
    if (Test-Path $folder) { Remove-Item $folder -Recurse -Force }
    Expand-Archive -Path $zip -DestinationPath $folder -Force

    $f = Cari $folder $d.File
    if (-not $f) { throw "File $($d.File) tidak ditemukan di dalam $($d.Zip)" }

    Tulis "   memasang ($($f.Name))..."
    switch ($d.Jenis) {
        'exe' {
            $p = if ($d.Arg) { Start-Process $f.FullName -ArgumentList $d.Arg -WorkingDirectory $f.DirectoryName -Wait -PassThru }
                 else        { Start-Process $f.FullName -WorkingDirectory $f.DirectoryName -Wait -PassThru }
            Tulis "   kode keluar: $($p.ExitCode)"
        }
        'cmd' {
            $p = Start-Process cmd.exe -ArgumentList "/c `"$($f.FullName)`"" -WorkingDirectory $f.DirectoryName -Wait -PassThru
            Tulis "   kode keluar: $($p.ExitCode)"
        }
        'inf' {
            $out = & pnputil.exe /add-driver $f.FullName /install 2>&1
            $out | ForEach-Object { Add-Content -Path $Log -Value "      $_" }
            Tulis "   kode keluar pnputil: $LASTEXITCODE"
        }
    }
}

function PasangTools {
    Tulis "`n>> Steam Deck Tools (ayufan)" 'Cyan'
    $rilis = Invoke-RestMethod -Uri 'https://api.github.com/repos/ayufan/steam-deck-tools/releases/latest' -UseBasicParsing -Headers @{ 'User-Agent' = 'DriverSD' }
    $aset  = $rilis.assets | Where-Object { $_.name -like '*-setup.exe' } | Select-Object -First 1
    if (-not $aset) { throw 'Installer Steam Deck Tools tidak ditemukan di rilis terbaru.' }
    Tulis "   versi $($rilis.tag_name)"
    $exe = Join-Path $Kerja $aset.name
    Unduh $aset.browser_download_url $exe
    Tulis "   menjalankan installer..."
    Start-Process $exe -Wait
}

# ---------------------------------------------------------------- mulai
New-Item -ItemType Directory -Path $Kerja -Force | Out-Null
Clear-Host
Tulis '=============================================' 'Cyan'
Tulis '   DriverSD - Driver Windows Steam Deck LCD'   'Cyan'
Tulis '=============================================' 'Cyan'

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) { Tulis 'Harus dijalankan sebagai Administrator. Jalankan Install-SD.bat.' 'Red'; exit 1 }

# Cek perangkat: Steam Deck LCD = model "Jupiter", BIOS F7A...
$model = (Get-CimInstance Win32_ComputerSystem).Model
$bios  = (Get-CimInstance Win32_BIOS).SMBIOSBIOSVersion
Tulis "Perangkat: $model  |  BIOS: $bios"
if ($model -like '*Galileo*' -or $bios -like 'F7G*') {
    Tulis 'PERINGATAN: ini terlihat seperti Steam Deck OLED. Driver ini untuk LCD.' 'Red'
    if ((Read-Host 'Tetap lanjut? (y/N)') -notmatch '^[yY]') { exit 1 }
} elseif ($model -notlike '*Jupiter*' -and $bios -notlike 'F7A*') {
    Tulis 'PERINGATAN: perangkat tidak dikenali sebagai Steam Deck LCD.' 'DarkYellow'
    if ((Read-Host 'Tetap lanjut? (y/N)') -notmatch '^[yY]') { exit 1 }
}

$pakaiTools = $DenganTools
if (-not $TanpaTools -and -not $DenganTools) {
    $pakaiTools = (Read-Host "`nPasang juga Steam Deck Tools (kontrol kipas, TDP, overlay FPS, tombol sebagai controller)? (Y/n)") -notmatch '^[nN]'
}

Tulis "`nUnduhan total sekitar 750 MB. Folder kerja: $Kerja"
Tulis 'Installer APU dan kartu SD akan membuka jendela sendiri: klik saja Next/Install sampai selesai.' 'Yellow'

$gagal = @()
$i = 0
foreach ($d in $Driver) {
    $i++
    Tulis "`n>> [$i/$($Driver.Count)] $($d.Nama)" 'Cyan'
    try { Pasang $d; Tulis '   selesai' 'Green' }
    catch { Tulis "   GAGAL: $($_.Exception.Message)" 'Red'; $gagal += $d.Nama }
}

if ($pakaiTools) {
    try { PasangTools; Tulis '   selesai' 'Green' }
    catch { Tulis "   GAGAL: $($_.Exception.Message)" 'Red'; $gagal += 'Steam Deck Tools' }
}

Tulis "`n=============================================" 'Cyan'
if ($gagal.Count -eq 0) { Tulis 'Semua driver terpasang.' 'Green' }
else { Tulis ("Gagal: " + ($gagal -join ', ') + ". Jalankan ulang Install-SD.bat untuk mencoba lagi.") 'Red' }
Tulis "Log: $Log"

if (-not $TanpaRestart) {
    if ((Read-Host "`nRestart sekarang agar driver aktif? (Y/n)") -notmatch '^[nN]') { Restart-Computer -Force }
}
