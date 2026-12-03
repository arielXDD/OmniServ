# OmniServ: instrucciones para Claude

## Tarea activa: PROCESO DE RECONSTRUCCIÓN (obligatorio)

Este repositorio está en proceso de reconstrucción de seguridad y de la nueva app móvil por plantillas. **En cada sesión, sigue avanzando esa implementación hasta terminarla**, salvo que el usuario pida explícitamente otra cosa.

- **Plan y estado:** `PROCESO_DE_RECONSTRUCCION.md` (raíz del repo). Es la fuente de verdad del avance.
- **Detalle técnico de cada hallazgo:** `doc/auditoria-seguridad-y-plan-movil.md`.
- `doc/estado-implementacion.md` **sobrevalora** el estado real; no te guíes por él (ver sección 5 de `PROCESO_DE_RECONSTRUCCION.md`).

### Al iniciar cada sesión

1. Lee `PROCESO_DE_RECONSTRUCCION.md` y ubica la **siguiente tarea pendiente** (❌ o 🔧) según este orden:
   **Fase 0 → Fase 1 → Fase 2 (en paralelo con M1 y M2) → M5 → M3 → M4 → M6.**
   Dentro de cada fase, sigue el orden de los IDs (F0.1, F0.2, …).
2. **Antes de tocar código**, agrega en la _Bitácora de sesiones_ una entrada nueva con la fecha, un título y el _Plan de la sesión_ (qué IDs vas a trabajar).
3. Dile al usuario en una línea qué tarea vas a hacer y empieza.

### Mientras trabajas

- Lee el hallazgo correspondiente en la auditoría antes de corregirlo; verifica que el código siga igual (puede haber cambiado).
- Marca la tarea como 🔧 al empezarla.
- Una tarea solo pasa a ✅ cuando está **verificada** según la sección 7 de `PROCESO_DE_RECONSTRUCCION.md` (compila, pasan los tests o se probó el caso de ataque). Si solo está hecha una parte, márcala 🟡 y explica qué falta.
- Si algo te bloquea (falta una decisión del usuario, credenciales o una herramienta), márcalo ⏸️ con la nota del motivo, pregunta y sigue con la siguiente tarea que no dependa de eso.
- No cambies el alcance de una tarea en silencio: si descubres un problema nuevo, agrégalo como tarea nueva con su ID en la fase que corresponda.

### Al terminar cada sesión (o cada bloque de tareas)

1. Completa la entrada de la bitácora: **Hecho**, **Pendiente / notas** y **Commit**.
2. Actualiza las tablas de tareas y el **Resumen ejecutivo** (conteo `x / y` por fase y fecha de "Última actualización").
3. Haz commit con mensaje convencional en español (`fix(api): ...`, `feat(mobile): ...`, `docs: ...`) incluyendo la actualización de `PROCESO_DE_RECONSTRUCCION.md`. **No hagas push** salvo que el usuario lo pida.
4. Indica al usuario cuál es la siguiente tarea.

---

## Estructura del repositorio

| Carpeta                    | Qué es                                                                 | Comandos útiles                                       |
| -------------------------- | ---------------------------------------------------------------------- | ----------------------------------------------------- |
| `omniserv-api/`            | API Go 1.26 (Echo v4, pgx v5), monolito modular en `internal/modules/*` | `go build ./... && go vet ./...` · `go run ./cmd/api` |
| `omniserv-api/migrations/` | Migraciones SQL numeradas (`NNN_nombre.up.sql` / `.down.sql`)          | la siguiente libre es la **024**                       |
| `omniserv-web/`            | Sitio público Svelte 5 + TS (pnpm): galería de plantillas (inicio) y "Arma tu plan" | `pnpm dev` (puerto 5173) · `pnpm check`  |
| `omniserv-pos/`            | POS y gestión del negocio Svelte 5 + TS, panel `/plataforma` y app de escritorio Tauri 2 (`src-tauri/`) | `pnpm dev` (puerto 5174) · `pnpm check` |
| `omniserv-servicios/`      | Vistas públicas de servicios / plantillas (Svelte)                     | `npm run dev`                                         |
| `omniserv-mobile/`         | App Flutter                                                            | `flutter analyze` · `flutter run -d <id>`             |
| raíz                       | `docker-compose.yml` (Postgres 16 + Redis), `.env` (no versionado)     | `docker compose up -d`                                |

## Convenciones

- Idioma: comentarios, mensajes de error al usuario, docs y commits **en español**.
- Toda query de negocio va dentro de `db.WithTenant(...)` e incluye `tenant_id` en el `WHERE`.
- SQL siempre parametrizado; nunca concatenar strings en queries.
- Nunca commitear `.env`, `omniserv-api/keys/private.pem` ni keystores.
- Credenciales demo (`admin@demo.com` / `OmniServ2026!`) solo para desarrollo local.
