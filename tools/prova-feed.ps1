# Pilot Nav - prova dei flussi AIS (sola lettura)
# Si collega alle porte locali di ABSC, ascolta qualche secondo, mostra cosa arriva e si scollega.
# Non invia nessun dato e non modifica nessuna impostazione.

$porte = @(8056, 8058, 8042, 8051)
$secondi = 4

foreach ($p in $porte) {
    Write-Host ""
    Write-Host "===== Porta $p =====" -ForegroundColor Cyan
    $c = New-Object System.Net.Sockets.TcpClient
    try {
        $ar = $c.BeginConnect("127.0.0.1", $p, $null, $null)
        if (-not $ar.AsyncWaitHandle.WaitOne(2000)) { Write-Host "nessuna risposta"; continue }
        $c.EndConnect($ar)
        $s = $c.GetStream()
        $buf = New-Object byte[] 8192
        $tot = New-Object System.Collections.Generic.List[byte]
        $fine = (Get-Date).AddSeconds($secondi)
        while ((Get-Date) -lt $fine -and $tot.Count -lt 20000) {
            if ($s.DataAvailable) { $n = $s.Read($buf, 0, $buf.Length); for ($i = 0; $i -lt $n; $i++) { $tot.Add($buf[$i]) } }
            else { Start-Sleep -Milliseconds 100 }
        }
        Write-Host "ricevuti $($tot.Count) byte in $secondi s"
        if ($tot.Count -gt 0) {
            $arr = $tot.ToArray()
            $testo = -join ($arr | Select-Object -First 1500 | ForEach-Object { if (($_ -ge 32 -and $_ -lt 127) -or $_ -eq 10) { [char]$_ } elseif ($_ -eq 13) { "" } else { "." } })
            Write-Host $testo
            $vdm = ([regex]::Matches([Text.Encoding]::ASCII.GetString($arr), "[!$][A-Z]{2}VD[MO]")).Count
            Write-Host "--> frasi AIS NMEA (VDM/VDO) trovate: $vdm" -ForegroundColor Yellow
        }
    } catch {
        Write-Host "errore: $($_.Exception.Message)"
    } finally {
        $c.Close()
    }
}
Write-Host ""
Write-Host "Fine prova." -ForegroundColor Green
