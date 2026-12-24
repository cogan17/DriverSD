# Uji penggantian aplikasi Adrenalin versi lain. Syarat: Adrenalin 23.9.1 sudah terpasang
# dan paketnya ada di folder "offline". "Versi lama" dibuat dari MSI yang sama dengan
# ProductCode berbeda.
$ErrorActionPreference = 'Stop'
$akar = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$baru = '{B6B275B8-B10E-45B7-ACD1-203BAEEF7364}'
$lama = '{11111111-2222-4333-8444-555555555555}'
$exe = "$env:ProgramFiles\AMD\CNext\CNext\RadeonSoftware.exe"
# COM menolak nilai yang masih dibungkus PowerShell (PSObject), jadi dibuka dulu.
function Panggil($objek, [string]$nama, [string]$jenis, [object[]]$argumen) {
    $isi = $null
    if ($argumen) {
        $isi = New-Object 'object[]' $argumen.Count
        for ($i = 0; $i -lt $argumen.Count; $i++) { $isi[$i] = $argumen[$i].PSObject.BaseObject }
    }
    $objek.GetType().InvokeMember($nama, $jenis, $null, $objek, $isi)
}
$wi = New-Object -ComObject WindowsInstaller.Installer
function Status([string]$kode) { [int](Panggil $wi 'ProductState' 'GetProperty' @($kode)) }
function Msi([string]$argumen) {
    $p = Start-Process msiexec -ArgumentList $argumen -Wait -PassThru
    if (@(0, 3010) -notcontains $p.ExitCode) { throw "msiexec $argumen : $($p.ExitCode)" }
}
function Terdaftar { [string](Get-ItemProperty 'HKLM:\SOFTWARE\ATI Technologies\Install\CNext').ProductCode }
function JalankanSkrip([string]$skrip, [int]$harus) {
    'y', 'y' | powershell -NoProfile -ExecutionPolicy Bypass -File $skrip -HanyaAdrenalin -TanpaRestart | Out-Host
    if ($LASTEXITCODE -ne $harus) { throw "kode keluar $LASTEXITCODE, harusnya $harus" }
}

# 1. Siapkan "versi lama"
$msi = Join-Path $akar 'lama.msi'
Copy-Item -LiteralPath (Panggil $wi 'ProductInfo' 'GetProperty' @($baru, 'LocalPackage')) -Destination $msi -Force
$db = Panggil $wi 'OpenDatabase' 'InvokeMethod' @($msi, 1)
$v = Panggil $db 'OpenView' 'InvokeMethod' @("UPDATE ``Property`` SET ``Value``='$lama' WHERE ``Property``='ProductCode'")
$null = Panggil $v 'Execute' 'InvokeMethod' $null
$null = Panggil $v 'Close' 'InvokeMethod' $null
$ringkas = Panggil $db 'SummaryInformation' 'GetProperty' @(1)
$null = Panggil $ringkas 'Property' 'SetProperty' @(9, [guid]::NewGuid().ToString('B').ToUpper())
$null = Panggil $ringkas 'Persist' 'InvokeMethod' $null
$null = Panggil $db 'Commit' 'InvokeMethod' $null
foreach ($o in $v, $ringkas, $db) { $null = [Runtime.InteropServices.Marshal]::FinalReleaseComObject($o) }
Msi "/x $baru /qn /norestart"
Msi "/i `"$msi`" /qn /norestart REBOOT=ReallySuppress"
Remove-Item -LiteralPath $msi -Force
if ((Status $lama) -ne 5 -or (Terdaftar) -ne $lama -or -not (Test-Path $exe)) { throw "versi lama tidak terbentuk (status $(Status $lama), terdaftar $(Terdaftar))" }

# 2. Pengganti gagal dipasang: versi lama harus kembali dan hasilnya dilaporkan gagal
$asli = Join-Path $akar 'Install-SD.ps1'
$rusak = Join-Path $akar 'Install-SD-rusak.ps1'
$isi = [IO.File]::ReadAllText($asli)
$cari = "PasangMsi `$msi.FullName 'adrenalin'"
if (-not $isi.Contains($cari)) { throw 'baris pemasangan tidak ditemukan' }
[IO.File]::WriteAllText($rusak, $isi.Replace($cari, "PasangMsi (`$msi.FullName + '.rusak') 'adrenalin'"))
JalankanSkrip $rusak 1
Remove-Item -LiteralPath $rusak -Force
if ((Status $lama) -ne 5 -or (Terdaftar) -ne $lama -or -not (Test-Path $exe)) { throw 'versi lama tidak dikembalikan' }
if (-not (Select-String -Path "$env:ProgramData\DriverSD\DriverSD.log" -Pattern 'Versi lama sudah dikembalikan' -Quiet)) { throw 'pemulihan tidak dicatat' }

# 3. Penggantian yang berhasil
JalankanSkrip $asli 0
if ((Status $baru) -ne 5 -or (Terdaftar) -ne $baru -or (Status $lama) -eq 5 -or -not (Test-Path $exe)) { throw 'penggantian tidak berhasil' }
Write-Host 'Uji penggantian Adrenalin lolos'
