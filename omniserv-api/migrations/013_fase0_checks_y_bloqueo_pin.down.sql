ALTER TABLE devices
    DROP COLUMN IF EXISTS pin_locked_until,
    DROP COLUMN IF EXISTS pin_failed_attempts;

ALTER TABLE sale_payments
    DROP CONSTRAINT IF EXISTS chk_sale_payments_amount_pos;

ALTER TABLE sale_items
    DROP CONSTRAINT IF EXISTS chk_sale_items_tax_nonneg,
    DROP CONSTRAINT IF EXISTS chk_sale_items_unit_price_nonneg,
    DROP CONSTRAINT IF EXISTS chk_sale_items_discount_rango,
    DROP CONSTRAINT IF EXISTS chk_sale_items_quantity_pos;
