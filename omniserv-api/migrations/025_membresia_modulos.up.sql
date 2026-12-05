-- Migración 025: funciones de la app que el negocio agrega a su membresía (tarea D.15).
--
-- La app móvil muestra solo los módulos contratados (tenants.modules) y una sección
-- "Más funciones" con lo que falta y su precio mensual. Al pedir una función se crea
-- una solicitud 'pendiente' con el precio que calculó el servidor; el módulo se
-- activa solo cuando la solicitud queda 'pagada':
--   - en desarrollo, con el pago simulado (sin Mercado Pago), igual que /billing/dev/approve;
--   - en producción, cuando la plataforma confirma el cobro (pendiente: cobro recurrente).
-- Quitar una función reduce permisos, así que el dueño puede hacerlo al momento.

CREATE TABLE module_requests (
    id            uuid        NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id     uuid        NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
    module        text        NOT NULL CHECK (module IN ('pos', 'agenda', 'crm', 'inventory')),
    monthly_cents int         NOT NULL CHECK (monthly_cents >= 0),
    status        text        NOT NULL DEFAULT 'pendiente'
                  CHECK (status IN ('pendiente', 'pagada', 'cancelada')),
    requested_by  uuid,
    created_at    timestamptz NOT NULL DEFAULT now(),
    paid_at       timestamptz
);

-- Una sola solicitud pendiente por módulo y negocio.
CREATE UNIQUE INDEX module_requests_pending_uidx ON module_requests (tenant_id, module)
    WHERE status = 'pendiente';
CREATE INDEX idx_module_requests_tenant ON module_requests (tenant_id, created_at DESC);

ALTER TABLE module_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE module_requests FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON module_requests
    USING (tenant_id = current_tenant_id());

GRANT SELECT, INSERT, UPDATE ON module_requests TO omniserv_app;
