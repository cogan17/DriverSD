# Uji fungsi Install-SD.ps1 dengan keadaan yang tidak bisa dibuat di runner (GPU, Wi-Fi,
# kartu SD, installer macet). Fungsinya diambil dari script aslinya; hanya cara
# membaca perangkat Windows yang ditiru. Tidak memasang apa pun.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$sumber = Join-Path $PSScriptRoot '../../Install-SD.ps1'
$ast = [Management.Automation.Language.Parser]::ParseFile((Resolve-Path $sumber).Path, [ref]$null, [ref]$null)
foreach ($f in $ast.FindAll({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] }, $false)) { . ([scriptblock]::Create($f.Extent.Text)) }
foreach ($n in 'WifiVersi', 'TingkatStatus', 'KodeSukses') {
    $a = $ast.Find({ param($x) $x -is [Management.Automation.Language.AssignmentStatementAst] -and $x.Left.Extent.Text -eq "`$$n" }, $true)
    if (-not $a) { throw "$n tidak ditemukan" }
    . ([scriptblock]::Create($a.Extent.Text))
}
$Log = Join-Path ([IO.Path]::GetTempPath()) 'uji-fungsi.log'
$script:Jangkau = @{}
function Start-Sleep { param($Seconds) }
$script:Rusak = $false; $script:Ent = @(); $script:Drv = @(); $script:Vid = @(); $script:Proses = @()
function Get-CimInstance([string]$kelas) {
    if ($script:Rusak) { throw 'WMI rusak' }
    switch ($kelas) { 'Win32_PnPEntity' { $script:Ent } 'Win32_PnPSignedDriver' { $script:Drv } 'Win32_VideoController' { $script:Vid } 'Win32_Process' { $script:Proses } }
}
function Ent($id, $kode, $nama = 'x') { [pscustomobject]@{ PNPDeviceID = $id; ConfigManagerErrorCode = $kode; Name = $nama } }
function Drv($id, $penyedia, $versi) { [pscustomobject]@{ DeviceID = $id; DriverProviderName = $penyedia; DriverVersion = $versi; InfName = 'oem1.inf' } }
function Reset { $script:Hasil = @(); $script:Catatan = @(); $script:PerluRestart = $false; $script:Macet = $false; $script:Rusak = $false; $script:Ent = @(); $script:Drv = @(); $script:Vid = @() }
$script:Salah = 0
function Harus([string]$nama, $didapat, $harus) {
    if ([string]$didapat -ceq [string]$harus) { Write-Host "OK     $nama" }
    else { Write-Host "SALAH  $nama : '$didapat', harusnya '$harus'"; $script:Salah++ }
}
function Status([scriptblock]$aksi) { Langkah 'uji' $aksi; $script:Hasil[-1].Status }
$galat = { param($cek) if (-not (Verifikasi $cek)) { throw 'belum aktif' } }

$wifi = 'PCI\VEN_10EC&DEV_C822&SUBSYS_1'; $sd = 'PCI\VEN_1217&DEV_8621'
# GPU
Reset; $script:Rusak = $true;                                                   Harus 'GPU tidak terbaca' (Status { if (-not (CekGpu)) { throw 'x' } }) 'belum terverifikasi'
$g = [pscustomobject]@{ Name = 'AMD Custom GPU 0405'; DriverVersion = '31'; ConfigManagerErrorCode = 43 }
Reset; $script:Vid = @($g);                                                     Harus 'GPU kode 43' (Status { if (-not (CekGpu)) { throw 'x' } }) 'perlu restart'
$g.ConfigManagerErrorCode = 0
Reset; $script:Vid = @($g);                                                     Harus 'GPU normal' (Status { if (-not (CekGpu)) { throw 'x' } }) 'terpasang'
Reset;                                                                          Harus 'GPU tidak ada' (Status { if (-not (CekGpu)) { throw 'x' } }) 'gagal'
# Wi-Fi
Reset; $script:Rusak = $true;                                                   Harus 'Wi-Fi tidak terbaca' (Status { & $galat 'wifi' }) 'belum terverifikasi'
Reset;                                                                          Harus 'Wi-Fi tidak terlihat' (Status { & $galat 'wifi' }) 'belum terverifikasi'
Reset; $script:Ent = @(Ent $wifi 28);                                           Harus 'Wi-Fi tanpa driver' (Status { & $galat 'wifi' }) 'gagal'
Reset; $script:Ent = @(Ent $wifi 0); $script:Drv = @(Drv $wifi 'Realtek Semiconductor Corp.' '2024.0.10.137'); Harus 'Wi-Fi normal' (Status { & $galat 'wifi' }) 'terpasang'
Reset; $script:Ent = @(Ent $wifi 0); $script:Drv = @(Drv $wifi 'Realtek Semiconductor Corp.' '2024.10.1.5');   Harus 'Wi-Fi lebih baru' (Status { & $galat 'wifi' }) 'terpasang'
Reset; $script:Ent = @(Ent $wifi 0); $script:Drv = @(Drv $wifi 'Realtek Semiconductor Corp.' '2023.0.1.1');    Harus 'Wi-Fi lebih lama' (Status { & $galat 'wifi' }) 'belum terverifikasi'
Reset; $script:Ent = @(Ent $wifi 10); $script:Drv = @(Drv $wifi 'Realtek Semiconductor Corp.' '2024.0.10.137'); Harus 'Wi-Fi kode 10' (Status { & $galat 'wifi' }) 'perlu restart'
Reset; $script:Ent = @(Ent $wifi 0); $script:Drv = @(Drv $wifi 'Microsoft' '10.0.1.1');                        Harus 'Wi-Fi bukan Realtek' (Status { & $galat 'wifi' }) 'gagal'
# Kartu SD
Reset;                                                                          Harus 'SD tidak terlihat' (Status { & $galat 'sd' }) 'belum terverifikasi'
Reset; $script:Ent = @(Ent $sd 0); $script:Drv = @(Drv $sd 'BayHub Technology' '2.1.101.10550');  Harus 'SD normal' (Status { & $galat 'sd' }) 'terpasang'
Reset; $script:Ent = @(Ent $sd 10); $script:Drv = @(Drv $sd 'BayHub Technology' '2.1.101.10550'); Harus 'SD kode 10' (Status { & $galat 'sd' }) 'perlu restart'
Reset; $script:Ent = @(Ent $sd 0); $script:Drv = @(Drv $sd 'Microsoft' '10.0');  Harus 'SD bukan BayHub' (Status { & $galat 'sd' }) 'gagal'
# Status: yang terberat menang, dan restart komponen lama tidak menular ke berikutnya
Reset; Harus 'dilewati menang' (Status { Catat 'belum terverifikasi' 'a'; Catat 'dilewati' 'b'; $script:PerluRestart = $true }) 'dilewati'
Harus 'restart tidak menular' (Status { }) 'terpasang'
Harus 'restart tetap diingat' $script:PerluRestart 'True'
# Device Manager sebelum dan sesudah
Reset; $script:Ent = @((Ent 'ACPI\A' 28), (Ent 'PCI\OK' 0)); $awal = PerangkatBermasalah
Harus 'masalah lama' (CekPerangkat $awal) 0
$script:Ent = @((Ent 'ACPI\A' 28), (Ent 'PCI\OK' 43)); Harus 'masalah baru' (CekPerangkat $awal) 1
$script:Ent = @(); Harus 'tidak ada masalah' (CekPerangkat $awal) 0
$script:Rusak = $true; Harus 'daftar tidak terbaca' (CekPerangkat $awal) -1
# Jaringan: jawaban error tetap berarti terjangkau; server mati tidak
Reset; Harus 'server mati' (Terjangkau 'http://127.0.0.1:9/a') 'False'
Harus 'jawaban 404' (Terjangkau 'https://github.com/cogan17/DriverSD/tidak-ada') 'True'
# Proses: kode keluar, installer macet tidak dimatikan, langkah berikutnya ditahan
Remove-Item function:Start-Sleep
$ps = (Get-Process -Id $PID).Path; $di = [IO.Path]::GetTempPath()
Reset; Harus 'kode keluar' (Jalankan $ps '-NoProfile -Command "exit 7"' $di 1 1) 7
Harus 'installer macet' (Status { Jalankan $ps '-NoProfile -Command "Start-Sleep 300"' $di 1 0.05 }) 'gagal'
$macet = @(Get-Process -Name (Split-Path $ps -Leaf).Replace('.exe', '') | Where-Object { $_.Id -ne $PID } | Sort-Object StartTime)[-1]
Harus 'proses tidak dimatikan' ($null -ne $macet -and -not $macet.HasExited) 'True'
if ($macet) { $macet.Kill() }
Harus 'langkah berikutnya ditahan' (Status { throw 'tidak boleh jalan' }) 'dilewati'
Reset; Harus 'tanpa batas' (Jalankan $ps '-NoProfile -Command "Start-Sleep 3; exit 0"' $di 0 0) 0
$script:Proses = @([pscustomobject]@{ ProcessId = $PID; ParentProcessId = 0; CreationDate = (Get-Date).AddHours(1) })
function Turunan { @($PID) }
Harus 'turunan melewati batas' (Status { Jalankan $ps '-NoProfile -Command "exit 0"' $di 0.05 1 }) 'belum terverifikasi'

if ($script:Salah) { Write-Host "$($script:Salah) uji gagal"; exit 1 }
Write-Host 'Semua uji fungsi lolos'
exit 0
