// sw.js (Service Worker)

const CACHE_NAME = 'class-manager-v1';

// Lista de archivos que queremos cachear (actualiza esta lista con tus archivos)
const urlsToCache = [
    '/',
    'index.html',
    'style.css',
    'app.js',
    'manifest.json',
    // Asegúrate de incluir tu imagen de fondo y foto de perfil
    'background-azul.jpeg', 
    'profile-arturo.jpeg',  
    // Íconos de Material Design (opcional, si los quieres cachear)
    'https://fonts.googleapis.com/icon?family=Material+Icons'
];

// Evento de Instalación: Cachea los recursos estáticos
self.addEventListener('install', (event) => {
    event.waitUntil(
        caches.open(CACHE_NAME)
            .then((cache) => {
                console.log('Opened cache');
                return cache.addAll(urlsToCache);
            })
    );
    self.skipWaiting(); // Forzar la activación inmediata
});

// Evento de Activación: Elimina cachés viejas
self.addEventListener('activate', (event) => {
    const cacheWhitelist = [CACHE_NAME];
    event.waitUntil(
        caches.keys().then((cacheNames) => {
            return Promise.all(
                cacheNames.map((cacheName) => {
                    if (cacheWhitelist.indexOf(cacheName) === -1) {
                        return caches.delete(cacheName); // Elimina cachés obsoletas
                    }
                })
            );
        })
    );
});

// Evento de Fetch: Sirve los archivos desde la caché, y si no están, desde la red.
self.addEventListener('fetch', (event) => {
    // Estrategia Cache-First para recursos estáticos
    event.respondWith(
        caches.match(event.request)
            .then((response) => {
                // Si está en la caché, lo devolvemos
                if (response) {
                    return response;
                }
                
                // Si no está, vamos a la red
                return fetch(event.request).then(
                    (response) => {
                        // Verifica si recibimos una respuesta válida
                        if(!response || response.status !== 200 || response.type !== 'basic') {
                            return response;
                        }
                        
                        // Opcional: Cachear las nuevas respuestas (ej: íconos)
                        const responseToCache = response.clone();
                        caches.open(CACHE_NAME)
                            .then((cache) => {
                                // Excluir consultas de Chrome de la caché
                                if (event.request.url.startsWith('http')) {
                                    cache.put(event.request, responseToCache);
                                }
                            });
                        return response;
                    }
                );
            })
    );
});