/* Dompet Meong — service worker
   Supaya aplikasi bisa dibuka tanpa internet.
   Setiap kali mengubah file aplikasi, naikkan angka versi di bawah (mis. v9 -> v10)
   agar pengguna mendapat tombol "Perbarui" di aplikasinya. */
const CACHE = 'dompet-meong-v13';
const ASSETS = [
  './',
  './index.html',
  './manifest.webmanifest',
  './icons/icon-192.png',
  './icons/icon-512.png',
  './icons/icon-maskable-512.png',
  './icons/apple-touch-icon.png'
];

self.addEventListener('install', (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(ASSETS)));
});

// Versi baru menunggu sampai pengguna menekan "Perbarui" di aplikasi.
self.addEventListener('message', (e) => {
  if (e.data === 'skipWaiting') self.skipWaiting();
});

self.addEventListener('activate', (e) => {
  e.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (e) => {
  const req = e.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  // Supabase & API lain: selalu langsung ke internet, jangan disimpan.
  if (url.origin !== self.location.origin && /^\/(rest|auth|storage|realtime|functions)\/v1\//.test(url.pathname)) return;
  // Info server (bukti load balancer), konfigurasi, dan health check: selalu ambil dari server.
  if (/\/(server-info\.json|config\.js|health)$/.test(url.pathname)) return;

  // Halaman utama: ambil versi terbaru kalau online, pakai simpanan kalau offline.
  if (req.mode === 'navigate') {
    e.respondWith(
      fetch(req)
        .then((res) => {
          const copy = res.clone();
          caches.open(CACHE).then((c) => c.put('./index.html', copy));
          return res;
        })
        .catch(() => caches.match('./index.html'))
    );
    return;
  }

  // File lain (ikon, font): pakai simpanan dulu, lalu simpan yang baru diambil.
  e.respondWith(
    caches.match(req).then((hit) =>
      hit ||
      fetch(req).then((res) => {
        if (res.ok || res.type === 'opaque') {
          const copy = res.clone();
          caches.open(CACHE).then((c) => c.put(req, copy));
        }
        return res;
      })
    )
  );
});
