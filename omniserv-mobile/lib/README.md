# Estructura de `lib/` (M2.6)

| Carpeta | Qué contiene |
| ------- | ------------ |
| `main.dart` | Arranque: configuración de release, sesión guardada y a qué pantalla ir. |
| `core/config/` | URL del servidor, claves públicas de licencia y anclas TLS fijadas en el build. |
| `core/net/` | Cliente HTTP (`ApiClient`, renovación de sesión, borrado remoto) y pinning TLS. |
| `core/security/` | Almacén seguro (Keystore / Keychain). |
| `core/license/` | Verificación offline de la licencia firmada y su renovación. |
| `core/db/` | Base local cifrada (Drift + SQLCipher). `local_db.g.dart` se genera con `dart run build_runner build`. |
| `core/sync/` | Outbox, sync del teléfono (`/device/sync/*`) y sync en segundo plano. |
| `core/auth/` | Empleado que usa el teléfono (PIN offline, bloqueos). |
| `core/models/` | Modelos del núcleo (sesión del dispositivo). |
| `shared/` | Tema, formatos, widgets y modelos de negocio comunes a los módulos. |
| `modules/activation/` | Código / QR de activación y descarga inicial. |
| `modules/device/` | Teléfono activado: bloqueo con PIN e inicio con los módulos de la licencia. |
| `modules/pos/`, `inventory/`, `agenda/`, `crm/` | Pantallas de cada módulo contratado. Solo se muestran si la licencia verificada lo incluye. |
| `modules/owner/` | Modo dueño (entrar con correo): estado, navegación y pantallas propias del dueño. |

Reglas:
- Los imports entre carpetas usan `package:omniserv_mobile/...`.
- `core/` no importa nada de `modules/` ni de `shared/`.
- Un módulo nuevo va en `modules/<nombre>/` y se registra en el inicio del teléfono según la licencia.
