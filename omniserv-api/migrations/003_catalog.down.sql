-- 003 DOWN — Revertir Catalog
DROP TRIGGER IF EXISTS trg_items_catalog_version ON items;
DROP FUNCTION IF EXISTS bump_catalog_version();
DROP TABLE IF EXISTS inventory_movements;
DROP TABLE IF EXISTS inventory;
DROP TABLE IF EXISTS price_list_items;
DROP TABLE IF EXISTS price_lists;
DROP TABLE IF EXISTS items;
DROP TABLE IF EXISTS categories;
