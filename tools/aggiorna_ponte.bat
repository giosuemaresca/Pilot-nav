@echo off
rem Pilot Nav - aggiorna il ponte AIS: lo ferma, scarica la versione nuova da GitHub e lo riavvia
cd /d "%~dp0"
powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*ponte_ais.py*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"
powershell -NoProfile -Command "irm https://raw.githubusercontent.com/giosuemaresca/pilot-nav/main/tools/ponte_ais.py -OutFile ponte_ais.py; Write-Host 'Ponte scaricato.'"
start "" wscript "%~dp0avvio_ponte.vbs"
timeout /t 4 >nul
start "" http://127.0.0.1:8766/
