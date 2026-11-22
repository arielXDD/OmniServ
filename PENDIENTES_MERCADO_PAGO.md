# Pendientes: Mercado Pago y lo que sigue

Fecha: 28 de octubre de 2026.

El cobro y el alta del negocio quedaron escritos en el código. Todavía no se puede cobrar una tarjeta real. Este archivo es la lista de lo que falta.

## Ya está en el código

- `POST /api/v1/billing/checkout` recalcula el plan en el servidor y, si hay `MP_ACCESS_TOKEN`, crea una preferencia de Checkout Pro (`init_point`).
- `POST /api/v1/billing/webhook` verifica la firma `x-signature` y consulta el pago en Mercado Pago.
- `POST /api/v1/billing/confirm` cierra el mismo pago cuando el navegador regresa con `payment_id`.
- `GET /api/v1/billing/orders/:id?claim=` muestra una sola vez la contraseña temporal y el código de activación.
- Al aprobarse el pago, la migración `020_billing_orders` crea el negocio, el dueño, los módulos y el código de la app.
- En el panel (`Contratar.svelte`) ya no se pide la tarjeta de prueba `4242…`.
- Sin token, y solo en desarrollo, `POST /api/v1/billing/dev/approve` activa el negocio en local y no cobra.
- Pruebas de unidad: `go test ./internal/modules/billing/`. No hubo prueba contra la API real de Mercado Pago.

## 1. Dejar el cobro real funcionando

Hay que hacerlo en este orden.

1. Levantar Docker y aplicar la migración. Sin esto la API no tiene la tabla `billing_orders` ni las funciones de alta.

   ```text
   docker compose up -d
   make migrate
   ```

   Luego reiniciar la API.

2. Crear la aplicación en el panel de Mercado Pago (credenciales de prueba primero).
3. Poner en `.env` (no se versiona):

   | Variable                                                            | Para qué                                                                                   |
   | ------------------------------------------------------------------- | ------------------------------------------------------------------------------------------ |
   | `MP_ACCESS_TOKEN`                                                   | Crear la preferencia y consultar el pago.                                                  |
   | `MP_WEBHOOK_SECRET`                                                 | Verificar `x-signature`. En producción, sin este secreto, el webhook responde 401.         |
   | `APP_PUBLIC_URL`                                                    | A dónde regresa el comprador. Tiene que ser HTTPS y el dominio del panel, no `localhost`.  |
   | `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASSWORD`, `SMTP_FROM` | Correo con la contraseña y el código. Si faltan, solo se muestran una vez en el navegador. |

4. Publicar una URL que Mercado Pago pueda llamar: `https://<dominio-de-la-api>/api/v1/billing/webhook`. Localhost no recibe ese aviso. El código ni siquiera manda `notification_url` si `APP_PUBLIC_URL` es localhost.
5. Probar un pago de sandbox de punta a punta: armar plan, salir a Checkout Pro, volver, ver el negocio creado y entrar al POS con el correo y la contraseña temporal.
6. Repetir con las credenciales de producción y un dominio con TLS.

## 2. Huecos del propio cobro

- El portal de servicios (`omniserv-servicios`) y la copia `omniserv-web/src/views/ArmaTuPlan.svelte` siguen simulando la tarjeta. El único flujo conectado es `omniserv-web/src/views/Contratar.svelte`.
- No se usó el Brick embebido. El comprador sale del sitio hacia Checkout Pro.
- El cobro es un pago único del mes o del año. No hay suscripción de Mercado Pago que renueve sola el siguiente periodo.
- No hay reembolsos, ni pantalla de “pago rechazado” más allá del regreso con `pago=fallo`, ni conciliación si el webhook y el regreso del navegador fallan los dos.
- No se probó el alta contra Postgres: Docker no estaba encendido cuando se escribió la migración 020.
- Si el comprador cierra la pestaña antes de ver las credenciales y no hay SMTP, no hay forma de volver a mostrar la contraseña. Hay que reenviarla o regenerarla.
- El dueño nuevo entra y, en producción, el rol `owner` pide MFA en el primer login. Falta comprobar ese camino con un usuario creado por el pago, no solo con el seed.

## 3. Lo que el cobro iba a desbloquear

Esto sigue pendiente y estaba marcado como el siguiente paso.

| ID    | Qué falta                                                                                                                                                                 |
| ----- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| PM-01 | Conectar las plantillas públicas a la API: tienda, citas, menú, catálogo B2B, vitrina, pick-up, portal del cliente y recepción de taller. Hoy usan datos de demostración. |
| PM-02 | Si el negocio no contrató un módulo, el portal debe decirlo en lugar de mostrar la plantilla vacía.                                                                       |
| PM-04 | Aviso al cliente cuando el pedido está listo o cuando se acerca la cita.                                                                                                  |
| PA-05 | Dejar el correo de bienvenida obligatorio en producción, o un reenvío si se perdió la pantalla única.                                                                     |

La matriz completa de cada plantilla y su endpoint está en `ESTADO_Y_PENDIENTES.md`, sección 4.

## 4. Infraestructura que el cobro también necesita

| ID    | Qué falta                                                                                                                  |
| ----- | -------------------------------------------------------------------------------------------------------------------------- |
| PB-01 | TLS de producción (Caddy o Nginx con Let's Encrypt) para el panel y para el webhook.                                       |
| PB-02 | Secretos reales en el servidor: token de Mercado Pago, secreto del webhook, SMTP, pepper de activación y clave de cifrado. |
| PB-03 | Respaldo de la base. Un alta de negocio pagada no puede depender de un disco sin copia.                                    |

El resto de la reconstrucción de seguridad (F1.5, F2.5, F2.6 y la app móvil) sigue en `PROCESO_DE_RECONSTRUCCION.md`. No forma parte de este cobro.
