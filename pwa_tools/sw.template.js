// Phil's Lists - Offline PWA Service Worker

const PREFIX = 'phils-lists-shell-';
const CACHE = PREFIX + '__RELEASE_HASH__';
const ASSETS = __PRECACHE_URLS__;

const ROOT = self.registration.scope;
const INDEX = new URL('index.html', ROOT).href;

const STATIC_URLS = new Set(
  ASSETS.map(path => new URL(path, ROOT).href)
);

// Remove redirect metadata from cached responses.
function normalizeResponse(response) {
  if (!response.redirected) return response;

  return new Response(response.body, {
    status: response.status,
    statusText: response.statusText,
    headers: response.headers
  });
}

// Install and cache application files.
self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);

    try {
      await Promise.all(ASSETS.map(async path => {
        const url = new URL(path, ROOT).href;

        const response = await fetch(url, {
          cache: 'reload',
          redirect: 'follow'
        });

        if (!response.ok) {
          throw new Error('Failed to cache: ' + url);
        }

        await cache.put(url, normalizeResponse(response));
      }));
    } catch (error) {
      await caches.delete(CACHE);
      throw error;
    }
  })());
});

// Remove previous application cache versions.
self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    for (const name of await caches.keys()) {
      if (name.startsWith(PREFIX) && name !== CACHE) {
        await caches.delete(name);
      }
    }

    await self.clients.claim();
  })());
});

// Serve application files, including offline navigation.
self.addEventListener('fetch', event => {
  const request = event.request;
  const url = new URL(request.url);

  if (request.method !== 'GET') return;
  if (!url.href.startsWith(ROOT)) return;

  if (request.mode === 'navigate') {
    event.respondWith((async () => {
      const cache = await caches.open(CACHE);
      const cached = await cache.match(INDEX);

      if (cached) {
        return normalizeResponse(cached);
      }

      return fetch(request);
    })());

    return;
  }

  url.search = '';
  url.hash = '';

  if (!STATIC_URLS.has(url.href)) return;

  event.respondWith((async () => {
    const cache = await caches.open(CACHE);
    const cached = await cache.match(url.href);

    if (cached) {
      return normalizeResponse(cached);
    }

    return fetch(request);
  })());
});