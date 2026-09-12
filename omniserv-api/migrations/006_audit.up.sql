-- ============================================================
-- 006 — Audit Log
-- Registro append-only de operaciones críticas de negocio.
-- NO se borra ni modifica desde la UI del tenant.
-- ============================================================

CREATE TABLE audit_logs (
    id          uuid    NOT NULL DEFAULT uuid_generate_v7() PRIMARY KEY,
    tenant_id   uuid    REFERENCES tenants(id),   -- NULL para operaciones de superadmin
    actor_id    uuid,                              -- usuario que ejecutó la acción
    actor_type  text    NOT NULL DEFAULT 'user'
                CHECK (actor_type IN ('user', 'superadmin', 'system', 'device')),
    device_id   uuid    REFERENCES devices(id),
    -- Qué pasó
    action      text    NOT NULL,
                -- Ejemplos:
                -- auth.login | auth.login_failed | auth.logout
                -- auth.refresh_reuse_detected | auth.device_enrolled | auth.device_revoked
                -- shift.open | shift.close
                -- sale.create | sale.void | sale.quarantined
                -- discount.applied
                -- cash.drawer_open
                -- catalog.item_created | catalog.item_updated | catalog.price_changed
                -- user.role_changed | user.permission_override
                -- sync.batch_received | sync.event_rejected
    -- Contexto
    resource_type text,                            -- "sale", "shift", "user", etc.
    resource_id   uuid,                            -- ID del recurso afectado
    -- Detalle del evento (no incluir datos sensibles en texto plano)
    metadata    jsonb   NOT NULL DEFAULT '{}',
    -- Hash del payload para detectar tamper
    payload_hash text,
    -- IP y contexto de red
    ip_address  inet,
    user_agent  text,
    -- Severidad para alertas
    severity    text    NOT NULL DEFAULT 'info'
                CHECK (severity IN ('info', 'warning', 'critical')),
    occurred_at timestamptz NOT NULL DEFAULT now()
    -- Sin updated_at: audit log es inmutable
);

-- Índices para consultas frecuentes de reportes de auditoría
CREATE INDEX idx_audit_tenant_date ON audit_logs (tenant_id, occurred_at DESC);
CREATE INDEX idx_audit_actor ON audit_logs (actor_id, occurred_at DESC) WHERE actor_id IS NOT NULL;
CREATE INDEX idx_audit_resource ON audit_logs (tenant_id, resource_type, resource_id) WHERE resource_id IS NOT NULL;
CREATE INDEX idx_audit_action ON audit_logs (tenant_id, action, occurred_at DESC);
CREATE INDEX idx_audit_severity ON audit_logs (tenant_id, severity, occurred_at DESC) WHERE severity IN ('warning', 'critical');

-- ─── Función de utilidad: registrar evento de auditoría ──────────────────────
-- Llamada desde el backend; también puede ser invocada desde triggers de DB.
CREATE OR REPLACE FUNCTION audit_log(
    p_tenant_id     uuid,
    p_actor_id      uuid,
    p_actor_type    text,
    p_device_id     uuid,
    p_action        text,
    p_resource_type text,
    p_resource_id   uuid,
    p_metadata      jsonb,
    p_severity      text DEFAULT 'info'
)
RETURNS uuid
LANGUAGE sql
AS $$
INSERT INTO audit_logs (
    tenant_id, actor_id, actor_type, device_id,
    action, resource_type, resource_id, metadata, severity
) VALUES (
    p_tenant_id, p_actor_id, p_actor_type, p_device_id,
    p_action, p_resource_type, p_resource_id, p_metadata, p_severity
)
RETURNING id;
$$;

-- ─── Vista: alert_events ──────────────────────────────────────────────────────
-- Para el dashboard de alertas de caja (pico de anulaciones, etc.)
CREATE VIEW alert_events AS
SELECT
    tenant_id,
    action,
    severity,
    date_trunc('hour', occurred_at) AS hour_bucket,
    count(*)                        AS occurrences
FROM audit_logs
WHERE severity IN ('warning', 'critical')
  AND occurred_at >= now() - interval '24 hours'
GROUP BY 1, 2, 3, 4;
