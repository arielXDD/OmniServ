-- Migración 026: folio del ticket consecutivo por negocio (QA.6 / D.34).
--
-- Antes todas las ventas tomaban `ticket_number_seq`, una secuencia global: los folios
-- saltaban entre negocios (uno nuevo empezaba en #7) y dejaban ver cuánto vende cada uno.
-- Ahora cada negocio lleva su contador en `tenant_ticket_counters`; `next_ticket_number`
-- lo incrementa con un UPSERT, que bloquea la fila del negocio mientras dura la venta,
-- así dos cajas del mismo negocio nunca reciben el mismo folio.
-- Los folios ya emitidos no cambian: el contador arranca en el más alto de cada negocio.

CREATE TABLE tenant_ticket_counters (
    tenant_id   uuid   NOT NULL PRIMARY KEY REFERENCES tenants(id) ON DELETE CASCADE,
    last_number bigint NOT NULL DEFAULT 0 CHECK (last_number >= 0)
);

INSERT INTO tenant_ticket_counters (tenant_id, last_number)
SELECT tenant_id, MAX(ticket_number) FROM sales WHERE ticket_number IS NOT NULL GROUP BY tenant_id;

ALTER TABLE tenant_ticket_counters ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenant_ticket_counters FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON tenant_ticket_counters
    USING (tenant_id = current_tenant_id());

GRANT SELECT, INSERT, UPDATE ON tenant_ticket_counters TO omniserv_app;

-- Siguiente folio del negocio de la transacción (RLS: solo puede tocar su propio contador).
-- SECURITY INVOKER (por defecto): corre con los permisos de omniserv_app y respeta la RLS.
CREATE FUNCTION next_ticket_number(p_tenant uuid) RETURNS bigint
LANGUAGE sql AS $$
    INSERT INTO tenant_ticket_counters AS c (tenant_id, last_number) VALUES (p_tenant, 1)
    ON CONFLICT (tenant_id) DO UPDATE SET last_number = c.last_number + 1
    RETURNING last_number;
$$;

GRANT EXECUTE ON FUNCTION next_ticket_number(uuid) TO omniserv_app;

-- Un folio no se repite dentro del mismo negocio.
CREATE UNIQUE INDEX sales_tenant_ticket_uidx ON sales (tenant_id, ticket_number)
    WHERE ticket_number IS NOT NULL;
