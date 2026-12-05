# Pilot Nav - ponte AIS della stazione piloti (PowerShell 5.1, Windows 10/11, nessuna installazione)
#
# Legge in SOLA LETTURA il flusso NMEA dell'AIS (ABSC sul PC 192.168.0.101, porta 8058) e lo rende
# disponibile all'app Pilot Nav su http://127.0.0.1:8766. Tailscale lo pubblica in HTTPS sulla rete privata.
# (La porta 8765 resta alla Dashboard piloti.)
#
#   /          pagina di stato (aprila nel browser del PC per controllare)
#   /data      dati per l'app: { "seq": n, "lines": [frasi NMEA] }
#                ?since=0  -> istantanea: ultima posizione e dati statici di ogni nave
#                ?since=n  -> solo le frasi arrivate dopo n
#
# Non invia nulla all'AIS e non cambia nessuna impostazione di ABSC.

param(
    [string]$FeedHost = "192.168.0.101",
    [int]$FeedPort = 8058,
    [int]$HttpPort = 8766,
    [string]$Token = ""          # facoltativo: se impostato, l'app deve mandare ?k=<Token>
)

$ErrorActionPreference = "Continue"

# ------------------------------------------------------------------ stato
$script:seq = 0
$script:buf = New-Object System.Collections.Generic.List[object]   # elementi: @(seq, riga)
$script:posCache = @{}       # mmsi -> @{ t = ora; l = @(righe) }
$script:statCache = @{}      # "mmsi-tipo-parte" -> @{ t = ora; l = @(righe) }
$script:pending = @{}        # frasi in più parti in attesa di completamento
$script:feedText = ""
$script:feed = $null
$script:feedStream = $null
$script:lastConnTry = [DateTime]::MinValue
$script:lastData = [DateTime]::MinValue
$script:total = 0
$script:started = Get-Date

function Write-Log([string]$m) { Write-Host ("{0:HH:mm:ss}  {1}" -f (Get-Date), $m) }

# tipo di messaggio, MMSI e "parte" (messaggio 24) dai primi 7 caratteri del payload AIS
function Get-Head([string]$p) {
    if ($p.Length -lt 7) { return $null }
    [long]$bits = 0
    for ($i = 0; $i -lt 7; $i++) {
        $c = [int][char]$p[$i] - 48
        if ($c -gt 40) { $c -= 8 }
        $bits = ($bits -shl 6) -bor $c
    }
    return @{ type = [int](($bits -shr 36) -band 63); mmsi = [long](($bits -shr 4) -band 0x3FFFFFFF); part = [int](($bits -shr 2) -band 3) }
}

function Add-Lines($group) {
    foreach ($l in $group) {
        $script:seq++
        $script:buf.Add(@($script:seq, $l))
    }
    if ($script:buf.Count -gt 4000) { $script:buf.RemoveRange(0, 1000) }
}

function Save-Cache($h, $group) {
    if (-not $h -or $h.mmsi -le 0) { return }
    $now = Get-Date
    switch ($h.type) {
        { $_ -in 1, 2, 3, 18, 27 } { $script:posCache[$h.mmsi] = @{ t = $now; l = $group }; break }
        19 { $script:posCache[$h.mmsi] = @{ t = $now; l = $group }; $script:statCache["$($h.mmsi)-19-0"] = @{ t = $now; l = $group }; break }
        5  { $script:statCache["$($h.mmsi)-5-0"] = @{ t = $now; l = $group }; break }
        24 { $script:statCache["$($h.mmsi)-24-$($h.part)"] = @{ t = $now; l = $group }; break }
        21 { $script:statCache["$($h.mmsi)-21-0"] = @{ t = $now; l = $group }; break }
    }
}

function Process-Line([string]$l) {
    $l = $l.Trim()
    if ($l -notmatch '^!..VD[MO],(\d),(\d),(\d*),([^,]*),([^,]*),') { return }
    $script:total++
    $script:lastData = Get-Date
    $tot = [int]$Matches[1]; $num = [int]$Matches[2]; $sid = $Matches[3]; $ch = $Matches[4]; $pl = $Matches[5]
    if ($tot -eq 1) {
        Save-Cache (Get-Head $pl) @($l)
        Add-Lines @($l)
        return
    }
    $key = "$sid|$ch"
    if ($num -eq 1) { $script:pending[$key] = @{ t = Get-Date; l = @($l); p = $pl } }
    elseif ($script:pending.ContainsKey($key)) { $script:pending[$key].l += $l }
    if ($num -eq $tot -and $script:pending.ContainsKey($key)) {
        $g = $script:pending[$key]; $script:pending.Remove($key)
        if ($g.l.Count -eq $tot) { Save-Cache (Get-Head $g.p) $g.l; Add-Lines $g.l }
    }
}

# ------------------------------------------------------------------ ingresso: flusso AIS di ABSC
function Read-Feed {
    if (-not $script:feed -or -not $script:feed.Connected) {
        if (((Get-Date) - $script:lastConnTry).TotalSeconds -lt 5) { return }
        $script:lastConnTry = Get-Date
        try {
            if ($script:feed) { $script:feed.Close() }
            $script:feed = New-Object System.Net.Sockets.TcpClient
            $ar = $script:feed.BeginConnect($FeedHost, $FeedPort, $null, $null)
            if (-not $ar.AsyncWaitHandle.WaitOne(3000)) { throw "nessuna risposta" }
            $script:feed.EndConnect($ar)
            $script:feedStream = $script:feed.GetStream()
            Write-Log "collegato al flusso AIS $($FeedHost):$FeedPort"
        } catch {
            Write-Log "flusso AIS non raggiungibile ($($_.Exception.Message)), riprovo"
            $script:feed = $null
            return
        }
    }
    try {
        $b = New-Object byte[] 16384
        $n = 0
        while ($script:feedStream.DataAvailable) {
            $n = $script:feedStream.Read($b, 0, $b.Length)
            if ($n -le 0) { break }
            $script:feedText += [Text.Encoding]::ASCII.GetString($b, 0, $n)
        }
        # una connessione chiusa dall'altra parte risulta "leggibile" con 0 byte
        if ($script:feed.Client.Poll(0, [System.Net.Sockets.SelectMode]::SelectRead) -and $script:feed.Client.Available -eq 0) {
            throw "chiusa"
        }
    } catch {
        Write-Log "flusso AIS interrotto, riprovo"
        try { $script:feed.Close() } catch {}
        $script:feed = $null
        return
    }
    while ($true) {
        $i = $script:feedText.IndexOf("`n")
        if ($i -lt 0) { break }
        $line = $script:feedText.Substring(0, $i)
        $script:feedText = $script:feedText.Substring($i + 1)
        Process-Line $line
    }
    if ($script:feedText.Length -gt 20000) { $script:feedText = "" }
}

# ------------------------------------------------------------------ uscita: piccolo server HTTP
function Json-Str([string]$s) { '"' + $s.Replace('\', '\\').Replace('"', '\"') + '"' }

function Send-Response($stream, [int]$code, [string]$ctype, [string]$body) {
    $reason = @{ 200 = "OK"; 403 = "Forbidden"; 404 = "Not Found" }[$code]
    $bytes = [Text.Encoding]::UTF8.GetBytes($body)
    $head = "HTTP/1.1 $code $reason`r`nContent-Type: $ctype`r`nContent-Length: $($bytes.Length)`r`n" +
            "Access-Control-Allow-Origin: *`r`nAccess-Control-Allow-Headers: *`r`nCache-Control: no-store`r`nConnection: close`r`n`r`n"
    $hb = [Text.Encoding]::ASCII.GetBytes($head)
    $stream.Write($hb, 0, $hb.Length)
    $stream.Write($bytes, 0, $bytes.Length)
    $stream.Flush()
}

function Get-Snapshot {
    $now = Get-Date
    $out = New-Object System.Collections.Generic.List[string]
    foreach ($k in @($script:statCache.Keys)) {
        $e = $script:statCache[$k]
        if (($now - $e.t).TotalMinutes -gt 60) { $script:statCache.Remove($k); continue }
        foreach ($l in $e.l) { $out.Add($l) }
    }
    foreach ($k in @($script:posCache.Keys)) {
        $e = $script:posCache[$k]
        if (($now - $e.t).TotalMinutes -gt 10) { $script:posCache.Remove($k); continue }
        foreach ($l in $e.l) { $out.Add($l) }
    }
    return $out
}

function Handle-Client($client) {
    try {
        $client.ReceiveTimeout = 1500
        $s = $client.GetStream()
        $b = New-Object byte[] 4096
        $req = ""
        $deadline = (Get-Date).AddMilliseconds(1500)
        while ($req.IndexOf("`r`n`r`n") -lt 0 -and (Get-Date) -lt $deadline) {
            if ($s.DataAvailable) { $n = $s.Read($b, 0, $b.Length); if ($n -le 0) { break }; $req += [Text.Encoding]::ASCII.GetString($b, 0, $n) }
            else { Start-Sleep -Milliseconds 5 }
        }
        $first = ($req -split "`r`n")[0]
        if ($first -notmatch '^(GET|OPTIONS) (\S+)') { $client.Close(); return }
        $method = $Matches[1]; $url = $Matches[2]
        if ($method -eq "OPTIONS") { Send-Response $s 200 "text/plain" ""; return }
        $path = $url.Split("?")[0]
        $since = 0; if ($url -match '[?&]since=(\d+)') { $since = [long]$Matches[1] }
        $key = "";  if ($url -match '[?&]k=([^&]+)') { $key = [Uri]::UnescapeDataString($Matches[1]) }

        if ($Token -and $key -ne $Token -and $path -ne "/") { Send-Response $s 403 "text/plain" "chiave errata"; return }

        if ($path -eq "/data") {
            $first = if ($script:buf.Count) { $script:buf[0][0] } else { 0 }
            $lines = New-Object System.Collections.Generic.List[string]
            if ($since -le 0 -or $since -lt $first - 1 -or $since -gt $script:seq) {
                foreach ($l in (Get-Snapshot)) { $lines.Add($l) }
            } else {
                foreach ($e in $script:buf) { if ($e[0] -gt $since) { $lines.Add($e[1]) } }
            }
            $body = '{"seq":' + $script:seq + ',"ships":' + $script:posCache.Count + ',"lines":[' + (($lines | ForEach-Object { Json-Str $_ }) -join ",") + ']}'
            Send-Response $s 200 "application/json" $body
        } elseif ($path -eq "/") {
            $age = if ($script:lastData -eq [DateTime]::MinValue) { "mai" } else { "{0:N0} s fa" -f ((Get-Date) - $script:lastData).TotalSeconds }
            $conn = if ($script:feed -and $script:feed.Connected) { "collegato" } else { "NON collegato" }
            $html = "<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width'><title>Ponte AIS</title>" +
                    "<body style='font:16px sans-serif;padding:16px'><h2>Ponte AIS Pilot Nav</h2>" +
                    "<p>Flusso AIS $($FeedHost):$($FeedPort): <b>$conn</b></p><p>Ultimo dato: <b>$age</b></p>" +
                    "<p>Frasi ricevute: <b>$($script:total)</b> &middot; navi con posizione: <b>$($script:posCache.Count)</b></p>" +
                    "<p>Attivo dal $($script:started.ToString('dd/MM/yyyy HH:mm'))</p></body>"
            Send-Response $s 200 "text/html; charset=utf-8" $html
        } else {
            Send-Response $s 404 "text/plain" "non trovato"
        }
    } catch {
    } finally {
        try { $client.Close() } catch {}
    }
}

# ------------------------------------------------------------------ ciclo principale
$listener = New-Object System.Net.Sockets.TcpListener ([System.Net.IPAddress]::Loopback, $HttpPort)
try { $listener.Start() } catch { Write-Log "la porta $HttpPort è già in uso: il ponte è forse già acceso. Esco."; exit 1 }
Write-Log "Ponte AIS attivo: pagina di stato su http://127.0.0.1:$HttpPort/  (chiudi questa finestra per fermarlo)"

while ($true) {
    Read-Feed
    while ($listener.Pending()) { Handle-Client ($listener.AcceptTcpClient()) }
    # pulizia delle frasi in più parti rimaste incomplete
    foreach ($k in @($script:pending.Keys)) { if (((Get-Date) - $script:pending[$k].t).TotalSeconds -gt 10) { $script:pending.Remove($k) } }
    Start-Sleep -Milliseconds 30
}
