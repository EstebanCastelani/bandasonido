// Reemplaza al de la app vieja (1.0.0): borra lo que dejó guardado en el
// navegador y se da de baja, para que se vea la mudanza y no la copia vieja.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (evento) => {
  evento.waitUntil((async () => {
    for (const nombre of await caches.keys()) await caches.delete(nombre);
    await self.registration.unregister();
    for (const ventana of await self.clients.matchAll({ type: 'window' })) {
      ventana.navigate(ventana.url);
    }
  })());
});
