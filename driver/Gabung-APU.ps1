# Gabungkan potongan paket APU menjadi ZIP asli dari Valve, lalu cek SHA256-nya.
#Requires -Version 5.1
$ErrorActionPreference = 'Stop'

$folder  = Join-Path $PSScriptRoot 'valve-lcd'
$nama    = 'Aerith_Sephiroth_Windows_Driver_2309131113.zip'
$tujuan  = Join-Path $folder $nama
$baris   = @(Get-Content -LiteralPath (Join-Path $folder 'SHA256SUMS.txt') | Where-Object { $_ -like "*  $nama" })
if ($baris.Count -ne 1) { throw "SHA256 untuk $nama tidak ditemukan" }
$hash    = ($baris[0] -split ' ')[0]

$potongan = @(Get-ChildItem -LiteralPath $folder -File | Where-Object { $_.Name -match ('^' + [regex]::Escape($nama) + '\.\d{3}$') } | Sort-Object Name)
if ($potongan.Count -eq 0) { throw "Potongan $nama tidak ada di $folder" }

$sementara = "$tujuan.part"
$keluar = [IO.File]::Create($sementara)
try {
    foreach ($p in $potongan) {
        $masuk = [IO.File]::OpenRead($p.FullName)
        try { $masuk.CopyTo($keluar) } finally { $masuk.Dispose() }
    }
} finally { $keluar.Dispose() }

if ((Get-FileHash -LiteralPath $sementara -Algorithm SHA256).Hash -ne $hash) {
    Remove-Item -LiteralPath $sementara -Force
    throw 'SHA256 tidak cocok: ada potongan yang hilang atau rusak. Ambil ulang repo ini.'
}
Move-Item -LiteralPath $sementara -Destination $tujuan -Force
Write-Host "Selesai: $tujuan"
