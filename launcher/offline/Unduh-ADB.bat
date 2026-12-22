@echo off
:: Unduh driver USB Android (ADB) resmi Google ke folder "offline" (sekitar 9 MB).
:: Jalankan di PC yang punya internet. / Run this on a PC with internet access.
setlocal
set "NAMA=usb_driver_r13-windows.zip"
set "SHA=360b01d3dfb6c41621a3a64ae570dfac2c9a40cca1b5a1f136ae90d02f5e9e0b"
set "TUJUAN=%~dp0offline\%NAMA%"
if not exist "%~dp0offline\" (
    echo Folder "offline" tidak ada. Ekstrak dulu semua isi ZIP. / Extract the whole ZIP first.
    goto gagal
)
if exist "%TUJUAN%" (
    echo Sudah ada. / Already there.
    goto selesai
)
"%SystemRoot%\System32\curl.exe" --fail --location --retry 5 --output "%TUJUAN%.part" "https://dl.google.com/android/repository/%NAMA%"
if errorlevel 1 (
    echo Unduhan gagal. / Download failed.
    goto gagal
)
"%SystemRoot%\System32\certutil.exe" -hashfile "%TUJUAN%.part" SHA256 | "%SystemRoot%\System32\findstr.exe" /i "%SHA%" >nul
if errorlevel 1 (
    echo Checksum tidak cocok, coba lagi. / Checksum mismatch, try again.
    goto gagal
)
move /y "%TUJUAN%.part" "%TUJUAN%" >nul
if errorlevel 1 goto gagal
echo Selesai. / Done.
:selesai
pause
exit /b 0
:gagal
if exist "%TUJUAN%.part" del "%TUJUAN%.part"
pause
exit /b 1
