import { defineConfig } from 'vite';
import { svelte } from '@sveltejs/vite-plugin-svelte';

export default defineConfig({
  plugins: [svelte()],
  // Config de PostCSS vacía: evita que Vite use un postcss/tailwind.config.js de carpetas superiores.
  css: { postcss: {} },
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
