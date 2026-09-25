-- Migración 013: Fase 0 de la reconstrucción de seguridad.
-- 1) Restricciones de integridad en las líneas y pagos de venta (hallazgo H5):
--    ninguna venta puede tener cantidades negativas, descuentos fuera de 0–100 %
--    ni pagos negativos, venga del POS online o de la sincronización offline.
-- 2) Contador de intentos y bloqueo del PIN por dispositivo (hallazgo C2).

-- Si hay filas antiguas que violan las reglas, la migración falla a propósito:
-- revisarlas a mano antes de aplicar (son ventas fraudulentas o de prueba).
ALTER TABLE sale_items
    ADD CONSTRAINT chk_sale_items_quantity_pos     CHECK (quantity > 0),
    ADD CONSTRAINT chk_sale_items_discount_rango   CHECK (discount_pct >= 0 AND discount_pct <= 100),
    ADD CONSTRAINT chk_sale_items_unit_price_nonneg CHECK (unit_price >= 0),
    ADD CONSTRAINT chk_sale_items_tax_nonneg       CHECK (tax_rate_pct >= 0);

ALTER TABLE sale_payments
    ADD CONSTRAINT chk_sale_payments_amount_pos CHECK (amount > 0);

ALTER TABLE devices
    ADD COLUMN IF NOT EXISTS pin_failed_attempts int         NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS pin_locked_until    timestamptz DEFAULT NULL;
