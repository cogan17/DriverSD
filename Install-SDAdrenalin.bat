@echo off
:: DriverSD - klik dua kali file ini untuk memasang AMD Software Adrenalin saja (tanpa driver).
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Meminta izin Administrator...
    if "%~1"=="" (
        powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    ) else (
        powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -ArgumentList '%*' -Verb RunAs"
    )
    exit /b
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-SD.ps1" -HanyaAdrenalin %*
pause
