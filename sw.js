/* Service worker de Links — app instalable y offline.
   Sube VERSION cada vez que cambies el HTML, el manifest o los iconos. */
const VERSION = 'tucklink-v5';

const SHELL = [
  './tucklink_estilo_apple_ios.html',
  './manifest.json',
  './icons/icon-152.png',
  './icons/icon-167.png',
  './icons/icon-180.png',
  './icons/icon-192.png',
  './icons/icon-512.png',
  './icons/icon-1024.png',
  './icons/icon-maskable-512.png',
];

/* Dependencias externas que la app necesita para verse igual sin conexión. */
const REMOTE = [
  new URL('https://cdn.tailwindcss.com/').href,
  new URL('https://cdn.jsdelivr.net/npm/motion@12/+esm').href,
];

const CROSS_ORIGIN_CACHEABLE = new Set([
  'https://cdn.tailwindcss.com',
  'https://cdn.jsdelivr.net',
  'https://www.google.com',
]);

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(VERSION);

    const local = SHELL.map(async (url) => {
      const res = await fetch(url, { cache: 'reload' });
      if (res.ok) await cache.put(url, res);
    });

    const remote = REMOTE.map(async (url) => {
      const res = await fetch(new Request(url, { mode: 'cors' }));
      if (res.ok) await cache.put(url, res);
    });

    await Promise.allSettled([...local, ...remote]);
    await self.skipWaiting();
  })());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter((key) => key !== VERSION).map((key) => caches.delete(key)));
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;

  const url = new URL(req.url);
  if (url.protocol !== 'http:' && url.protocol !== 'https:') return;

  const sameOrigin = url.origin === self.location.origin;
  if (!sameOrigin && !CROSS_ORIGIN_CACHEABLE.has(url.origin)) return;

  if (req.mode === 'navigate') {
    event.respondWith(networkFirst(req));
  } else {
    event.respondWith(staleWhileRevalidate(req));
  }
});

async function networkFirst(req) {
  const cache = await caches.open(VERSION);
  try {
    // no-store: salta la caché HTTP del navegador. Sin esto, tras publicar
    // una versión nueva el móvil podía seguir recibiendo el HTML antiguo.
    const res = await fetch(req, { cache: 'no-store' });
    if (res.ok) await cache.put(req, res.clone());
    return res;
  } catch (err) {
    return (await cache.match(req, { ignoreSearch: true }))
      || (await cache.match(SHELL[0]))
      || Response.error();
  }
}

async function staleWhileRevalidate(req) {
  const cache = await caches.open(VERSION);
  const cached = await cache.match(req);

  const network = fetch(req)
    .then(async (res) => {
      if (res.ok || res.type === 'opaque') await cache.put(req, res.clone());
      return res;
    })
    .catch(() => null);

  return cached || (await network) || Response.error();
}
