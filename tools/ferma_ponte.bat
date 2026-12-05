@echo off
rem Pilot Nav - ferma il ponte AIS (solo ponte_ais.py: la Dashboard piloti resta accesa)
powershell -NoProfile -Command "$p = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*ponte_ais.py*' }; if ($p) { $p | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }; Write-Host 'Ponte AIS fermato.' } else { Write-Host 'Il ponte AIS non era acceso.' }"
timeout /t 3 >nul
