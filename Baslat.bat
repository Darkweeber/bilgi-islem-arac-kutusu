@echo off
rem Bilgi Islem Arac Kutusu - baslatici
rem Yazici kuyrugu gibi islemler icin sag tiklayip "Yonetici olarak calistir" secin.
setlocal
where pwsh >/dev/null 2>nul
if %errorlevel%==0 (
    pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0BilgiIslem.ps1"
) else (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0BilgiIslem.ps1"
)
endlocal
