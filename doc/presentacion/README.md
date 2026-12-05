# Material de presentación: apps por plantilla

| Archivo | Qué es |
|---|---|
| `Manual_apps_OmniServ.pdf` | Manual de usuario (8 páginas): cómo se arma el paquete, las 3 pestañas de la app, agregar/quitar funciones, QR de transferencia y una página por app (Salón, Mostrador, Restaurante, Inventario). |
| `video_abarrotes_arma_tu_plan.mp4` | ~1 min. Ana (abarrotes) elige Emprendedor + paquete Abarrotes + Avisos por WhatsApp, ve su precio y después cobra en su caja de mostrador. |
| `video_salon_arma_tu_plan.mp4` | ~1 min. Valeria (salón) arma su paquete a la carta (agenda, caja, clientes, WhatsApp, reseñas), ve su precio y agenda una cita en su app. |

Los videos están en formato de celular (vertical) con subtítulos y un círculo amarillo en cada toque.

## Volver a generarlos

Necesita Python con `playwright` e `imageio-ffmpeg` (`pip install playwright imageio-ffmpeg pymupdf` y `playwright install ffmpeg`) y Google Chrome.

```bash
cd omniserv-web && pnpm build && pnpm preview --port 4173 --host 127.0.0.1   # en otra terminal
python doc/presentacion/fuente/video.py salida/            # los dos videos
python doc/presentacion/fuente/capturas.py doc/presentacion/fuente/capturas   # capturas del manual
python doc/presentacion/fuente/pdf.py doc/presentacion/fuente/manual.html Manual_apps_OmniServ.pdf
```
