-- FORCE RLS on tables added after 007, plus price_list_items.
ALTER TABLE staff_schedules FORCE ROW LEVEL SECURITY;
ALTER TABLE appointments FORCE ROW LEVEL SECURITY;
ALTER TABLE appointment_items FORCE ROW LEVEL SECURITY;
ALTER TABLE suppliers FORCE ROW LEVEL SECURITY;
ALTER TABLE purchase_orders FORCE ROW LEVEL SECURITY;
ALTER TABLE purchase_order_items FORCE ROW LEVEL SECURITY;

ALTER TABLE price_list_items ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS tenant_isolation ON price_list_items;
CREATE POLICY tenant_isolation ON price_list_items
    USING (
        EXISTS (
            SELECT 1 FROM price_lists pl
            WHERE pl.id = price_list_items.price_list_id
              AND pl.tenant_id = current_tenant_id()
        )
    );
ALTER TABLE price_list_items FORCE ROW LEVEL SECURITY;
