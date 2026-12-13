'use strict';

// Cleanup service worker for visitors who previously cached the old root Flutter PWA.
self.addEventListener('install', () => {
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    (async () => {
      try {
        const keys = await caches.keys();
        await Promise.all(keys.map((key) => caches.delete(key)));
      } catch (e) {
        console.warn('Failed to clear legacy caches:', e);
      }
      try {
        await self.registration.unregister();
      } catch (e) {
        console.warn('Failed to unregister legacy service worker:', e);
      }
      try {
        const clients = await self.clients.matchAll({ type: 'window' });
        clients.forEach((client) => {
          if (client.url && 'navigate' in client) {
            client.navigate(client.url);
          }
        });
      } catch (e) {
        console.warn('Failed to reload clients:', e);
      }
    })()
  );
});
