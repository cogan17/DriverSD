# Menguji game/watch-dogs-2/DriverSD-WatchDogs2.bat di Windows dengan folder game tiruan
# dan DXVK yang sungguhan diunduh. Gamenya sendiri tidak ada di runner.
$ErrorActionPreference = 'Stop'
$bat = Join-Path $PSScriptRoot '..\..\game\watch-dogs-2\DriverSD-WatchDogs2.bat' | Resolve-Path | ForEach-Object Path
$akar = Join-Path $env:TEMP 'Steam Tiruan'
$bin = Join-Path $akar 'Pustaka\steamapps\common\Watch_Dogs2\bin'
$dok = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'My Games\Watch_Dogs 2'
$xml = Join-Path $dok 'WD2_GamerProfile.xml'
[void](New-Item -ItemType Directory -Force -Path $bin, $dok, (Join-Path $akar 'steamapps'))
'x' | Set-Content (Join-Path $bin 'WatchDogs2.exe')
'asli' | Set-Content (Join-Path $bin 'DbgHelp.dll')
"`"path`"  `"$((Join-Path $akar 'Pustaka').Replace('\', '\\'))`"" | Set-Content (Join-Path $akar 'steamapps\libraryfolders.vdf')
[void](New-Item -Path 'HKCU:\Software\Valve\Steam' -Force)
Set-ItemProperty 'HKCU:\Software\Valve\Steam' SteamPath $akar.Replace('\', '/')

function Pastikan($syarat, $pesan) { if (-not $syarat) { throw "GAGAL: $pesan" }; Write-Host "  ok: $pesan" }
function Jalankan($pilih, $kode) {
    Write-Host "--- $pilih"
    & $bat $pilih | Out-Host
    Pastikan ($LASTEXITCODE -eq $kode) "kode keluar $kode (dapat $LASTEXITCODE)"
}
function Ada($n) { Test-Path -LiteralPath (Join-Path $bin $n) }

$asli = '<GamerProfile><RenderProfile WindowPosX="-32000" Quality="pc_2" QualityEditor="pc_editor" WindowMode="2" FpsLimit="0" VSync="1"><CustomQuality /></RenderProfile><Nama isi="Jos&#233; ' + [char]0xE9 + '" /></GamerProfile>'
[IO.File]::WriteAllText($xml, $asli)

Jalankan pasang 0
Pastikan ((Ada 'd3d11.dll') -and (Ada 'dxgi.dll')) 'DXVK terpasang'
Pastikan ((Ada 'DbgHelp.dll_') -and -not (Ada 'DbgHelp.dll')) 'DbgHelp.dll dinonaktifkan'
$t = [IO.File]::ReadAllText($xml); $x = [xml]$t
$r = $x.GamerProfile.RenderProfile
Pastikan ($r.WindowMode -eq '1' -and $r.VSync -eq '0' -and $r.WindowPosX -eq '0' -and $r.Quality -eq 'pc_custom' -and $r.QualityEditor -eq 'pc_editor') 'RenderProfile benar'
Pastikan ($r.CustomQuality.quality.DeferredFxQuality -eq 'pc') 'DeferredFxQuality pc'
Pastikan ($t.Contains('<Nama isi="Jos&#233; ' + [char]0xE9 + '" />')) 'bagian lain tidak berubah'

Jalankan pasang 0
Pastikan ([IO.File]::ReadAllText($xml) -ceq $t) 'dijalankan ulang tanpa mengubah apa pun'

# Steam "Verify integrity" mengembalikan DbgHelp.dll; pilihan Custom pengguna harus bertahan
'asli' | Set-Content (Join-Path $bin 'DbgHelp.dll')
[IO.File]::WriteAllText($xml, $t.Replace('ShadowQuality="medium"', 'ShadowQuality="high"').Replace('DeferredFxQuality="pc"', 'DeferredFxQuality="console"').Replace('FpsLimit="0"', 'FpsLimit="30"'))
Jalankan pasang 0
$t = [IO.File]::ReadAllText($xml)
Pastikan (-not (Ada 'DbgHelp.dll')) 'DbgHelp.dll dinonaktifkan lagi'
Pastikan ($t.Contains('ShadowQuality="high"') -and $t.Contains('DeferredFxQuality="pc"') -and $t.Contains('FpsLimit="30"')) 'pilihan pengguna bertahan'

Jalankan lepas 0
Pastikan (-not (Ada 'd3d11.dll') -and -not (Ada 'dxgi.dll') -and -not (Ada 'dxvk-terpasang.txt') -and (Ada 'DbgHelp.dll')) 'folder game kembali seperti semula'
Pastikan ([IO.File]::ReadAllText($xml) -ceq $asli) 'pengaturan asli kembali'

'punya orang' | Set-Content (Join-Path $bin 'dxgi.dll')
Jalankan pasang 1
Pastikan ((Ada 'DbgHelp.dll') -and -not (Ada 'd3d11.dll') -and ((Get-Content (Join-Path $bin 'dxgi.dll')) -eq 'punya orang')) 'dxgi.dll milik mod lain tidak disentuh'

Remove-Item $akar -Recurse -Force
Remove-Item 'HKCU:\Software\Valve\Steam' -Recurse -Force
Remove-Item $dok -Recurse -Force
Write-Host 'Semua uji Watch Dogs 2 lolos.'
# Kode keluar terakhir berasal dari kasus yang memang harus gagal
exit 0
