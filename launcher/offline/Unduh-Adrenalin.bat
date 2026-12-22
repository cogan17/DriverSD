@echo off
:: Unduh paket resmi AMD Adrenalin 23.9.1 ke folder "offline" (sekitar 656 MB).
:: Jalankan di PC yang punya internet. / Run this on a PC with internet access.
setlocal
set "NAMA=whql-amd-software-adrenalin-edition-23.9.1-win10-win11-sep6.exe"
set "SHA=40be093fef295b1f8c74d7155c53b7ac5a7898a23ca98fc91b30742db39e48dc"
set "TUJUAN=%~dp0offline\%NAMA%"
if not exist "%~dp0offline\" (
    echo Folder "offline" tidak ada. Ekstrak dulu semua isi ZIP. / Extract the whole ZIP first.
    goto gagal
)
if exist "%TUJUAN%" (
    echo Sudah ada. / Already there.
    goto selesai
)
"%SystemRoot%\System32\curl.exe" --fail --location --retry 5 --referer "https://www.amd.com/" --output "%TUJUAN%.part" "https://drivers.amd.com/drivers/%NAMA%"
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
