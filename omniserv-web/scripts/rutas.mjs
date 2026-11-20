// Después de `vite build`: deja una copia de index.html en cada ruta pública y en 404.html.
// Así /terminos, /privacidad y /cookies abren en cualquier hosting estático sin reglas de reescritura,
// y las rutas desconocidas reciben la página "no encontrada" con estado 404 real
// (Netlify, Cloudflare Pages, Vercel, GitHub Pages y S3 sirven 404.html para lo que no existe).
import { copyFileSync, mkdirSync, existsSync } from 'node:fs';
import { join } from 'node:path';

const dist = new URL('../dist/', import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, '$1');
const index = join(dist, 'index.html');
if (!existsSync(index)) {
  console.error('No existe dist/index.html: corre primero vite build.');
  process.exit(1);
}
for (const route of ['terminos', 'privacidad', 'cookies']) {
  mkdirSync(join(dist, route), { recursive: true });
  copyFileSync(index, join(dist, route, 'index.html'));
}
copyFileSync(index, join(dist, '404.html'));
console.log('Rutas estáticas listas: /terminos, /privacidad, /cookies y 404.html');
