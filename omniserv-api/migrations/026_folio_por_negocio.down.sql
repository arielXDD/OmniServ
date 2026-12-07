DROP INDEX IF EXISTS sales_tenant_ticket_uidx;
DROP FUNCTION IF EXISTS next_ticket_number(uuid);
DROP TABLE IF EXISTS tenant_ticket_counters;
-- Las ventas vuelven a `ticket_number_seq` (global), que nunca se borró. La subimos al
-- folio más alto para que no repita uno ya emitido.
SELECT setval('ticket_number_seq', GREATEST((SELECT COALESCE(MAX(ticket_number), 0) FROM sales), 1));
