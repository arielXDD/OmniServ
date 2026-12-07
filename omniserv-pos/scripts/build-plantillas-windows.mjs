// Un instalador de Windows por plantilla (D.24), como las APK por plantilla de Android (D.14/D.16).
//
// Cada .exe lleva:
//   /           la app de su plantilla (omniserv-web con VITE_APP_FIJA=<plantilla>), sin internet;
//   /negocio/   el POS real (base /negocio/), al que lleva "Mi plan" y que tiene "Volver a …".
// Con nombre, identificador, ícono y título propios, así se instalan uno junto al otro.
// No hay app "general": el sitio solo vende y entrega; cada cliente recibe la de su plantilla
// (el plan personalizado, la más cercana a sus servicios; ver appDePlantilla en omniserv-web).
//
// Uso (desde omniserv-pos):
//   node scripts/build-plantillas-windows.mjs                       todas, contra la API local
//   node scripts/build-plantillas-windows.mjs salon mostrador       solo esas
//   node scripts/build-plantillas-windows.mjs --api https://app.tudominio.com --web https://tudominio.com
//
// Deja los instaladores en ../descargas/windows/OmniServ-<plantilla>-setup.exe; la web los
// enlaza con VITE_WINDOWS_PLANTILLAS_URL=/descargas/windows.
import { execSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const POS = resolve(fileURLToPath(new URL('..', import.meta.url)));
const WEB = resolve(POS, '../omniserv-web');
const SALIDA = resolve(POS, '../descargas/windows');
const TRABAJO = join(POS, 'src-tauri/target/plantillas');

// Mismos nombres y colores que las APK (omniserv-mobile/android/app/build.gradle.kts) y las PWA.
const PLANTILLAS = {
  salon: { nombre: 'OmniServ Salón', id: 'com.omniserv.salon' },
  restaurante: { nombre: 'OmniServ Restaurante', id: 'com.omniserv.restaurante' },
  mostrador: { nombre: 'OmniServ Mostrador', id: 'com.omniserv.mostrador' },
  inventario: { nombre: 'OmniServ Inventario', id: 'com.omniserv.inventario' },
};

const args = process.argv.slice(2);
const opcion = (n, def) => {
  const i = args.indexOf(n);
  if (i < 0) return def;
  const v = args[i + 1];
  args.splice(i, 2);
  return v;
};
const api = opcion('--api', 'http://localhost:8080').replace(/\/+$/, '');
const web = opcion('--web', 'http://localhost:5173').replace(/\/+$/, '');
const elegidas = args.length ? args : Object.keys(PLANTILLAS);
for (const p of elegidas) {
  if (!PLANTILLAS[p]) {
    console.error(`Plantilla desconocida: ${p}. Opciones: ${Object.keys(PLANTILLAS).join(', ')}`);
    process.exit(1);
  }
}

const base = JSON.parse(readFileSync(join(POS, 'src-tauri/tauri.conf.json'), 'utf8'));
// CSP (F2.6): la de tauri.conf.json, con la API de esta compilación en connect-src.
const csp = {
  ...base.app.security.csp,
  'connect-src': `'self' ipc: http://ipc.localhost ${new URL(api).origin}`,
};
const version = base.version;
const run = (cmd, cwd, env = {}) => execSync(cmd, { cwd, stdio: 'inherit', env: { ...process.env, ...env } });

mkdirSync(SALIDA, { recursive: true });
console.log(`API: ${api} · web: ${web} · plantillas: ${elegidas.join(', ')}`);

for (const p of elegidas) {
  const { nombre, id } = PLANTILLAS[p];
  const dir = join(TRABAJO, p);
  const front = join(dir, 'front');
  rmSync(dir, { recursive: true, force: true });
  mkdirSync(dir, { recursive: true });
  console.log(`\n=== ${nombre} (${p}) ===`);

  const envPos = { VITE_API_URL: api, VITE_WEB_URL: web };
  // 1. La app de la plantilla en la raíz.
  run(`pnpm exec vite build --outDir "${front}" --emptyOutDir`, WEB, { VITE_APP_FIJA: p, VITE_POS_URL: '/negocio/' });
  // 2. El POS real en /negocio/.
  run(`pnpm exec vite build --base /negocio/ --outDir "${join(front, 'negocio')}" --emptyOutDir`, POS, {
    ...envPos,
    VITE_PLANTILLA_NOMBRE: nombre,
  });
  // 3. Íconos de la plantilla (los mismos de la PWA y la APK).
  const png = join(WEB, 'public/apps', `${p}-512.png`);
  run(`pnpm tauri icon "${png}" -o "${join(dir, 'icons')}"`, POS);
  const iconos = ['32x32.png', '128x128.png', '128x128@2x.png', 'icon.png', 'icon.ico'].map((i) => join(dir, 'icons', i));

  // 4. Configuración propia encima de tauri.conf.json.
  const conf = {
    productName: nombre,
    identifier: id,
    // Relativa a src-tauri y con "/": una ruta "C:\…" la toma como dirección (esquema "c:").
    build: { frontendDist: relative(join(POS, 'src-tauri'), front).split('\\').join('/'), beforeBuildCommand: '' },
    app: { windows: [{ ...base.app.windows[0], title: nombre }], security: { ...base.app.security, csp } },
    bundle: { icon: iconos, shortDescription: nombre },
  };
  const confPath = join(dir, 'tauri.plantilla.json');
  writeFileSync(confPath, JSON.stringify(conf, null, 2));
  run(`pnpm tauri build --config "${confPath}"`, POS);

  const exe = join(POS, 'src-tauri/target/release/bundle/nsis', `${nombre}_${version}_x64-setup.exe`);
  if (!existsSync(exe)) {
    console.error(`No se encontró el instalador: ${exe}`);
    process.exit(1);
  }
  const destino = join(SALIDA, `OmniServ-${p}-setup.exe`);
  copyFileSync(exe, destino);
  console.log(`Listo: ${destino}`);
}
console.log(`\nInstaladores en ${SALIDA}`);
