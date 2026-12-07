import { defineConfig } from 'vite';
import { svelte } from '@sveltejs/vite-plugin-svelte';
import { fileURLToPath } from 'node:url';

export default defineConfig({
  plugins: [svelte()],
  // Config de PostCSS vacía: evita que Vite use un postcss/tailwind.config.js de carpetas superiores.
  css: { postcss: {} },
  build: {
    // PWA.6: el manifiesto dice a server/ssr.mjs qué JS y CSS hidratan la ficha pública.
    manifest: true,
    rollupOptions: {
      input: {
        main: fileURLToPath(new URL('./index.html', import.meta.url)),
        ficha: fileURLToPath(new URL('./src/ssr/entry-client.ts', import.meta.url)),
      },
    },
  },
  server: {
    // omniserv-web (plantillas y planes) usa el 5173.
    port: 5174,
    strictPort: true,
    // La compilación de Rust (src-tauri/target) cambia miles de archivos: vigilarla tumba el servidor.
    watch: { ignored: ['**/src-tauri/**'] },
    proxy: {
      '/api': {
        target: 'http://localhost:8080',
        changeOrigin: true,
      },
    },
  },
});
