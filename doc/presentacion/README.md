# Material de presentación: apps por plantilla

| Archivo | Qué es |
|---|---|
| `Manual_apps_OmniServ.pdf` | Manual de usuario (8 páginas): cómo se arma el paquete, las 3 pestañas de la app, agregar/quitar funciones, QR de transferencia y una página por app (Salón, Mostrador, Restaurante, Inventario). |
| `video_presentacion_arma_tu_plan.mp4` | 3 min 45 s, horizontal (1440×900), en computadora, con el estilo del video de funcionamiento: portadas en verde, subtítulos en pastilla verde y cursor visible. **Prueba 1:** Ana (abarrotes) entra a la web, elige Emprendedor + paquete Abarrotes + Avisos por WhatsApp, revisa su cotización, llena sus datos, paga (pasarela simulada) y recibe su negocio activo, su código de activación y la descarga de su app; luego cobra en su caja de mostrador ($24, paga con $50, cambio $26). **Prueba 2:** Valeria (salón) arma un plan personalizado a la carta y agenda una cita en su app. |

La contraseña temporal que muestra la pantalla final se oculta en el video.

## Volver a generarlos

Necesita Python con `playwright` e `imageio-ffmpeg` (`pip install playwright imageio-ffmpeg pymupdf` y `playwright install ffmpeg`) y Google Chrome.

```bash
# Video: web en modo dev (con la API en :8080 para el pago simulado), en otra terminal
cd omniserv-web && VITE_ANDROID_PLANTILLAS_URL=/descargas/plantillas pnpm dev --port 5173 --host 127.0.0.1
python doc/presentacion/fuente/presentacion.py video_presentacion_arma_tu_plan.mp4
# Manual: web compilada
cd omniserv-web && pnpm build && pnpm preview --port 4173 --host 127.0.0.1
python doc/presentacion/fuente/capturas.py doc/presentacion/fuente/capturas   # capturas del manual
python doc/presentacion/fuente/pdf.py doc/presentacion/fuente/manual.html Manual_apps_OmniServ.pdf
```
