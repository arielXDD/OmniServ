# Entrega: Desarrollo Móvil Integral — OmniServ Mobile

| Archivo | Qué es |
| ------- | ------ |
| `REPORTE_FINAL_DESARROLLO_MOVIL_INTEGRAL.docx` | Reporte final editable (secciones 1 a 7 del anexo, conclusiones y referencias). |
| `REPORTE_FINAL_DESARROLLO_MOVIL_INTEGRAL.pdf` | El mismo reporte en PDF, listo para entregar. |
| `OmniServ-1.0.0-release.apk` | Archivo de distribución (APK de release firmado, versión 1.0.0+1). |
| `evidencias/` | Capturas originales de la app en ejecución y de la terminal que aparecen en el reporte. |

## Antes de entregar

1. En la portada, llenar **Docente** y **Cuatrimestre y grupo** (están como `[POR LLENAR]`).
2. Revisar los roles de la tabla "Organización del equipo" (sección 4.1).
3. Si se edita el Word: clic derecho sobre el índice → **Actualizar campos** y volver a exportar a PDF.

## Sobre el APK

- Está firmado con una **keystore de prueba** y compilado con una URL de ejemplo (`https://api.omniserv.example`), porque aún no hay dominio ni servidor en la nube. Se instala en Android 7.0 o superior, pero no puede conectarse hasta recompilarlo con el dominio real:
  `API_BASE_URL=https://<dominio> LICENSE_PUBKEY_FILE=<public.pem> bash omniserv-mobile/scripts/build-release.sh apk`
- SHA-256: `591e65df148885e350c0378ba842296518dfeac7586ffb1c2577c39ded409aee`
- El APK no se versiona en git (pesa 84.5 MB).
