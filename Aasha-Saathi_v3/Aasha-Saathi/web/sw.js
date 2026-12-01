// Network first, cached copy when offline. API calls are never cached.
const CACHE = 'aasha-v2';
const FILES = ['./', 'index.html', 'styles.css', 'manifest.webmanifest',
  'js/main.js', 'js/core/nlu.js', 'js/core/scam.js', 'js/core/store.js', 'js/core/setup.js', 'js/core/controller.js',
  'js/voice/providers.js', 'js/ui/dom.js', 'js/ui/screens.js', 'js/ui/setup-view.js', 'js/ui/demo-panel.js',
  'assets/content.json', 'assets/locales/index.json', 'assets/locales/en.json', 'assets/locales/te.json', 'assets/locales/hi.json',
  'assets/audio/sample-a.wav', 'assets/audio/sample-b.wav', 'assets/icons/icon-192.png',
  'assets/fonts/noto-sans-telugu-telugu-400-normal.woff2', 'assets/fonts/noto-sans-telugu-telugu-700-normal.woff2',
  'assets/fonts/noto-sans-devanagari-devanagari-400-normal.woff2', 'assets/fonts/noto-sans-devanagari-devanagari-700-normal.woff2'];

self.addEventListener('install', (e) => e.waitUntil(caches.open(CACHE).then((c) => c.addAll(FILES)).then(() => self.skipWaiting())));
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));
self.addEventListener('fetch', (e) => {
  const url = new URL(e.request.url);
  if (e.request.method !== 'GET' || url.origin !== location.origin || url.pathname.startsWith('/api/')) return;
  // Shared text arrives as a query string; it is never written to the cache.
  e.respondWith(fetch(e.request).then((res) => {
    if (res.ok && !url.search) { const copy = res.clone(); caches.open(CACHE).then((c) => c.put(e.request, copy)); }
    return res;
  }).catch(() => caches.match(e.request, { ignoreSearch: true })));
});
