const C='aasha-v1',F=['/','/style.css','/js/app.js','/js/store.js','/js/i18n.js','/js/nlu.js','/js/voice.js','/i18n/index.json','/i18n/en.json','/i18n/hi.json','/i18n/te.json'];
self.addEventListener('install',e=>e.waitUntil(caches.open(C).then(c=>c.addAll(F))));
self.addEventListener('fetch',e=>{if(e.request.url.includes('/api/'))return;e.respondWith(fetch(e.request).catch(()=>caches.match(e.request)))});
