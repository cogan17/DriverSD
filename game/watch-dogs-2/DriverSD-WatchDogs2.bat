@echo off
:: DriverSD - perbaikan Watch Dogs 2 (Steam) untuk Steam Deck LCD di Windows.
:: Hanya untuk main sendiri (offline). TIDAK BISA multiplayer.
:: Klik dua kali untuk memasang atau memperbaiki. Buka lagi untuk melepas.
title DriverSD - Watch Dogs 2
set "WD2_FILE=%~f0"
if "%~1"=="admin" goto mulai
set "WD2_PILIH=%~1"
fltmc >nul 2>&1
if not errorlevel 1 goto mulai
powershell -NoProfile -Command "Start-Process -FilePath $env:WD2_FILE -ArgumentList ('admin ' + $env:WD2_PILIH) -Verb RunAs"
exit /b
:mulai
if "%~1"=="admin" set "WD2_PILIH=%~2"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:WD2_FILE); & ([scriptblock]::Create($t.Substring($t.LastIndexOf([string][char]35+[char]58+[char]80+[char]83)+4)))"
set "WD2_KODE=%errorlevel%"
echo.
if "%WD2_PILIH%"=="" pause
exit /b %WD2_KODE%
#:PS
$ErrorActionPreference = 'Stop'
# DXVK 2.x: versi 3 bermasalah dengan GPU RDNA2 di Windows, 2.7 butuh driver yang lebih baru
$versi = '2.6.2'
$sha = '17761876556afd55736cb895d184f5a1c55d43350f1b1e3b129f8d28706d7992'
$url = "https://github.com/doitsujin/dxvk/releases/download/v$versi/dxvk-$versi.tar.gz"
$dll = 'd3d11.dll', 'dxgi.dll'
$kerja = Join-Path $env:TEMP ('dxvk-' + [guid]::NewGuid().ToString('N'))
$kode = 0

function CariBin {
    $semua = @()
    foreach ($k in 'HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam') {
        $r = Get-ItemProperty -Path $k -ErrorAction SilentlyContinue
        if ($r) { $semua += @($r.SteamPath, $r.InstallPath | Where-Object { $_ }) }
    }
    foreach ($a in @($semua)) {
        $v = "$a/steamapps/libraryfolders.vdf"
        if (Test-Path -LiteralPath $v) {
            foreach ($m in [regex]::Matches([IO.File]::ReadAllText($v), '"path"\s+"([^"]+)"')) { $semua += $m.Groups[1].Value.Replace('\\', '\') }
        }
    }
    foreach ($a in $semua) {
        $b = "$a/steamapps/common/Watch_Dogs2/bin"
        if (Test-Path -LiteralPath "$b/WatchDogs2.exe" -ErrorAction SilentlyContinue) { return (Get-Item -LiteralPath $b).FullName }
    }
}

function Hash($f) { (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash }

# Daftar file yang dipasang beserta hash-nya, supaya hanya file itu yang pernah dihapus
function BacaTanda {
    $h = @{}
    if (Test-Path -LiteralPath $tanda) {
        foreach ($b in [IO.File]::ReadAllLines($tanda)) {
            $n, $v = $b.Split(' ')
            if ($dll -contains $n) { $h[$n] = $v }
        }
    }
    $h
}

function PasangDxvk {
    $milik = BacaTanda
    $kurang = @()
    foreach ($n in $dll) {
        $f = Join-Path $bin $n
        if (-not (Test-Path -LiteralPath $f)) { $kurang += $n }
        elseif (-not $milik[$n] -or (Hash $f) -ne $milik[$n]) { throw "Sudah ada $n lain di folder game. Hapus atau pindahkan dulu, lalu ulangi. Tidak ada yang diubah." }
    }
    if (-not $kurang) { Write-Host '  DXVK            : sudah terpasang'; return }
    [void](New-Item -ItemType Directory -Force -Path $kerja)
    $paket = Join-Path $kerja 'dxvk.tar.gz'
    Write-Host "  Mengunduh DXVK $versi dari GitHub resminya (10 MB)..."
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -Uri $url -OutFile $paket -UseBasicParsing
    if ((Hash $paket) -ne $sha) { throw 'File unduhan DXVK tidak cocok dengan aslinya. Tidak ada yang diubah.' }
    $tar = Join-Path $env:SystemRoot 'System32\tar.exe'
    if (-not (Test-Path -LiteralPath $tar)) { $tar = 'tar' }
    & $tar -xf $paket -C $kerja
    if ($LASTEXITCODE -ne 0) { throw "Paket DXVK tidak bisa dibuka (tar $LASTEXITCODE)." }
    $asal = Join-Path (Join-Path $kerja "dxvk-$versi") 'x64'
    # Daftar ditulis dulu: kalau penyalinan berhenti di tengah, tetap bisa dilepas
    [IO.File]::WriteAllLines($tanda, [string[]]@($dll | ForEach-Object { "$_ $(Hash (Join-Path $asal $_))" }))
    foreach ($n in $dll) { Copy-Item -LiteralPath (Join-Path $asal $n) -Destination $bin -Force }
    Write-Host '  DXVK            : terpasang'
}

function UbahAtribut($tag, $nama, $nilai) {
    [regex]::Replace($tag, "(?<=\s$nama="")[^""]*(?="")", $nilai)
}

function AturProfil {
    if (-not (Test-Path -LiteralPath $profil)) {
        Write-Host '  Pengaturan game : belum ada. Buka game sekali, tutup, lalu buka file ini lagi.'
        return
    }
    $byte = [IO.File]::ReadAllBytes($profil)
    $bom = $byte.Length -ge 3 -and $byte[0] -eq 0xEF -and $byte[1] -eq 0xBB -and $byte[2] -eq 0xBF
    $isi = [IO.File]::ReadAllText($profil)
    $m = [regex]::Match($isi, '<RenderProfile\b[^>]*>')
    if (-not $m.Success) { throw 'WD2_GamerProfile.xml tidak dikenali. File itu tidak diubah.' }
    $tag = UbahAtribut $m.Value 'WindowMode' '1'
    $tag = UbahAtribut $tag 'VSync' '0'
    $tag = [regex]::Replace($tag, '(?<=\sWindowPos[XY]=")-32000(?=")', '0')
    $preset = $tag -notmatch '\sQuality="pc_custom"'
    $tag = UbahAtribut $tag 'Quality' 'pc_custom'
    $baru = $isi.Substring(0, $m.Index) + $tag + $isi.Substring($m.Index + $m.Length)
    $kosong = -not [regex]::IsMatch($baru, '<CustomQuality>\s*<quality\b')
    if ($preset -or $kosong) {
        # Nilai yang dites lancar di Steam Deck LCD. Susunannya ditulis oleh gamenya sendiri.
        $q = '<CustomQuality><quality ResolutionX="1280" ResolutionY="1024" EnvironmentQuality="medium" AntiPortalQuality="medium" PostFxQuality="medium" TextureQuality="medium" TextureResolutionQuality="medium" WaterQuality="medium" ParaboloidReflectionQuality="medium" ScreenspaceReflectionQuality="" DepthPassQuality="medium" VegetationQuality="medium" TerrainQuality="medium" GeometryQuality="medium" LodDitheringQuality="medium" ShadowQuality="medium" RoadQuality="medium" EditorQuality="" ParticlesQuality="console" ConfettiQuality="console" DeferredFxQuality="pc" HDR="0" HighPrecisionNormal="0" RenderSplashes="1" RenderRain="1" FogVolumesEnabled="0" AAMode="0" AOMode="5" MultiSampleMode="0" HeadlightShadowsLevel="0" TemporalFiltering="0" ConfettiParticles="1" ExtendDrawDistance="1" DepthOfField="0" MotionBlur="0" Bloom="1" OptimizedDepthOfField="1" OptimizedMotionBlur="0" id="pc_custom" /></CustomQuality>'
        $c = [regex]'(?s)<CustomQuality\s*/>|<CustomQuality>.*?</CustomQuality>'
        if (-not $c.IsMatch($baru)) { throw 'Bagian CustomQuality tidak ada di WD2_GamerProfile.xml. File itu tidak diubah.' }
        $baru = $c.Replace($baru, $q, 1)
    } else {
        # Pilihan pengguna di menu Custom dipertahankan; hanya nilai yang memicu FC yang diganti
        $baru = [regex]::Replace($baru, '(?<=<quality\b[^>]*\sDeferredFxQuality=")[^"]*(?=")', 'pc')
    }
    if ($baru -ceq $isi) { Write-Host '  Pengaturan game : sudah benar'; return }
    [void][xml]$baru
    if (-not (Test-Path -LiteralPath $cadangan)) { Copy-Item -LiteralPath $profil -Destination $cadangan }
    [IO.File]::WriteAllText($profil, $baru, (New-Object Text.UTF8Encoding $bom))
    Write-Host '  Pengaturan game : disesuaikan (aslinya dicadangkan)'
}

function Lepas {
    $milik = BacaTanda
    foreach ($n in $dll) {
        $f = Join-Path $bin $n
        if (-not (Test-Path -LiteralPath $f)) { continue }
        if ($milik[$n] -and (Hash $f) -eq $milik[$n]) { Remove-Item -LiteralPath $f -Force }
        else { Write-Host "  $n bukan dari file ini, jadi dibiarkan." }
    }
    if ((Test-Path -LiteralPath $dbgLama) -and -not (Test-Path -LiteralPath $dbg)) { Move-Item -LiteralPath $dbgLama -Destination $dbg }
    if (Test-Path -LiteralPath $cadangan) { Move-Item -LiteralPath $cadangan -Destination $profil -Force }
    if (Test-Path -LiteralPath $tanda) { Remove-Item -LiteralPath $tanda -Force }
    Write-Host ''
    Write-Host 'SELESAI. Semua perubahan sudah dilepas.'
}

try {
    Write-Host 'DriverSD - Watch Dogs 2 (Steam)'
    Write-Host 'PENTING: hanya untuk main sendiri (offline). Tidak bisa multiplayer.'
    Write-Host ''
    $bin = CariBin
    if (-not $bin) { throw 'Folder Watch Dogs 2 versi Steam tidak ditemukan.' }
    Write-Host "Folder game: $bin"
    if (Get-Process -Name 'WatchDogs2' -ErrorAction SilentlyContinue) { throw 'Watch Dogs 2 masih berjalan. Tutup dulu, lalu buka file ini lagi.' }
    $tanda = Join-Path $bin 'dxvk-terpasang.txt'
    $dbg = Join-Path $bin 'DbgHelp.dll'
    $dbgLama = Join-Path $bin 'DbgHelp.dll_'
    $profil = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'My Games\Watch_Dogs 2\WD2_GamerProfile.xml'
    $cadangan = $profil -replace '\.xml$', '.sebelum-driversd.xml'

    $pilih = "$env:WD2_PILIH"
    if (-not $pilih -and (Test-Path -LiteralPath $tanda)) {
        Write-Host ''
        $j = Read-Host 'Sudah terpasang. ENTER = periksa dan perbaiki, L lalu ENTER = lepas'
        if ($j -eq 'L') { $pilih = 'lepas' }
    }
    if ($pilih -eq 'lepas') { Lepas }
    else {
        PasangDxvk
        # DbgHelp.dll bawaan game (2008) ikut memicu FC di kartu AMD; Windows punya versi barunya
        if (Test-Path -LiteralPath $dbg) { Move-Item -LiteralPath $dbg -Destination $dbgLama -Force; Write-Host '  DbgHelp.dll     : dinonaktifkan' }
        else { Write-Host '  DbgHelp.dll     : sudah nonaktif' }
        AturProfil
        Write-Host ''
        Write-Host 'SELESAI. Satu langkah lagi di Steam, cukup sekali:'
        Write-Host '  Klik kanan Watch_Dogs 2 > Properties > General > Launch Options, isi:'
        Write-Host '  -eac_launcher'
        Write-Host 'Pertama kali dibuka, layar bisa hitam agak lama. Tunggu saja.'
    }
} catch {
    Write-Host ''
    Write-Host "GAGAL: $($_.Exception.Message)"
    $kode = 1
} finally {
    if (Test-Path -LiteralPath $kerja) { Remove-Item -LiteralPath $kerja -Recurse -Force -ErrorAction SilentlyContinue }
}
exit $kode
