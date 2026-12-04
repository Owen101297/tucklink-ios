// La compilación web inserta la revisión y las rutas que deben funcionar sin conexión.
const REVISION = '__REVISION__';
const CACHE = 'tucklink-web-' + REVISION;
const SHELL = ['__APP_SHELL__'];
const scope = self.registration.scope;
const assets = new Set(SHELL.map((path) => new URL(path, scope).href));
const pages = new Map([
  [new URL('./', scope).pathname, './index.html'],
  [new URL('./index.html', scope).pathname, './index.html'],
  [new URL('./tucklink_estilo_apple_ios.html', scope).pathname, './tucklink_estilo_apple_ios.html'],
]);

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    await cache.addAll(SHELL.map((path) => new Request(new URL(path, scope), { cache: 'reload' })));
  })());
});

self.addEventListener('message', (event) => {
  if (event.data?.type === 'GET_REVISION') {
    event.ports[0]?.postMessage(REVISION);
  } else if (event.data?.type === 'ACTIVATE_UPDATE') {
    event.waitUntil(self.skipWaiting());
  }
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    const oldCaches = keys.filter((key) => key !== CACHE && (
      key.startsWith('tucklink-web-') || /^tucklink-v\d+$/.test(key)
    ));
    await Promise.all(oldCaches.map((key) => caches.delete(key)));
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', (event) => {
  const request = event.request;
  const url = new URL(request.url);
  if (request.method !== 'GET' || url.origin !== self.location.origin) return;

  if (request.mode === 'navigate' && pages.has(url.pathname)) {
    event.respondWith(loadPage(request, pages.get(url.pathname)));
  } else if (assets.has(url.href)) {
    event.respondWith(loadAsset(request));
  }
});

async function loadPage(request, fallback) {
  const cache = await caches.open(CACHE);
  // La versión activa conserva su HTML hasta que se active otra compilación.
  return (await cache.match(fallback)) || fetch(request, { cache: 'no-store' });
}

async function loadAsset(request) {
  const cache = await caches.open(CACHE);
  return (await cache.match(request)) || fetch(request);
}
