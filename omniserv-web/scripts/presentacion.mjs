// Modo presentación (D.30): compila la web y el POS como en producción, en una sola carpeta:
//   /            web pública (plantillas, "Arma tu plan", "Mi cuenta", sitios publicados)
//   /negocio/    POS del negocio (instalable como "Mi negocio", abre sin internet)
// `pnpm preview` la sirve con /api y /descargas (vite.config.ts), igual que Caddy.
// Una sola dirección: sirve en localhost, en la red local y por el túnel HTTPS del celular.
//
// Uso (desde omniserv-web):  node scripts/presentacion.mjs   y luego   pnpm preview --host
// demo.ps1 -Presentacion hace las dos cosas.
import { execSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const WEB = resolve(fileURLToPath(new URL('..', import.meta.url)));
const POS = resolve(WEB, '../omniserv-pos');
const DESCARGAS = resolve(WEB, '../descargas');
const run = (cmd, cwd, env = {}) => execSync(cmd, { cwd, stdio: 'inherit', env: { ...process.env, ...env } });

const envWeb = {
  VITE_POS_URL: '/negocio/',
  VITE_WINDOWS_PLANTILLAS_URL: '/descargas/windows',
};
// Las APK por plantilla las compila el equipo de Android; se ofrecen solo si ya están.
if (existsSync(join(DESCARGAS, 'plantillas'))) envWeb.VITE_ANDROID_PLANTILLAS_URL = '/descargas/plantillas';

console.log('1/2 Web pública…');
run('pnpm build', WEB, envWeb);

console.log('2/2 POS en /negocio/…');
const salida = join(WEB, 'dist', 'negocio');
run(`pnpm exec vite build --base /negocio/ --outDir "${salida}" --emptyOutDir`, POS, { VITE_WEB_URL: '/' });
run(`node scripts/sw.mjs "${salida}"`, POS);

console.log('\nListo. Sírvelo con:  pnpm preview --host   (http://localhost:5173)');
