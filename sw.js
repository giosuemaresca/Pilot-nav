// Cache offline: l'app e le tessere di carta già viste restano disponibili senza rete.
const APP = "pilotnav-app-v21", TILES = "pilotnav-tiles-v1", MAX_TILES = 6000;
const SHELL = ["./", "index.html", "manovre.html", "manifest.webmanifest", "icon-180.png",
  "https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.css",
  "https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.js"];
const TILE_HOSTS = ["tile.openstreetmap.org", "tiles.openseamap.org", "server.arcgisonline.com"];

self.addEventListener("install", e => { e.waitUntil(caches.open(APP).then(c => c.addAll(SHELL)).then(() => self.skipWaiting())); });
self.addEventListener("activate", e => { e.waitUntil(self.clients.claim()); });

let added = 0;
async function trim(){
  const c = await caches.open(TILES), keys = await c.keys();
  for (let i = 0; i < keys.length - MAX_TILES; i++) await c.delete(keys[i]);
}

self.addEventListener("fetch", e => {
  if (e.request.method !== "GET") return;
  const url = new URL(e.request.url);
  if (TILE_HOSTS.some(h => url.hostname.endsWith(h))){
    // tessere: prima la cache, poi la rete
    e.respondWith(caches.open(TILES).then(async c => {
      const hit = await c.match(e.request);
      // una tessera salvata senza CORS non serve a una richiesta CORS (il replay le usa per il video): si riprende dalla rete
      if (hit && !(hit.type === "opaque" && e.request.mode === "cors")) return hit;
      try {
        const r = await fetch(e.request);
        if (r.ok || r.type === "opaque"){ c.put(e.request, r.clone()); if (++added % 200 === 0) trim(); }
        return r;
      } catch(err){ return new Response("", { status: 504 }); }
    }));
    return;
  }
  // app: prima la rete (per gli aggiornamenti), poi la cache
  e.respondWith(fetch(e.request).then(r => {
    if (r.ok){ const cp = r.clone(); caches.open(APP).then(c => c.put(e.request, cp)); }
    return r;
  }).catch(() => caches.match(e.request, { ignoreSearch: true })));
});
