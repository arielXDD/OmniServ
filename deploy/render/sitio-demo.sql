-- Sitio publicado del negocio demo (demo-salon) para la ficha SSR: /ficha/demo-salon (C5).
-- El formulario de contacto de la ficha crea una solicitud y la API manda la notificación
-- push a los dueños del negocio (C10). Corre después de cmd/seed; no se repite si ya existe.
INSERT INTO tenant_sites (tenant_id, draft, published, published_at)
SELECT t.id, s.pagina, s.pagina, now()
FROM tenants t,
LATERAL (SELECT $json${
  "theme": { "accent": "#7c3aed", "paper": "#faf9f6", "ink": "#1f2937" },
  "blocks": [
    { "id": "portada", "type": "hero", "data": {
        "eyebrow": "Salón y spa en Jalpan de Serra",
        "title": "Cortes, color y spa sin esperas",
        "text": "Agenda tu cita, conoce nuestros servicios y escríbenos desde aquí." } },
    { "id": "nosotros", "type": "text", "data": {
        "title": "Quiénes somos",
        "text": "Somos un equipo de estilistas y terapeutas con más de diez años atendiendo a la comunidad." } },
    { "id": "servicios", "type": "menu", "data": {
        "title": "Servicios",
        "items": [
          { "name": "Corte de cabello", "note": "Incluye lavado y peinado", "price": "$180" },
          { "name": "Tinte completo", "note": "Color a elegir", "price": "$650" },
          { "name": "Manicura spa", "note": "45 minutos", "price": "$250" },
          { "name": "Masaje relajante", "note": "60 minutos", "price": "$500" }
        ] } },
    { "id": "visita", "type": "visit", "data": {
        "place": "Av. Principal 123, Centro",
        "detail": "Frente a la plaza. Estacionamiento en la calle.",
        "items": [
          { "day": "Lunes a viernes", "hours": "10:00 – 20:00" },
          { "day": "Sábado", "hours": "9:00 – 18:00" },
          { "day": "Domingo", "hours": "Cerrado" }
        ] } },
    { "id": "contacto", "type": "contact", "data": { "title": "Escríbenos" } }
  ]
}$json$::jsonb AS pagina) s
WHERE t.slug = 'demo-salon' AND t.deleted_at IS NULL
ON CONFLICT (tenant_id) DO NOTHING;
