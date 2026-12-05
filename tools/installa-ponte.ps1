# Pilot Nav - installa il ponte AIS sul PC della stazione (nessun permesso di amministratore richiesto)
#   1. scarica ponte-ais.ps1 in %LOCALAPPDATA%\PilotNav
#   2. lo fa partire da solo a ogni accesso a Windows (collegamento in Esecuzione automatica)
#   3. lo avvia subito e apre la pagina di stato

$dir = Join-Path $env:LOCALAPPDATA "PilotNav"
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$file = Join-Path $dir "ponte-ais.ps1"
Invoke-WebRequest -UseBasicParsing "https://raw.githubusercontent.com/giosuemaresca/pilot-nav/main/tools/ponte-ais.ps1" -OutFile $file
Write-Host "Ponte scaricato in $file"

$args = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$file`""
$startup = [Environment]::GetFolderPath("Startup")
$lnk = Join-Path $startup "Pilot Nav ponte AIS.lnk"
$sh = New-Object -ComObject WScript.Shell
$sc = $sh.CreateShortcut($lnk)
$sc.TargetPath = "powershell.exe"
$sc.Arguments = $args
$sc.WorkingDirectory = $dir
$sc.Description = "Ponte AIS per l'app Pilot Nav (sola lettura della porta 8058)"
$sc.Save()
Write-Host "Avvio automatico creato: $lnk"

# ferma un'eventuale copia già accesa e avvia quella nuova
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like "*ponte-ais.ps1*" } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Start-Process powershell.exe -ArgumentList $args -WorkingDirectory $dir
Start-Sleep -Seconds 4
Start-Process "http://127.0.0.1:8766/"
Write-Host "Ponte avviato. Nel browser deve comparire 'Flusso AIS ... collegato'." -ForegroundColor Green
