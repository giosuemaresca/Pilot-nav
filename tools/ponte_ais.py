#!/usr/bin/env python3
"""
Pilot Nav - ponte AIS della stazione piloti (Python 3, solo libreria standard).
Stesso funzionamento di ponte-ais.ps1, per PC Linux (es. mini PC Debian della Dashboard piloti).

Legge in SOLA LETTURA il flusso NMEA dell'AIS (ABSC, 192.168.0.101:8058) e lo rende disponibile
all'app Pilot Nav su http://127.0.0.1:8766. Tailscale ("tailscale serve --bg 8766") lo pubblica in HTTPS
sulla rete privata. La Dashboard piloti (porta 8765) non viene toccata.

Le manovre per il replay (/manovre, /manovra) le registra la Dashboard piloti sullo stesso PC: il ponte le passa a Pilot Nav.
Il ponte si aggiorna da solo da GitHub (controllo ogni 5 minuti) e riparte.

Messo nella cartella della Dashboard piloti, usa come chiave lo stesso codice di accesso.txt:
nell'app Pilot Nav, in Impostazioni -> AIS della stazione, scrivi quel codice nel campo "Chiave".

  /       pagina di stato
  /data   {"seq": n, "ships": k, "lines": [frasi NMEA]}   ?since=0 istantanea, ?since=n solo le nuove
"""
import argparse, json, os, re, socket, sys, threading, time
from pathlib import Path
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse, parse_qs

LINE_RE = re.compile(r'^!..VD[MO],(\d),(\d),(\d*),([^,]*),([^,]*),')
lock = threading.Lock()
state = {"seq": 0, "buf": [], "pos": {}, "stat": {}, "pending": {}, "total": 0, "last": 0.0,
         "connected": False, "started": time.time(), "static_seen": 0}
STAT_MAX = 24 * 3600          # nomi e dimensioni restano validi 24 ore (le navi li trasmettono ogni 6 minuti)


def head(p):
    if len(p) < 7:
        return None
    bits = 0
    for ch in p[:7]:
        c = ord(ch) - 48
        if c > 40:
            c -= 8
        bits = (bits << 6) | c
    return {"type": (bits >> 36) & 63, "mmsi": (bits >> 4) & 0x3FFFFFFF, "part": (bits >> 2) & 3}


def save_cache(h, group):
    if not h or h["mmsi"] <= 0:
        return
    now, t, m = time.time(), h["type"], h["mmsi"]
    if t in (1, 2, 3, 18, 27, 19):
        state["pos"][m] = (now, group)
    if t in (5, 19, 21):
        state["stat"][f"{m}-{t}-0"] = (now, group); state["static_seen"] += 1
    if t == 24:
        state["stat"][f"{m}-24-{h['part']}"] = (now, group); state["static_seen"] += 1


def add_lines(group):
    for l in group:
        state["seq"] += 1
        state["buf"].append((state["seq"], l))
    if len(state["buf"]) > 4000:
        del state["buf"][:1000]


REG_GIORNI = 3                # registro grezzo dei messaggi ricevuti, per rivedere una manovra (replay)
reg = {"day": None, "f": None}


def registra(raw):
    try:
        day = time.strftime("%Y-%m-%d")
        if reg["day"] != day:
            if reg["f"]:
                reg["f"].close()
            d = QUI / "registro_ais"
            d.mkdir(exist_ok=True)
            reg["f"] = open(d / f"{day}.txt", "a", encoding="ascii", errors="ignore", buffering=1)
            reg["day"] = day
            for old in d.glob("*.txt"):
                if time.time() - old.stat().st_mtime > REG_GIORNI * 86400:
                    old.unlink()
        reg["f"].write(f"{int(time.time() * 1000)} {raw}\n")
    except Exception:
        pass


def process(line):
    line = orig = line.strip()
    if not line:
        return
    registra(orig)
    if line.startswith("\\"):                 # blocco orario/sorgente davanti alla frase: \...\!AIVDM...
        line = line[line.find("\\", 1) + 1:]
    m = LINE_RE.match(line)
    if not m:
        return
    with lock:
        state["total"] += 1
        state["last"] = time.time()
        tot, num, sid, ch, pl = int(m[1]), int(m[2]), m[3], m[4], m[5]
        if tot == 1:
            save_cache(head(pl), [orig]); add_lines([orig]); return
        key = f"{sid}|{ch}"
        pend = state["pending"]
        if num == 1:
            pend[key] = {"t": time.time(), "l": [orig], "p": pl}
        elif key in pend:
            pend[key]["l"].append(orig)
        if num == tot and key in pend:
            g = pend.pop(key)
            if len(g["l"]) == tot:
                save_cache(head(g["p"]), g["l"]); add_lines(g["l"])


def stat_file():
    return QUI / "ponte_ais_statici.json"


def load_static():
    """Nomi e dimensioni salvati all'ultimo avvio: cosi' dopo un riavvio si vedono subito."""
    try:
        d = json.loads(stat_file().read_text(encoding="utf-8"))
        now = time.time()
        state["stat"] = {k: (t, g) for k, (t, g) in d.items() if now - t < STAT_MAX}
        print(time.strftime("%d/%m %H:%M"), "dati statici caricati:", len(state["stat"]), flush=True)
    except Exception:
        pass


def save_static_loop():
    while True:
        time.sleep(60)
        try:
            with lock:
                d = {k: [t, g] for k, (t, g) in state["stat"].items()}
            tmp = stat_file().with_suffix(".tmp")
            tmp.write_text(json.dumps(d), encoding="utf-8")
            os.replace(tmp, stat_file())
        except Exception as e:
            print("salvataggio dati statici non riuscito:", e, flush=True)


def feed_loop(host, port):
    while True:
        try:
            with socket.create_connection((host, port), timeout=5) as s:
                s.settimeout(60)
                state["connected"] = True
                print(f"collegato al flusso AIS {host}:{port}", flush=True)
                buf = b""
                while True:
                    data = s.recv(16384)
                    if not data:
                        raise ConnectionError("chiuso")
                    buf += data
                    while b"\n" in buf:
                        l, buf = buf.split(b"\n", 1)
                        process(l.decode("ascii", "ignore"))
        except Exception as e:
            state["connected"] = False
            print(f"flusso AIS non disponibile ({e}), riprovo tra 5 s", flush=True)
            time.sleep(5)


def snapshot():
    """Ultima posizione e dati statici di ogni nave, con l'eta' in secondi di ogni frase."""
    now, out, ages = time.time(), [], []
    for k in list(state["stat"]):
        t, g = state["stat"][k]
        if now - t > STAT_MAX: del state["stat"][k]; continue
        out += g; ages += [round(now - t)] * len(g)
    for k in list(state["pos"]):
        t, g = state["pos"][k]
        if now - t > 900: del state["pos"][k]; continue
        out += g; ages += [round(now - t)] * len(g)
    return out, ages


# ---- manovre per il replay: le registra la Dashboard piloti (stesso PC), il ponte le passa a Pilot Nav ----
DASHBOARD = "http://127.0.0.1:8765"


def da_dashboard(percorso, attesa=20):
    import urllib.request, urllib.error
    try:
        with urllib.request.urlopen(DASHBOARD + percorso, timeout=attesa) as r:
            return 200, r.read().decode("utf-8")
    except urllib.error.HTTPError as e:
        return (404 if e.code == 404 else 502), "manovra non trovata" if e.code == 404 else f"dashboard: errore {e.code}"
    except Exception as e:
        return 502, f"dashboard non raggiungibile: {e}"


# ---- aggiornamento automatico del ponte da GitHub ----
RAW_URL = "https://raw.githubusercontent.com/giosuemaresca/pilot-nav/main/tools/ponte_ais.py"


def aggiorna_loop():
    import urllib.request, subprocess, hashlib
    time.sleep(90)
    while True:
        try:
            req = urllib.request.Request(RAW_URL + "?t=" + str(int(time.time())), headers={"Cache-Control": "no-cache"})
            nuovo = urllib.request.urlopen(req, timeout=30).read()
            attuale = Path(__file__).read_bytes()
            if nuovo and b"def main" in nuovo and hashlib.sha1(nuovo).digest() != hashlib.sha1(attuale).digest():
                compile(nuovo, "ponte_ais.py", "exec")
                Path(__file__).with_name("ponte_ais_prima.py").write_bytes(attuale)
                tmp = Path(__file__).with_suffix(".nuovo")
                tmp.write_bytes(nuovo)
                os.replace(tmp, Path(__file__))
                print(time.strftime("%d/%m %H:%M"), "versione nuova del ponte scaricata: riavvio", flush=True)
                exe = sys.executable
                if os.name == "nt" and exe.lower().endswith("python.exe"):
                    w = exe[:-10] + "pythonw.exe"
                    exe = w if os.path.exists(w) else exe
                flags = 0x00000008 | 0x00000200 if os.name == "nt" else 0     # DETACHED_PROCESS | NEW_PROCESS_GROUP
                subprocess.Popen([exe, str(Path(__file__)), "--attendi"] + [a for a in sys.argv[1:] if a != "--attendi"],
                                 cwd=str(QUI), creationflags=flags, close_fds=True)
                if reg["f"]:
                    reg["f"].close()
                os._exit(0)
        except Exception as e:
            print(time.strftime("%d/%m %H:%M"), "controllo aggiornamenti non riuscito:", e, flush=True)
        time.sleep(300)


class H(BaseHTTPRequestHandler):
    token = ""

    def log_message(self, *a):
        pass

    def send(self, code, ctype, body):
        b = body.encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(b)))
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "*")
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(b)

    def do_OPTIONS(self):
        self.send(200, "text/plain", "")

    def do_GET(self):
        u = urlparse(self.path); q = parse_qs(u.query)
        if self.token and q.get("k", [""])[0] != self.token and u.path != "/":
            return self.send(403, "text/plain", "chiave errata")
        if u.path == "/data":
            since = int(q.get("since", ["0"])[0] or 0)
            with lock:
                first = state["buf"][0][0] if state["buf"] else 0
                if since <= 0 or since < first - 1 or since > state["seq"]:
                    lines, ages = snapshot()
                    body = json.dumps({"seq": state["seq"], "ships": len(state["pos"]), "lines": lines, "ages": ages})
                else:
                    lines = [l for s, l in state["buf"] if s > since]
                    body = json.dumps({"seq": state["seq"], "ships": len(state["pos"]), "lines": lines})
            return self.send(200, "application/json", body)
        if u.path == "/manovre":
            code, body = da_dashboard("/api/manovre")
            return self.send(code, "application/json" if code == 200 else "text/plain", body)
        if u.path == "/riferimenti":
            try:
                la, lo = float(q.get("lat", [""])[0]), float(q.get("lon", [""])[0])
            except ValueError:
                return self.send(400, "text/plain", "coordinate non valide")
            code, body = da_dashboard(f"/api/riferimenti?lat={la:.2f}&lon={lo:.2f}", 70)
            return self.send(code, "application/json" if code == 200 else "text/plain", body)
        if u.path == "/manovra":
            rel = q.get("id", [""])[0]
            if not re.fullmatch(r"\d{4}-\d\d/(\d{4}-\d\d-\d\d/)?[\w.-]+\.json", rel):
                return self.send(400, "text/plain", "id non valido")
            from urllib.parse import quote
            code, body = da_dashboard("/api/manovra?id=" + quote(rel))
            return self.send(code, "application/json" if code == 200 else "text/plain", body)
        if u.path == "/":
            age = "mai" if not state["last"] else f"{time.time() - state['last']:.0f} s fa"
            conn = "collegato" if state["connected"] else "NON collegato"
            named = len({k.split("-")[0] for k in state["stat"] if k.endswith(("-5-0", "-19-0", "-24-0"))})
            html = (f"<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width'>"
                    f"<title>Ponte AIS</title><body style='font:16px sans-serif;padding:16px'><h2>Ponte AIS Pilot Nav</h2>"
                    f"<p>Flusso AIS: <b>{conn}</b></p><p>Ultimo dato: <b>{age}</b></p>"
                    f"<p>Frasi ricevute: <b>{state['total']}</b> &middot; navi con posizione: <b>{len(state['pos'])}</b></p>"
                    f"<p>Navi con nome e dimensioni: <b>{named}</b> (messaggi statici dall'avvio: {state['static_seen']})</p>"
                    f"<p style='color:#666'>Le navi trasmettono nome e dimensioni ogni 6 minuti: dopo un primo avvio servono alcuni minuti.</p></body>")
            return self.send(200, "text/html; charset=utf-8", html)
        self.send(404, "text/plain", "non trovato")


QUI = Path(__file__).resolve().parent


def codice_dashboard():
    f = QUI / "accesso.txt"
    try:
        for r in f.read_text(encoding="utf-8").splitlines():
            if r.strip().lower().startswith("codice="):
                return r.split("=", 1)[1].strip()
    except OSError:
        pass
    return ""


def main():
    if sys.stdout is None:                      # avviato con pythonw (senza finestra): messaggi su file
        sys.stdout = sys.stderr = open(QUI / "ponte_ais.log", "a", encoding="utf-8", buffering=1)
    ap = argparse.ArgumentParser(description="Ponte AIS per Pilot Nav")
    ap.add_argument("--feed-host", default="192.168.0.101")
    ap.add_argument("--feed-port", type=int, default=8058)
    ap.add_argument("--port", type=int, default=8766)
    ap.add_argument("--token", default="")
    ap.add_argument("--attendi", action="store_true", help="dopo un aggiornamento: aspetta che la porta si liberi")
    a = ap.parse_args()
    H.token = a.token or codice_dashboard()
    print(time.strftime("%d/%m %H:%M"), "chiave:", "codice della dashboard" if H.token else "nessuna", flush=True)
    load_static()
    threading.Thread(target=save_static_loop, daemon=True).start()
    threading.Thread(target=feed_loop, args=(a.feed_host, a.feed_port), daemon=True).start()
    threading.Thread(target=aggiorna_loop, daemon=True).start()
    for prova in range(60):
        try:
            srv = ThreadingHTTPServer(("127.0.0.1", a.port), H)
            break
        except OSError:
            if not a.attendi or prova == 59:
                raise
            time.sleep(1)
    print(f"Ponte AIS attivo: http://127.0.0.1:{a.port}/", flush=True)
    srv.serve_forever()


if __name__ == "__main__":
    main()
